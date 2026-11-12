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

  Future<void> checkAuthStatus({String? phone}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await _storageService.getToken();
      final savedPhone = phone ?? await _storageService.getActivePhone() ?? _currentUser?.phoneNumber;

      // Resilient Live Profile Fetch from MySQL DB via Bearer token or active phone fallback
      if ((token != null && token.isNotEmpty) || (savedPhone != null && savedPhone.isNotEmpty)) {
        final profileResult = await ApiService.getProfile(phone: savedPhone);
        if (profileResult['success'] == true && profileResult['data'] != null) {
          final data = profileResult['data'];
          final updatedUser = UserModel(
            name: data['name']?.toString() ?? '',
            phoneNumber: data['phone']?.toString() ?? (savedPhone ?? ''),
            email: data['email']?.toString(),
            gender: data['gender']?.toString() ?? 'Not specified',
            dob: data['dob']?.toString() ?? '',
          );
          _currentUser = updatedUser;
          _isLoggedIn = true;
          if (updatedUser.phoneNumber.isNotEmpty) {
            await _storageService.saveActivePhone(updatedUser.phoneNumber);
          }
          debugPrint('✅ [AuthProvider] Profile loaded live from DB: ${_currentUser?.name} (${_currentUser?.phoneNumber})');
          _isLoading = false;
          notifyListeners();
          return;
        }
      }

      // If user is already set in memory, keep them logged in!
      if (_currentUser != null) {
        _isLoggedIn = true;
      } else {
        _isLoggedIn = false;
      }
    } catch (e) {
      debugPrint('Error checking auth via DB: $e');
      if (_currentUser != null) {
        _isLoggedIn = true;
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

      // Stored strictly in-memory during active session
      _currentUser = user;
      _isLoggedIn = true;

      // Wipe out any legacy user profile keys from SharedPreferences
      await _storageService.clearUser();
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

      // Stored strictly in-memory during active session
      _currentUser = user;
      _isLoggedIn = true;

      // Wipe out any legacy user profile keys from SharedPreferences
      await _storageService.clearUser();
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
