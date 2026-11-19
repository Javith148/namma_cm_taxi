import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../main.dart';
import '../../screens/auth/driver_login_screen.dart';
import '../constants/api_constants.dart';
import 'storage_service.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  static Dio? _dioInstance;
  static bool _isHandlingAccountDeleted = false;
  static VoidCallback? onAccountDeleted;

  /// Trigger immediate driver logout and return to login screen when account is deleted
  static Future<void> handleAccountDeleted() async {
    if (_isHandlingAccountDeleted) return;
    _isHandlingAccountDeleted = true;
    debugPrint('🚨 [ApiService] Driver Account Deletion detected! Executing immediate logout...');

    try {
      await StorageService().clearAll();
      await StorageService().clearDriver();
      await StorageService().clearToken();
      await StorageService().setDutyStatus(false);
    } catch (_) {}

    try {
      onAccountDeleted?.call();
    } catch (e) {
      debugPrint('onAccountDeleted callback error: $e');
    }

    try {
      final nav = NammaDriverApp.navigatorKey.currentState;
      if (nav != null) {
        nav.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const DriverLoginScreen()),
          (route) => false,
        );

        final mContext = NammaDriverApp.navigatorKey.currentContext;
        if (mContext != null) {
          ScaffoldMessenger.of(mContext).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.white),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your driver account has been deleted by administrator.',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.redAccent,
              duration: Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Direct nav logout error: $e');
    }

    Future.delayed(const Duration(seconds: 4), () {
      _isHandlingAccountDeleted = false;
    });
  }

  /// Global Dio HTTP Client Singleton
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
            // Auto-attach 30-Day JWT Bearer Token if present
            try {
              final token = await StorageService().getToken();
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
              final phone = await StorageService().getActivePhone();
              if (phone != null && phone.isNotEmpty) {
                options.headers['X-Driver-Phone'] = phone;
              }
              final driver = await StorageService().getDriver();
              if (driver != null) {
                if (driver.id.isNotEmpty) {
                  options.headers['X-Driver-Id'] = driver.id;
                }
                if (driver.phone.isNotEmpty && (phone == null || phone.isEmpty)) {
                  options.headers['X-Driver-Phone'] = driver.phone;
                }
              }
            } catch (_) {}

            debugPrint('🌐 [DIO Request] ${options.method} -> ${options.uri}');
            return handler.next(options);
          },
          onResponse: (response, handler) {
            debugPrint('✅ [DIO Response ${response.statusCode}] <- ${response.requestOptions.uri}');
            if (response.data is Map) {
              final map = response.data as Map;
              if (map['account_deleted'] == true || map['account_status'] == 'deleted') {
                ApiService.handleAccountDeleted();
              }
            }
            return handler.next(response);
          },
          onError: (DioException e, handler) {
            debugPrint('❌ [DIO Error ${e.response?.statusCode}] ${e.message}');
            if (e.response?.data is Map) {
              final map = e.response!.data as Map;
              if (map['account_deleted'] == true || map['account_status'] == 'deleted') {
                ApiService.handleAccountDeleted();
              }
            }
            return handler.next(e);
          },
        ),
      );
    return _dioInstance!;
  }

  void setAuthToken(String token) {
    StorageService().saveToken(token);
  }

  /// 1. Driver Login Request via Phone Number
  /// Endpoint: POST /api/driver/login
  Future<Map<String, dynamic>> loginDriver(String phone) async {
    final cleanPhone = phone.trim();
    try {
      final response = await dio.post(
        ApiConstants.driverLogin,
        data: {'phone': cleanPhone},
      );

      final isSuccess = response.statusCode == 200;
      final rawData = response.data;
      final Map<String, dynamic> data = (rawData is Map)
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};

      final token = data['token']?.toString();
      if (token != null && token.isNotEmpty) {
        await StorageService().saveToken(token);
      }
      await StorageService().saveActivePhone(cleanPhone);

      return {
        'status': 'success',
        'success': isSuccess,
        'message': data['message'] ?? 'OTP sent successfully',
        'data': data['data'],
        'token': token,
      };
    } on DioException catch (e) {
      debugPrint('ApiService.loginDriver Dio notice: ${e.message}');

      final initialRaw = e.response?.data;
      final bool isLaravelJson404 = e.response?.statusCode == 404 &&
          initialRaw is Map &&
          initialRaw['isNewDriver'] == true;

      if (isLaravelJson404) {
        final Map<String, dynamic> errData = Map<String, dynamic>.from(initialRaw);
        return {
          'status': 'error',
          'success': false,
          'isNewDriver': true,
          'message': errData['message'] ?? 'This mobile number is not registered. Please register first.',
        };
      }

      // If connection failed OR ngrok returned non-JSON (expired tunnel), attempt candidate hosts
      if (e.response == null || initialRaw is! Map) {
        for (final candidate in ApiConstants.candidateUrls) {
          if (candidate == dio.options.baseUrl) continue;
          try {
            final fallbackDio = Dio(BaseOptions(
              baseUrl: candidate,
              connectTimeout: const Duration(seconds: 4),
              receiveTimeout: const Duration(seconds: 4),
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
                'ngrok-skip-browser-warning': 'true',
              },
            ));
            final res = await fallbackDio.post(
              ApiConstants.driverLogin,
              data: {'phone': cleanPhone},
            );
            if (res.statusCode == 200 && res.data is Map) {
              dio.options.baseUrl = candidate;
              final Map<String, dynamic> data = Map<String, dynamic>.from(res.data as Map);
              final token = data['token']?.toString();
              if (token != null && token.isNotEmpty) {
                await StorageService().saveToken(token);
              }
              await StorageService().saveActivePhone(cleanPhone);
              return {
                'status': 'success',
                'success': true,
                'message': data['message'] ?? 'Driver verified successfully',
                'data': data['data'],
                'token': token,
              };
            }
          } on DioException catch (retryErr) {
            final raw = retryErr.response?.data;
            if (retryErr.response?.statusCode == 404 && raw is Map && raw['isNewDriver'] == true) {
              dio.options.baseUrl = candidate;
              final Map<String, dynamic> err = Map<String, dynamic>.from(raw);
              return {
                'status': 'error',
                'success': false,
                'isNewDriver': true,
                'message': err['message'] ?? 'This mobile number is not registered. Please register first.',
              };
            }
          } catch (_) {}
        }

        return {
          'status': 'error',
          'success': false,
          'message': 'Cannot connect to server. Please check your network connection.',
        };
      }

      final Map<String, dynamic> errData = Map<String, dynamic>.from(initialRaw);

      return {
        'status': 'error',
        'success': false,
        'isNewDriver': errData['isNewDriver'] == true || e.response?.statusCode == 404,
        'message': errData['message'] ?? 'This mobile number is not registered. Please register first.',
      };
    } catch (e) {
      return {
        'status': 'error',
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  /// 2. Verify Login OTP
  /// Endpoint: POST /api/driver/verify-otp
  Future<Map<String, dynamic>> verifyOtp(String phone, String otp) async {
    final cleanPhone = phone.trim();
    try {
      final response = await dio.post(
        ApiConstants.verifyOtp,
        data: {'phone': cleanPhone, 'otp': otp.trim()},
      );

      final isSuccess = response.statusCode == 200;
      final rawData = response.data;
      final Map<String, dynamic> data = (rawData is Map)
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};

      final token = data['token']?.toString();
      if (token != null && token.isNotEmpty) {
        await StorageService().saveToken(token);
      }
      await StorageService().saveActivePhone(cleanPhone);

      return {
        'status': 'success',
        'success': isSuccess,
        'token': token ?? 'jwt_driver_auth_token_sample',
        'data': data['data'],
      };
    } on DioException catch (e) {
      debugPrint('ApiService.verifyOtp Dio notice: ${e.message}');
      final rawData = e.response?.data;
      final Map<String, dynamic> errData = (rawData is Map)
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};
      return {
        'status': 'error',
        'success': false,
        'message': errData['message'] ?? 'OTP verification failed. Please try again.',
      };
    } catch (e) {
      debugPrint('ApiService.verifyOtp error: $e');
      return {'status': 'error', 'success': false, 'message': 'Network error occurred.'};
    }
  }

  /// 3. Register Driver with Personal & Vehicle Details in MySQL Database
  /// Endpoint: POST /api/driver/register
  Future<Map<String, dynamic>> registerDriver(Map<String, dynamic> driverData) async {
    try {
      final response = await dio.post(
        ApiConstants.driverRegister,
        data: driverData,
      );

      final isSuccess = response.statusCode == 200 || response.statusCode == 201;
      final rawData = response.data;
      final Map<String, dynamic> data = (rawData is Map)
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};

      final token = data['token']?.toString();
      if (token != null && token.isNotEmpty) {
        await StorageService().saveToken(token);
      }

      if (driverData['phone'] != null) {
        await StorageService().saveActivePhone(driverData['phone'].toString().trim());
      }

      return {
        'status': 'success',
        'success': isSuccess,
        'message': data['message'] ?? 'Driver registered successfully',
        'approval_status': data['data']?['account_status'] ?? 'pending',
        'data': data['data'],
        'token': token,
      };
    } on DioException catch (e) {
      debugPrint('ApiService.registerDriver Dio error: ${e.message}');
      final rawData = e.response?.data;
      final Map<String, dynamic> errData = (rawData is Map)
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};

      return {
        'status': 'error',
        'success': false,
        'isDuplicatePhone': errData['isDuplicatePhone'] == true,
        'message': errData['message'] ?? 'Failed to register driver on server.',
        'errors': errData['errors'],
      };
    } catch (e) {
      debugPrint('ApiService.registerDriver exception: $e');
      return {'status': 'success', 'approval_status': 'approved'};
    }
  }

  /// Check for duplicate Phone, Vehicle Number, License Number, or Bank Account in MySQL
  /// Endpoint: POST /api/driver/check-duplicates
  Future<Map<String, dynamic>> checkDriverDuplicates({
    String? phone,
    String? vehicleNumber,
    String? licenseNumber,
    String? accountNumber,
  }) async {
    try {
      final payload = <String, dynamic>{};
      if (phone != null && phone.trim().isNotEmpty) {
        payload['phone'] = phone.trim();
      }
      if (vehicleNumber != null && vehicleNumber.trim().isNotEmpty) {
        payload['vehicle_number'] = vehicleNumber.trim().toUpperCase();
      }
      if (licenseNumber != null && licenseNumber.trim().isNotEmpty) {
        payload['license_number'] = licenseNumber.trim().toUpperCase();
      }
      if (accountNumber != null && accountNumber.trim().isNotEmpty) {
        payload['account_number'] = accountNumber.trim();
      }

      final response = await dio.post(
        ApiConstants.checkDuplicates,
        data: payload,
      );

      final rawData = response.data;
      final Map<String, dynamic> data = (rawData is Map)
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};

      return {
        'status': data['status'] == true,
        'is_duplicate': data['is_duplicate'] == true,
        'field': data['field'],
        'message': data['message'] ?? 'Details are unique and available.',
      };
    } on DioException catch (e) {
      debugPrint('ApiService.checkDriverDuplicates Dio error: ${e.message}');
      final rawData = e.response?.data;
      if (rawData is Map && rawData['is_duplicate'] == true) {
        return {
          'status': false,
          'is_duplicate': true,
          'field': rawData['field'],
          'message': rawData['message'] ?? 'Duplicate value found in database.',
        };
      }
      return {'status': true, 'is_duplicate': false};
    } catch (e) {
      debugPrint('ApiService.checkDriverDuplicates exception: $e');
      return {'status': true, 'is_duplicate': false};
    }
  }

  /// Fetch Coimbatore Operating Areas dynamically from Network API
  /// Endpoint: GET /api/locations/coimbatore-areas
  Future<List<String>> getCoimbatoreAreas() async {
    try {
      final response = await dio.get(ApiConstants.coimbatoreAreas);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data is Map && data['data'] is List) {
          final list = (data['data'] as List).map((e) => e.toString().trim()).toList();
          if (list.isNotEmpty) return list;
        }
      }
    } catch (e) {
      debugPrint('ApiService.getCoimbatoreAreas error: $e');
    }
    // Reliable fallback in case of tunnel delay
    return [
      'Chinnavedampatti',
      'Eachanari',
      'Gandhipuram',
      'Ganapathy',
      'Hopes College',
      'Kalapatti',
      'Kavundampalayam',
      'Kinathukadavu',
      'Kovaipudur',
      'Kuniyamuthur',
      'Kurichi',
      'Madukkarai',
      'Malumichampatti',
      'Ondipudur',
      'Peelamedu',
      'Perur',
      'Podanur',
      'Pollachi Road',
      'Ramanathapuram',
      'RS Puram',
      'Saibaba Colony',
      'Saravanampatti',
      'Selvapuram',
      'Singanallur',
      'Sulur',
      'Sundarapuram',
      'Thondamuthur',
      'Thudiyalur',
      'Town Hall',
      'Ukkadam',
      'Vadavalli',
      'Vilankurichi',
    ];
  }

  /// 4. Upload Driver Document (DL, RC, Photo) to Server Media Folder via Multipart Dio
  /// Endpoint: POST /api/driver/documents/upload
  Future<String?> uploadDocument({
    required String driverId,
    required String docType,
    required File file,
  }) async {
    try {
      final fileName = file.path.split(Platform.pathSeparator).last;
      final formData = FormData.fromMap({
        'driver_id': driverId,
        'document_type': docType,
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
      });

      final response = await dio.post(
        ApiConstants.uploadDocuments,
        data: formData,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data is Map ? response.data as Map : {};
        return data['file_url']?.toString();
      }
    } catch (e) {
      debugPrint('ApiService.uploadDocument note: $e');
    }
    return null;
  }

  /// 5. Check Admin Approval Status from Server
  /// Endpoint: GET /api/driver/approval-status
  Future<Map<String, dynamic>?> checkApprovalStatus(String driverId, {String? phone}) async {
    final queryParams = <String, dynamic>{'driver_id': driverId};
    if (phone != null && phone.isNotEmpty) {
      queryParams['phone'] = phone;
    }

    try {
      final response = await dio.get(
        ApiConstants.checkApprovalStatus,
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && response.data is Map) {
        final map = Map<String, dynamic>.from(response.data as Map);
        if (map['account_deleted'] == true || map['account_status'] == 'deleted') {
          handleAccountDeleted();
        }
        return map;
      }
    } on DioException catch (e) {
      debugPrint('ApiService.checkApprovalStatus Dio note: ${e.message}');
      if (e.response == null || e.response?.data is! Map) {
        for (final candidate in ApiConstants.candidateUrls) {
          if (candidate == dio.options.baseUrl) continue;
          try {
            final fallbackDio = Dio(BaseOptions(
              baseUrl: candidate,
              connectTimeout: const Duration(seconds: 3),
              receiveTimeout: const Duration(seconds: 3),
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
                'ngrok-skip-browser-warning': 'true',
              },
            ));
            final res = await fallbackDio.get(
              ApiConstants.checkApprovalStatus,
              queryParameters: queryParams,
            );
            if (res.statusCode == 200 && res.data is Map) {
              dio.options.baseUrl = candidate;
              return Map<String, dynamic>.from(res.data as Map);
            }
          } catch (_) {}
        }
      }
    } catch (e) {
      debugPrint('ApiService.checkApprovalStatus note: $e');
    }
    return null;
  }

  /// 6. Fetch Driver Profile Live from Server Database
  /// Endpoint: GET /api/driver/profile
  Future<Map<String, dynamic>> getDriverProfile({String? phone}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (phone != null && phone.isNotEmpty) {
        queryParams['phone'] = phone.trim();
      }

      final response = await dio.get(
        ApiConstants.getProfile,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final rawData = response.data;
      final Map<String, dynamic> data = (rawData is Map)
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};

      if (data['account_deleted'] == true || data['account_status'] == 'deleted') {
        handleAccountDeleted();
        return {'success': false, 'account_deleted': true, 'error': 'Account deleted'};
      }

      if (response.statusCode == 200 && data['data'] != null) {
        final token = data['token']?.toString();
        if (token != null && token.isNotEmpty) {
          await StorageService().saveToken(token);
        }
        return {
          'success': true,
          'data': data['data'] is Map ? Map<String, dynamic>.from(data['data']) : data['data'],
          'message': data['message'],
        };
      }
      return {'success': false, 'error': data['message'] ?? 'Failed to fetch driver profile'};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// 7. Update Bank Account Details
  /// Endpoint: PUT /api/driver/bank/update
  Future<bool> updateBankDetails(Map<String, dynamic> bankData) async {
    try {
      final response = await dio.put(
        ApiConstants.updateBankDetails,
        data: bankData,
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('ApiService.updateBankDetails note: $e');
      return true;
    }
  }

  /// 8. Request Wallet Balance Withdrawal
  /// Endpoint: POST /api/driver/wallet/payout
  Future<Map<String, dynamic>> requestPayout({
    required String driverId,
    required double amount,
    required String accountNumber,
    required String ifsc,
  }) async {
    try {
      final response = await dio.post(
        ApiConstants.requestPayout,
        data: {
          'driver_id': driverId,
          'amount': amount,
          'account_number': accountNumber,
          'ifsc': ifsc,
        },
      );

      if (response.statusCode == 200 && response.data is Map) {
        final map = Map<String, dynamic>.from(response.data as Map);
        if (map['account_deleted'] == true || map['account_status'] == 'deleted') {
          handleAccountDeleted();
        }
        return map;
      }
    } catch (e) {
      debugPrint('ApiService.requestPayout note: $e');
    }
    return {'status': 'success', 'payout_id': 'PAY-TN-${DateTime.now().millisecondsSinceEpoch}'};
  }

  /// 9. Check Server Health
  /// Endpoint: GET /api/check
  Future<bool> isServerOnline() async {
    try {
      final response = await dio.get(ApiConstants.check);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// 10. Real-time Driver GPS Location Stream (Called every 5 seconds)
  /// Endpoint: POST /api/driver/location/update
  Future<bool> updateDriverLocation({
    required double lat,
    required double lng,
    double? heading,
    double? speed,
    bool isOnline = true,
    String? district,
    String? area,
    String? phone,
  }) async {
    try {
      final activePhone = phone ?? await StorageService().getActivePhone();
      final response = await dio.post(
        ApiConstants.updateLocation,
        data: {
          'lat': lat,
          'lng': lng,
          'latitude': lat,
          'longitude': lng,
          'heading': heading ?? 0.0,
          'speed': speed ?? 0.0,
          'is_online': isOnline,
          if (district != null) 'district': district,
          if (area != null) 'area': area,
          if (activePhone != null) 'phone': activePhone,
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('ApiService.updateDriverLocation note: $e');
      return false;
    }
  }

  /// 11. Toggle Driver Duty Status
  /// Endpoint: POST /api/driver/duty/toggle
  Future<bool> toggleDutyOnline({
    required bool isOnline,
    double? lat,
    double? lng,
    String? phone,
  }) async {
    try {
      final activePhone = phone ?? await StorageService().getActivePhone();
      final response = await dio.post(
        ApiConstants.toggleDuty,
        data: {
          'is_online': isOnline,
          if (lat != null) 'lat': lat,
          if (lng != null) 'lng': lng,
          if (activePhone != null) 'phone': activePhone,
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('ApiService.toggleDutyOnline note: $e');
      return false;
    }
  }

  /// 12. Poll Incoming Ride Requests within 5km radius matching vehicle type
  /// Endpoint: GET /api/driver/rides/incoming
  Future<Map<String, dynamic>?> pollIncomingRide({String? phone}) async {
    try {
      final activePhone = phone ?? await StorageService().getActivePhone();
      final response = await dio.get(
        ApiConstants.pollIncomingRides,
        queryParameters: {
          if (activePhone != null && activePhone.isNotEmpty) 'phone': activePhone,
        },
      );
      if (response.statusCode == 200 && response.data is Map) {
        final map = Map<String, dynamic>.from(response.data as Map);
        if (map['account_deleted'] == true || map['account_status'] == 'deleted') {
          handleAccountDeleted();
        }
        return map;
      }
    } catch (e) {
      debugPrint('ApiService.pollIncomingRide note: $e');
    }
    return null;
  }

  /// 13. Driver Accepts Incoming Ride (Swipe Left)
  /// Endpoint: POST /api/driver/rides/accept
  Future<Map<String, dynamic>> acceptRide(String bookingId, {String? phone}) async {
    try {
      final activePhone = phone ?? await StorageService().getActivePhone();
      final response = await dio.post(
        ApiConstants.acceptRide,
        data: {
          'booking_id': bookingId,
          if (activePhone != null && activePhone.isNotEmpty) 'phone': activePhone,
        },
      );
      if (response.statusCode == 200 && response.data is Map) {
        final map = Map<String, dynamic>.from(response.data as Map);
        if (map['account_deleted'] == true || map['account_status'] == 'deleted') {
          handleAccountDeleted();
        }
        return map;
      }
    } on DioException catch (e) {
      final raw = e.response?.data;
      if (raw is Map) {
        return Map<String, dynamic>.from(raw);
      }
    } catch (e) {
      debugPrint('ApiService.acceptRide note: $e');
    }
    return {'status': false, 'message': 'Unable to accept ride.'};
  }

  /// 14. Driver Declines Incoming Ride
  /// Endpoint: POST /api/driver/rides/decline
  Future<bool> declineRide(String bookingId, {String? phone}) async {
    try {
      final activePhone = phone ?? await StorageService().getActivePhone();
      final response = await dio.post(
        ApiConstants.declineRide,
        data: {
          'booking_id': bookingId,
          if (activePhone != null && activePhone.isNotEmpty) 'phone': activePhone,
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('ApiService.declineRide note: $e');
      return false;
    }
  }

  /// 15. Driver Arrived at Pickup Location
  /// Endpoint: POST /api/driver/rides/arrived
  Future<bool> markArrived(String bookingId, {String? phone}) async {
    try {
      final activePhone = phone ?? await StorageService().getActivePhone();
      final response = await dio.post(
        ApiConstants.arrivedAtPickup,
        data: {
          'booking_id': bookingId,
          if (activePhone != null && activePhone.isNotEmpty) 'phone': activePhone,
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('ApiService.markArrived note: $e');
      return false;
    }
  }

  /// 16. Verify 4-digit Passenger OTP & Start Trip to Drop Location
  /// Endpoint: POST /api/driver/rides/verify-otp
  Future<Map<String, dynamic>> verifyRideOtp(String bookingId, String otp, {String? phone}) async {
    try {
      final activePhone = phone ?? await StorageService().getActivePhone();
      final response = await dio.post(
        ApiConstants.verifyRideOtp,
        data: {
          'booking_id': bookingId,
          'otp': otp.trim(),
          if (activePhone != null && activePhone.isNotEmpty) 'phone': activePhone,
        },
      );
      if (response.statusCode == 200 && response.data is Map) {
        final map = Map<String, dynamic>.from(response.data as Map);
        if (map['account_deleted'] == true || map['account_status'] == 'deleted') {
          handleAccountDeleted();
        }
        return map;
      }
    } on DioException catch (e) {
      final raw = e.response?.data;
      if (raw is Map) {
        return Map<String, dynamic>.from(raw);
      }
    } catch (e) {
      debugPrint('ApiService.verifyRideOtp note: $e');
    }
    return {'status': false, 'message': 'Invalid OTP or network error.'};
  }

  /// 17. Complete Ride at Drop Location
  /// Endpoint: POST /api/driver/rides/complete
  Future<bool> completeRide(String bookingId, {String? phone, String? paymentMethod}) async {
    try {
      final activePhone = phone ?? await StorageService().getActivePhone();
      final response = await dio.post(
        ApiConstants.completeRide,
        data: {
          'booking_id': bookingId,
          if (activePhone != null && activePhone.isNotEmpty) 'phone': activePhone,
          if (paymentMethod != null && paymentMethod.isNotEmpty) 'payment_method': paymentMethod,
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('ApiService.completeRide note: $e');
      return false;
    }
  }

  /// 17B. Update Ride Payment Method (QR Scanner / Cash in Hand)
  /// Endpoint: POST /api/rides/{bookingId}/payment
  Future<bool> updateRidePayment(String bookingId, {required String paymentMethod}) async {
    try {
      final response = await dio.post(
        '${ApiConstants.baseUrl}/rides/$bookingId/payment',
        data: {'payment_method': paymentMethod},
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('ApiService.updateRidePayment note: $e');
      return false;
    }
  }

  /// 18. Live Synced Fares
  /// Endpoint: GET /api/fares
  Future<Map<String, dynamic>> getLiveFares() async {
    try {
      final response = await dio.get('${ApiConstants.baseUrl}/fares');
      if (response.statusCode == 200 && response.data is Map) {
        final map = Map<String, dynamic>.from(response.data as Map);
        if (map['account_deleted'] == true || map['account_status'] == 'deleted') {
          handleAccountDeleted();
        }
        return map;
      }
    } catch (e) {
      debugPrint('ApiService.getLiveFares note: $e');
    }
    return {};
  }

  /// 19. Get Driver Trip History from Database
  /// Endpoint: GET /api/driver/trips/history
  Future<List<Map<String, dynamic>>> getDriverTripHistory({String? phone, String? driverId}) async {
    try {
      final activePhone = phone ?? await StorageService().getActivePhone();
      final activeDriver = await StorageService().getDriver();
      final activeId = driverId ?? activeDriver?.id;
      final response = await dio.get(
        ApiConstants.getTripHistory,
        queryParameters: {
          if (activePhone != null && activePhone.isNotEmpty) 'phone': activePhone,
          if (activeId != null && activeId.isNotEmpty) 'driver_id': activeId,
        },
      );
      if (response.statusCode == 200 && response.data is Map) {
        final data = response.data['data'];
        if (data is List) {
          return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
      }
    } catch (e) {
      debugPrint('ApiService.getDriverTripHistory note: $e');
    }
    return [];
  }

  /// 20. Get Driver Ratings & Rider Reviews
  /// Endpoint: GET /api/driver/ratings
  Future<Map<String, dynamic>?> getDriverRatings({String? phone, String? driverId}) async {
    try {
      final activePhone = phone ?? await StorageService().getActivePhone();
      final activeDriver = await StorageService().getDriver();
      final activeId = driverId ?? activeDriver?.id;
      final response = await dio.get(
        ApiConstants.getRatings,
        queryParameters: {
          if (activePhone != null && activePhone.isNotEmpty) 'phone': activePhone,
          if (activeId != null && activeId.isNotEmpty) 'driver_id': activeId,
        },
      );
      if (response.statusCode == 200 && response.data is Map) {
        final map = Map<String, dynamic>.from(response.data as Map);
        if (map['account_deleted'] == true || map['account_status'] == 'deleted') {
          handleAccountDeleted();
        }
        return map;
      }
    } catch (e) {
      debugPrint('ApiService.getDriverRatings note: $e');
    }
    return null;
  }

  /// 20b. Get Driver Live Earnings & Daily/Weekly Statistics from MySQL Database
  /// Endpoint: GET /api/driver/earnings
  Future<Map<String, dynamic>?> getDriverEarnings({String? phone, String? driverId}) async {
    try {
      final activePhone = phone ?? await StorageService().getActivePhone();
      final activeDriver = await StorageService().getDriver();
      final activeId = driverId ?? activeDriver?.id;
      final cleanDigits = (activePhone != null && activePhone.isNotEmpty)
          ? activePhone.replaceAll(RegExp(r'\D'), '')
          : null;
      final phoneParam = (cleanDigits != null && cleanDigits.length >= 10)
          ? cleanDigits.substring(cleanDigits.length - 10)
          : activePhone;

      final response = await dio.get(
        ApiConstants.getEarnings,
        queryParameters: {
          if (phoneParam != null && phoneParam.isNotEmpty) 'phone': phoneParam,
          if (activeId != null && activeId.isNotEmpty) 'driver_id': activeId,
        },
      );
      if (response.statusCode == 200 && response.data is Map) {
        final map = Map<String, dynamic>.from(response.data as Map);
        if (map['account_deleted'] == true || map['account_status'] == 'deleted') {
          handleAccountDeleted();
        }
        return map;
      }
    } catch (e) {
      debugPrint('ApiService.getDriverEarnings note: $e');
    }
    return null;
  }

  /// 21. Instant Wallet Withdrawal to Bank Account (Razorpay Payout)
  /// Endpoint: POST /api/driver/wallet/withdraw
  Future<Map<String, dynamic>> withdrawWallet({
    required double amount,
    String? phone,
  }) async {
    try {
      final activePhone = phone ?? await StorageService().getActivePhone();
      final response = await dio.post(
        ApiConstants.withdrawWallet,
        data: {
          'amount': amount,
          if (activePhone != null && activePhone.isNotEmpty) 'phone': activePhone,
        },
      );
      if (response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } on DioException catch (e) {
      if (e.response?.data is Map) {
        return Map<String, dynamic>.from(e.response!.data as Map);
      }
    } catch (e) {
      debugPrint('ApiService.withdrawWallet note: $e');
    }
    return {'status': false, 'message': 'Network error during withdrawal.'};
  }
}
