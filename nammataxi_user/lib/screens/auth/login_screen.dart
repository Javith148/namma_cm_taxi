import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/language_selector_sheet.dart';
import '../../core/services/api_service.dart';
import '../../core/services/sim_verification_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../main_layout_screen.dart';
import 'otp_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  String? _loginErrorBanner;
  List<String> _deviceSimNumbers = [];

  @override
  void initState() {
    super.initState();
    _detectDeviceSimNumbers();
  }

  void _detectDeviceSimNumbers() async {
    try {
      final numbers = await SimVerificationService.getDevicePhoneNumbers();
      if (mounted && numbers.isNotEmpty) {
        setState(() {
          _deviceSimNumbers = numbers;
          if (_phoneController.text.isEmpty && numbers.isNotEmpty) {
            final clean = SimVerificationService.normalizeTo10Digits(numbers.first);
            if (clean.length == 10) {
              _phoneController.text = clean;
            }
          }
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _loginErrorBanner = null;
    });

    final phone = _phoneController.text.trim();
    final name = _usernameController.text.trim();
    final lang = Provider.of<LanguageProvider>(context, listen: false);

    // 📱 STEP 1: Check if the entered mobile number belongs to the SIM card in this device
    final simResult = await SimVerificationService.verifyPhoneNumber(
      phone,
      isTamil: lang.isTamil,
    );

    if (!simResult.isMatched) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loginErrorBanner = simResult.errorMessage ??
            (lang.isTamil
                ? 'இந்த மொபைல் எண் ($phone) உங்கள் போனில் உள்ள சிம் கார்டுடன் பொருந்தவில்லை! உங்கள் போனில் உள்ள சிம் கார்டு எண்ணை மட்டுமே பயன்படுத்த முடியும்.'
                : 'The entered mobile number ($phone) does not match the SIM card on this device.');
      });
      HapticFeedback.vibrate();
      return; // ⛔ Stop navigation, SIM verification failed!
    }

    // 🚀 STEP 2: Verify if both name and mobile number match in MySQL database (namma_user_registers)
    final result = await ApiService.loginUser(phone: phone, name: name);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!result['success']) {
      String errorMsg = result['message'] ?? 'Account not found. Please click register to create a new account.';

      if (result['isNameMismatch'] == true) {
        errorMsg = lang.isTamil
            ? 'கொடுக்கப்பட்ட பெயர் இந்த மொபைல் எண்ணுடன் பொருந்தவில்லை! சரியான பெயரை உள்ளிடவும்.'
            : (result['message'] ?? 'Entered username/name does not match this mobile number account.');
      } else if (result['isNewUser'] == true) {
        errorMsg = lang.isTamil
            ? 'கணக்கு இல்லை! தயவுசெய்து Register செய்து புதிய கணக்கை உருவாக்கவும்.'
            : (result['message'] ?? 'Account not found. Please click register to create a new account.');
      }

      setState(() {
        _loginErrorBanner = errorMsg;
      });
      return; // ⛔ Stop navigation, credentials don't match!
    }

    // ✅ STEP 3: Both SIM and account match! Log the user in directly (NO OTP SCREEN!)
    final token = result['token']?.toString();
    final userData = result['data'] is Map<String, dynamic>
        ? result['data'] as Map<String, dynamic>
        : null;

    final registeredName = (userData != null &&
            userData['name'] != null &&
            userData['name'].toString().isNotEmpty)
        ? userData['name'].toString()
        : name;

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      await authProvider.login(
        name: registeredName,
        phone: phone,
        email: userData?['email']?.toString(),
        gender: userData?['gender']?.toString(),
        dob: userData?['dob']?.toString(),
        token: token,
      );
    } catch (e) {
      debugPrint('Auth login error: $e');
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.verified_user_rounded, color: Colors.black),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                lang.isTamil
                    ? 'சிம் சரிபார்க்கப்பட்டது! வணக்கம், $registeredName!'
                    : 'SIM Verified! Welcome, $registeredName!',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primaryYellow,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    // Directly navigate to HomePage (MainLayoutScreen)
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainLayoutScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top Yellow Gradient Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 50, 20, 32),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFFFC107), // Vibrant Taxi Yellow
                    Color(0xFFFFB300), // Iconic Taxi Amber
                    Color(0xFFFFA000), // Deep Golden Yellow
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
              ),
              child: Column(
                children: [
                  // Top Row with Language Selector Button
                  const Align(
                    alignment: Alignment.topRight,
                    child: LanguageSelectorButton(),
                  ),
                  const SizedBox(height: 8),

                  // Namma Taxi Circular Badge
                  Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.white,
                      border: Border.all(
                        color: AppColors.secondaryRed,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/app_logo.png',
                        fit: BoxFit.cover,
                        width: 86,
                        height: 86,
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'NAMMA CM ',
                        style: GoogleFonts.poppins(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: AppColors.secondaryRed,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Text(
                        'TAXI',
                        style: GoogleFonts.poppins(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 4),

                  Text(
                    lang.tr('welcomeLogin'),
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    lang.tr('loginSubtitle'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Form Container
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 15,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.tr('signIn'),
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        lang.tr('signInSubtitle'),
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 22),

                      // Warning Banner when Account Not Found (Above Username Text)
                      if (_loginErrorBanner != null) ...[
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 18),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEBEE),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.secondaryRed,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.secondaryRed.withValues(alpha: 0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.secondaryRed,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _loginErrorBanner!,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.secondaryRed,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Username Field
                      Text(
                        lang.tr('usernameOrName'),
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _usernameController,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) {
                          if (_loginErrorBanner != null) {
                            setState(() {
                              _loginErrorBanner = null;
                            });
                          }
                        },
                        decoration: InputDecoration(
                          hintText: lang.tr('usernameHint'),
                          prefixIcon: const Icon(
                            Icons.person_outline_rounded,
                            color: AppColors.primaryYellow,
                          ),
                          filled: true,
                          fillColor: AppColors.background,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return lang.tr('enterValidUsername');
                          }
                          if (value.trim().length < 3) {
                            return lang.tr('usernameMinLength');
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      // Phone Number Field
                      Text(
                        lang.tr('mobileNumber'),
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        onChanged: (_) {
                          if (_loginErrorBanner != null) {
                            setState(() {
                              _loginErrorBanner = null;
                            });
                          }
                        },
                        decoration: InputDecoration(
                          hintText: lang.tr('mobileHint'),
                          prefixIcon: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 14,
                            ),
                            margin: const EdgeInsets.only(right: 8),
                            decoration: const BoxDecoration(
                              border: Border(
                                right: BorderSide(color: AppColors.border),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('🇮🇳', style: TextStyle(fontSize: 18)),
                                const SizedBox(width: 4),
                                Text(
                                  '+91',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          filled: true,
                          fillColor: AppColors.background,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return lang.tr('enterMobileNumber');
                          }
                          if (value.trim().length != 10) {
                            return lang.tr('phoneExactDigits');
                          }
                          if (!RegExp(r'^[6-9]\d{9}$').hasMatch(value.trim())) {
                            return lang.tr('validIndianNumber');
                          }
                          return null;
                        },
                      ),

                      if (_deviceSimNumbers.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: _deviceSimNumbers.map((simNum) {
                            final clean = SimVerificationService.normalizeTo10Digits(simNum);
                            return InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                setState(() {
                                  _phoneController.text = clean;
                                  _loginErrorBanner = null;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryYellow.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: AppColors.primaryYellow, width: 1.2),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.sim_card_rounded, size: 15, color: Colors.black87),
                                    const SizedBox(width: 5),
                                    Text(
                                      'SIM: $clean',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],

                      const SizedBox(height: 26),

                      // Login Button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryYellow,
                            foregroundColor: Colors.black,
                            elevation: 3,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.black,
                                    ),
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      lang.tr('getOtpAndLogin'),
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.black,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: AppColors.secondaryRed,
                                      size: 20,
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 22),

            // Sign Up Redirection
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  lang.tr('dontHaveAccount'),
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      PageRouteBuilder(
                        transitionDuration: const Duration(milliseconds: 300),
                        pageBuilder: (_, animation, secondaryAnimation) =>
                            FadeTransition(
                          opacity: animation,
                          child: const RegisterScreen(),
                        ),
                      ),
                    );
                  },
                  child: Text(
                    lang.tr('signUpHere'),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondaryRed,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }
}
