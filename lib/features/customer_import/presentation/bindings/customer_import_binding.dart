import 'package:get/get.dart';

import '../../data/repositories/customer_import_repository_impl.dart';
import '../../domain/repositories/customer_import_repository.dart';
import '../../domain/usecases/import_customers_usecase.dart';
import '../controllers/customer_import_controller.dart';

class CustomerImportBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CustomerImportRepository>(
      CustomerImportRepositoryImpl.new,
    );

    Get.lazyPut<ImportCustomersUseCase>(
      () => ImportCustomersUseCase(Get.find<CustomerImportRepository>()),
    );

    Get.lazyPut<CustomerImportController>(
      () => CustomerImportController(
        importCustomersUseCase: Get.find<ImportCustomersUseCase>(),
      ),
    );
  }
}
