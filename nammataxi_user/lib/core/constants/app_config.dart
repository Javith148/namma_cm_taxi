// ============================================================================
// 🚕 NAMMA TAXI - MASTER CENTRAL CONFIGURATION FILE
// ============================================================================
// நீங்கள் ஃபோன் நம்பர் அல்லது API Key-ஐ மாற்ற விரும்பினால், 
// இந்த ஒரே ஒரு ஃபைலில் மட்டும் மாற்றினால் போதும்!
// ஆப்பின் எல்லா இடங்களிலும் தானாகவே மாறிவிடும்.
// ============================================================================

class AppConfig {
  // Private constructor to prevent instantiation
  AppConfig._();

  // --------------------------------------------------------------------------
  // 1. HELPLINE, SOS & WHATSAPP NUMBERS
  // --------------------------------------------------------------------------

  /// Emergency SOS & 24/7 Helpline Phone Number
  /// (UI-ல் இந்த எண் தெரியாது; பட்டனைத் தட்டினால் பின்னணியில் இந்த எண்ணுக்கு கால் செல்லும்)
  static const String helplinePhone = '9677987432';

  /// Official WhatsApp Customer Support Number (Without Country Code)
  /// (வாட்ஸ்அப் பட்டனைத் தட்டினால் இந்த எண்ணுடன் சாட் துவங்கும்)
  static const String whatsappPhone = '9677987432';

  /// Country Calling Code for India
  static const String countryCode = '+91';

  /// Customer Support Email
  static const String supportEmail = 'support@nammataxi.app';

  // --------------------------------------------------------------------------
  // 2. OPENROUTER AI CHATBOT CONFIGURATION
  // --------------------------------------------------------------------------

  /// OpenRouter API Key for 24/7 AI Customer Support Chatbot
  static const String openRouterApiKey =
      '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';

  /// OpenRouter Chat Completions Endpoint
  static const String openRouterEndpoint =
      'https://openrouter.ai/api/v1/chat/completions';

  /// Primary AI Model (Fast, conversational, free)
  static const String aiPrimaryModel = 'nvidia/nemotron-3.5-lightning:free';

  /// Backup AI Models (Used automatically if primary model is busy)
  static const List<String> aiFallbackModels = [
    'liquid/lfm-2.5-2.6b:free',
    'recursive/flint-v1.0:free',
  ];

  // --------------------------------------------------------------------------
  // 3. PAYMENT GATEWAY (RAZORPAY)
  // --------------------------------------------------------------------------

  /// Razorpay Key ID
  /// Test Mode: 'rzp_test_...' | Live Mode: 'rzp_live_...'
  static const String razorpayKeyId = 'rzp_test_1DP5mmOlF5G5ag';

  /// Merchant Name shown in Razorpay Payment Sheet
  static const String razorpayMerchantName = 'Namma Taxi Tamil Nadu';

  // --------------------------------------------------------------------------
  // 4. MAPS & LOCATION CONFIGURATION
  // --------------------------------------------------------------------------

  /// Google Maps Platform Web/HTTP API Key
  static const String googleMapsApiKey =
      'AIzaSyDemoMapsPlatformKeyForNammaTaxiApp';

  /// Default Operating City (Coimbatore)
  static const String defaultCity = 'Coimbatore';
  static const double defaultLatitude = 11.0168;
  static const double defaultLongitude = 76.9558;
}
