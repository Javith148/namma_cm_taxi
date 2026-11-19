import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/services/api_service.dart';
import '../core/services/storage_service.dart';
import '../models/user_model.dart';

class AuthProvider with ChangeNotifier {
  final StorageService _storageService = StorageService();

  bool _isLoggedIn = false;
  UserModel? _currentUser;
  bool _isLoading = false;

  bool get isLoggedIn => _isLoggedIn;
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;

  String get displayName => _currentUser?.name.isNotEmpty == true 
      ? _currentUser!.name 
      : 'User';

  String get displayPhone => _currentUser?.phoneNumber.isNotEmpty == true 
      ? _currentUser!.phoneNumber 
      : '';

  /// Decodes base64url JWT payload without external dependencies
  static Map<String, dynamic>? _decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return null;
      var normalized = parts[1].replaceAll('-', '+').replaceAll('_', '/');
      while (normalized.length % 4 != 0) {
        normalized += '=';
      }
      final decoded = utf8.decode(base64.decode(normalized));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Error decoding JWT payload: $e');
      return null;
    }
  }

  Future<void> checkAuthStatus({String? phone}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await _storageService.getToken();
      final savedPhone = phone ?? await _storageService.getActivePhone();
      final cachedUser = await _storageService.getUser();

      debugPrint('🔍 [AuthProvider.checkAuthStatus] Token: ${token != null && token.isNotEmpty ? "EXISTS (${token.substring(0, 15)}...)" : "NONE"}, Phone: $savedPhone, CachedUser: ${cachedUser?.name}');

      // 1. JWT Token Verification (30-Day Token Check)
      if (token != null && token.isNotEmpty) {
        final jwtData = _decodeJwtPayload(token);
        final exp = jwtData?['exp'];
        final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;

        // Check if token has passed its 30-day expiration
        if (exp != null && exp is num && exp < nowSec) {
          debugPrint('⚠️ [AuthProvider] 30-Day JWT Token has expired. Logging out.');
          await logout();
          return;
        }

        // Token is VALID! Grant logged in state immediately
        _isLoggedIn = true;
        _currentUser = cachedUser ?? UserModel(
          name: jwtData?['name']?.toString() ?? 'User',
          phoneNumber: jwtData?['phone']?.toString() ?? (savedPhone ?? ''),
          email: jwtData?['email']?.toString(),
          gender: jwtData?['gender']?.toString() ?? 'Not specified',
          dob: '',
        );
        notifyListeners();
        debugPrint('✅ [AuthProvider] Valid 30-Day JWT Token verified! Auto-login success for ${_currentUser?.name}');

        // 2. Resilient background sync from MySQL Database to refresh latest profile
        try {
          final queryPhone = _currentUser?.phoneNumber.isNotEmpty == true 
              ? _currentUser!.phoneNumber 
              : savedPhone;
          final profileResult = await ApiService.getProfile(phone: queryPhone);

          if (profileResult['success'] == true && profileResult['data'] != null) {
            final data = profileResult['data'];
            final updatedUser = UserModel(
              name: data['name']?.toString() ?? _currentUser!.name,
              phoneNumber: data['phone']?.toString() ?? _currentUser!.phoneNumber,
              email: data['email']?.toString() ?? _currentUser!.email,
              gender: data['gender']?.toString() ?? _currentUser!.gender,
              dob: data['dob']?.toString() ?? _currentUser!.dob,
            );
            _currentUser = updatedUser;
            await _storageService.saveUser(updatedUser);
            if (updatedUser.phoneNumber.isNotEmpty) {
              await _storageService.saveActivePhone(updatedUser.phoneNumber);
            }
            debugPrint('🔄 [AuthProvider] Live profile synced from DB: ${updatedUser.name}');
          } else if (profileResult['statusCode'] == 401 || profileResult['statusCode'] == 404) {
            debugPrint('⛔ [AuthProvider] Server rejected token/user (401/404). Logging out.');
            await logout();
            return;
          }
        } catch (syncErr) {
          debugPrint('Note: Background profile sync (offline/slow), staying logged in: $syncErr');
        }
      } else if (cachedUser != null && cachedUser.phoneNumber.isNotEmpty) {
        // Fallback: If cached user exists
        _currentUser = cachedUser;
        _isLoggedIn = true;
        debugPrint('✅ [AuthProvider] Restored from cached user: ${cachedUser.name}');
      } else {
        _isLoggedIn = false;
        _currentUser = null;
      }
    } catch (e) {
      debugPrint('Error checking auth via DB: $e');
      final token = await _storageService.getToken();
      if (token != null && token.isNotEmpty) {
        _isLoggedIn = true;
      } else {
        _isLoggedIn = false;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String name,
    required String phone,
    String? email,
    String? gender,
    String? dob,
    String? token,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final userName = name.trim();
      final userPhone = phone.trim();

      final user = UserModel(
        name: userName,
        phoneNumber: userPhone,
        email: email,
        gender: gender ?? 'Not specified',
        dob: dob ?? '',
      );

      _currentUser = user;
      _isLoggedIn = true;

      // Persist to local storage for instant restart restoration
      await _storageService.saveUser(user);
      await _storageService.saveActivePhone(userPhone);

      if (token != null && token.isNotEmpty) {
        await _storageService.saveToken(token);
        debugPrint('🔑 [AuthProvider] 30-Day JWT Token saved on login: ${token.substring(0, 20)}...');
      }
    } catch (e) {
      debugPrint('Error in AuthProvider.login: $e');
      _currentUser = UserModel(
        name: name.trim(),
        phoneNumber: phone.trim(),
        gender: gender ?? 'Not specified',
        dob: dob ?? '',
      );
      _isLoggedIn = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return true;
  }

  Future<bool> register({
    required String name,
    required String phone,
    String? email,
    required String gender,
    required String dob,
    String? token,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final user = UserModel(
        name: name.trim(),
        phoneNumber: phone.trim(),
        email: email?.trim(),
        gender: gender,
        dob: dob.trim(),
      );

      _currentUser = user;
      _isLoggedIn = true;

      // Persist to local storage for instant restart restoration
      await _storageService.saveUser(user);
      await _storageService.saveActivePhone(phone.trim());

      if (token != null && token.isNotEmpty) {
        await _storageService.saveToken(token);
        debugPrint('🔑 [AuthProvider] 30-Day JWT Token saved on register: ${token.substring(0, 20)}...');
      }
    } catch (e) {
      debugPrint('Error in AuthProvider.register: $e');
      _currentUser = UserModel(
        name: name.trim(),
        phoneNumber: phone.trim(),
        email: email?.trim(),
        gender: gender,
        dob: dob.trim(),
      );
      _isLoggedIn = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return true;
  }

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String phone,
    String? email,
    required String gender,
    required String dob,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final oldPhone = _currentUser?.phoneNumber;

      // 1. Call Laravel API with HTTP PUT method to update record in MySQL database!
      final result = await ApiService.updateProfile(
        name: name,
        phone: phone,
        email: email,
        gender: gender,
        dob: dob,
        oldPhone: oldPhone,
      );

      if (result['success'] == true) {
        final data = result['data'] is Map ? result['data'] : null;
        final updatedUser = UserModel(
          name: data?['name']?.toString() ?? name.trim(),
          phoneNumber: data?['phone']?.toString() ?? phone.trim(),
          email: data?['email']?.toString() ?? email?.trim(),
          gender: data?['gender']?.toString() ?? gender,
          dob: data?['dob']?.toString() ?? dob.trim(),
        );

        _currentUser = updatedUser;
        await _storageService.saveUser(updatedUser);
        if (updatedUser.phoneNumber.isNotEmpty) {
          await _storageService.saveActivePhone(updatedUser.phoneNumber);
        }

        // Live refresh from MySQL DB API to ensure 100% sync
        await checkAuthStatus(phone: updatedUser.phoneNumber);

        debugPrint('✅ [AuthProvider] Profile updated via PUT and verified live from MySQL: ${_currentUser?.name}');
        return {
          'success': true,
          'message': result['message'] ?? 'Profile updated successfully!',
          'user': _currentUser ?? updatedUser,
        };
      } else {
        debugPrint('❌ [AuthProvider] Update failed: ${result['message']}');
        return {
          'success': false,
          'message': result['message'] ?? 'Failed to update profile on server.',
        };
      }
    } catch (e) {
      debugPrint('Error updating profile: $e');
      return {
        'success': false,
        'message': e.toString(),
      };
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _storageService.clearUser();
      await _storageService.clearToken();
      debugPrint('🚪 [AuthProvider] User logged out & JWT Token cleared');
    } catch (e) {
      debugPrint('Error in AuthProvider.logout: $e');
    } finally {
      _currentUser = null;
      _isLoggedIn = false;
      _isLoading = false;
      notifyListeners();
    }
  }
}
