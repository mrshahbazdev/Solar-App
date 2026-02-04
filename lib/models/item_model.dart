class ItemModel {
  final int? id;
  final String name;
  final String unit; // meter | pcs | lump
  final double defaultPrice;
  final int? categoryId;

  ItemModel({
    this.id,
    required this.name,
    required this.unit,
    required this.defaultPrice,
    this.categoryId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'unit': unit,
      'default_price': defaultPrice,
      'category_id': categoryId,
    };
  }

  factory ItemModel.fromMap(Map<String, dynamic> map) {
    return ItemModel(
      id: map['id'],
      name: map['name'],
      unit: map['unit'],
      defaultPrice: (map['default_price'] as num).toDouble(),
      categoryId: map['category_id'],
    );
  }
}
