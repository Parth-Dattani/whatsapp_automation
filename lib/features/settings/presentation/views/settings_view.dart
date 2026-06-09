import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/settings_controller.dart';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Multi number send',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<MultiNumberSendMode>(
                value: controller.multiNumberSendMode.value,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: MultiNumberSendMode.askEveryTime,
                    child: Text('Ask when multiple numbers'),
                  ),
                  DropdownMenuItem(
                    value: MultiNumberSendMode.primaryOnly,
                    child: Text('Always use primary mobile only'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) controller.multiNumberSendMode.value = v;
                },
              ),
              const SizedBox(height: 12),
              const Text(
                'Note: Attachments use the share sheet and cannot target a specific number. '
                'Number selection applies to text-only WhatsApp sending (wa.me).',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

