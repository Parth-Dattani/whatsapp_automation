import 'package:get/get.dart';

import '../../features/customer_import/presentation/bindings/customer_import_binding.dart';
import '../../features/customer_import/presentation/views/customer_import_view.dart';
import '../../features/message_composer/presentation/bindings/message_composer_binding.dart';
import '../../features/message_composer/presentation/views/message_composer_view.dart';
import '../../features/settings/presentation/bindings/settings_binding.dart';
import '../../features/settings/presentation/views/settings_view.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = <GetPage<dynamic>>[
    GetPage(
      name: AppRoutes.customerImport,
      page: CustomerImportView.new,
      binding: CustomerImportBinding(),
    ),
    GetPage(
      name: AppRoutes.messageComposer,
      page: MessageComposerView.new,
      binding: MessageComposerBinding(),
    ),
    GetPage(
      name: AppRoutes.settings,
      page: SettingsView.new,
      binding: SettingsBinding(),
    ),
  ];
}
