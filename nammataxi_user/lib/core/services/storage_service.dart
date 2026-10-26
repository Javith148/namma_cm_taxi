import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/user_model.dart';

class StorageService {
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserName = 'user_name';
  static const String _keyUserPhone = 'user_phone';
  static const String _keyUserEmail = 'user_email';
  static const String _keyUserGender = 'user_gender';
  static const String _keyUserDob = 'user_dob';

  // In-memory fallback if platform channel is unavailable or slow
  static final Map<String, dynamic> _memoryStore = {
    _keyIsLoggedIn: false,
    _keyUserName: 'Karthik Raja',
    _keyUserPhone: '+91 98765 43210',
  };

  Future<SharedPreferences?> _getPrefs() async {
    try {
      return await SharedPreferences.getInstance().timeout(
        const Duration(milliseconds: 800),
      );
    } catch (e) {
      debugPrint('SharedPreferences channel not ready, fallback to in-memory: $e');
      return null;
    }
  }

  Future<bool> isLoggedIn() async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        return prefs.getBool(_keyIsLoggedIn) ?? false;
      }
    } catch (e) {
      debugPrint('isLoggedIn prefs check: $e');
    }
    return _memoryStore[_keyIsLoggedIn] == true;
  }

  Future<void> saveUser(UserModel user) async {
    // Immediate in-memory persistence
    _memoryStore[_keyIsLoggedIn] = true;
    _memoryStore[_keyUserName] = user.name;
    _memoryStore[_keyUserPhone] = user.phoneNumber;
    if (user.email != null && user.email!.isNotEmpty) {
      _memoryStore[_keyUserEmail] = user.email!;
    }
    _memoryStore[_keyUserGender] = user.gender;
    _memoryStore[_keyUserDob] = user.dob;

    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        await prefs.setBool(_keyIsLoggedIn, true);
        await prefs.setString(_keyUserName, user.name);
        await prefs.setString(_keyUserPhone, user.phoneNumber);
        if (user.email != null && user.email!.isNotEmpty) {
          await prefs.setString(_keyUserEmail, user.email!);
        } else {
          await prefs.remove(_keyUserEmail);
        }
        await prefs.setString(_keyUserGender, user.gender);
        await prefs.setString(_keyUserDob, user.dob);
      }
    } catch (e) {
      debugPrint('saveUser disk error (in-memory kept): $e');
    }
  }

  Future<UserModel?> getUser() async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        final isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
        if (!isLoggedIn) return null;

        final name = prefs.getString(_keyUserName) ?? 'Karthik Raja';
        final phone = prefs.getString(_keyUserPhone) ?? '+91 98765 43210';
        final email = prefs.getString(_keyUserEmail);
        final gender = prefs.getString(_keyUserGender) ?? 'Not specified';
        final dob = prefs.getString(_keyUserDob) ?? '';

        return UserModel(
          name: name,
          phoneNumber: phone,
          email: email,
          gender: gender,
          dob: dob,
        );
      }
    } catch (e) {
      debugPrint('getUser disk error: $e');
    }

    if (_memoryStore[_keyIsLoggedIn] == true) {
      return UserModel(
        name: _memoryStore[_keyUserName] ?? 'Karthik Raja',
        phoneNumber: _memoryStore[_keyUserPhone] ?? '+91 98765 43210',
        email: _memoryStore[_keyUserEmail],
        gender: _memoryStore[_keyUserGender] ?? 'Not specified',
        dob: _memoryStore[_keyUserDob] ?? '',
      );
    }
    return null;
  }

  Future<void> clearUser() async {
    _memoryStore[_keyIsLoggedIn] = false;
    _memoryStore.remove(_keyUserName);
    _memoryStore.remove(_keyUserPhone);
    _memoryStore.remove(_keyUserEmail);
    _memoryStore.remove(_keyUserGender);
    _memoryStore.remove(_keyUserDob);

    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        await prefs.setBool(_keyIsLoggedIn, false);
        await prefs.remove(_keyUserName);
        await prefs.remove(_keyUserPhone);
        await prefs.remove(_keyUserEmail);
        await prefs.remove(_keyUserGender);
        await prefs.remove(_keyUserDob);
      }
    } catch (e) {
      debugPrint('clearUser disk error: $e');
    }
  }
}
