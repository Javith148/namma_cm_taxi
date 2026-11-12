import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../core/services/document_picker_service.dart';
import 'driver_bank_details_screen.dart';

class DriverRegistrationScreen extends StatefulWidget {
  final String? prefilledPhone;

  const DriverRegistrationScreen({super.key, this.prefilledPhone});

  @override
  State<DriverRegistrationScreen> createState() =>
      _DriverRegistrationScreenState();
}

class _DriverRegistrationScreenState extends State<DriverRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _vehicleModelController = TextEditingController();
  final _vehicleNumberController = TextEditingController();
  final _licenseNumberController = TextEditingController();

  // District strictly Coimbatore as requested
  final List<String> _districts = ['Coimbatore'];
  String _selectedDistrict = 'Coimbatore';

  // Operating Areas loaded dynamically from network
  List<String> _areas = [];
  String? _selectedArea;
  bool _isLoadingAreas = true;

  @override
  void initState() {
    super.initState();
    if (widget.prefilledPhone != null && widget.prefilledPhone!.isNotEmpty) {
      _phoneController.text = widget.prefilledPhone!;
    }
    _loadCoimbatoreAreas();
  }

  Future<void> _loadCoimbatoreAreas() async {
    try {
      final areas = await ApiService().getCoimbatoreAreas();
      if (mounted) {
        setState(() {
          _areas = areas;
          if (_areas.isNotEmpty) {
            _selectedArea = _areas.contains('Perur') ? 'Perur' : _areas.first;
          }
          _isLoadingAreas = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingAreas = false);
      }
    }
  }

  // Vehicle Categories without Bike Taxi as requested
  final List<String> _vehicleTypes = [
    'Daily Ride (Mini Cab)',
    'Auto (3 Seats)',
    'Prime Sedan (4 Seats)',
    'Prime SUV (6 Seats)',
  ];
  String _selectedVehicleType = 'Daily Ride (Mini Cab)';

  // 2-Step Form Flow: 0 = Personal & Vehicle Details, 1 = Upload Documents
  int _currentStep = 0;

  // Real document image files
  File? _profilePhoto;
  File? _dlFront;
  File? _dlBack;
  File? _rcBook;

  // Database duplicate validation state
  String? _duplicatePhoneError;
  String? _duplicateVehicleError;
  String? _duplicateLicenseError;
  bool _isCheckingDuplicates = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _vehicleModelController.dispose();
    _vehicleNumberController.dispose();
    _licenseNumberController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument(String type) async {
    String title = '';
    switch (type) {
      case 'photo':
        title = 'Passport Photo';
        break;
      case 'dl_front':
        title = 'Driving License (Front)';
        break;
      case 'dl_back':
        title = 'Driving License (Back)';
        break;
      case 'rc':
        title = 'Vehicle RC Book';
        break;
    }

    final file = await DocumentPickerService.pickDocumentImage(
      context: context,
      title: title,
    );

    if (file != null) {
      setState(() {
        if (type == 'photo') _profilePhoto = file;
        if (type == 'dl_front') _dlFront = file;
        if (type == 'dl_back') _dlBack = file;
        if (type == 'rc') _rcBook = file;
      });
    }
  }

  Future<void> _goToStep2() async {
    // Reset previous duplicate errors
    setState(() {
      _duplicatePhoneError = null;
      _duplicateVehicleError = null;
      _duplicateLicenseError = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isCheckingDuplicates = true);

    try {
      final res = await ApiService().checkDriverDuplicates(
        phone: _phoneController.text.trim(),
        vehicleNumber: _vehicleNumberController.text.trim(),
        licenseNumber: _licenseNumberController.text.trim(),
      );

      if (!mounted) return;

      if (res['is_duplicate'] == true) {
        final field = res['field']?.toString();
        final message = res['message']?.toString() ?? 'This detail is already registered.';

        setState(() {
          if (field == 'phone') {
            _duplicatePhoneError = message;
          } else if (field == 'vehicle_number') {
            _duplicateVehicleError = message;
          } else if (field == 'license_number') {
            _duplicateLicenseError = message;
          }
        });

        // Trigger field visual error under input
        _formKey.currentState!.validate();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 4),
          ),
        );
        return;
      }

      // All fields unique in MySQL DB -> Proceed to Step 2
      setState(() => _currentStep = 1);
    } catch (e) {
      debugPrint('Error checking driver duplicates: $e');
      if (mounted) {
        setState(() => _currentStep = 1);
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckingDuplicates = false);
      }
    }
  }

  void _goToStep1() {
    setState(() => _currentStep = 0);
  }

  void _goToBankDetails() {
    if (_profilePhoto == null || _dlFront == null || _rcBook == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload Driver Photo, Driving License, and RC Book'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DriverBankDetailsScreen(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim(),
          city: _selectedDistrict,
          district: _selectedDistrict,
          area: _selectedArea ?? 'Perur',
          vehicleCategory: _selectedVehicleType,
          vehicleModel: _vehicleModelController.text.trim().isNotEmpty
              ? _vehicleModelController.text.trim()
              : 'Maruti Suzuki Dzire',
          vehicleNumber: _vehicleNumberController.text.trim(),
          licenseNumber: _licenseNumberController.text.trim(),
          profilePhoto: _profilePhoto,
          dlFront: _dlFront,
          dlBack: _dlBack,
          rcBook: _rcBook,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // MediaQuery for fully responsive layouts
    final media = MediaQuery.of(context);
    final screenWidth = media.size.width;
    final screenHeight = media.size.height;
    final isTablet = screenWidth > 600;
    final hPadding = isTablet ? 36.0 : 20.0;
    final buttonHeight = screenHeight < 700 ? 48.0 : 52.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Driver Partner Registration',
          style: GoogleFonts.poppins(
            fontSize: isTablet ? 20 : 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (_currentStep == 1) {
              _goToStep1();
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top 3-Step Process Bar: Personal Details -> Upload Documents -> KYC Details
              _buildProgressBar(activeStep: _currentStep + 1),

              const SizedBox(height: 20),

              // ==============================================================
              // STEP 1: PERSONAL & VEHICLE DETAILS (UP TO VEHICLES)
              // ==============================================================
              if (_currentStep == 0) ...[
                Text(
                  'Personal Information',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),

                // Full Name
                _buildLabel('Full Name *'),
                TextFormField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Enter your full name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? 'Please enter your full name'
                      : null,
                ),

                const SizedBox(height: 14),

                // Mobile Number
                _buildLabel('Mobile Number *'),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: const InputDecoration(
                    hintText: 'Enter your mobile number',
                    prefixIcon: Icon(Icons.phone_android_rounded),
                  ),
                  onChanged: (_) {
                    if (_duplicatePhoneError != null) {
                      setState(() => _duplicatePhoneError = null);
                    }
                  },
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Please enter mobile number';
                    if (val.trim().length < 10) return 'Enter valid 10-digit number';
                    if (_duplicatePhoneError != null) return _duplicatePhoneError;
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                // Email
                _buildLabel('Email Address (Optional)'),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Enter your email address',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                ),

                const SizedBox(height: 14),

                // District (Coimbatore)
                _buildLabel('District *'),
                DropdownButtonFormField<String>(
                  initialValue: _selectedDistrict,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.location_city_rounded),
                  ),
                  items: _districts
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedDistrict = val);
                  },
                ),

                const SizedBox(height: 14),

                // Operating Area (Loaded from network API)
                _buildLabel('Operating Area *'),
                _isLoadingAreas
                    ? Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.secondaryRed,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Loading areas from server...',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : DropdownButtonFormField<String>(
                        value: _selectedArea,
                        decoration: const InputDecoration(
                          hintText: 'Select your operating area',
                          prefixIcon: Icon(Icons.place_rounded),
                        ),
                        items: _areas
                            .map((area) => DropdownMenuItem(value: area, child: Text(area)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedArea = val);
                        },
                        validator: (val) => (val == null || val.trim().isEmpty)
                            ? 'Please select your operating area'
                            : null,
                      ),

                const SizedBox(height: 24),

                Text(
                  'Vehicle Details',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),

                // Vehicle Category (Bike Taxi removed)
                _buildLabel('Vehicle Category *'),
                DropdownButtonFormField<String>(
                  initialValue: _selectedVehicleType,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.drive_eta_rounded),
                  ),
                  items: _vehicleTypes
                      .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedVehicleType = val);
                  },
                ),

                const SizedBox(height: 14),

                // Vehicle Model & Make
                _buildLabel('Vehicle Model & Make *'),
                TextFormField(
                  controller: _vehicleModelController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Enter your vehicle model & make',
                    prefixIcon: Icon(Icons.directions_car_filled_outlined),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? 'Please enter your vehicle model'
                      : null,
                ),

                const SizedBox(height: 14),

                // Vehicle Number Plate
                _buildLabel('Vehicle Number Plate *'),
                TextFormField(
                  controller: _vehicleNumberController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'Enter your vehicle number',
                    prefixIcon: Icon(Icons.confirmation_number_outlined),
                  ),
                  onChanged: (_) {
                    if (_duplicateVehicleError != null) {
                      setState(() => _duplicateVehicleError = null);
                    }
                  },
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Please enter your vehicle number';
                    if (_duplicateVehicleError != null) return _duplicateVehicleError;
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                // Driving License Number
                _buildLabel('Driving License (DL) Number *'),
                TextFormField(
                  controller: _licenseNumberController,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'Enter your driving license number',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  onChanged: (_) {
                    if (_duplicateLicenseError != null) {
                      setState(() => _duplicateLicenseError = null);
                    }
                  },
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Please enter your driving license number';
                    if (_duplicateLicenseError != null) return _duplicateLicenseError;
                    return null;
                  },
                ),

                const SizedBox(height: 28),

                // Next Button (Proceed to Document Uploads)
                SizedBox(
                  width: double.infinity,
                  height: buttonHeight,
                  child: ElevatedButton(
                    onPressed: _isCheckingDuplicates ? null : _goToStep2,
                    child: _isCheckingDuplicates
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Next: Upload Documents',
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                  ),
                ),
              ],

              // ==============================================================
              // STEP 2: DOCUMENT UPLOADS & PAYMENT REDIRECTION
              // ==============================================================
              if (_currentStep == 1) ...[
                Text(
                  'Upload Verification Documents',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Photos will be stored securely on the server media folder for Admin review.',
                  style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),

                _buildUploadCard('Driver Passport Photo *', 'photo', _profilePhoto),
                _buildUploadCard('Driving License (Front Page) *', 'dl_front', _dlFront),
                _buildUploadCard('Driving License (Back Page)', 'dl_back', _dlBack),
                _buildUploadCard('Vehicle RC Book (Smart Card / Paper) *', 'rc', _rcBook),

                const SizedBox(height: 20),

                // Back Button to Page 1
                OutlinedButton.icon(
                  onPressed: _goToStep1,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: Text(
                    'Back',
                    style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: Size(double.infinity, buttonHeight - 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),

                const SizedBox(height: 12),

                // Next to Bank Details
                SizedBox(
                  width: double.infinity,
                  height: buttonHeight,
                  child: ElevatedButton(
                    onPressed: _goToBankDetails,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Next: Enter Bank Details',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBar({required int activeStep}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step 1: Personal Details
          Expanded(
            child: _buildProcessColumn(
              stepNum: 1,
              label: 'Personal Details',
              isActive: activeStep == 1,
              isCompleted: activeStep > 1,
              hasLeftLine: false,
              hasRightLine: true,
              isRightPassed: activeStep > 1,
            ),
          ),

          // Step 2: Upload Documents
          Expanded(
            child: _buildProcessColumn(
              stepNum: 2,
              label: 'Upload Documents',
              isActive: activeStep == 2,
              isCompleted: activeStep > 2,
              hasLeftLine: true,
              isLeftPassed: activeStep > 1,
              hasRightLine: true,
              isRightPassed: activeStep > 2,
            ),
          ),

          // Step 3: KYC Details
          Expanded(
            child: _buildProcessColumn(
              stepNum: 3,
              label: 'KYC Details',
              isActive: activeStep == 3,
              isCompleted: activeStep > 3,
              hasLeftLine: true,
              isLeftPassed: activeStep > 2,
              hasRightLine: false,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProcessColumn({
    required int stepNum,
    required String label,
    required bool isActive,
    required bool isCompleted,
    required bool hasLeftLine,
    bool isLeftPassed = false,
    required bool hasRightLine,
    bool isRightPassed = false,
  }) {
    final Color circleBg;
    final Widget circleChild;

    if (isCompleted) {
      circleBg = AppColors.success;
      circleChild = const Icon(Icons.check_rounded, size: 14, color: Colors.white);
    } else if (isActive) {
      circleBg = AppColors.secondaryRed;
      circleChild = Text(
        '$stepNum',
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      );
    } else {
      circleBg = const Color(0xFFF3F4F6);
      circleChild = Text(
        '$stepNum',
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: hasLeftLine
                  ? Container(
                      height: 2.5,
                      color: isLeftPassed ? AppColors.success : const Color(0xFFE5E7EB),
                    )
                  : const SizedBox(),
            ),
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: circleBg,
                shape: BoxShape.circle,
                border: isCompleted || isActive
                    ? null
                    : Border.all(color: AppColors.border, width: 1.5),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: AppColors.secondaryRed.withValues(alpha: 0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Center(child: circleChild),
            ),
            Expanded(
              child: hasRightLine
                  ? Container(
                      height: 2.5,
                      color: isRightPassed ? AppColors.success : const Color(0xFFE5E7EB),
                    )
                  : const SizedBox(),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: isActive ? FontWeight.w700 : (isCompleted ? FontWeight.w600 : FontWeight.w500),
            color: isActive ? AppColors.secondaryRed : (isCompleted ? AppColors.textPrimary : AppColors.textSecondary),
            height: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _buildUploadCard(String title, String type, File? file) {
    final hasFile = file != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasFile ? AppColors.success : AppColors.border,
          width: hasFile ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          if (hasFile)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                file,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.yellowLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.camera_alt_rounded, color: AppColors.secondaryRed, size: 28),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                Text(
                  hasFile ? 'Image selected ✓' : 'Tap to capture / upload',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: hasFile ? AppColors.success : AppColors.textMuted,
                    fontWeight: hasFile ? FontWeight.w700 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: hasFile ? AppColors.background : AppColors.primaryYellow,
              foregroundColor: Colors.black,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => _pickDocument(type),
            child: Text(
              hasFile ? 'Change' : 'Upload',
              style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
