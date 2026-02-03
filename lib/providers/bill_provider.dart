import 'package:flutter/material.dart';
import 'package:solar_billing/db/database_helper.dart';
import 'package:solar_billing/models/bill_model.dart';

class BillProvider with ChangeNotifier {
  List<BillModel> _bills = [];
  bool _isLoading = false;

  List<BillModel> get bills => _bills;
  bool get isLoading => _isLoading;

  Future<void> loadBills() async {
    _isLoading = true;
    notifyListeners();

    try {
      _bills = await DatabaseHelper.instance.readAllBills();
    } catch (e) {
      debugPrint('Error loading bills: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<int> addBill(BillModel bill) async {
    final id = await DatabaseHelper.instance.createBill(bill);
    await loadBills();
    return id;
  }

  Future<void> updateBill(BillModel bill) async {
    await DatabaseHelper.instance.updateBill(bill);
    await loadBills();
  }

  Future<void> deleteBill(int id) async {
    await DatabaseHelper.instance.deleteBill(id);
    await loadBills();
  }

  Future<BillModel> getBill(int id) async {
    return await DatabaseHelper.instance.readBill(id);
  }
}
