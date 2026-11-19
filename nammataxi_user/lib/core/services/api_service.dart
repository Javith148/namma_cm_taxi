import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/api_constants.dart';
import 'storage_service.dart';

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static Dio? _dioInstance;

  /// Returns the configured Dio client with Base URL, headers & timeout
  static Dio get dio {
    _dioInstance ??= Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
      ),
    )..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            // Auto attach 30-Day JWT Bearer token if present
            try {
              final token = await StorageService().getToken();
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
              final phone = await StorageService().getActivePhone();
              if (phone != null && phone.isNotEmpty) {
                options.headers['X-User-Phone'] = phone;
              }
            } catch (_) {}

            debugPrint('🌐 [DIO Request] ${options.method} -> ${options.uri}');
            debugPrint('📦 [DIO Body] ${options.data}');
            return handler.next(options);
          },
          onResponse: (response, handler) {
            debugPrint('✅ [DIO Response ${response.statusCode}] <- ${response.requestOptions.uri}');
            return handler.next(response);
          },
          onError: (DioException e, handler) {
            debugPrint('❌ [DIO Error ${e.response?.statusCode}] ${e.message}');
            return handler.next(e);
          },
        ),
      );
    return _dioInstance!;
  }

  /// Sends POST request strictly to dedicated server URL
  static Future<Response<dynamic>> safePost(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    return await dio.post(path, data: data, queryParameters: queryParameters);
  }

  /// Sends GET request strictly to dedicated server URL
  static Future<Response<dynamic>> safeGet(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return await dio.get(path, queryParameters: queryParameters);
  }

  /// 1. Register User in MySQL Database via Laravel API + Save 30-Day JWT Token
  /// Endpoint: POST /api/register
  static Future<Map<String, dynamic>> registerUser({
    required String name,
    required String phone,
    String? email,
    required String gender,
    required String dob,
  }) async {
    try {
      final response = await safePost(
        ApiConstants.register,
        data: {
          'name': name.trim(),
          'phone': phone.trim(),
          'email': email?.trim(),
          'gender': gender.trim(),
          'dob': dob.trim(),
        },
      );

      final isSuccess = response.statusCode == 200 || response.statusCode == 201;
      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};

      // Persist 30-Day JWT Token
      final token = data['token']?.toString();
      if (token != null && token.isNotEmpty) {
        await StorageService().saveToken(token);
        debugPrint('🔑 [JWT 30-Day Token Saved]: ${token.substring(0, 20)}...');
      }

      return {
        'success': isSuccess,
        'statusCode': response.statusCode,
        'message': data['message'] ?? 'User registered successfully',
        'token': token,
        'expiresIn': data['expires_in'] ?? '30 days',
        'data': data['data'],
      };
    } on DioException catch (e) {
      debugPrint('DioException in registerUser: ${e.message}');
      final responseData = e.response?.data;
      String errorMessage = 'Failed to connect to server';
      bool isDuplicatePhone = false;
      Map<String, dynamic>? errors;

      if (responseData is Map) {
        if (responseData['message'] != null) {
          errorMessage = responseData['message'].toString();
        }
        if (responseData['isDuplicatePhone'] == true) {
          isDuplicatePhone = true;
        }
        if (responseData['errors'] is Map) {
          errors = Map<String, dynamic>.from(responseData['errors'] as Map);
          if (errors.containsKey('phone')) {
            isDuplicatePhone = true;
          }
        }
      }

      return {
        'success': false,
        'statusCode': e.response?.statusCode ?? 500,
        'error': errorMessage,
        'message': errorMessage,
        'isDuplicatePhone': isDuplicatePhone,
        'errors': errors,
      };
    } catch (e) {
      debugPrint('Unexpected error in registerUser: $e');
      return {
        'success': false,
        'statusCode': 500,
        'error': e.toString(),
      };
    }
  }

  /// 2. User Login with Phone Number & Name -> Receive 30-Day JWT Token
  /// Endpoint: POST /api/login
  static Future<Map<String, dynamic>> loginUser({
    required String phone,
    required String name,
  }) async {
    try {
      final response = await safePost(
        ApiConstants.login,
        data: {
          'phone': phone.trim(),
          'name': name.trim(),
        },
      );

      final isSuccess = response.statusCode == 200;
      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};

      final token = data['token']?.toString();
      if (token != null && token.isNotEmpty) {
        await StorageService().saveToken(token);
        debugPrint('🔑 [JWT 30-Day Login Token Saved]: ${token.substring(0, 20)}...');
      }

      return {
        'success': isSuccess,
        'message': data['message'] ?? 'Login successful',
        'token': token,
        'expiresIn': data['expires_in'] ?? '30 days',
        'data': data['data'],
      };
    } on DioException catch (e) {
      debugPrint('DioException in loginUser: ${e.message}');
      final responseData = e.response?.data;
      String errorMessage = 'Failed to connect to server';
      bool isNewUser = false;
      bool isNameMismatch = false;

      if (responseData is Map) {
        if (responseData['message'] != null) {
          errorMessage = responseData['message'].toString();
        }
        if (responseData['isNewUser'] == true) {
          isNewUser = true;
        }
        if (responseData['isNameMismatch'] == true) {
          isNameMismatch = true;
        }
      }

      return {
        'success': false,
        'statusCode': e.response?.statusCode ?? 500,
        'isNewUser': isNewUser,
        'isNameMismatch': isNameMismatch,
        'message': errorMessage,
        'error': errorMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString(), 'message': e.toString()};
    }
  }

  /// 3. Fetch all registered users
  /// Endpoint: GET /api/users
  static Future<List<dynamic>> getUsers() async {
    try {
      final response = await safeGet(ApiConstants.users);
      if (response.statusCode == 200 && response.data is Map) {
        return (response.data['data'] as List<dynamic>?) ?? [];
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching users: $e');
      return [];
    }
  }

  /// 4. Health check for server connection
  /// Endpoint: GET /api/check
  static Future<bool> isServerOnline() async {
    try {
      final response = await safeGet(ApiConstants.check);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// 5. Fetch Authenticated User Profile via 30-Day JWT Token
  /// Endpoint: GET /api/profile
  static Future<Map<String, dynamic>> getProfile({String? phone}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (phone != null && phone.isNotEmpty) {
        queryParams['phone'] = phone.trim();
      }

      final response = await safeGet(
        ApiConstants.profile,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final rawData = response.data;
      final Map<String, dynamic> data = (rawData is Map)
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};

      if (response.statusCode == 200 && data['data'] != null) {
        final token = data['token']?.toString();
        if (token != null && token.isNotEmpty) {
          await StorageService().saveToken(token);
        }
        final userMap = data['data'] is Map ? Map<String, dynamic>.from(data['data']) : null;
        if (userMap != null && userMap['phone'] != null) {
          await StorageService().saveActivePhone(userMap['phone'].toString());
        }
        return {
          'success': true,
          'data': userMap,
          'message': data['message'],
        };
      }
      return {'success': false, 'error': data['message'] ?? 'Failed to fetch profile'};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// 6. Update User Profile in MySQL Database via HTTP PUT method
  /// Endpoint: PUT /api/profile
  static Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String phone,
    String? email,
    required String gender,
    required String dob,
    String? oldPhone,
  }) async {
    try {
      final payload = {
        'name': name.trim(),
        'phone': phone.trim(),
        'email': email?.trim(),
        'gender': gender.trim(),
        'dob': dob.trim(),
      };
      if (oldPhone != null && oldPhone.isNotEmpty) {
        payload['old_phone'] = oldPhone.trim();
      }

      final response = await dio.put(
        ApiConstants.profile,
        data: payload,
      );

      final isSuccess = response.statusCode == 200;
      final rawData = response.data;
      final Map<String, dynamic> data = (rawData is Map)
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};

      // If a refreshed 30-day token was returned, save it
      final token = data['token']?.toString();
      if (token != null && token.isNotEmpty) {
        await StorageService().saveToken(token);
      }
      await StorageService().saveActivePhone(phone.trim());

      final userMap = data['data'] is Map ? Map<String, dynamic>.from(data['data']) : null;

      return {
        'success': isSuccess,
        'message': data['message'] ?? 'Profile updated successfully in MySQL DB!',
        'data': userMap ?? payload,
      };
    } on DioException catch (e) {
      debugPrint('DioException in updateProfile: ${e.message}');
      final responseData = e.response?.data;
      String errorMessage = 'Failed to update profile on server.';
      if (responseData is Map && responseData['message'] != null) {
        errorMessage = responseData['message'].toString();
      }
      return {
        'success': false,
        'statusCode': e.response?.statusCode ?? 500,
        'message': errorMessage,
        'error': errorMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString(), 'message': e.toString()};
    }
  }

  /// 7. Book Ride & Dispatch to Nearest Online Matching Driver within 5km
  /// Endpoint: POST /api/rides/book
  static Future<Map<String, dynamic>> bookRide(Map<String, dynamic> payload) async {
    try {
      final response = await safePost(
        ApiConstants.bookRide,
        data: payload,
      );
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } on DioException catch (e) {
      debugPrint('ApiService.bookRide Dio error: ${e.message}');
      if (e.response?.data is Map) {
        return Map<String, dynamic>.from(e.response!.data as Map);
      }
    } catch (e) {
      debugPrint('ApiService.bookRide error: $e');
    }
    return {'status': false, 'message': 'Unable to submit ride request.'};
  }

  /// 8. Poll Live Ride Status & Real-Time Driver Location
  /// Endpoint: GET /api/rides/{bookingId}/status
  static Future<Map<String, dynamic>?> getRideStatus(String bookingId) async {
    try {
      final response = await safeGet('${ApiConstants.rideStatusBase}/$bookingId/status');
      if (response.statusCode == 200 && response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } catch (e) {
      debugPrint('ApiService.getRideStatus note: $e');
    }
    return null;
  }

  /// 9. Cancel Active Ride
  /// Endpoint: POST /api/rides/{bookingId}/cancel
  static Future<bool> cancelRideRequest(String bookingId) async {
    try {
      final response = await dio.post('${ApiConstants.rideStatusBase}/$bookingId/cancel');
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('ApiService.cancelRideRequest note: $e');
      return false;
    }
  }

  /// 9a. Update Ride Payment Method (Cash or Online) in DB
  /// Endpoint: POST /api/rides/{bookingId}/payment
  static Future<bool> updateRidePayment(String bookingId, {required String paymentMethod}) async {
    try {
      final response = await safePost(
        '${ApiConstants.rideStatusBase}/$bookingId/payment',
        data: {'payment_method': paymentMethod},
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('ApiService.updateRidePayment note: $e');
      return false;
    }
  }

  /// 9b. Record / Store Booking History in MySQL Database (Normal or Rental Booking)
  /// Endpoint: POST /api/rides/record
  static Future<Map<String, dynamic>> recordBooking(Map<String, dynamic> payload) async {
    try {
      final response = await dio.post(
        ApiConstants.recordRide,
        data: payload,
      );
      if (response.statusCode == 200 && response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } catch (e) {
      debugPrint('ApiService.recordBooking note: $e');
    }
    return {'status': false, 'message': 'Failed to record booking in DB'};
  }

  /// 9c. Fetch User Ride & Booking History from MySQL Database
  /// Endpoint: GET /api/rides/history?phone=...
  static Future<List<Map<String, dynamic>>> getUserRideHistory(String phone) async {
    try {
      final response = await dio.get(
        ApiConstants.rideHistory,
        queryParameters: phone.isNotEmpty ? {'phone': phone} : null,
      );
      if (response.statusCode == 200 && response.data is Map && response.data['data'] is List) {
        return List<Map<String, dynamic>>.from(
          (response.data['data'] as List).whereType<Map<String, dynamic>>(),
        );
      }
    } catch (e) {
      debugPrint('ApiService.getUserRideHistory note: $e');
    }
    return [];
  }

  /// 10. Save User Location (Home or Work) in MySQL Database
  /// Endpoint: POST /api/user/save-location
  static Future<bool> saveUserLocation({
    required String phone,
    required String type,
    required String address,
    double? latitude,
    double? longitude,
  }) async {
    try {
      final response = await dio.post(
        '${ApiConstants.baseUrl}/user/save-location',
        data: {
          'phone': phone,
          'type': type,
          'address': address,
          'latitude': latitude,
          'longitude': longitude,
        },
      );
      return response.statusCode == 200 && response.data['status'] == true;
    } catch (e) {
      debugPrint('ApiService.saveUserLocation note: $e');
      return false;
    }
  }

  /// 11. Retrieve Saved User Locations (Home & Work) from Database
  /// Endpoint: GET /api/user/saved-locations?phone=...
  static Future<List<Map<String, dynamic>>> getSavedLocations(String phone) async {
    try {
      final response = await dio.get(
        '${ApiConstants.baseUrl}/user/saved-locations',
        queryParameters: {'phone': phone},
      );
      if (response.statusCode == 200 && response.data is Map && response.data['data'] is List) {
        return List<Map<String, dynamic>>.from(
          (response.data['data'] as List).whereType<Map<String, dynamic>>(),
        );
      }
    } catch (e) {
      debugPrint('ApiService.getSavedLocations note: $e');
    }
    return [];
  }

  /// 12. Fetch Active Promo Banners for Home Screen Carousel
  /// Endpoint: GET /api/banners
  static Future<List<Map<String, dynamic>>> getActiveBanners() async {
    try {
      final response = await dio.get('${ApiConstants.baseUrl}/banners');
      if (response.statusCode == 200 && response.data is Map && response.data['data'] is List) {
        return List<Map<String, dynamic>>.from(
          (response.data['data'] as List).whereType<Map<String, dynamic>>(),
        );
      }
    } catch (e) {
      debugPrint('ApiService.getActiveBanners note: $e');
    }
    return [];
  }

  /// 13. Fetch Live Fares & Car Rental Pricing from Database
  /// Endpoint: GET /api/fares
  static Future<Map<String, dynamic>> getLiveFares() async {
    try {
      final response = await dio.get('${ApiConstants.baseUrl}/fares');
      if (response.statusCode == 200 && response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } catch (e) {
      debugPrint('ApiService.getLiveFares note: $e');
    }
    return {};
  }
}
