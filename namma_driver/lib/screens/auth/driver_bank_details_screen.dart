import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import 'driver_payment_screen.dart';

class DriverBankDetailsScreen extends StatefulWidget {
  final String name;
  final String phone;
  final String email;
  final String city;
  final String? district;
  final String? area;
  final String vehicleCategory;
  final String vehicleModel;
  final String vehicleNumber;
  final String licenseNumber;
  final File? profilePhoto;
  final File? dlFront;
  final File? dlBack;
  final File? rcBook;

  const DriverBankDetailsScreen({
    super.key,
    required this.name,
    required this.phone,
    this.email = '',
    required this.city,
    this.district = 'Coimbatore',
    this.area,
    required this.vehicleCategory,
    required this.vehicleModel,
    required this.vehicleNumber,
    required this.licenseNumber,
    this.profilePhoto,
    this.dlFront,
    this.dlBack,
    this.rcBook,
  });

  @override
  State<DriverBankDetailsScreen> createState() => _DriverBankDetailsScreenState();
}

class _DriverBankDetailsScreenState extends State<DriverBankDetailsScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _holderController;
  final _accountController = TextEditingController();
  final _confirmAccountController = TextEditingController();
  final _ifscController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _branchController = TextEditingController();

  String? _duplicateAccountError;
  bool _isCheckingAccount = false;

  @override
  void initState() {
    super.initState();
    _holderController = TextEditingController(text: widget.name);
  }

  @override
  void dispose() {
    _holderController.dispose();
    _accountController.dispose();
    _confirmAccountController.dispose();
    _ifscController.dispose();
    _bankNameController.dispose();
    _branchController.dispose();
    super.dispose();
  }

  void _onIfscChanged(String value) {
    final clean = value.toUpperCase().replaceAll(' ', '');
    if (clean.startsWith('HDFC') && _bankNameController.text.isEmpty) {
      _bankNameController.text = 'HDFC Bank';
    } else if (clean.startsWith('SBIN') && _bankNameController.text.isEmpty) {
      _bankNameController.text = 'State Bank of India';
    } else if (clean.startsWith('ICIC') && _bankNameController.text.isEmpty) {
      _bankNameController.text = 'ICICI Bank';
    } else if (clean.startsWith('IOBA') && _bankNameController.text.isEmpty) {
      _bankNameController.text = 'Indian Overseas Bank';
    } else if (clean.startsWith('CANR') && _bankNameController.text.isEmpty) {
      _bankNameController.text = 'Canara Bank';
    }
  }

  Future<void> _proceedToPayment() async {
    setState(() {
      _duplicateAccountError = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isCheckingAccount = true);

    try {
      final res = await ApiService().checkDriverDuplicates(
        accountNumber: _accountController.text.trim(),
      );

      if (!mounted) return;

      if (res['is_duplicate'] == true) {
        final message = res['message']?.toString() ?? 'This bank account number is already registered.';
        setState(() {
          _duplicateAccountError = message;
        });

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

      // Bank account is unique! Proceed to Payment
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DriverPaymentScreen(
            name: widget.name,
            phone: widget.phone,
            email: widget.email,
            city: widget.city,
            district: widget.district,
            area: widget.area,
            vehicleCategory: widget.vehicleCategory,
            vehicleModel: widget.vehicleModel,
            vehicleNumber: widget.vehicleNumber,
            licenseNumber: widget.licenseNumber,
            profilePhoto: widget.profilePhoto,
            dlFront: widget.dlFront,
            dlBack: widget.dlBack,
            rcBook: widget.rcBook,
            accountHolderName: _holderController.text.trim(),
            accountNumber: _accountController.text.trim(),
            ifscCode: _ifscController.text.trim().toUpperCase(),
            bankName: _bankNameController.text.trim(),
            branchName: _branchController.text.trim(),
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error validating bank account: $e');
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => DriverPaymentScreen(
              name: widget.name,
              phone: widget.phone,
              email: widget.email,
              city: widget.city,
              district: widget.district,
              area: widget.area,
              vehicleCategory: widget.vehicleCategory,
              vehicleModel: widget.vehicleModel,
              vehicleNumber: widget.vehicleNumber,
              licenseNumber: widget.licenseNumber,
              profilePhoto: widget.profilePhoto,
              dlFront: widget.dlFront,
              dlBack: widget.dlBack,
              rcBook: widget.rcBook,
              accountHolderName: _holderController.text.trim(),
              accountNumber: _accountController.text.trim(),
              ifscCode: _ifscController.text.trim().toUpperCase(),
              bankName: _bankNameController.text.trim(),
              branchName: _branchController.text.trim(),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckingAccount = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final isTablet = width > 600;
    final hPadding = isTablet ? 36.0 : 20.0;
    final buttonHeight = media.size.height < 700 ? 48.0 : 52.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Bank Account for Payouts',
          style: GoogleFonts.poppins(
            fontSize: isTablet ? 20 : 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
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
              _buildProgressBar(activeStep: 3),
              const SizedBox(height: 16),

              // Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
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
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryYellow.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.account_balance_rounded,
                        color: AppColors.secondaryRedDark,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daily Trip Earnings Payout',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Enter your bank details to receive 100% direct trip payouts without commission deduction.',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Account Holder Name
              _buildLabel('Account Holder Name *'),
              TextFormField(
                controller: _holderController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: 'Enter your account holder name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Please enter account holder name'
                    : null,
              ),

              const SizedBox(height: 14),

              // Account Number
              _buildLabel('Bank Account Number *'),
              TextFormField(
                controller: _accountController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(18),
                ],
                decoration: const InputDecoration(
                  hintText: 'Enter your bank account number',
                  prefixIcon: Icon(Icons.pin_outlined),
                ),
                onChanged: (_) {
                  if (_duplicateAccountError != null) {
                    setState(() => _duplicateAccountError = null);
                  }
                },
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter bank account number';
                  }
                  if (val.trim().length < 9) {
                    return 'Enter valid account number (minimum 9 digits)';
                  }
                  if (_duplicateAccountError != null) {
                    return _duplicateAccountError;
                  }
                  return null;
                },
              ),

              const SizedBox(height: 14),

              // Confirm Account Number
              _buildLabel('Confirm Bank Account Number *'),
              TextFormField(
                controller: _confirmAccountController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(18),
                ],
                decoration: const InputDecoration(
                  hintText: 'Enter your confirm bank account number',
                  prefixIcon: Icon(Icons.check_circle_outline_rounded),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please confirm account number';
                  }
                  if (val.trim() != _accountController.text.trim()) {
                    return 'Bank account numbers do not match';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 14),

              // IFSC Code
              _buildLabel('Bank IFSC Code *'),
              TextFormField(
                controller: _ifscController,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(11),
                ],
                decoration: const InputDecoration(
                  hintText: 'Enter your bank IFSC code',
                  prefixIcon: Icon(Icons.domain_rounded),
                ),
                onChanged: _onIfscChanged,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter IFSC code';
                  }
                  if (val.trim().length != 11) {
                    return 'IFSC code must be exactly 11 characters';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 14),

              // Bank Name
              _buildLabel('Bank Name *'),
              TextFormField(
                controller: _bankNameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: 'Enter your bank name',
                  prefixIcon: Icon(Icons.account_balance_outlined),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Please enter bank name'
                    : null,
              ),

              const SizedBox(height: 14),

              // Branch Name
              _buildLabel('Branch Name *'),
              TextFormField(
                controller: _branchController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  hintText: 'Enter your branch name',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Please enter branch name'
                    : null,
              ),

              const SizedBox(height: 28),

              // Proceed to Payment Button
              SizedBox(
                width: double.infinity,
                height: buttonHeight,
                child: ElevatedButton(
                  onPressed: _isCheckingAccount ? null : _proceedToPayment,
                  child: _isCheckingAccount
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
                              'Payment',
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

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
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
}
