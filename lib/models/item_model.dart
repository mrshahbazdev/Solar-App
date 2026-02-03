class ItemModel {
  final int? id;
  final String name;
  final String unit; // meter | pcs | lump
  final double defaultPrice;

  ItemModel({
    this.id,
    required this.name,
    required this.unit,
    required this.defaultPrice,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'unit': unit,
      'default_price': defaultPrice,
    };
  }

  factory ItemModel.fromMap(Map<String, dynamic> map) {
    return ItemModel(
      id: map['id'],
      name: map['name'],
      unit: map['unit'],
      defaultPrice: map['default_price'],
    );
  }
}
