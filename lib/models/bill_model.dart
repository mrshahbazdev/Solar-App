import 'package:solar_billing/models/bill_item_model.dart';

class BillModel {
  final int? id;
  final String customerName;
  final String customerPhone;
  final DateTime date;
  final double total;
  final double? discount;
  final bool isEstimate; // New field
  final DateTime lastUpdated;
  final List<BillItemModel> items;

  BillModel({
    this.id,
    required this.customerName,
    required this.customerPhone,
    required this.date,
    required this.total,
    this.discount,
    this.isEstimate = false, // Default to false
    required this.lastUpdated,
    this.items = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'date': date.toIso8601String(),
      'total': total,
      'discount': discount ?? 0.0,
      'is_estimate': isEstimate ? 1 : 0, // Store as integer
      'last_updated': lastUpdated.toIso8601String(),
    };
  }

  factory BillModel.fromMap(Map<String, dynamic> map, {List<BillItemModel> items = const []}) {
    return BillModel(
      id: map['id'],
      customerName: map['customer_name'],
      customerPhone: map['customer_phone'],
      date: DateTime.parse(map['date']),
      total: (map['total'] as num).toDouble(),
      discount: (map['discount'] as num?)?.toDouble(),
      isEstimate: (map['is_estimate'] ?? 0) == 1, // Parse from integer
      lastUpdated: DateTime.parse(map['last_updated']),
      items: items,
    );
  }
}
