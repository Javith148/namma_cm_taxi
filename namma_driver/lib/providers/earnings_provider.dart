import 'package:flutter/material.dart';
import '../models/driver_model.dart';
import '../models/earnings_model.dart';

class EarningsProvider with ChangeNotifier {
  double _todayTotal = 0.0;
  int _todayTrips = 0;
  final double _todayOnlineHours = 0.0;
  double _weeklyTotal = 0.0;
  double _monthlyTotal = 0.0;
  double _walletBalance = 0.0;
  final int _incentiveTargetTrips = 10;
  int _incentiveCompletedTrips = 0;
  final double _incentiveBonusAmount = 300.0;

  final List<DailyEarningItem> _weeklyBreakdown = [
    const DailyEarningItem(dayName: 'Mon', amount: 0, trips: 0),
    const DailyEarningItem(dayName: 'Tue', amount: 0, trips: 0),
    const DailyEarningItem(dayName: 'Wed', amount: 0, trips: 0),
    const DailyEarningItem(dayName: 'Thu', amount: 0, trips: 0),
    const DailyEarningItem(dayName: 'Fri', amount: 0, trips: 0),
    const DailyEarningItem(dayName: 'Sat', amount: 0, trips: 0),
    const DailyEarningItem(dayName: 'Sun', amount: 0, trips: 0, isToday: true),
  ];

  double get todayTotal => _todayTotal;
  int get todayTrips => _todayTrips;
  double get todayOnlineHours => _todayOnlineHours;
  double get weeklyTotal => _weeklyTotal;
  double get monthlyTotal => _monthlyTotal;
  double get walletBalance => _walletBalance;
  int get incentiveTargetTrips => _incentiveTargetTrips;
  int get incentiveCompletedTrips => _incentiveCompletedTrips;
  double get incentiveBonusAmount => _incentiveBonusAmount;
  List<DailyEarningItem> get weeklyBreakdown => _weeklyBreakdown;

  void syncWithDriver(DriverModel? driver) {
    if (driver != null) {
      _walletBalance = driver.walletBalance;
      _todayTrips = driver.totalTrips;
      notifyListeners();
    }
  }

  void addFareToEarnings(double fare) {
    _todayTotal += fare;
    _weeklyTotal += fare;
    _monthlyTotal += fare;
    _walletBalance += fare;
    _todayTrips += 1;
    _incentiveCompletedTrips += 1;

    // Check bonus goal achievement
    if (_incentiveCompletedTrips == _incentiveTargetTrips) {
      _walletBalance += _incentiveBonusAmount;
      _todayTotal += _incentiveBonusAmount;
    }

    notifyListeners();
  }

  bool withdrawToBank(double amount) {
    if (amount <= 0 || amount > _walletBalance) return false;
    _walletBalance -= amount;
    notifyListeners();
    return true;
  }
}
