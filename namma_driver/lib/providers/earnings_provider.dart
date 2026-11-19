import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/services/api_service.dart';
import '../core/services/storage_service.dart';
import '../models/driver_model.dart';
import '../models/earnings_model.dart';

class EarningsProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  double _todayTotal = 0.0;
  int _todayTrips = 0;
  int _todayOnlineSeconds = 0;
  double _weeklyTotal = 0.0;
  double _monthlyTotal = 0.0;
  int _monthlyTrips = 0;
  double _walletBalance = 0.0;
  final int _incentiveTargetTrips = 10;
  int _incentiveCompletedTrips = 0;
  final double _incentiveBonusAmount = 300.0;
  Timer? _dutyTimer;
  bool _isLoading = false;

  List<DailyEarningItem> _weeklyBreakdown = [
    const DailyEarningItem(dayName: 'Mon', amount: 0, trips: 0),
    const DailyEarningItem(dayName: 'Tue', amount: 0, trips: 0),
    const DailyEarningItem(dayName: 'Wed', amount: 0, trips: 0),
    const DailyEarningItem(dayName: 'Thu', amount: 0, trips: 0),
    const DailyEarningItem(dayName: 'Fri', amount: 0, trips: 0),
    const DailyEarningItem(dayName: 'Sat', amount: 0, trips: 0),
    const DailyEarningItem(dayName: 'Sun', amount: 0, trips: 0, isToday: true),
  ];

  String _currentDriverKey = 'default';

  EarningsProvider() {
    loadPersistedEarnings();
  }

  void resetEarnings() {
    _walletBalance = 0.0;
    _todayTotal = 0.0;
    _todayTrips = 0;
    _weeklyTotal = 0.0;
    _monthlyTotal = 0.0;
    _todayOnlineSeconds = 0;
    _weeklyBreakdown = [
      const DailyEarningItem(dayName: 'Mon', amount: 0, trips: 0),
      const DailyEarningItem(dayName: 'Tue', amount: 0, trips: 0),
      const DailyEarningItem(dayName: 'Wed', amount: 0, trips: 0),
      const DailyEarningItem(dayName: 'Thu', amount: 0, trips: 0),
      const DailyEarningItem(dayName: 'Fri', amount: 0, trips: 0),
      const DailyEarningItem(dayName: 'Sat', amount: 0, trips: 0),
      const DailyEarningItem(dayName: 'Sun', amount: 0, trips: 0, isToday: true),
    ];
    notifyListeners();
  }

  double get todayTotal => _todayTotal;
  int get todayTrips => _todayTrips;
  int get todayOnlineSeconds => _todayOnlineSeconds;
  double get todayOnlineHours => double.parse((_todayOnlineSeconds / 3600.0).toStringAsFixed(1));
  double get weeklyTotal => _weeklyTotal;
  double get monthlyTotal => _monthlyTotal;
  int get monthlyTrips => _monthlyTrips;
  double get walletBalance => _walletBalance;
  int get incentiveTargetTrips => _incentiveTargetTrips;
  int get incentiveCompletedTrips => _incentiveCompletedTrips;
  double get incentiveBonusAmount => _incentiveBonusAmount;
  List<DailyEarningItem> get weeklyBreakdown => _weeklyBreakdown;
  bool get isLoading => _isLoading;

  String _getTodayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<String> _resolveDriverKey({String? phone, String? driverId}) async {
    if (driverId != null && driverId.isNotEmpty) return driverId;
    final activeDriver = await _storageService.getDriver();
    if (activeDriver != null && activeDriver.id.isNotEmpty) return activeDriver.id;
    final activePhone = phone ?? await _storageService.getActivePhone();
    if (activePhone != null && activePhone.isNotEmpty) {
      final clean = activePhone.replaceAll(RegExp(r'\D'), '');
      return clean.length >= 10 ? clean.substring(clean.length - 10) : clean;
    }
    return 'default';
  }

  /// 1. Load persisted earnings from local SharedPreferences scoped by driver
  Future<void> loadPersistedEarnings({String? phone, String? driverId}) async {
    try {
      final key = await _resolveDriverKey(phone: phone, driverId: driverId);
      _currentDriverKey = key;

      final prefs = await SharedPreferences.getInstance();
      _walletBalance = prefs.getDouble('driver_wallet_balance_$key') ?? 0.0;
      _todayTotal = prefs.getDouble('driver_today_total_$key') ?? 0.0;
      _todayTrips = prefs.getInt('driver_today_trips_$key') ?? 0;
      _weeklyTotal = prefs.getDouble('driver_weekly_total_$key') ?? 0.0;
      _monthlyTotal = prefs.getDouble('driver_monthly_total_$key') ?? 0.0;

      final todayKey = _getTodayKey();
      _todayOnlineSeconds = prefs.getInt('driver_online_seconds_${key}_$todayKey') ?? 0;
      notifyListeners();
    } catch (e) {
      debugPrint('EarningsProvider.loadPersistedEarnings note: $e');
    }
  }

  /// 2. Save current earnings locally to SharedPreferences scoped by driver
  Future<void> _saveToPrefs() async {
    try {
      final key = _currentDriverKey;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('driver_wallet_balance_$key', _walletBalance);
      await prefs.setDouble('driver_today_total_$key', _todayTotal);
      await prefs.setInt('driver_today_trips_$key', _todayTrips);
      await prefs.setDouble('driver_weekly_total_$key', _weeklyTotal);
      await prefs.setDouble('driver_monthly_total_$key', _monthlyTotal);

      final todayKey = _getTodayKey();
      await prefs.setInt('driver_online_seconds_${key}_$todayKey', _todayOnlineSeconds);
    } catch (e) {
      debugPrint('EarningsProvider._saveToPrefs note: $e');
    }
  }

  /// 3. Fetch live earnings and trips from MySQL database via API
  Future<void> fetchLiveEarnings({String? phone, String? driverId}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final key = await _resolveDriverKey(phone: phone, driverId: driverId);
      _currentDriverKey = key;

      final activePhone = phone ?? await _storageService.getActivePhone();
      final activeDriver = await _storageService.getDriver();
      final activeId = driverId ?? activeDriver?.id;

      final res = await _apiService.getDriverEarnings(phone: activePhone, driverId: activeId);

      if (res != null && res['status'] == true && res['data'] is Map) {
        final data = Map<String, dynamic>.from(res['data'] as Map);

        final wb = (data['wallet_balance'] as num?)?.toDouble() ?? 0.0;
        _walletBalance = wb;

        final tt = (data['today_total'] as num?)?.toDouble() ?? 0.0;
        _todayTotal = tt;

        final tp = (data['today_trips'] as num?)?.toInt() ?? 0;
        _todayTrips = tp;

        final wt = (data['weekly_total'] as num?)?.toDouble() ?? 0.0;
        _weeklyTotal = wt;

        final mt = (data['monthly_total'] as num?)?.toDouble() ?? 0.0;
        _monthlyTotal = mt;

        final mp = (data['monthly_trips'] as num?)?.toInt() ?? 0;
        _monthlyTrips = mp;

        if (data['weekly_breakdown'] is List) {
          final list = data['weekly_breakdown'] as List;
          _weeklyBreakdown = list.map((item) {
            final m = Map<String, dynamic>.from(item as Map);
            return DailyEarningItem(
              dayName: (m['dayName'] ?? '').toString(),
              amount: (m['amount'] as num?)?.toDouble() ?? 0.0,
              trips: (m['trips'] as num?)?.toInt() ?? 0,
              isToday: m['isToday'] == true,
            );
          }).toList();
        }

        await _saveToPrefs();
      }
    } catch (e) {
      debugPrint('EarningsProvider.fetchLiveEarnings error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 4. Online Duty Timer - tracks online hours today across app restarts
  void startDutyTimer() {
    _dutyTimer?.cancel();
    _dutyTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _todayOnlineSeconds += 5;
      _saveToPrefs();
      notifyListeners();
    });
  }

  void stopDutyTimer() {
    _dutyTimer?.cancel();
    _saveToPrefs();
    notifyListeners();
  }

  void addOnlineSeconds(int seconds) {
    _todayOnlineSeconds += seconds;
    _saveToPrefs();
    notifyListeners();
  }

  void syncWithDriver(DriverModel? driver) {
    if (driver != null) {
      _walletBalance = driver.walletBalance;
      if (driver.totalTrips >= 0) _todayTrips = driver.totalTrips;
      _saveToPrefs();
      notifyListeners();
    }
  }

  void addFareToEarnings(double fare, {String? paymentMethod}) {
    _todayTotal += fare;
    _weeklyTotal += fare;
    _monthlyTotal += fare;
    final m = (paymentMethod ?? '').toLowerCase();
    final isCash = m.contains('cash');
    final isScannerOrOnline = !isCash && (
      m.contains('scanner') ||
      m.contains('qr') ||
      m.contains('razorpay') ||
      m.contains('online')
    );
    if (isScannerOrOnline) {
      _walletBalance += fare;
    }
    _todayTrips += 1;
    _monthlyTrips += 1;
    _incentiveCompletedTrips += 1;

    // Check bonus goal achievement
    if (_incentiveCompletedTrips == _incentiveTargetTrips) {
      _walletBalance += _incentiveBonusAmount;
      _todayTotal += _incentiveBonusAmount;
    }

    _saveToPrefs();
    notifyListeners();
  }

  bool withdrawToBank(double amount) {
    if (amount <= 0 || amount > _walletBalance) return false;
    _walletBalance -= amount;
    _saveToPrefs();
    notifyListeners();
    return true;
  }

  void setWalletBalance(double balance) {
    _walletBalance = balance;
    _saveToPrefs();
    notifyListeners();
  }

  @override
  void dispose() {
    _dutyTimer?.cancel();
    super.dispose();
  }
}
