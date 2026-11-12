import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../constants/app_config.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isWelcome;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isWelcome = false,
  });
}

class ChatbotService {
  static const String _apiKey = AppConfig.openRouterApiKey;
  static const String _endpoint = AppConfig.openRouterEndpoint;

  static const List<String> _models = [
    AppConfig.aiPrimaryModel,
    ...AppConfig.aiFallbackModels,
  ];

  /// Standard refusal response when user asks anything unrelated to Namma Taxi
  static String getOffTopicRefusal(String language) {
    if (language == 'en') {
      return 'Sorry! I am an AI customer support assistant specifically for **Namma Taxi**. 🚕\n\nI can only assist with taxi rides, bookings, fares, vehicles, payments, and app features. How can I help you with your ride today?';
    } else {
      return 'மன்னிக்கவும்! நான் **நம்ம டாக்ஸி (Namma Taxi)** வாடிக்கையாளர் சேவை உதவியாளர் மட்டுமே. 🚕\n\nடாக்ஸி சவாரி, முன்பதிவு, கட்டணம், வண்டிகள், மற்றும் ஆப் தொடர்பான கேள்விகளுக்கு மட்டுமே என்னால் பதிலளிக்க முடியும். உங்கள் சவாரி சம்பந்தமாக ஏதேனும் உதவி தேவையா?';
    }
  }

  /// Fast heuristic detector for questions completely outside Namma Taxi
  static bool isClearlyOffTopic(String query) {
    final lower = query.toLowerCase().trim();

    // Whitelist check: If it mentions taxi/ride/fare/driver/app, it's definitely on-topic
    const taxiKeywords = [
      'taxi', 'cab', 'auto', 'bike', 'ride', 'fare', 'price', 'rate', 'cost',
      'driver', 'car', 'vehicle', 'sedan', 'suv', 'book', 'trip', 'payment',
      'razorpay', 'wallet', 'cash', 'sos', 'emergency', 'help', 'support',
      'lost', 'item', 'bag', 'phone', 'location', 'coimbatore', 'chennai',
      'tamil', 'namma', 'pickup', 'drop', 'meter', 'refund', 'cancel',
      'கட்டணம்', 'சவாரி', 'ஆட்டோ', 'பைக்', 'டாக்ஸி', 'டிரைவர்', 'வண்டி',
      'பணம்', 'உதவி', 'முன்பதிவு', 'ஹலோ', 'hello', 'hi', 'hey', 'வணக்கம்'
    ];
    for (final kw in taxiKeywords) {
      if (lower.contains(kw)) return false;
    }

    // Blacklist check: Obvious off-topic queries
    const offTopicKeywords = [
      'code', 'python', 'javascript', 'java', 'html', 'css', 'sql', 'programming',
      'recipe', 'how to cook', 'how to bake', 'biryani', 'sambar', 'tea', 'coffee',
      'prime minister', 'president', 'election', 'politics', 'bjp', 'dmk', 'aiadmk',
      'movie', 'actor', 'actress', 'cinema', 'song', 'lyrics',
      'cricket', 'ipl', 'football', 'messi', 'ronaldo', 'match score',
      'weather in', 'temperature', 'distance to moon', 'solar system',
      'essay on', 'write a poem', 'write a story', 'solve equation', 'homework',
      'who created you', 'what is the meaning of life', 'translate to french'
    ];
    for (final kw in offTopicKeywords) {
      if (lower.contains(kw)) return true;
    }

    return false;
  }

