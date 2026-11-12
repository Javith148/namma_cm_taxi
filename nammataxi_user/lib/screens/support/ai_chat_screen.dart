import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_config.dart';
import '../../core/services/chatbot_service.dart';
import '../../providers/language_provider.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ChatbotService _chatbotService = ChatbotService();

  final List<ChatMessage> _messages = [];
  bool _isTyping = false;

  // Default language: 'ta' (Tamil / Tanglish). When switched: 'en' (English).
  String _currentLanguage = 'ta';

  List<String> get _quickPrompts {
    if (_currentLanguage == 'en') {
      return [
        '🚕 How is fare calculated?',
        '🎒 Left my bag in cab/auto',
        '🚨 Emergency SOS contact',
        '💳 Payment & Refund policy',
        '💬 Open WhatsApp Support',
      ];
    } else {
      return [
        '🚕 கட்டணம் எவ்வாறு கணக்கிடப்படுகிறது?',
        '🎒 வண்டியில் பொருளை மறந்துவிட்டேன்',
        '🚨 அவசர உதவி SOS',
        '💳 ரீஃபண்ட் & கட்டண விவரம்',
        '💬 வாட்ஸ்அப் ஆதரவு',
      ];
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final lang = Provider.of<LanguageProvider>(context, listen: false);
      if (lang.isEnglish) {
        _currentLanguage = 'en';
      } else {
        _currentLanguage = 'ta';
      }
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    // Welcome message from AI Assistant
    _messages.add(
      ChatMessage(
        text:
            'வணக்கம்! Welcome to Namma Taxi AI Support. 🚕\n\nநான் உங்கள் சவாரி உதவியாளர். சவாரி முன்பதிவு, கட்டணம், அவசர உதவி அல்லது இழந்த பொருட்கள் பற்றி நீங்கள் என்னிடம் கேட்கலாம்.\n\nநேரடி உதவிக்கு எங்களின் 24/7 Helpline அல்லது WhatsApp-ஐ பயன்படுத்தவும்.',
        isUser: false,
        timestamp: DateTime.now(),
        isWelcome: true,
      ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _setLanguage(String lang) {
    if (_currentLanguage == lang) return;

    setState(() {
      _currentLanguage = lang;
    });

    if (lang == 'en') {
      _messages.add(
        ChatMessage(
          text:
              'Language set to English!\n\nFrom now on, all my answers will be in English. How can I assist you with your Namma Taxi ride today?',
          isUser: false,
          timestamp: DateTime.now(),
        ),
      );
    } else {
      _messages.add(
        ChatMessage(
          text:
              'மொழி தமிழுக்கு மாற்றப்பட்டது!\n\nஇனி அனைத்து பதில்களும் தமிழில் வரும். உங்கள் டாக்ஸி சவாரிக்கு நான் எவ்வாறு உதவலாம்?',
          isUser: false,
          timestamp: DateTime.now(),
        ),
      );
    }

    _scrollToBottom();
  }

  Future<void> _makePhoneCall() async {
    final Uri uri = Uri.parse('tel:${AppConfig.helplinePhone}');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Connecting to 24/7 Helpline...')),
        );
      }
    }
  }

  Future<void> _openWhatsApp() async {
    final Uri appUri = Uri.parse(
      'whatsapp://send?phone=91${AppConfig.whatsappPhone}&text=Hello%20Namma%20Taxi%20Support%2C%20I%20need%20assistance.',
    );
    final Uri webUri = Uri.parse(
      'https://wa.me/91${AppConfig.whatsappPhone}?text=Hello%20Namma%20Taxi%20Support%2C%20I%20need%20assistance.',
    );

    try {
      if (await canLaunchUrl(appUri)) {
        await launchUrl(appUri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _sendMessage([String? customText]) async {
    final text = customText ?? _textController.text.trim();
    if (text.isEmpty) return;

    if (customText == null) {
      _textController.clear();
    }

    // Check for quick actions
    if (text.contains('WhatsApp') || text.contains('வாட்ஸ்அப்')) {
      _openWhatsApp();
    } else if (text.contains(AppConfig.helplinePhone) ||
        text.contains('Emergency SOS contact') ||
        text.contains('அவசர உதவி SOS')) {
      _makePhoneCall();
    }

    setState(() {
      _messages.add(
        ChatMessage(
          text: text,
          isUser: true,
          timestamp: DateTime.now(),
        ),
      );
      _isTyping = true;
    });

    _scrollToBottom();

    try {
      final reply = await _chatbotService.sendChatMessage(
        userMessage: text,
        conversationHistory: _messages,
        language: _currentLanguage,
      );

      if (mounted) {
        setState(() {
          _messages.add(
            ChatMessage(
              text: reply,
              isUser: false,
              timestamp: DateTime.now(),
            ),
          );
          _isTyping = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(
            ChatMessage(
              text: _currentLanguage == 'en'
                  ? 'Sorry, there was a temporary network delay. Please tap the "Call 24/7" or "WhatsApp" button for instant support.'
                  : 'மன்னிக்கவும், தகவல் பெறுவதில் சிறிய தாமதம். தயவுசெய்து ஆப்பில் உள்ள "Call 24/7" அல்லது "WhatsApp" பட்டனைப் பயன்படுத்தவும்.',
              isUser: false,
              timestamp: DateTime.now(),
            ),
          );
          _isTyping = false;
        });
        _scrollToBottom();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.black87,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Stack(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primaryYellow.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.smart_toy_rounded,
                    color: Color(0xFFD97706),
                    size: 22,
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Namma Taxi AI',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    '• 24/7 AI'
                        ,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF10B981),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
       

       
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Quick Prompts Horizontal Scroll
            Container(
              height: 44,
              color: Colors.white,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                itemCount: _quickPrompts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  return InkWell(
                    onTap: () => _sendMessage(_quickPrompts[i]),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Text(
                          _quickPrompts[i],
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Messages List
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  return _buildMessageBubble(msg);
                },
              ),
            ),

            // Typing Indicator
            if (_isTyping)
              Container(
                alignment: Alignment.centerLeft,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFF9E6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.smart_toy_rounded,
                        size: 14,
                        color: Color(0xFFD97706),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      
                           'AI is typing...'
                          ,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: const Color(0xFF64748B),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),

            // Bottom Input Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 10,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _textController,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          color: const Color(0xFF0F172A),
                        ),
                        decoration: InputDecoration(
                          hintText: _currentLanguage == 'en'
                              ? 'Ask anything about Namma Taxi...'
                              : 'சவாரி அல்லது ஆப் பற்றி கேட்கவும்...',
                          hintStyle: GoogleFonts.inter(
                            fontSize: 13,
                            color: const Color(0xFF94A3B8),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: AppColors.primaryYellow,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _sendMessage(),
                      child: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(
                          Icons.send_rounded,
                          color: Colors.black87,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12, left: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.primaryYellow,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(4),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryYellow.withValues(alpha: 0.3),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            msg.text,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF0F172A),
              height: 1.4,
            ),
          ),
        ),
      );
    } else {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 14, right: 42),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomRight: Radius.circular(18),
              bottomLeft: Radius.circular(4),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.smart_toy_rounded,
                    size: 13,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Namma Assistant',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFD97706),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SelectableText(
                msg.text,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF1E293B),
                  height: 1.45,
                ),
              ),

              // "Continue in English" Action Button right under initial welcome message
              if (msg.isWelcome) ...[
                const SizedBox(height: 12),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _setLanguage('en'),
                      icon: const Icon(Icons.language_rounded, size: 16, color: Colors.black87),
                      label: Text(
                        'Continue in English',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _currentLanguage == 'en'
                            ? AppColors.primaryYellow
                            : const Color(0xFFFFF9E6),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(
                          color: _currentLanguage == 'en'
                              ? const Color(0xFFD97706)
                              : const Color(0xFFFFE082),
                          width: 1.2,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _setLanguage('ta'),
                      icon: const Icon(Icons.translate_rounded, size: 16, color: Color(0xFF475569)),
                      label: Text(
                        'தமிழில் தொடரவும்',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF334155),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _currentLanguage == 'ta'
                            ? const Color(0xFFF1F5F9)
                            : Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: const BorderSide(
                          color: Color(0xFFE2E8F0),
                          width: 1,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    }
  }
}
