import 'package:flutter/material.dart';
import '../core/services/api_service.dart';
import '../core/services/storage_service.dart';
import '../models/bank_account_model.dart';
import 'auth_provider.dart';

class BankProvider with ChangeNotifier {
  final StorageService _storageService = StorageService();
  final ApiService _apiService = ApiService();

  BankAccountModel? _bankAccount;
  bool _isLoading = false;
  String _errorMessage = '';

  BankAccountModel? get bankAccount => _bankAccount;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  bool get isBankConfigured => _bankAccount != null && _bankAccount!.isComplete;

  void loadBankDetails(AuthProvider authProvider) {
    if (authProvider.currentDriver?.bankAccount != null) {
      _bankAccount = authProvider.currentDriver!.bankAccount;
      notifyListeners();
    }
  }

  /// Auto-resolve Bank Name from IFSC prefix for great UX
  static String resolveBankName(String ifsc) {
    final clean = ifsc.trim().toUpperCase();
    if (clean.startsWith('SBIN')) return 'State Bank of India (SBI)';
    if (clean.startsWith('HDFC')) return 'HDFC Bank';
    if (clean.startsWith('ICIC')) return 'ICICI Bank';
    if (clean.startsWith('UTIB')) return 'Axis Bank';
    if (clean.startsWith('IOBA')) return 'Indian Overseas Bank (IOB)';
    if (clean.startsWith('IDIB')) return 'Indian Bank';
    if (clean.startsWith('CNRB')) return 'Canara Bank';
    if (clean.startsWith('BARB')) return 'Bank of Baroda';
    if (clean.startsWith('PUNB')) return 'Punjab National Bank';
    if (clean.startsWith('UBIN')) return 'Union Bank of India';
    if (clean.startsWith('KVBL')) return 'Karur Vysya Bank';
    if (clean.startsWith('TMBL')) return 'Tamilnad Mercantile Bank (TMB)';
    if (clean.startsWith('CIUB')) return 'City Union Bank';
    return '';
  }

  Future<bool> saveBankDetails({
    required AuthProvider authProvider,
    required String accountHolderName,
    required String accountNumber,
    required String ifscCode,
    required String bankName,
    required String branchName,
    required String passbookPhotoPath,
  }) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      if (passbookPhotoPath.isEmpty) {
        _errorMessage = 'Please upload a photo of your Bank Passbook or Cancelled Cheque';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final bank = BankAccountModel(
        accountHolderName: accountHolderName.trim(),
        accountNumber: accountNumber.trim(),
        ifscCode: ifscCode.trim().toUpperCase(),
        bankName: bankName.trim(),
        branchName: branchName.trim(),
        passbookPhotoPath: passbookPhotoPath,
        isVerified: true,
        updatedAt: DateTime.now(),
      );

      _bankAccount = bank;

      // Update storage and driver profile
      await _storageService.updateBankAccount(bank);
      if (authProvider.currentDriver != null) {
        final updatedDriver = authProvider.currentDriver!.copyWith(bankAccount: bank);
        authProvider.updateDriver(updatedDriver);
      }

      // Sync with backend API
      await _apiService.updateBankDetails(bank.toJson());

      return true;
    } catch (e) {
      _errorMessage = 'Error saving bank details: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> requestTransfer({
    required String driverId,
    required double amount,
  }) async {
    if (!isBankConfigured) {
      _errorMessage = 'Please configure your bank details and passbook photo first.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final res = await _apiService.requestPayout(
        driverId: driverId,
        amount: amount,
        accountNumber: _bankAccount!.accountNumber,
        ifsc: _bankAccount!.ifscCode,
      );

      return res['status'] == 'success';
    } catch (e) {
      _errorMessage = 'Transfer error: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
