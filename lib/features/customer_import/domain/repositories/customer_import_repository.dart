import '../entities/customer.dart';

abstract class CustomerImportRepository {
  Future<List<Customer>> importFromExcel();

  String buildWhatsAppUrl(Customer customer);
}
