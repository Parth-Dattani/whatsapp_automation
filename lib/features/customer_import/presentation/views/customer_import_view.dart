import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../data/models/customer_model.dart';
import '../controllers/customer_import_controller.dart';
import '../widgets/customer_card.dart';

class CustomerImportView extends GetView<CustomerImportController> {
  const CustomerImportView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.importTitle),
        actions: [
          IconButton(
            tooltip: 'Compose Message',
            onPressed: () => Get.toNamed(AppRoutes.messageComposer),
            icon: const Icon(Icons.edit_note),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const ListTile(
                title: Text(
                  'Bulk MSG',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.edit_note),
                title: const Text('Message Composer'),
                onTap: () {
                  Navigator.of(context).pop();
                  Get.toNamed(AppRoutes.messageComposer);
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings),
                title: const Text('Settings'),
                onTap: () {
                  Navigator.of(context).pop();
                  Get.toNamed(AppRoutes.settings);
                },
              ),
            ],
          ),
        ),
      ),
      body: Obx(
        () => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: controller.isImporting.value
                      ? null
                      : controller.importCustomers,
                  icon: controller.isImporting.value
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upload_file),
                  label: Text(controller.isImporting.value
                      ? AppStrings.importingButton
                      : AppStrings.importButton),
                ),
              ),
              const SizedBox(height: 16),
              if (controller.customers.isEmpty)
                Expanded(
                  child: Center(
                    child: Text(
                      controller.importError.value.isEmpty
                          ? AppStrings.emptyState
                          : controller.importError.value,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Total Imported: ${controller.customers.length}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            if (!controller.isBulkSending.value)
                              ElevatedButton.icon(
                                onPressed: controller.startBulkSend,
                                icon: const Icon(Icons.send),
                                label: const Text('Bulk Send'),
                              )
                            else
                              OutlinedButton.icon(
                                onPressed: controller.stopBulkSend,
                                icon: const Icon(Icons.stop),
                                label: const Text('Stop'),
                              ),
                          ],
                        ),
                      ),
                      if (controller.isBulkSending.value)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Bulk sending: ${controller.bulkCurrentIndex.value + 1}'
                                      '/${controller.bulkTotal.value}. '
                                      'Send in WhatsApp, then come back to continue.',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      Expanded(
                        child: ListView.separated(
                          itemCount: controller.customers.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final customer = controller.customers[index];

                            return CustomerCard(
                              index: index,
                              customer: customer,
                              onTap: () => _showCustomerDetails(context, customer),
                              onSendWhatsApp: () =>
                                  controller.sendWhatsApp(customer),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCustomerDetails(BuildContext context, dynamic customer) {
    final extra = customer is CustomerModel ? customer.extraMobiles : const <String>[];

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(customer.name.toString().trim().isEmpty ? 'Customer' : customer.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('City: ${customer.city}'),
            const SizedBox(height: 8),
            Text('Mobile: ${customer.mobile}'),
            if (extra.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Other mobiles:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              ...extra.map(
                (m) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(child: Text(m)),
                      TextButton(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await Get.find<CustomerImportController>().sendWhatsApp(
                            CustomerModel(
                              name: customer.name,
                              city: customer.city,
                              mobile: m,
                              extraMobiles: const [],
                            ),
                          );
                        },
                        child: const Text('Send'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
