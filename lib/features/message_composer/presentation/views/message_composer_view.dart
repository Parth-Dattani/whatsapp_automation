import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/message_composer_controller.dart';

class MessageComposerView extends GetView<MessageComposerController> {
  const MessageComposerView({super.key});

  @override
  Widget build(BuildContext context) {
    final textController =
        TextEditingController(text: controller.template.value);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Message Composer'),
      ),
      body: Obx(
        () => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 16,
              top: 16,
              right: 16,
              bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Template (use {name} and {city})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: textController,
                  maxLines: 5,
                  onChanged: (v) => controller.template.value = v,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Hello {name} from {city}...',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: controller.pickAttachment,
                        icon: const Icon(Icons.attach_file),
                        label: Text(
                          controller.attachmentName.value == null
                              ? 'Add image / document'
                              : 'Change attachment',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (controller.attachmentPath.value != null)
                      OutlinedButton(
                        onPressed: controller.clearAttachment,
                        child: const Text('Remove'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (controller.attachmentPath.value != null)
                  Text(
                    'Attached: ${controller.attachmentName.value}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  )
                else
                  Text(
                    'No attachment',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  'Preview',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    controller.template.value,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Get.back(),
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

