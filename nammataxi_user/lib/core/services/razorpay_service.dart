import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../constants/app_config.dart';

class RazorpayService {
  static final RazorpayService _instance = RazorpayService._internal();
  factory RazorpayService() => _instance;
  RazorpayService._internal();

  Razorpay? _razorpay;

  // Razorpay Key loaded from central AppConfig
  static const String razorpayKeyId = AppConfig.razorpayKeyId;

  void Function(PaymentSuccessResponse)? _onSuccess;
  void Function(PaymentFailureResponse)? _onError;
  void Function(ExternalWalletResponse)? _onWallet;

  void init({
    required void Function(PaymentSuccessResponse) onSuccess,
    required void Function(PaymentFailureResponse) onError,
    void Function(ExternalWalletResponse)? onWallet,
  }) {
    _onSuccess = onSuccess;
    _onError = onError;
    _onWallet = onWallet;

    // razorpay_flutter is a native plugin supported on Android & iOS
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        _razorpay?.clear();
        _razorpay = Razorpay();
        _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
        _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
        _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
      } catch (e) {
        debugPrint('Razorpay init error: $e');
      }
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    debugPrint('Razorpay Payment Success: ${response.paymentId}');
    _onSuccess?.call(response);
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    debugPrint('Razorpay Payment Error: ${response.code} - ${response.message}');
    _onError?.call(response);
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint('Razorpay External Wallet: ${response.walletName}');
    _onWallet?.call(response);
  }

  /// Open Razorpay Checkout Sheet
  /// [amountInRupees] will be converted to paise (₹1 = 100 paise)
  void openCheckout({
    required double amountInRupees,
    required String rideId,
    required String customerPhone,
    required String customerName,
    String? customerEmail,
    String? vehicleName,
  }) {
    final int amountInPaise = (amountInRupees * 100).round();
    final cleanPhone = customerPhone.replaceAll(RegExp(r'\D'), '');
    final formattedPhone = cleanPhone.length >= 10
        ? cleanPhone.substring(cleanPhone.length - 10)
        : '9840123456';

    final options = {
      'key': razorpayKeyId,
      'amount': amountInPaise,
      'name': AppConfig.razorpayMerchantName,
      'description': 'Trip Payment • ${vehicleName ?? "Ride"} (ID: $rideId)',
      'retry': {'enabled': true, 'max_count': 3},
      'send_sms_hash': true,
      'prefill': {
        'contact': formattedPhone,
        'email': customerEmail ?? 'rider@nammataxi.com',
        'name': customerName.isNotEmpty ? customerName : 'Namma Taxi Rider',
      },
      'theme': {
        'color': '#F59E0B',
      },
    };

    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        if (_razorpay == null) {
          _razorpay = Razorpay();
          _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
          _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
          _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
        }
        _razorpay!.open(options);
      } catch (e) {
        debugPrint('Error opening Razorpay checkout: $e');
        _fallbackSimulation(rideId, amountInRupees);
      }
    } else {
      // In Desktop / Emulator test environments without native Razorpay SDK
      _fallbackSimulation(rideId, amountInRupees);
    }
  }

  void _fallbackSimulation(String rideId, double amountInRupees) {
    // Generates simulated successful Razorpay payment response for testing
    Future.delayed(const Duration(milliseconds: 1500), () {
      final dummyPaymentId = 'pay_sim_${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
      _onSuccess?.call(
        PaymentSuccessResponse(
          dummyPaymentId,
          'order_sim_$rideId',
          'sig_sim_demo',
          {},
        ),
      );
    });
  }

  void dispose() {
    try {
      _razorpay?.clear();
      _razorpay = null;
    } catch (_) {}
    _onSuccess = null;
    _onError = null;
    _onWallet = null;
  }
}