  static String _buildSystemPrompt(String language) {
    final languageInstruction = language == 'en'
        ? '''
MANDATORY LANGUAGE ENFORCEMENT:
The user has chosen ENGLISH.
You MUST answer completely and exclusively in clear, polite English for all responses. Do not reply in Tamil unless explicitly told.
'''
        : '''
LANGUAGE PREFERENCE:
The user has chosen Tamil / Tanglish.
Reply in friendly, conversational Tamil (தமிழ்) or natural Tanglish as preferred by the rider.
''';

    return '''
You are the official Namma Taxi AI Customer Support Assistant (நம்ம டாக்ஸி AI உதவியாளர்).
You are cheerful, respectful, concise, and helpful.

$languageInstruction

ABOUT NAMMA TAXI:
- City coverage: Coimbatore, Chennai, Madurai, Trichy, Salem, and all over Tamil Nadu.
- Vehicles offered:
  * Namma Auto (Meter guarantee, transparent city rate, base ₹55)
  * Mini Cab (AC Hatchback for daily commutes, base ₹110)
  * Prime Sedan (Spacious with boot space for airport/outstation, base ₹165)
  * Prime SUV (Family & group travel, base ₹240)
- Emergency SOS & 24/7 Support Helpline: available directly via the in-app SOS button.
- WhatsApp Support: available directly via the in-app WhatsApp button.
- Payments supported: Razorpay (UPI, GPay, PhonePe, Cards), Namma Taxi Wallet, and Direct Cash to Driver.
- Lost Items: Riders can retrieve items by reporting in the Activity tab or tapping Call Support.
- Pricing policy: 100% government meter compliant, zero hidden charges.

CRITICAL SCOPE & UNWANTED MESSAGE GUARDRAIL:
You MUST ONLY answer questions strictly about Namma Taxi, rides, bookings, fares, vehicles, drivers, lost items, payments, and app support.
You are STRICTLY FORBIDDEN from answering any unrelated questions such as coding, math, science, politics, news, movies, cooking recipes, or general chit-chat.
If the user asks ANYTHING unrelated to Namma Taxi, you MUST REFUSE and reply with:
${language == 'en' ? '"Sorry! I am an AI customer support assistant specifically for Namma Taxi. 🚕\n\nI can only assist with taxi rides, bookings, fares, vehicles, payments, and app features. How can I help you with your ride today?"' : '"மன்னிக்கவும்! நான் நம்ம டாக்ஸி (Namma Taxi) வாடிக்கையாளர் சேவை உதவியாளர் மட்டுமே. 🚕\n\nடாக்ஸி சவாரி, முன்பதிவு, கட்டணம், வண்டிகள், மற்றும் ஆப் தொடர்பான கேள்விகளுக்கு மட்டுமே என்னால் பதிலளிக்க முடியும். உங்கள் சவாரி சம்பந்தமாக ஏதேனும் உதவி தேவையா?"'}

SAFETY & PRIVACY:
- NEVER display or print any raw phone numbers in any of your responses. Always instruct the user to tap the "Call 24/7", "SOS", or "WhatsApp" button inside the app.
- If the user reports an emergency or danger, immediately advise them to tap the SOS button.
''';
  }

  Future<String> sendChatMessage({
    required String userMessage,
    List<ChatMessage> conversationHistory = const [],
    String language = 'ta',
  }) async {
    // 1. Instant Off-Topic Guardrail check
    if (isClearlyOffTopic(userMessage)) {
      return getOffTopicRefusal(language);
    }

    final List<Map<String, String>> messagesPayload = [
      {'role': 'system', 'content': _buildSystemPrompt(language)},
    ];

    // Keep last 6 messages for context
    final recentHistory = conversationHistory.length > 6
        ? conversationHistory.sublist(conversationHistory.length - 6)
        : conversationHistory;

    for (final msg in recentHistory) {
      messagesPayload.add({
        'role': msg.isUser ? 'user' : 'assistant',
        'content': msg.text,
      });
    }

    messagesPayload.add({'role': 'user', 'content': userMessage});

    for (final model in _models) {
      try {
        final reply = await _callOpenRouter(model, messagesPayload);
        if (reply != null && reply.trim().isNotEmpty) {
          return reply.trim();
        }
      } catch (e) {
        debugPrint('OpenRouter model $model failed: $e');
      }
    }

    // Local fallback if network/model unavailable
    return _getLocalFallbackResponse(userMessage, language);
  }

