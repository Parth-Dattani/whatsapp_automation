import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/mobile_utils.dart';
import '../../../message_composer/presentation/controllers/message_composer_controller.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../data/models/customer_model.dart';
import '../../domain/entities/customer.dart';
import '../../domain/usecases/import_customers_usecase.dart';

class CustomerImportController extends GetxController with WidgetsBindingObserver {
  static const _whatsAppChannel = MethodChannel('bulk_msg/whatsapp');

  CustomerImportController({
    required ImportCustomersUseCase importCustomersUseCase,
  }) : _importCustomersUseCase = importCustomersUseCase;

  final ImportCustomersUseCase _importCustomersUseCase;

  final customers = <Customer>[].obs;
  final isImporting = false.obs;
  final importError = ''.obs;

  final isBulkSending = false.obs;
  final bulkCurrentIndex = 0.obs; // 0-based
  final bulkTotal = 0.obs;

  List<Customer> _bulkQueue = <Customer>[];
  bool _waitingForReturnFromWhatsApp = false;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _maybeContinueBulk();
    }
  }

  Future<void> importCustomers() async {
    try {
      isImporting.value = true;
      importError.value = '';

      final importedCustomers = await _importCustomersUseCase.call();
      final validCustomers = importedCustomers
          .map(_sanitizeCustomer)
          .whereType<Customer>()
          .toList();

      customers.assignAll(validCustomers);

      if (customers.isEmpty) {
        Get.snackbar(
          'No data found',
          AppStrings.invalidRowsMessage,
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        Get.snackbar(
          AppStrings.importedCountTitle,
          '${customers.length} customers imported.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (error) {
      importError.value = error.toString();
      Get.snackbar(
        'Import failed',
        importError.value,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade100,
      );
    } finally {
      isImporting.value = false;
    }
  }

  Future<void> sendWhatsApp(Customer customer) async {
    final normalizedCustomer = _sanitizeCustomer(customer);

    if (normalizedCustomer == null) {
      Get.snackbar(
        'Invalid mobile number',
        'Please ensure the customer mobile number has 10 digits.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    // If user has chosen an attachment, use share flow (WhatsApp supports media/doc share).
    final composer = Get.isRegistered<MessageComposerController>()
        ? Get.find<MessageComposerController>()
        : null;

    final personalizedText = composer?.buildPersonalizedMessage(normalizedCustomer) ??
        'Hello ${normalizedCustomer.name} from ${normalizedCustomer.city}...';

    final attachmentPath = composer?.attachmentPath.value;
    if (attachmentPath != null && attachmentPath.isNotEmpty) {
      final resolvedNumber = await _resolveNumberIfMultiple(customer);
      if (resolvedNumber == null) return;

      final ok = await _sendAttachmentToWhatsApp(
        phoneDigits: resolvedNumber,
        text: personalizedText,
        filePath: attachmentPath,
      );

      if (!ok) {
        // Fallback to share sheet if direct chat isn't supported on this device.
        await Share.shareXFiles(
          [XFile(attachmentPath)],
          text: personalizedText,
          sharePositionOrigin: const Rect.fromLTWH(0, 0, 1, 1),
        );
      }
      return;
    }

    final resolvedNumber = await _resolveNumberIfMultiple(customer);
    if (resolvedNumber == null) {
      return;
    }

    // Text-only: use wa.me deep link.
    final message = Uri.encodeComponent(personalizedText);
    final uri = Uri.parse('https://wa.me/$resolvedNumber?text=$message');

    if (!await canLaunchUrl(uri)) {
      Get.snackbar(
        'WhatsApp unavailable',
        'Unable to open WhatsApp on this device.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> startBulkSend() async {
    if (customers.isEmpty) {
      Get.snackbar(
        'No customers',
        'Please import customers first.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Bulk Send'),
        content: Text(
          'This will open WhatsApp for each customer one-by-one.\n\n'
          'After you tap Send in WhatsApp, come back to the app to continue.\n\n'
          'Total: ${customers.length}',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Start'),
          ),
        ],
      ),
      barrierDismissible: false,
    );

    if (confirmed != true) return;

    _bulkQueue = customers.toList(growable: false);
    bulkTotal.value = _bulkQueue.length;
    bulkCurrentIndex.value = 0;
    isBulkSending.value = true;
    _waitingForReturnFromWhatsApp = false;

    await _openBulkCurrent();
  }

  void stopBulkSend() {
    isBulkSending.value = false;
    _bulkQueue = <Customer>[];
    bulkTotal.value = 0;
    bulkCurrentIndex.value = 0;
    _waitingForReturnFromWhatsApp = false;
    Get.snackbar(
      'Bulk Send',
      'Stopped.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> _openBulkCurrent() async {
    if (!isBulkSending.value) return;
    if (_bulkQueue.isEmpty) return;

    final i = bulkCurrentIndex.value;
    if (i < 0 || i >= _bulkQueue.length) {
      _finishBulk();
      return;
    }

    _waitingForReturnFromWhatsApp = true;
    await sendWhatsApp(_bulkQueue[i]);
    // We continue only when user returns to app (resumed).
  }

  void _maybeContinueBulk() {
    if (!isBulkSending.value) return;
    if (!_waitingForReturnFromWhatsApp) return;

    _waitingForReturnFromWhatsApp = false;

    // Move to next after returning to app.
    bulkCurrentIndex.value += 1;
    if (bulkCurrentIndex.value >= bulkTotal.value) {
      _finishBulk();
      return;
    }

    Future<void>.delayed(const Duration(milliseconds: 400), _openBulkCurrent);
  }

  void _finishBulk() {
    isBulkSending.value = false;
    final total = bulkTotal.value;
    _bulkQueue = <Customer>[];
    bulkTotal.value = 0;
    bulkCurrentIndex.value = 0;
    _waitingForReturnFromWhatsApp = false;

    Get.snackbar(
      'Bulk Send',
      'Completed for $total customers.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<bool> _sendAttachmentToWhatsApp({
    required String phoneDigits,
    required String text,
    required String filePath,
  }) async {
    try {
      final ok = await _whatsAppChannel.invokeMethod<bool>(
        'sendWithAttachment',
        <String, dynamic>{
          'phone': phoneDigits,
          'text': text,
          'filePath': filePath,
        },
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<String?> _resolveNumberIfMultiple(Customer originalCustomer) async {
    final mode = Get.isRegistered<SettingsController>()
        ? Get.find<SettingsController>().multiNumberSendMode.value
        : MultiNumberSendMode.askEveryTime;

    final numbers = <String>{
      MobileUtils.normalizeWhatsAppNumber(originalCustomer.mobile) ?? '',
    }..removeWhere((e) => e.isEmpty);

    if (originalCustomer is CustomerModel) {
      for (final m in originalCustomer.extraMobiles) {
        final normalized = MobileUtils.normalizeWhatsAppNumber(m.toString());
        if (normalized != null) numbers.add(normalized);
      }
    }

    if (numbers.isEmpty) {
      Get.snackbar(
        'Invalid mobile number',
        'No valid mobile number found for this customer.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    }

    if (numbers.length == 1 || mode == MultiNumberSendMode.primaryOnly) {
      return numbers.first;
    }

    final picked = await Get.bottomSheet<String>(
      SafeArea(
        child: Container(
          decoration: BoxDecoration(
            color: Get.theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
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
                  'Select mobile number',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                ),
              ),
              const SizedBox(height: 8),
              ...numbers.map(
                (n) => ListTile(
                  title: Text(n),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.back(result: n),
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

  Customer? _sanitizeCustomer(Customer customer) {
    final normalizedMobile = MobileUtils.normalizeWhatsAppNumber(customer.mobile);
    if (normalizedMobile == null) {
      return null;
    }

    return Customer(
      name: customer.name.trim(),
      city: customer.city.trim(),
      mobile: normalizedMobile,
    );
  }
}
