import 'package:flutter/material.dart';
import 'package:solar_billing/db/database_helper.dart';

enum RevenuePeriod { today, week, month, year, custom }

class RevenueProvider with ChangeNotifier {
  Map<String, dynamic> _revenueData = {'billCount': 0, 'totalRevenue': 0.0};
  bool _isLoading = false;
  RevenuePeriod _selectedPeriod = RevenuePeriod.month;
  DateTime? _customStartDate;
  DateTime? _customEndDate;

  Map<String, dynamic> get revenueData => _revenueData;
  bool get isLoading => _isLoading;
  RevenuePeriod get selectedPeriod => _selectedPeriod;
  DateTime? get customStartDate => _customStartDate;
  DateTime? get customEndDate => _customEndDate;

  Future<void> loadRevenue({RevenuePeriod? period, DateTime? startDate, DateTime? endDate}) async {
    _isLoading = true;
    notifyListeners();

    try {
      if (period != null) {
        _selectedPeriod = period;
      }

      DateTime start;
      DateTime end = DateTime.now();

      switch (_selectedPeriod) {
        case RevenuePeriod.today:
          start = DateTime(end.year, end.month, end.day);
          break;
        case RevenuePeriod.week:
          // Start of current week (Monday)
          start = end.subtract(Duration(days: end.weekday - 1));
          start = DateTime(start.year, start.month, start.day);
          break;
        case RevenuePeriod.month:
          start = DateTime(end.year, end.month, 1);
          break;
        case RevenuePeriod.year:
          start = DateTime(end.year, 1, 1);
          break;
        case RevenuePeriod.custom:
          if (startDate != null && endDate != null) {
            _customStartDate = startDate;
            _customEndDate = endDate;
            start = startDate;
            end = endDate;
          } else if (_customStartDate != null && _customEndDate != null) {
            start = _customStartDate!;
            end = _customEndDate!;
          } else {
            // Default to current month if no custom dates set
            start = DateTime(end.year, end.month, 1);
          }
          break;
      }

      _revenueData = await DatabaseHelper.instance.getRevenueByDateRange(start, end);
    } catch (e) {
      debugPrint('Error loading revenue: $e');
      _revenueData = {'billCount': 0, 'totalRevenue': 0.0};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setCustomDateRange(DateTime start, DateTime end) {
    _customStartDate = start;
    _customEndDate = end;
    loadRevenue(period: RevenuePeriod.custom);
  }

  String getPeriodLabel() {
    switch (_selectedPeriod) {
      case RevenuePeriod.today:
        return 'Today';
      case RevenuePeriod.week:
        return 'This Week';
      case RevenuePeriod.month:
        return 'This Month';
      case RevenuePeriod.year:
        return 'This Year';
      case RevenuePeriod.custom:
        if (_customStartDate != null && _customEndDate != null) {
          return 'Custom Range';
        }
        return 'Custom';
    }
  }
}