  Future<String?> _callOpenRouter(
    String model,
    List<Map<String, String>> messages,
  ) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 12);

    try {
      final request = await client.postUrl(Uri.parse(_endpoint));
      request.headers.set('Authorization', 'Bearer $_apiKey');
      request.headers.set('Content-Type', 'application/json');
      request.headers.set('HTTP-Referer', 'https://nammataxi.app');
      request.headers.set('X-Title', 'Namma Taxi Support');

      final body = jsonEncode({
        'model': model,
        'messages': messages,
        'temperature': 0.7,
        'max_tokens': 600,
      });

      request.write(body);
      final response =
          await request.close().timeout(const Duration(seconds: 15));
      final responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode == 200) {
        final data = jsonDecode(responseBody) as Map<String, dynamic>;
        final choices = data['choices'] as List<dynamic>?;
        if (choices != null && choices.isNotEmpty) {
          final msg = choices.first['message'] as Map<String, dynamic>?;
          return msg?['content']?.toString();
        }
      } else {
        debugPrint(
            'OpenRouter error status: ${response.statusCode}, body: $responseBody');
      }
    } finally {
      client.close(force: true);
    }
    return null;
  }

  String _getLocalFallbackResponse(String userMessage, String language) {
    final lower = userMessage.toLowerCase();

    if (isClearlyOffTopic(userMessage)) {
      return getOffTopicRefusal(language);
    }

    if (language == 'en') {
      if (lower.contains('sos') ||
          lower.contains('emergency') ||
          lower.contains('help') ||
          lower.contains('danger') ||
          lower.contains('police')) {
        return '🚨 For emergency assistance, please tap the in-app "SOS" or "Call 24/7" button immediately. Our safety team will respond right away!';
      }

      if (lower.contains('whatsapp')) {
        return '💬 To chat with us on WhatsApp, please tap the in-app "WhatsApp" button. Our customer care team is ready to assist you!';
      }

      if (lower.contains('lost') ||
          lower.contains('item') ||
          lower.contains('bag') ||
          lower.contains('phone')) {
        return '🎒 Left an item in your cab or auto? Don\'t worry! Go to the Activity tab to view your ride receipt, or tap the in-app "Call 24/7" button to connect directly with your driver.';
      }

      if (lower.contains('fare') ||
          lower.contains('price') ||
          lower.contains('charge') ||
          lower.contains('rate')) {
        return '🚕 Namma Taxi charges transparent, government-meter approved fares:\n• Namma Auto: Base fare ₹55\n• Mini Cab: Base fare ₹110\n• Prime Sedan: Base fare ₹165\nZero hidden surge pricing!';
      }

      if (lower.contains('pay') ||
          lower.contains('razorpay') ||
          lower.contains('cash') ||
          lower.contains('wallet')) {
        return '💳 We support Razorpay (UPI, GPay, PhonePe, Cards), Namma Taxi Wallet, and Direct Cash to Driver payments seamlessly.';
      }

      return 'Hello! I am your Namma Taxi AI Assistant. 🚕\n\nHow can I help you with your ride booking, fare calculation, lost items, or trip safety? You can also tap "Call 24/7" or "WhatsApp" for direct agent help.';
    }

    // Tamil Fallback
    if (lower.contains('sos') ||
        lower.contains('emergency') ||
        lower.contains('help') ||
        lower.contains('danger') ||
        lower.contains('police')) {
      return '🚨 அவசர உதவிக்கு (Emergency SOS) தயவுசெய்து உடனே ஆப்பில் உள்ள "SOS" அல்லது "Call 24/7" பட்டனைத் தட்டவும். எங்கள் பாதுகாப்புக் குழு உடனடியாக உதவும்!';
    }

    if (lower.contains('whatsapp') || lower.contains('வாட்ஸ்அப்')) {
      return '💬 நீங்கள் எங்களை நேரடியாக WhatsApp-ல் தொடர்பு கொள்ள ஆப்பில் உள்ள "WhatsApp" பட்டனைத் தட்டவும். எங்கள் வாடிக்கையாளர் சேவை உங்களுக்கு உதவ தயாராக உள்ளது!';
    }

    if (lower.contains('lost') ||
        lower.contains('item') ||
        lower.contains('bag') ||
        lower.contains('phone') ||
        lower.contains('maranthuten') ||
        lower.contains('விட்டுட்டேன்')) {
      return '🎒 வண்டியில் ஏதேனும் பொருளை மறந்துவிட்டீர்களா? கவலைப்படாதீர்கள்! Activity tab-ல் சென்று அந்த ரைடின் விவரங்களை பார்க்கலாம், அல்லது ஆப்பில் உள்ள "Call 24/7" பட்டனைத் தட்டவும். உங்கள் டிரைவரை உடனடியாக தொடர்பு கொண்டு பொருளை மீட்டுத் தருகிறோம்.';
    }

    if (lower.contains('fare') ||
        lower.contains('price') ||
        lower.contains('charge') ||
        lower.contains('rate') ||
        lower.contains('காசு') ||
        lower.contains('கட்டணம்')) {
      return '🚕 நம்ம டாக்ஸியில் அரசு அங்கீகரித்த நியாயமான மீட்டர் கட்டணம் மட்டுமே வசூலிக்கப்படுகிறது:\n• Namma Auto: பேஸ் கட்டணம் ₹55\n• Mini Cab: பேஸ் கட்டணம் ₹110\n• Prime Sedan: பேஸ் கட்டணம் ₹165\nஎந்த மறைமுக கட்டணமும் கிடையாது!';
    }

    if (lower.contains('pay') ||
        lower.contains('razorpay') ||
        lower.contains('cash') ||
        lower.contains('wallet') ||
        lower.contains('பணம்')) {
      return '💳 நம்ம டாக்ஸியில் Razorpay (UPI, GPay, PhonePe, Cards), Wallet மற்றும் Direct Cash to Driver ஆகிய அனைத்து முறைகளிலும் எளிதாக பணம் செலுத்தலாம்.';
    }

    return 'வணக்கம்! நான் நம்ம டாக்ஸி AI உதவியாளர். உங்களுக்கு சவாரி முன்பதிவு, கட்டணம், இழந்த பொருட்கள் அல்லது பாதுகாப்பு சம்பந்தமாக எப்படி உதவலாம்? மேலும் நேரடி உதவிக்கு ஆப்பில் உள்ள "Call 24/7" அல்லது "WhatsApp" பட்டனைத் தட்டவும்.';
  }
}
