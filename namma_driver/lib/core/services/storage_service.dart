import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/bank_account_model.dart';
import '../../models/driver_model.dart';

class StorageService {
  static const String _keyIsLoggedIn = 'driver_is_logged_in';
  static const String _keyDriverJson = 'driver_profile_json';
  static const String _keyDutyOnline = 'driver_is_duty_online';
  static const String _keyJwtToken = 'driver_jwt_token';
  static const String _keyActivePhone = 'driver_active_phone';

  // In-memory cache for ultra-responsive operation
  static final Map<String, dynamic> _memoryStore = {};

  Future<SharedPreferences?> _getPrefs() async {
    try {
      return await SharedPreferences.getInstance().timeout(
        const Duration(seconds: 5),
      );
    } catch (e) {
      debugPrint('SharedPreferences channel not ready, fallback to memory: $e');
      return null;
    }
  }

  Future<bool> isLoggedIn() async {
    if (_memoryStore[_keyIsLoggedIn] == true) return true;
    try {
      final prefs = await _getPrefs();
      if (prefs?.getBool(_keyIsLoggedIn) == true) return true;
      final token = prefs?.getString(_keyJwtToken);
      if (token != null && token.isNotEmpty) return true;
      final phone = prefs?.getString(_keyActivePhone);
      if (phone != null && phone.isNotEmpty) return true;
      final driverJson = prefs?.getString(_keyDriverJson);
      if (driverJson != null && driverJson.isNotEmpty) return true;
    } catch (_) {}
    return false;
  }

  Future<void> saveDriver(DriverModel driver) async {
    _memoryStore[_keyDriverJson] = driver;
    _memoryStore[_keyIsLoggedIn] = true;
    _memoryStore[_keyActivePhone] = driver.phone;

    try {
      final prefs = await _getPrefs();
      await prefs?.setBool(_keyIsLoggedIn, true);
      await prefs?.setString(_keyActivePhone, driver.phone);
      await prefs?.setString(_keyDriverJson, jsonEncode(driver.toJson()));
    } catch (_) {}
  }

  Future<DriverModel?> getDriver() async {
    if (_memoryStore[_keyDriverJson] is DriverModel) {
      return _memoryStore[_keyDriverJson] as DriverModel;
    }
    try {
      final prefs = await _getPrefs();
      final str = prefs?.getString(_keyDriverJson);
      if (str != null && str.isNotEmpty) {
        final decoded = jsonDecode(str) as Map<String, dynamic>;
        final driver = DriverModel.fromJson(decoded);
        _memoryStore[_keyDriverJson] = driver;
        return driver;
      }
    } catch (_) {}
    return null;
  }

  Future<void> clearDriver() async {
    _memoryStore.remove(_keyDriverJson);
    _memoryStore.remove(_keyIsLoggedIn);
    _memoryStore.remove(_keyActivePhone);
    _memoryStore.remove(_keyJwtToken);

    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        await prefs.remove(_keyDriverJson);
        await prefs.remove(_keyIsLoggedIn);
        await prefs.remove(_keyActivePhone);
        await prefs.remove(_keyJwtToken);
      }
    } catch (e) {
      debugPrint('clearDriver error: $e');
    }
  }

  // -------------------------------------------------------------
  // JWT AUTH TOKEN PERSISTENCE (30-Day Token for Session Auth)
  // -------------------------------------------------------------
  Future<void> saveToken(String token) async {
    _memoryStore[_keyJwtToken] = token;
    try {
      final prefs = await _getPrefs();
      await prefs?.setString(_keyJwtToken, token);
    } catch (_) {}
  }

  Future<String?> getToken() async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        return prefs.getString(_keyJwtToken) ?? _memoryStore[_keyJwtToken] as String?;
      }
    } catch (_) {}
    return _memoryStore[_keyJwtToken] as String?;
  }

  Future<void> clearToken() async {
    _memoryStore.remove(_keyJwtToken);
    try {
      final prefs = await _getPrefs();
      await prefs?.remove(_keyJwtToken);
    } catch (_) {}
  }

  // Active Driver Phone Tracking
  Future<void> saveActivePhone(String phone) async {
    _memoryStore[_keyActivePhone] = phone;
    try {
      final prefs = await _getPrefs();
      await prefs?.setString(_keyActivePhone, phone);
    } catch (_) {}
  }

  Future<String?> getActivePhone() async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        return prefs.getString(_keyActivePhone) ?? _memoryStore[_keyActivePhone] as String?;
      }
    } catch (_) {}
    return _memoryStore[_keyActivePhone] as String?;
  }

  Future<void> updateApprovalStatus(AccountStatus status, {String? reason}) async {
    final driver = await getDriver();
    if (driver != null) {
      final updated = driver.copyWith(
        accountStatus: status,
        rejectionReason: reason ?? '',
      );
      await saveDriver(updated);
    }
  }

  Future<void> updateBankAccount(BankAccountModel bank) async {
    final driver = await getDriver();
    if (driver != null) {
      final updated = driver.copyWith(bankAccount: bank);
      await saveDriver(updated);
    }
  }

  Future<bool> getDutyStatus() async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        return prefs.getBool(_keyDutyOnline) ?? false;
      }
    } catch (_) {}
    return _memoryStore[_keyDutyOnline] == true;
  }

  Future<void> setDutyStatus(bool isOnline) async {
    _memoryStore[_keyDutyOnline] = isOnline;
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        await prefs.setBool(_keyDutyOnline, isOnline);
      }
    } catch (_) {}
  }

  Future<void> clearAll() async {
    _memoryStore.clear();
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        await prefs.clear();
      }
    } catch (_) {}
  }
}
