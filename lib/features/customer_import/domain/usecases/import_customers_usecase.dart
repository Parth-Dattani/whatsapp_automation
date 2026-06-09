import '../entities/customer.dart';
import '../repositories/customer_import_repository.dart';

class ImportCustomersUseCase {
  ImportCustomersUseCase(this._repository);

  final CustomerImportRepository _repository;

  Future<List<Customer>> call() {
    return _repository.importFromExcel();
  }
}
