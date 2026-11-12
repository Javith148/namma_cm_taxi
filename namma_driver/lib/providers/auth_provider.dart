import 'dart:io';
import 'package:flutter/material.dart';
import '../core/services/api_service.dart';
import '../core/services/storage_service.dart';
import '../models/bank_account_model.dart';
import '../models/driver_model.dart';

class AuthProvider with ChangeNotifier {
  final StorageService _storageService = StorageService();
  final ApiService _apiService = ApiService();

  bool _isLoggedIn = false;
  DriverModel? _currentDriver;
  bool _isLoading = false;

  bool get isLoggedIn => _isLoggedIn;
  DriverModel? get currentDriver => _currentDriver;
  DriverModel? get driver => _currentDriver;
  bool get isLoading => _isLoading;

  bool get isApproved => _currentDriver?.isApproved == true;
  bool get isPending => _currentDriver?.isPending == true;
  bool get isRejected => _currentDriver?.isRejected == true;

  String get displayName => _currentDriver?.name.isNotEmpty == true
      ? _currentDriver!.name
      : 'Driver Partner';

  String get displayPhone => _currentDriver?.phone ?? '';
  String get driverPhone => _currentDriver?.phone ?? '';
  String get vehicleNumber => _currentDriver?.vehicleNumber ?? '';
  String get vehicleType => _currentDriver?.vehicleModel.isNotEmpty == true
      ? '${_currentDriver!.vehicleModel} (${_currentDriver!.vehicleCategory})'
      : _currentDriver?.vehicleCategory ?? '';

  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Check local persistent storage immediately
      final storedDriver = await _storageService.getDriver();
      final isLogged = await _storageService.isLoggedIn();
      final activePhone = await _storageService.getActivePhone();

      if (storedDriver != null) {
        _currentDriver = storedDriver;
        _isLoggedIn = true;
      } else if (isLogged) {
        _isLoggedIn = true;
      }

      // 2. Fetch fresh driver profile live from MySQL DB if phone is available
      if (activePhone != null && activePhone.isNotEmpty) {
        try {
          final profileRes = await _apiService
              .getDriverProfile(phone: activePhone)
              .timeout(const Duration(seconds: 4));
          if (profileRes['success'] == true && profileRes['data'] != null) {
            _currentDriver = DriverModel.fromJson(profileRes['data'] as Map<String, dynamic>);
            _isLoggedIn = true;
            await _storageService.saveDriver(_currentDriver!);
            debugPrint('✅ [DriverAuth] Loaded live from DB: ${_currentDriver?.name} (${_currentDriver?.phone})');
          }
        } catch (_) {}
      }

