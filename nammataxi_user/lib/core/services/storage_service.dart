import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/ride_history_item.dart';
import '../../models/saved_location.dart';
import '../../models/user_model.dart';

class StorageService {
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserName = 'user_name';
  static const String _keyUserPhone = 'user_phone';
  static const String _keyUserEmail = 'user_email';
  static const String _keyUserGender = 'user_gender';
  static const String _keyUserDob = 'user_dob';
  static const String _keyActivePhone = 'active_user_phone';
  static const String _keyJwtToken = 'jwt_token';
  static const String _keySelectedLanguage = 'selected_language';

  // In-memory fallback if platform channel is unavailable or slow
  static final Map<String, dynamic> _memoryStore = {
    _keySelectedLanguage: 'en',
  };

  Future<SharedPreferences?> _getPrefs() async {
    try {
      return await SharedPreferences.getInstance().timeout(
        const Duration(seconds: 5),
      );
    } catch (e) {
      debugPrint('SharedPreferences channel not ready, fallback to in-memory: $e');
      return null;
    }
  }

  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> saveUser(UserModel user) async {
    _memoryStore[_keyUserName] = user.name;
    _memoryStore[_keyUserPhone] = user.phoneNumber;
    _memoryStore[_keyUserEmail] = user.email;
    _memoryStore[_keyUserGender] = user.gender;
    _memoryStore[_keyUserDob] = user.dob;
    _memoryStore[_keyIsLoggedIn] = true;

    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        await prefs.setString(_keyUserName, user.name);
        await prefs.setString(_keyUserPhone, user.phoneNumber);
        if (user.email != null && user.email!.isNotEmpty) {
          await prefs.setString(_keyUserEmail, user.email!);
        } else {
          await prefs.remove(_keyUserEmail);
        }
        await prefs.setString(_keyUserGender, user.gender);
        await prefs.setString(_keyUserDob, user.dob);
        await prefs.setBool(_keyIsLoggedIn, true);
      }
    } catch (e) {
      debugPrint('saveUser disk error: $e');
    }
  }

  Future<UserModel?> getUser() async {
    try {
      final prefs = await _getPrefs();
      final phone = prefs?.getString(_keyUserPhone) ?? _memoryStore[_keyUserPhone];
      if (phone != null && phone.isNotEmpty) {
        final name = prefs?.getString(_keyUserName) ?? _memoryStore[_keyUserName] ?? 'User';
        final email = prefs?.getString(_keyUserEmail) ?? _memoryStore[_keyUserEmail];
        final gender = prefs?.getString(_keyUserGender) ?? _memoryStore[_keyUserGender] ?? 'Not specified';
        final dob = prefs?.getString(_keyUserDob) ?? _memoryStore[_keyUserDob] ?? '';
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
    return null;
  }

  /// Actively wipes any leftover user data from local disk/SharedPreferences.
  Future<void> clearUser() async {
    _memoryStore.remove(_keyIsLoggedIn);
    _memoryStore.remove(_keyUserName);
    _memoryStore.remove(_keyUserPhone);
    _memoryStore.remove(_keyUserEmail);
    _memoryStore.remove(_keyUserGender);
    _memoryStore.remove(_keyUserDob);

    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        await prefs.remove(_keyIsLoggedIn);
        await prefs.remove(_keyUserName);
        await prefs.remove(_keyUserPhone);
        await prefs.remove(_keyUserEmail);
        await prefs.remove(_keyUserGender);
        await prefs.remove(_keyUserDob);
      }
    } catch (e) {
      debugPrint('clearUser disk cleanup error: $e');
    }
  }

  // -------------------------------------------------------------
  // JWT AUTH TOKEN PERSISTENCE (30-Day Token)
  // -------------------------------------------------------------
  Future<void> saveToken(String token) async {
    _memoryStore[_keyJwtToken] = token;
    try {
      final prefs = await _getPrefs();
      await prefs?.setString(_keyJwtToken, token);
    } catch (e) {
      debugPrint('saveToken disk error: $e');
    }
  }

  Future<String?> getToken() async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        return prefs.getString(_keyJwtToken) ?? _memoryStore[_keyJwtToken];
      }
    } catch (_) {}
    return _memoryStore[_keyJwtToken];
  }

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
        return prefs.getString(_keyActivePhone) ?? _memoryStore[_keyActivePhone];
      }
    } catch (_) {}
    return _memoryStore[_keyActivePhone];
  }

  Future<void> clearToken() async {
    _memoryStore.remove(_keyJwtToken);
    _memoryStore.remove(_keyActivePhone);
    try {
      final prefs = await _getPrefs();
      await prefs?.remove(_keyJwtToken);
      await prefs?.remove(_keyActivePhone);
    } catch (_) {}
  }

  // -------------------------------------------------------------
  // COMPLETED RIDES LOCAL STORAGE (Only Completed Trips)
  // -------------------------------------------------------------
  static const String _keyCompletedRides = 'namma_taxi_completed_rides';
  static final List<RideHistoryItem> _memoryCompletedRides = [];

  /// Saves only completed trips to local storage.
  Future<void> saveCompletedRide(RideHistoryItem ride) async {
    // Strictly verify status is Completed
    if (ride.status.toLowerCase() != 'completed') return;

    // 1. In-memory update (newest first)
    _memoryCompletedRides.removeWhere((r) => r.id == ride.id);
    _memoryCompletedRides.insert(0, ride);

    // 2. Persist to SharedPreferences
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        final existingRides = await getCompletedRides();
        existingRides.removeWhere((r) => r.id == ride.id);
        existingRides.insert(0, ride);

        final jsonString = jsonEncode(existingRides.map((r) => r.toMap()).toList());
        await prefs.setString(_keyCompletedRides, jsonString);
      }
    } catch (e) {
      debugPrint('saveCompletedRide error: $e');
    }
  }

  /// Retrieves list of completed trips (strictly Completed status, newest first).
  Future<List<RideHistoryItem>> getCompletedRides() async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        final rawJson = prefs.getString(_keyCompletedRides);
        if (rawJson != null && rawJson.isNotEmpty) {
          final List<dynamic> decoded = jsonDecode(rawJson) as List<dynamic>;
          final rides = decoded
              .map((item) => RideHistoryItem.fromMap(item as Map<String, dynamic>))
              .where((r) => r.status.toLowerCase() == 'completed')
              .toList();

          // Keep in-memory store synchronized
          _memoryCompletedRides.clear();
          _memoryCompletedRides.addAll(rides);
          return rides;
        }
      }
    } catch (e) {
      debugPrint('getCompletedRides disk read error: $e');
    }

    return List<RideHistoryItem>.from(
      _memoryCompletedRides.where((r) => r.status.toLowerCase() == 'completed'),
    );
  }

  /// Clears completed rides history (if needed)
  Future<void> clearCompletedRides() async {
    _memoryCompletedRides.clear();
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        await prefs.remove(_keyCompletedRides);
      }
    } catch (e) {
      debugPrint('clearCompletedRides error: $e');
    }
  }

  // -------------------------------------------------------------
  // SAVED LOCATIONS LOCAL STORAGE (Home, Work, Other)
  // -------------------------------------------------------------
  static const String _keySavedLocations = 'namma_taxi_saved_locations';
  static final List<SavedLocation> _memorySavedLocations = [
    SavedLocation(
      id: 'loc_home',
      title: 'Home',
      address: 'Gandhipuram, Coimbatore, Tamil Nadu',
      tag: 'home',
      latitude: 11.0168,
      longitude: 76.9558,
    ),
    SavedLocation(
      id: 'loc_work',
      title: 'Work',
      address: 'Tidel Park, ELCOT SEZ, Coimbatore',
      tag: 'work',
      latitude: 11.0284,
      longitude: 77.0267,
    ),
  ];

  /// Retrieves list of saved locations
  Future<List<SavedLocation>> getSavedLocations() async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        final rawJson = prefs.getString(_keySavedLocations);
        if (rawJson != null && rawJson.isNotEmpty) {
          final List<dynamic> decoded = jsonDecode(rawJson) as List<dynamic>;
          final list = decoded
              .map((item) => SavedLocation.fromMap(item as Map<String, dynamic>))
              .toList();
          _memorySavedLocations.clear();
          _memorySavedLocations.addAll(list);
          return list;
        } else {
          // Initialize with default Home & Work on first access
          await saveAllLocations(_memorySavedLocations);
          return List<SavedLocation>.from(_memorySavedLocations);
        }
      }
    } catch (e) {
      debugPrint('getSavedLocations error: $e');
    }
    return List<SavedLocation>.from(_memorySavedLocations);
  }

  /// Adds or updates a saved location
  Future<void> saveLocation(SavedLocation location) async {
    final list = await getSavedLocations();
    final index = list.indexWhere((l) => l.id == location.id);
    if (index >= 0) {
      list[index] = location;
    } else {
      list.add(location);
    }
    await saveAllLocations(list);
  }

  /// Deletes a saved location by ID
  Future<void> deleteLocation(String id) async {
    final list = await getSavedLocations();
    list.removeWhere((l) => l.id == id);
    await saveAllLocations(list);
  }

  /// Internal helper to persist full list
  Future<void> saveAllLocations(List<SavedLocation> locations) async {
    _memorySavedLocations.clear();
    _memorySavedLocations.addAll(locations);
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        final jsonStr = jsonEncode(locations.map((l) => l.toMap()).toList());
        await prefs.setString(_keySavedLocations, jsonStr);
      }
    } catch (e) {
      debugPrint('saveAllLocations error: $e');
    }
  }

  /// Language preferences
  Future<String> getSelectedLanguage() async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        return prefs.getString(_keySelectedLanguage) ?? 'en';
      }
    } catch (e) {
      debugPrint('getSelectedLanguage error: $e');
    }
    return _memoryStore[_keySelectedLanguage] as String? ?? 'en';
  }

  Future<void> saveSelectedLanguage(String langCode) async {
    _memoryStore[_keySelectedLanguage] = langCode;
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        await prefs.setString(_keySelectedLanguage, langCode);
      }
    } catch (e) {
      debugPrint('saveSelectedLanguage error: $e');
    }
  }
}
