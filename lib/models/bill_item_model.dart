class BillItemModel {
  final int? id;
  final int? billId;
  final int itemId;
  final double qty;
  final double unitPrice;
  final double lineTotal;

  // Optional: to hold item name/unit for UI display after join or if needed
  final String? itemName;
  final String? itemUnit;

  BillItemModel({
    this.id,
    this.billId,
    required this.itemId,
    required this.qty,
    required this.unitPrice,
    required this.lineTotal,
    this.itemName,
    this.itemUnit,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bill_id': billId,
      'item_id': itemId,
      'item_name': itemName,
      'item_unit': itemUnit,
      'qty': qty,
      'unit_price': unitPrice,
      'line_total': lineTotal,
    };
  }

  BillItemModel copyWith({
    int? id,
    int? billId,
    int? itemId,
    String? itemName,
    String? itemUnit,
    double? qty, // Corrected type from int? to double?
    double? unitPrice,
    double? lineTotal,
  }) {
    return BillItemModel(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      itemId: itemId ?? this.itemId,
      itemName: itemName ?? this.itemName,
      itemUnit: itemUnit ?? this.itemUnit,
      qty: qty ?? this.qty,
      unitPrice: unitPrice ?? this.unitPrice,
      lineTotal: lineTotal ?? this.lineTotal,
    );
  }

  factory BillItemModel.fromMap(Map<String, dynamic> map) {
    return BillItemModel(
      id: map['id'],
      billId: map['bill_id'],
      itemId: map['item_id'],
      qty: (map['qty'] as num).toDouble(),
      unitPrice: (map['unit_price'] as num).toDouble(),
      lineTotal: (map['line_total'] as num).toDouble(),
      itemName: map['item_name'],
      itemUnit: map['item_unit'],
    );
  }
}
