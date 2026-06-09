import '../entities/customer.dart';
import '../repositories/customer_import_repository.dart';

class BuildWhatsAppUrlUseCase {
  BuildWhatsAppUrlUseCase(this._repository);

  final CustomerImportRepository _repository;

  String call(Customer customer) {
    return _repository.buildWhatsAppUrl(customer);
  }
}
