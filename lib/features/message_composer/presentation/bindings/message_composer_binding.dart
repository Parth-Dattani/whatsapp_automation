import 'package:get/get.dart';

import '../controllers/message_composer_controller.dart';

class MessageComposerBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<MessageComposerController>(
      MessageComposerController(),
      permanent: true,
    );
  }
}

