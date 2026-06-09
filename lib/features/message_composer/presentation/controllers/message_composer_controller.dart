import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/utils/mobile_utils.dart';
import '../../../customer_import/domain/entities/customer.dart';

class MessageComposerController extends GetxController {
  final template = 'Hello {name} from {city}...'.obs;

  /// Local file path saved in temp directory for sharing.
  final attachmentPath = RxnString();
  final attachmentName = RxnString();

  String buildPersonalizedMessage(Customer customer) {
    final name = customer.name.trim();
    final city = customer.city.trim();

    return template.value
        .replaceAll('{name}', name.isEmpty ? 'Customer' : name)
        .replaceAll('{city}', city.isEmpty ? '-' : city);
  }

  /// Used when sharing to WhatsApp with `share_plus`.
  /// Returns E.164-ish `91xxxxxxxxxx` format (digits only) when possible.
  String? normalizedPhoneDigits(Customer customer) {
    final normalized = MobileUtils.normalizeWhatsAppNumber(customer.mobile);
    return normalized;
  }

  Future<void> pickAttachment() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: false,
      withReadStream: true,
    );

    if (result == null || result.files.isEmpty) {
      return;
    }

    final file = result.files.single;
    final path = await _persistToTempFile(file);
    if (path == null) {
      Get.snackbar('Attachment', 'Unable to read selected file.');
      return;
    }

    attachmentPath.value = path;
    attachmentName.value = file.name;
  }

  void clearAttachment() {
    attachmentPath.value = null;
    attachmentName.value = null;
  }

  Future<String?> _persistToTempFile(PlatformFile file) async {
    try {
      final bytes = await _resolveBytes(file);
      if (bytes == null || bytes.isEmpty) {
        return null;
      }

      final dir = await getTemporaryDirectory();
      final safeName = file.name.isEmpty ? 'attachment' : file.name;
      final outFile = File('${dir.path}/$safeName');
      await outFile.writeAsBytes(bytes, flush: true);
      return outFile.path;
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> _resolveBytes(PlatformFile file) async {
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
}

