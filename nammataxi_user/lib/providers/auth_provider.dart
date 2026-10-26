import 'package:flutter/material.dart';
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
      : 'Karthik Raja';

  String get displayPhone => _currentUser?.phoneNumber.isNotEmpty == true 
      ? _currentUser!.phoneNumber 
      : '+91 98765 43210';

  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      _isLoggedIn = await _storageService.isLoggedIn();
      if (_isLoggedIn) {
        _currentUser = await _storageService.getUser();
      } else {
        _currentUser = null;
      }
    } catch (e) {
      debugPrint('Error checking auth: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String name,
    required String phone,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final userName = name.trim().isNotEmpty ? name.trim() : 'Karthik Raja';
      final userPhone = phone.trim().isNotEmpty ? phone.trim() : '+91 98765 43210';

      final existingUser = await _storageService.getUser();
      final user = UserModel(
        name: userName,
        phoneNumber: userPhone,
        email: existingUser?.email,
        gender: existingUser?.gender ?? 'Not specified',
        dob: existingUser?.dob ?? '',
      );

      await _storageService.saveUser(user);
      _currentUser = user;
      _isLoggedIn = true;
    } catch (e) {
      debugPrint('Error in AuthProvider.login: $e');
      _currentUser = UserModel(
        name: name.trim().isNotEmpty ? name.trim() : 'Karthik Raja',
        phoneNumber: phone.trim().isNotEmpty ? phone.trim() : '+91 98765 43210',
        gender: 'Not specified',
        dob: '',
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

      await _storageService.saveUser(user);
      _currentUser = user;
      _isLoggedIn = true;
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

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _storageService.clearUser();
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
