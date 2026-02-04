import 'package:flutter/material.dart';
import 'package:solar_billing/db/database_helper.dart';
import 'package:solar_billing/models/item_model.dart';

class ItemProvider with ChangeNotifier {
  List<ItemModel> _items = [];
  bool _isLoading = false;

  List<ItemModel> get items => _items;
  bool get isLoading => _isLoading;

  Future<void> loadItems() async {
    _isLoading = true;
    notifyListeners();

    try {
      _items = await DatabaseHelper.instance.readAllItems();
    } catch (e) {
      debugPrint('Error loading items: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addItem(ItemModel item) async {
    await DatabaseHelper.instance.createItem(item);
    await loadItems();
  }

  Future<void> updateItem(ItemModel item) async {
    await DatabaseHelper.instance.updateItem(item);
    await loadItems();
  }

  Future<void> deleteItem(int id) async {
    await DatabaseHelper.instance.deleteItem(id);
    await loadItems();
  }
}
