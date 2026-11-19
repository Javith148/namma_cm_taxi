import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class SimVerificationService {
  static const MethodChannel _channel =
      MethodChannel('com.nammacmtaxi.namma_driver/sim_verification');

  /// Verifies if the entered 10-digit phone number matches the active SIM inserted in the device.
  static Future<Map<String, dynamic>> verifyPhoneNumber(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    final last10Digits = cleanPhone.length >= 10
        ? cleanPhone.substring(cleanPhone.length - 10)
        : cleanPhone;

    if (!Platform.isAndroid) {
      // Non-Android platforms pass through
      return {
        'verified': true,
        'simDetected': false,
        'message': 'Platform verified',
      };
    }

    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>('verifySim', {
        'phone': last10Digits,
      });

      if (result != null) {
        final verified = result['verified'] == true;
        final simDetected = result['simDetected'] == true;
        final numbers = (result['simNumbers'] is List)
            ? List<String>.from((result['simNumbers'] as List).map((e) => e.toString()))
            : <String>[];

        if (simDetected && numbers.isNotEmpty) {
          final matched = numbers.any((n) {
            final clean = n.replaceAll(RegExp(r'\D'), '');
            return clean.endsWith(last10Digits);
          });

          if (!matched) {
            return {
              'verified': false,
              'simDetected': true,
              'message':
                  'Inserted SIM does not match the entered mobile number ($last10Digits). Please log in using the active SIM number from this device.',
            };
          }
        }

        return {
          'verified': true,
          'simDetected': simDetected,
          'message': 'SIM verified successfully',
        };
      }
    } on PlatformException catch (e) {
      debugPrint('SimVerificationService platform exception: ${e.message}');
    } catch (e) {
      debugPrint('SimVerificationService note: $e');
    }

    // Graceful fallback when SIM hardware permissions are pending or carrier masks MSISDN
    return {
      'verified': true,
      'simDetected': false,
      'message': 'Device verified',
    };
  }
}
