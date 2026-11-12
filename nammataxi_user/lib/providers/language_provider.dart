import 'package:flutter/material.dart';
import '../core/localization/app_translations.dart';
import '../core/services/storage_service.dart';

class LanguageProvider extends ChangeNotifier {
  final StorageService _storageService = StorageService();
  String _currentLanguage = 'en';
  bool _isLoaded = false;

  LanguageProvider() {
    _loadLanguage();
  }

  String get currentLanguage => _currentLanguage;
  bool get isLoaded => _isLoaded;
  bool get isTamil => _currentLanguage == 'ta';
  bool get isEnglish => _currentLanguage == 'en';
  Locale get currentLocale => Locale(_currentLanguage);

  String get languageDisplayName => isTamil ? 'தமிழ் (Tamil)' : 'English';
  String get otherLanguageDisplayName => isTamil ? 'English' : 'தமிழ் (Tamil)';

  Future<void> _loadLanguage() async {
    _currentLanguage = await _storageService.getSelectedLanguage();
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> setLanguage(String langCode) async {
    if (_currentLanguage == langCode) return;
    _currentLanguage = langCode;
    await _storageService.saveSelectedLanguage(langCode);
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    final next = isTamil ? 'en' : 'ta';
    await setLanguage(next);
  }

  String tr(String key) {
    return AppTranslations.get(key, _currentLanguage);
  }

  String trLocation(String location) {
    return AppTranslations.translateLocation(location, isTamil);
  }

  String trVehicle(String vehicleName) {
    return AppTranslations.translateVehicleName(vehicleName, isTamil);
  }

  String trDriver(String driverName) {
    return AppTranslations.translateDriverName(driverName, isTamil);
  }
}