      if (_currentDriver == null && !isLogged) {
        _isLoggedIn = false;
      }
    } catch (e) {
      debugPrint('Error checking driver auth: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> login({required String phone}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _apiService.loginDriver(phone);
      if (result['data'] != null && result['data'] is Map) {
        _currentDriver = DriverModel.fromJson(result['data'] as Map<String, dynamic>);
        await _storageService.saveDriver(_currentDriver!);
      }
      return result;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> verifyOtp({required String phone, required String otp}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _apiService.verifyOtp(phone, otp);

      if (result['data'] != null && result['data'] is Map) {
        _currentDriver = DriverModel.fromJson(result['data'] as Map<String, dynamic>);
        _isLoggedIn = true;
        await _storageService.saveDriver(_currentDriver!);
        return true;
      }

      // Check if we have an in-memory driver with this phone
      final existingDriver = await _storageService.getDriver();
      if (existingDriver != null && existingDriver.phone.contains(phone.replaceAll(RegExp(r'\D'), ''))) {
        _currentDriver = existingDriver;
        _isLoggedIn = true;
        return true;
      }

      // Check live from server by phone
      final profileRes = await _apiService.getDriverProfile(phone: phone);
      if (profileRes['success'] == true && profileRes['data'] != null) {
        _currentDriver = DriverModel.fromJson(profileRes['data'] as Map<String, dynamic>);
        _isLoggedIn = true;
        await _storageService.saveDriver(_currentDriver!);
        return true;
      }

      // If no profile found in DB, return false so UI directs to Register
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String phone,
    String email = '',
    required String city,
    String? district,
    String? area,
    required String vehicleCategory,
    required String vehicleModel,
    required String vehicleNumber,
    required String licenseNumber,
    String? profilePhotoPath,
    String? licenseFrontPath,
    String? licenseBackPath,
    String? rcBookPath,
    String? bankName,
    String? branchName,
    String? accountNumber,
    String? ifscCode,
    String? accountHolderName,
    String paymentMethod = 'razorpay_upi',
    String paymentStatus = 'completed',
    double paymentAmount = 10.0,
    String? paymentTxnId,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Upload Document Files to Server Media Folder (like Django media)
      String? profilePhotoUrl = profilePhotoPath;
      String? dlFrontUrl = licenseFrontPath;
      String? dlBackUrl = licenseBackPath;
      String? rcBookUrl = rcBookPath;

      if (profilePhotoPath != null && File(profilePhotoPath).existsSync()) {
        final url = await _apiService.uploadDocument(
          driverId: phone.trim(),
          docType: 'photo',
          file: File(profilePhotoPath),
        );
        if (url != null) profilePhotoUrl = url;
      }

      if (licenseFrontPath != null && File(licenseFrontPath).existsSync()) {
        final url = await _apiService.uploadDocument(
          driverId: phone.trim(),
          docType: 'dl_front',
          file: File(licenseFrontPath),
        );
        if (url != null) dlFrontUrl = url;
      }

      if (licenseBackPath != null && File(licenseBackPath).existsSync()) {
        final url = await _apiService.uploadDocument(
          driverId: phone.trim(),
          docType: 'dl_back',
          file: File(licenseBackPath),
        );
        if (url != null) dlBackUrl = url;
      }

      if (rcBookPath != null && File(rcBookPath).existsSync()) {
        final url = await _apiService.uploadDocument(
          driverId: phone.trim(),
          docType: 'rc',
          file: File(rcBookPath),
        );
        if (url != null) rcBookUrl = url;
      }

      final payload = {
        'name': name.trim(),
        'phone': phone.trim(),
        'email': email.trim(),
        'city': city,
        'district': district ?? 'Coimbatore',
        'area': area?.trim(),
        'vehicle_category': vehicleCategory,
        'vehicle_model': vehicleModel.trim(),
        'vehicle_number': vehicleNumber.trim().toUpperCase(),
        'license_number': licenseNumber.trim().toUpperCase(),
        'profile_photo_path': profilePhotoUrl,
        'license_front_path': dlFrontUrl,
        'license_back_path': dlBackUrl,
        'rc_book_path': rcBookUrl,
        'bank_name': bankName?.trim(),
        'branch_name': branchName?.trim(),
        'account_number': accountNumber?.trim(),
        'ifsc_code': ifscCode?.trim(),
        'account_holder_name': accountHolderName?.trim() ?? name.trim(),
        'payment_method': paymentMethod,
        'payment_status': paymentStatus,
        'payment_amount': paymentAmount,
        'payment_txn_id': paymentTxnId,
      };

      // 2. Sync with backend API via Dio into MySQL Database (generates sequential DRV-TN-1, DRV-TN-2...)
      final apiRes = await _apiService.registerDriver(payload);

      if (apiRes['success'] == false && apiRes['isDuplicatePhone'] == true) {
        return {
          'success': false,
          'isDuplicatePhone': true,
          'message': apiRes['message'] ?? 'This mobile number is already registered.',
        };
      }

      if (apiRes['data'] != null && apiRes['data'] is Map) {
        final savedData = Map<String, dynamic>.from(apiRes['data'] as Map);
        _currentDriver = DriverModel.fromJson(savedData);
      } else {
        _currentDriver = DriverModel(
          id: 'DRV-TN-1',
          name: name.trim(),
          phone: phone.trim(),
          email: email.trim(),
          city: city,
          vehicleCategory: vehicleCategory,
          vehicleModel: vehicleModel.trim(),
          vehicleNumber: vehicleNumber.trim().toUpperCase(),
          licenseNumber: licenseNumber.trim().toUpperCase(),
          accountStatus: AccountStatus.pending,
          profilePhotoPath: profilePhotoUrl,
          licenseFrontPath: dlFrontUrl,
          licenseBackPath: dlBackUrl,
          rcBookPath: rcBookUrl,
          bankAccount: (accountNumber != null && accountNumber.trim().isNotEmpty)
              ? BankAccountModel(
                  accountHolderName: accountHolderName?.trim() ?? name.trim(),
                  accountNumber: accountNumber.trim(),
                  ifscCode: ifscCode?.trim() ?? '',
                  bankName: bankName?.trim() ?? '',
                  branchName: branchName?.trim() ?? '',
                )
              : null,
        );
      }

      // Save in-memory active session (no disk credentials)
      await _storageService.saveDriver(_currentDriver!);
      _isLoggedIn = true;

      return {
        'success': true,
        'message': 'Registered successfully!',
        'driver': _currentDriver,
      };
    } catch (e) {
      debugPrint('Error in AuthProvider.register: $e');
      return {'success': false, 'message': e.toString()};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Check approval status from Admin Panel / Backend
  Future<void> refreshApprovalStatus() async {
    if (_currentDriver == null) return;

    try {
      final serverStatus = await _apiService.checkApprovalStatus(_currentDriver!.id, phone: _currentDriver!.phone);
      if (serverStatus == 'approved' && !_currentDriver!.isApproved) {
        _currentDriver = _currentDriver!.copyWith(accountStatus: AccountStatus.approved);
        await _storageService.saveDriver(_currentDriver!);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error refreshing approval status: $e');
    }
  }

  /// Admin Approval Simulator Hook
  Future<void> adminSetApprovalStatus(AccountStatus status, {String? reason}) async {
    if (_currentDriver != null) {
      _currentDriver = _currentDriver!.copyWith(
        accountStatus: status,
        rejectionReason: reason ?? '',
      );
      await _storageService.saveDriver(_currentDriver!);
      notifyListeners();
    }
  }

  void updateDriver(DriverModel updated) {
    _currentDriver = updated;
    _storageService.saveDriver(updated);
    notifyListeners();
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _storageService.clearAll();
      await _storageService.clearDriver();
      await _storageService.clearToken();
    } finally {
      _currentDriver = null;
      _isLoggedIn = false;
      _isLoading = false;
      notifyListeners();
    }
  }
}
