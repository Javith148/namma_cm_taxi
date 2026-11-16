import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class SimVerificationResult {
  final bool isMatched;
  final String? errorMessage;
  final List<String> deviceNumbers;

  SimVerificationResult({
    required this.isMatched,
    this.errorMessage,
    this.deviceNumbers = const [],
  });
}

class SimVerificationService {
  static const MethodChannel _channel =
      MethodChannel('com.example.nammataxi_user/sim_verification');

  /// Normalizes a phone string to its last 10 digits (removes country codes, +91, 0, spaces, etc.)
  static String normalizeTo10Digits(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) {
      return digits.substring(digits.length - 10);
    }
    return digits;
  }

  /// Retrieves all detected phone numbers from device SIM slots
  static Future<List<String>> getDevicePhoneNumbers() async {
    try {
      final List<dynamic>? result =
          await _channel.invokeMethod<List<dynamic>>('getDevicePhoneNumbers');
      if (result == null) return [];
      return result
          .map((e) => e.toString().trim())
          .where((num) => num.isNotEmpty)
          .toList();
    } on PlatformException catch (e) {
      debugPrint('⚠️ [SimVerificationService] PlatformException: ${e.code} - ${e.message}');
      if (e.code == 'PERMISSION_DENIED') {
        rethrow;
      }
      return [];
    } catch (e) {
      debugPrint('⚠️ [SimVerificationService] Error: $e');
      return [];
    }
  }

  /// Verifies whether the [enteredPhone] belongs to a SIM card currently inside this device.
  static Future<SimVerificationResult> verifyPhoneNumber(
    String enteredPhone, {
    bool isTamil = false,
  }) async {
    final cleanInput = normalizeTo10Digits(enteredPhone);

    if (cleanInput.length < 10) {
      return SimVerificationResult(
        isMatched: false,
        errorMessage: isTamil
            ? 'சரியான 10 இலக்க மொபைல் எண்ணை உள்ளிடவும்.'
            : 'Please enter a valid 10-digit mobile number.',
      );
    }

    List<String> deviceNumbers = [];
    try {
      deviceNumbers = await getDevicePhoneNumbers();
    } on PlatformException catch (e) {
      if (e.code == 'PERMISSION_DENIED') {
        return SimVerificationResult(
          isMatched: false,
          errorMessage: isTamil
              ? 'சிம் கார்டு எண்ணை சரிபார்க்க Phone அனுமதி (Read Phone State) தேவை! தயவுசெய்து அனுமதியை வழங்கவும்.'
              : 'Phone permission is required to verify device SIM card. Please allow permission.',
        );
      }
    } catch (e) {
      debugPrint('⚠️ [SimVerificationService] verify error: $e');
    }

    debugPrint('📱 [SimVerificationService] Device SIM numbers detected: $deviceNumbers');
    debugPrint('📱 [SimVerificationService] Checking against entered: $cleanInput');

    if (deviceNumbers.isEmpty) {
      return SimVerificationResult(
        isMatched: false,
        errorMessage: isTamil
            ? 'இந்த போனில் சிம் கார்டு எண் கண்டறியப்படவில்லை! சிம் உள்ள போனில் முயற்சிக்கவும்.'
            : 'No active SIM card number detected on this device. Please use a device with an active SIM.',
      );
    }

    // Compare last 10 digits
    final isMatch = deviceNumbers.any((dNum) {
      final cleanDevice = normalizeTo10Digits(dNum);
      return cleanDevice == cleanInput;
    });

    if (isMatch) {
      return SimVerificationResult(
        isMatched: true,
        deviceNumbers: deviceNumbers,
      );
    }

    // Mismatch - SIM card in this phone doesn't match the entered number!
    return SimVerificationResult(
      isMatched: false,
      deviceNumbers: deviceNumbers,
      errorMessage: isTamil
          ? 'இந்த மொபைல் எண் ($enteredPhone) உங்கள் போனில் உள்ள சிம் கார்டுடன் பொருந்தவில்லை! உங்கள் போனில் உள்ள சிம் கார்டு எண்ணை மட்டுமே பயன்படுத்த முடியும்.'
          : 'The entered number ($enteredPhone) does not match the SIM card in this device. Please enter the number from this phone.',
    );
  }
}
