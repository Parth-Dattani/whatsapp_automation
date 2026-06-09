import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';

import '../../../../core/utils/mobile_utils.dart';
import '../../domain/entities/customer.dart';
import '../../domain/repositories/customer_import_repository.dart';
import '../models/customer_model.dart';

class CustomerImportRepositoryImpl implements CustomerImportRepository {
  @override
  Future<List<Customer>> importFromExcel() async {
    final result = await FilePicker.platform.pickFiles(
      // Important: Google Drive shows Google Sheets docs (no real file extension).
      // If we restrict to `custom` extensions, user often can't even select it.
      // We allow selection of any file, then validate supported types ourselves.
      type: FileType.any,
      // Google Drive / SAF providers often don't provide `bytes` directly.
      // `readStream` works for those cases.
      withData: false,
      withReadStream: true,
    );

    if (result == null || result.files.isEmpty) {
      return <Customer>[];
    }

    final file = result.files.single;
    final bytes = await _resolveFileBytes(file);

    if (bytes == null || bytes.isEmpty) {
      return <Customer>[];
    }

    final extension = (file.extension ?? _extensionFromName(file.name)).toLowerCase();
    if (extension == 'csv') {
      return _parseCsv(bytes);
    }
    if (extension == 'xlsx') {
      return await _parseExcel(bytes);
    }

    throw UnsupportedError(
      'Unsupported file type. Please select a .xlsx or .csv file (Google Sheets must be downloaded as Excel/CSV first).',
    );
  }

  @override
  String buildWhatsAppUrl(Customer customer) {
    final message = Uri.encodeComponent(
      'Hello ${customer.name} from ${customer.city}, this is a personalized message for you.',
    );

    return 'https://wa.me/${customer.mobile}?text=$message';
  }

  Future<List<Customer>> _parseExcel(Uint8List bytes) async {
    final excel = Excel.decodeBytes(bytes);
    final sheetNames = excel.tables.keys.toList();
    final firstSheet = sheetNames.isNotEmpty ? sheetNames.first : null;

    if (firstSheet == null) {
      return <Customer>[];
    }

    final selectedSheet = sheetNames.length > 1
        ? await _pickSheetName(sheetNames)
        : firstSheet;

    if (selectedSheet == null) {
      return <Customer>[];
    }

    final rows = excel.tables[selectedSheet]?.rows ?? <List<Data?>>[];
    final asStrings = rows
        .map(
          (row) => row
              .map((cell) => cell == null ? '' : _stringifyCell(cell.value))
              .toList(),
        )
        .toList();

    if (asStrings.isEmpty) {
      return <Customer>[];
    }

    final header = asStrings.first;
    final indices = _detectColumnIndices(header);
    final dataRows = asStrings.length > 1 ? asStrings.skip(1).toList() : <List<dynamic>>[];

    return _mapRowsWithIndices(
      dataRows,
      nameIndex: indices.nameIndex,
      cityIndex: indices.cityIndex,
      mobileIndices: indices.mobileIndices,
    );
  }

