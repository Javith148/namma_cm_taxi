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

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _dobController = TextEditingController();

  String _selectedGender = 'Male';
  DateTime? _selectedDate;
  bool _isLoading = false;
  String? _phoneServerError;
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
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  Future<void> _selectDateOfBirth() async {
    final now = DateTime.now();
    final initialDate = _selectedDate ?? DateTime(now.year - 20, now.month, now.day);
    final firstDate = DateTime(1940);
    final lastDate = DateTime(now.year - 13, now.month, now.day); // Min 13 years old

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryYellow,
              onPrimary: Colors.black,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dobController.text =
            '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
      });
    }
  }

  void _handleRegister() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final lang = Provider.of<LanguageProvider>(context, listen: false);

    setState(() {
      _isLoading = true;
      _phoneServerError = null;
    });

    final phone = _phoneController.text.trim();
    final name = _nameController.text.trim();
    final email = _emailController.text.trim().isNotEmpty
        ? _emailController.text.trim()
        : null;
    final gender = _selectedGender;
    final dob = _dobController.text.trim();

    // 📱 STEP 1: Check if the entered mobile number belongs to the SIM card in this device
    final simResult = await SimVerificationService.verifyPhoneNumber(
      phone,
      isTamil: lang.isTamil,
    );

    if (!simResult.isMatched) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _phoneServerError = simResult.errorMessage ??
            (lang.isTamil
                ? 'இந்த மொபைல் எண் ($phone) உங்கள் போனில் உள்ள சிம் கார்டுடன் பொருந்தவில்லை! உங்கள் போனில் உள்ள எண்ணை மட்டுமே பதிவு செய்ய முடியும்.'
                : 'The entered mobile number ($phone) does not match the SIM card on this device.');
      });
      _formKey.currentState?.validate();
      HapticFeedback.vibrate();
      return; // ⛔ STOP! SIM verification failed!
    }

    // 🚀 STEP 2: Call Laravel API to store registration in MySQL table 'namma_user_registers'
    final apiResult = await ApiService.registerUser(
      name: name,
      phone: phone,
      email: email,
      gender: gender,
      dob: dob,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    // 🛑 Duplicate Phone check: Stop and display validation message under mobile field!
    if (apiResult['isDuplicatePhone'] == true ||
        (apiResult['errors'] != null && apiResult['errors']['phone'] != null)) {
      final serverMsg = apiResult['errors']?['phone']?[0] ??
          apiResult['message'] ??
          (lang.isTamil
              ? 'இந்த மொபைல் எண் ஏற்கனவே பதிவு செய்யப்பட்டுள்ளது'
              : 'This mobile number is already registered.');
      setState(() {
        _phoneServerError = serverMsg.toString();
      });
      _formKey.currentState?.validate();
      return; // ⛔ STOP HERE!
    }

    // ✅ STEP 3: Both SIM and registration succeed! Register in AuthProvider directly (NO OTP SCREEN!)
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      await authProvider.register(
        name: name,
        phone: phone,
        email: email,
        gender: gender ?? 'Not specified',
        dob: dob,
        token: apiResult['token']?.toString(),
      );
    } catch (e) {
      debugPrint('Auth register error: $e');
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
                    ? 'சிம் சரிபார்க்கப்பட்டது! வணக்கம், $name! கணக்கு வெற்றிகரமாக உருவாக்கப்பட்டது.'
                    : 'SIM Verified! Welcome, $name! Account created successfully.',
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

    // Directly navigate to Homepage (MainLayoutScreen)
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
            // Top Yellow Gradient Header (Same as LoginScreen)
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
                  // Top Row with Language Selector Button (Aligned to Right)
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
                    lang.tr('createYourAccount'),
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    lang.tr('registerSubtitle'),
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

            // Form Fields Card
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
                        lang.tr('signUp'),
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        lang.tr('signUpSubtitle'),
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 22),
                      // Full Name
                      _buildFieldLabel('${lang.tr('fullNameLabel')} *'),
                      TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          hintText: lang.tr('fullNameHint'),
                          prefixIcon: const Icon(
                            Icons.person_rounded,
                            color: AppColors.primaryYellow,
                          ),
                          filled: true,
                          fillColor: AppColors.background,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your name';
                          }
                          if (value.trim().length < 3) {
                            return 'Name must be at least 3 characters';
                          }
                          if (!RegExp(r"^[a-zA-Z\s\.]+$").hasMatch(value.trim())) {
                            return 'Please enter letters and spaces only';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Phone Number
                      _buildFieldLabel('${lang.tr('mobileNumber')} *'),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        onChanged: (val) {
                          if (_phoneServerError != null) {
                            setState(() => _phoneServerError = null);
                          }
                        },
                        decoration: InputDecoration(
                          hintText: lang.tr('mobileHint'),
                          errorText: _phoneServerError,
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
                                const Text('🇮🇳', style: TextStyle(fontSize: 16)),
                                const SizedBox(width: 4),
                                Text(
                                  '+91',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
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
                          if (_phoneServerError != null) {
                            return _phoneServerError;
                          }
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your mobile number';
                          }
                          if (value.trim().length != 10) {
                            return 'Phone number must be exactly 10 digits';
                          }
                          if (!RegExp(r'^[6-9]\d{9}$').hasMatch(value.trim())) {
                            return 'Enter a valid Indian mobile number (starts with 6-9)';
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
                                  _phoneServerError = null;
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

                      const SizedBox(height: 16),

                      // Email (Optional)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildFieldLabel(lang.tr('emailOptional')),
                          Text(
                            lang.isTamil ? '(விருப்பத்தேர்வு)' : '(Optional)',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          hintText: lang.tr('emailHint'),
                          prefixIcon: const Icon(
                            Icons.email_outlined,
                            color: AppColors.primaryYellow,
                          ),
                          filled: true,
                          fillColor: AppColors.background,
                        ),
                        validator: (value) {
                          if (value != null && value.trim().isNotEmpty) {
                            final emailRegex = RegExp(
                              r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$",
                            );
                            if (!emailRegex.hasMatch(value.trim())) {
                              return 'Please enter a valid email address';
                            }
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Gender and DOB in One Row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Gender Field
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildFieldLabel('${lang.tr('genderLabel')} *'),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedGender,
                                  decoration: InputDecoration(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 14,
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.wc_rounded,
                                      color: AppColors.primaryYellow,
                                      size: 20,
                                    ),
                                    filled: true,
                                    fillColor: AppColors.background,
                                  ),
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: AppColors.secondaryRed,
                                  ),
                                  dropdownColor: AppColors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  items: [
                                    DropdownMenuItem(
                                      value: 'Male',
                                      child: Text(
                                        lang.tr('male'),
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Female',
                                      child: Text(
                                        lang.tr('female'),
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Other',
                                      child: Text(
                                        lang.tr('otherGender'),
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _selectedGender = val);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(width: 12),

                          // Date of Birth (DOB) Field
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildFieldLabel('${lang.isTamil ? 'பிறந்த தேதி' : 'DOB'} *'),
                                TextFormField(
                                  controller: _dobController,
                                  readOnly: true,
                                  onTap: _selectDateOfBirth,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'DD/MM/YYYY',
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 14,
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.calendar_month_rounded,
                                      color: AppColors.primaryYellow,
                                      size: 20,
                                    ),
                                    filled: true,
                                    fillColor: AppColors.background,
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Select DOB';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 26),

                      // Submit Button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleRegister,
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
                                      lang.tr('getOtpAndRegister'),
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.black,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.check_circle_rounded,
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

            const SizedBox(height: 20),

            // Already have account
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  lang.tr('alreadyHaveAccount'),
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Text(
                    lang.tr('loginHere'),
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

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
