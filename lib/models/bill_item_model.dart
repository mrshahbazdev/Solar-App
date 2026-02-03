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
      'qty': qty,
      'unit_price': unitPrice,
      'line_total': lineTotal,
    };
  }

  factory BillItemModel.fromMap(Map<String, dynamic> map) {
    return BillItemModel(
      id: map['id'],
      billId: map['bill_id'],
      itemId: map['item_id'],
      qty: map['qty'],
      unitPrice: map['unit_price'],
      lineTotal: map['line_total'],
      itemName: map['item_name'], // Will be populated if we use JOIN
      itemUnit: map['item_unit'], // Will be populated if we use JOIN
    );
  }
}
