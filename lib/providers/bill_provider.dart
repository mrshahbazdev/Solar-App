import 'package:flutter/material.dart';
import 'package:solar_billing/db/database_helper.dart';
import 'package:solar_billing/models/bill_model.dart';

class BillProvider with ChangeNotifier {
  List<BillModel> _bills = [];
  List<BillModel> _estimates = [];
  
  bool _isLoadingBills = false;
  bool _isLoadingEstimates = false;
  
  // Pagination
  int _currentPage = 0;
  final int _pageSize = 50;
  bool _hasMoreBills = true;

  List<BillModel> get bills => _bills;
  List<BillModel> get estimates => _estimates;
  bool get isLoadingBills => _isLoadingBills;
  bool get isLoadingEstimates => _isLoadingEstimates;
  bool get hasMoreBills => _hasMoreBills;

  // Load Confirmed Bills with Pagination
  Future<void> loadBills({bool refresh = false}) async {
    if (refresh) {
      _currentPage = 0;
      _bills = [];
      _hasMoreBills = true;
    }

    if (!_hasMoreBills) return;

    _isLoadingBills = true;
    notifyListeners();

    try {
      final newBills = await DatabaseHelper.instance.readAllBills(
        limit: _pageSize,
        offset: _currentPage * _pageSize,
        isEstimate: false,
      );

      if (newBills.length < _pageSize) {
        _hasMoreBills = false;
      }

      _bills.addAll(newBills);
      _currentPage++;
    } catch (e) {
      debugPrint('Error loading bills: $e');
    } finally {
      _isLoadingBills = false;
      notifyListeners();
    }
  }

  // Load Estimates (No pagination for now, usually fewer)
  Future<void> loadEstimates() async {
    _isLoadingEstimates = true;
    notifyListeners();

    try {
      _estimates = await DatabaseHelper.instance.readAllBills(
        limit: 1000,
        offset: 0,
        isEstimate: true,
      );
    } catch (e) {
      debugPrint('Error loading estimates: $e');
    } finally {
      _isLoadingEstimates = false;
      notifyListeners();
    }
  }

  Future<int> addBill(BillModel bill) async {
    final id = await DatabaseHelper.instance.createBill(bill);
    if (bill.isEstimate) {
      await loadEstimates();
    } else {
      await loadBills(refresh: true);
    }
    return id;
  }

  Future<void> updateBill(BillModel bill) async {
    await DatabaseHelper.instance.updateBill(bill);
    // Refresh both to be safe (in case status changed)
    await loadBills(refresh: true);
    await loadEstimates();
  }

  Future<void> deleteBill(int id, {bool isEstimate = false}) async {
    await DatabaseHelper.instance.deleteBill(id);
    if (isEstimate) {
      await loadEstimates();
    } else {
      await loadBills(refresh: true);
    }
  }

  Future<BillModel> getBill(int id) async {
    return await DatabaseHelper.instance.readBill(id);
  }
}
