import '../../domain/entities/customer.dart';

class CustomerModel extends Customer {
  const CustomerModel({
    required super.name,
    required super.city,
    required super.mobile,
    this.extraMobiles = const [],
  });

  /// Additional valid mobile numbers found in the same row
  /// (e.g. "Mobile 2", "Mobile 3"...).
  final List<String> extraMobiles;

  factory CustomerModel.fromRow(List<dynamic> row) {
    final name = row.isNotEmpty ? row[0].toString().trim() : '';
    final city = row.length > 1 ? row[1].toString().trim() : '';
    final mobile = row.length > 2 ? row[2].toString().trim() : '';

    return CustomerModel(
      name: name,
      city: city,
      mobile: mobile,
    );
  }

  factory CustomerModel.fromIndexedRow({
    required List<dynamic> row,
    required int nameIndex,
    required int cityIndex,
    required int mobileIndex,
  }) {
    String pick(int idx) {
      if (idx < 0 || idx >= row.length) {
        return '';
      }
      return row[idx].toString().trim();
    }

    return CustomerModel(
      name: pick(nameIndex),
      city: pick(cityIndex),
      mobile: pick(mobileIndex),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': name,
      'city': city,
      'mobile': mobile,
      'extraMobiles': extraMobiles,
    };
  }
}
