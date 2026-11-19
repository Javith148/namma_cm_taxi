import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/localization/app_translations.dart';

class LanguageProvider extends ChangeNotifier {
  static const String _prefKey = 'selected_app_language_driver';
  String _currentLanguage = 'en'; // English default
  bool _isLoaded = false;

  LanguageProvider() {
    _loadLanguage();
  }

  String get currentLanguage => _currentLanguage;
  bool get isLoaded => _isLoaded;
  bool get isTamil => _currentLanguage == 'ta';
  bool get isEnglish => _currentLanguage == 'en';
  Locale get currentLocale => Locale(_currentLanguage);

  String get displayName => isTamil ? 'தமிழ் (Tamil)' : 'English';

  Future<void> _loadLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved != null && (saved == 'en' || saved == 'ta')) {
        _currentLanguage = saved;
      }
    } catch (_) {}
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> setLanguage(String langCode) async {
    if (_currentLanguage == langCode) return;
    _currentLanguage = (langCode == 'ta') ? 'ta' : 'en';
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, _currentLanguage);
    } catch (_) {}
  }

  Future<void> toggleLanguage() async {
    final next = isTamil ? 'en' : 'ta';
    await setLanguage(next);
  }

  String tr(String key) {
    return AppTranslations.get(key, lang: _currentLanguage);
  }
}