  Future<String?> _pickSheetName(List<String> sheets) async {
    final picked = await Get.bottomSheet<String>(
      SafeArea(
        child: Container(
          decoration: BoxDecoration(
            color: Get.theme.colorScheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Select sheet to import',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                ),
              ),
              const SizedBox(height: 8),
              ...sheets.map(
                (s) => ListTile(
                  title: Text(s),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.back(result: s),
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Get.back(result: null),
                    child: const Text('Cancel'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );

    return picked;
  }

  List<Customer> _parseCsv(Uint8List bytes) {
    final content = utf8.decode(bytes, allowMalformed: true);
    final parsed = const CsvToListConverter(shouldParseNumbers: false).convert(content);
    final rows = parsed.map((row) => row.map((cell) => cell.toString().trim()).toList()).toList();

    if (rows.isEmpty) {
      return <Customer>[];
    }

    final header = rows.first;
    final indices = _detectColumnIndices(header);
    final dataRows = rows.length > 1 ? rows.skip(1).toList() : <List<dynamic>>[];

    return _mapRowsWithIndices(
      dataRows,
      nameIndex: indices.nameIndex,
      cityIndex: indices.cityIndex,
      mobileIndices: indices.mobileIndices,
    );
  }

  List<Customer> _mapRowsWithIndices(
    List<List<dynamic>> rows, {
    required int nameIndex,
    required int cityIndex,
    required List<int> mobileIndices,
  }) {
    final customers = <Customer>[];

    for (final row in rows) {
      String pick(int idx) {
        if (idx < 0 || idx >= row.length) {
          return '';
        }
        return row[idx].toString().trim();
      }

      final name = pick(nameIndex);
      final city = pick(cityIndex);

      String? normalizedMobile;
      final extraMobiles = <String>[];
      for (final mIdx in mobileIndices) {
        final candidate = pick(mIdx);
        final n = MobileUtils.normalizeWhatsAppNumber(candidate);
        if (n != null) {
          if (normalizedMobile == null) {
            normalizedMobile = n;
          } else if (!extraMobiles.contains(n) && n != normalizedMobile) {
            extraMobiles.add(n);
          }
        }
      }

      if (name.isEmpty && city.isEmpty && (normalizedMobile ?? '').isEmpty) {
        continue;
      }

      if (normalizedMobile == null) {
        continue;
      }

      customers.add(
        CustomerModel(
          name: name,
          city: city,
          mobile: normalizedMobile,
          extraMobiles: extraMobiles,
        ),
      );
    }

    return customers;
  }

  String _stringifyCell(dynamic value) {
    if (value == null) {
      return '';
    }

    if (value is CellValue) {
      return value.toString();
    }

    if (value is num) {
      return value.toStringAsFixed(0);
    }

    return value.toString().trim();
  }

  Future<Uint8List?> _resolveFileBytes(PlatformFile file) async {
    if (file.bytes != null && file.bytes!.isNotEmpty) {
      return Uint8List.fromList(file.bytes!);
    }

    if (file.path != null && file.path!.isNotEmpty) {
      final data = await File(file.path!).readAsBytes();
      return Uint8List.fromList(data);
    }

    final stream = file.readStream;
    if (stream == null) {
      return null;
    }

    final chunks = <int>[];
    await for (final chunk in stream) {
      chunks.addAll(chunk);
    }
    return Uint8List.fromList(chunks);
  }

  String _extensionFromName(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) {
      return '';
    }
    return name.substring(dot + 1);
  }

  _ColumnIndices _detectColumnIndices(List<dynamic> headerRow) {
    final normalized = headerRow
        .map((e) => e.toString().trim().toLowerCase().replaceAll(RegExp(r'\\s+'), ' '))
        .toList();

    int idxOf(Set<String> keys) {
      for (var i = 0; i < normalized.length; i++) {
        final v = normalized[i];
        if (keys.any((k) => v == k || v.contains(k))) {
          return i;
        }
      }
      return -1;
    }

    List<int> indicesOf(Set<String> keys) {
      final out = <int>[];
      for (var i = 0; i < normalized.length; i++) {
        final v = normalized[i];
        if (keys.any((k) => v == k || v.contains(k))) {
          out.add(i);
        }
      }
      return out;
    }

    final nameIndex = idxOf({'name', 'customer name', 'fullname', 'full name'});
    final cityIndex = idxOf({'city', 'town', 'place', 'location'});
    final mobileIndices =
        indicesOf({'mobile', 'phone', 'mobile no', 'mobile number', 'phone number'});

    // Fallback to old assumed ordering.
    return _ColumnIndices(
      nameIndex: nameIndex >= 0 ? nameIndex : 0,
      cityIndex: cityIndex >= 0 ? cityIndex : 1,
      mobileIndices: mobileIndices.isNotEmpty ? mobileIndices : const [2],
    );
  }
}

class _ColumnIndices {
  const _ColumnIndices({
    required this.nameIndex,
    required this.cityIndex,
    required this.mobileIndices,
  });

  final int nameIndex;
  final int cityIndex;
  final List<int> mobileIndices;
}
