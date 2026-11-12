import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import 'pending_approval_screen.dart';

class DriverPaymentScreen extends StatefulWidget {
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
  final String accountHolderName;
  final String accountNumber;
  final String ifscCode;
  final String bankName;
  final String branchName;

  const DriverPaymentScreen({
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
    required this.accountHolderName,
    required this.accountNumber,
    required this.ifscCode,
    required this.bankName,
    required this.branchName,
  });

  @override
  State<DriverPaymentScreen> createState() => _DriverPaymentScreenState();
}

class _DriverPaymentScreenState extends State<DriverPaymentScreen> {
  String _selectedUpiOption = 'gpay';
  final _upiIdController = TextEditingController();

  bool _isProcessing = false;
  bool _paymentSuccess = false;
  String _statusMessage = '';
  String _txnId = '';

  final List<Map<String, dynamic>> _upiApps = [
    {
      'id': 'gpay',
      'name': 'Google Pay (GPay)',
      'subtitle': 'Fastest UPI checkout',
      'asset': 'assets/images/payment/gpay.png',
    },
    {
      'id': 'phonepe',
      'name': 'PhonePe UPI',
      'subtitle': 'Instant payment with UPI PIN',
      'asset': 'assets/images/payment/phonepe.png',
    },
    {
      'id': 'paytm',
      'name': 'Paytm UPI',
      'subtitle': 'Paytm Bank or linked bank',
      'asset': 'assets/images/payment/paytm.png',
    },
    {
      'id': 'bhim',
      'name': 'BHIM / Any UPI App',
      'subtitle': 'Enter UPI ID / VPA',
      'asset': 'assets/images/payment/bhim.png',
    },
  ];

  @override
  void dispose() {
    _upiIdController.dispose();
    super.dispose();
  }

  Future<void> _handlePaymentAndRegister() async {
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Processing ₹10 Razorpay UPI Payment...';
    });

    final String generatedTxn =
        'RZP_UPI_${DateTime.now().millisecondsSinceEpoch.toString().substring(4)}';

    // Razorpay UPI Checkout Simulation
    await Future.delayed(const Duration(milliseconds: 1800));

    if (!mounted) return;

    // Register driver and submit documents
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final res = await authProvider.register(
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
      profilePhotoPath: widget.profilePhoto?.path,
      licenseFrontPath: widget.dlFront?.path,
      licenseBackPath: widget.dlBack?.path,
      rcBookPath: widget.rcBook?.path,
      bankName: widget.bankName,
      branchName: widget.branchName,
      accountNumber: widget.accountNumber,
      ifscCode: widget.ifscCode,
      accountHolderName: widget.accountHolderName,
      paymentMethod: 'razorpay_upi',
      paymentStatus: 'completed',
      paymentAmount: 10.0,
      paymentTxnId: generatedTxn,
    );

    if (!mounted) return;

    if (res['success'] == true) {
      setState(() {
        _isProcessing = false;
        _paymentSuccess = true;
        _txnId = generatedTxn;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('₹10 Razorpay UPI Payment Successful!'),
          backgroundColor: AppColors.success,
        ),
      );

      // Redirect to Waiting for Admin Approval Screen
      Timer(const Duration(milliseconds: 1500), () {
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const PendingApprovalScreen()),
            (route) => false,
          );
        }
      });
    } else {
      setState(() {
        _isProcessing = false;
      });

      final msg = res['message'] ?? 'Registration failed. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final isTablet = width > 600;
    final hPadding = isTablet ? 36.0 : 20.0;
    final buttonHeight = media.size.height < 700 ? 48.0 : 54.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Onboarding Fee Payment',
          style: GoogleFonts.poppins(
            fontSize: isTablet ? 20 : 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.border, height: 1),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Razorpay Brand Header Card (₹10 Onboarding Fee)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0C2340), Color(0xFF1E3A8A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0C2340).withValues(alpha: 0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0C80DF),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.flash_on_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'RAZORPAY',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.verified_user_rounded, color: Color(0xFF34D399), size: 13),
                              const SizedBox(width: 4),
                              Text(
                                'Secure Gateway',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Driver Partner Verification Fee',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '₹10',
                          style: GoogleFonts.poppins(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'One-time verification fee',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: const Color(0xFF93C5FD),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(color: Colors.white.withValues(alpha: 0.15)),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Driver: ${widget.name}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          widget.vehicleCategory,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFFDE68A),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select UPI App',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '0% UPI CHARGE',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF166534),
                      ),
                    ),
                  ),
                ],
              ),
                const SizedBox(height: 12),

                ..._upiApps.map((app) {
                  final isSelected = _selectedUpiOption == app['id'];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF0C80DF) : AppColors.border,
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      leading: Container(
                        width: 44,
                        height: 44,
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF0C80DF).withValues(alpha: 0.3)
                                : AppColors.border,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          app['asset'] as String,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: Color(0xFF0C80DF),
                            size: 22,
                          ),
                        ),
                      ),
                      title: Text(
                        app['name'] as String,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        app['subtitle'] as String,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      trailing: Radio<String>(
                        value: app['id'] as String,
                        groupValue: _selectedUpiOption,
                        activeColor: const Color(0xFF0C80DF),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedUpiOption = val);
                        },
                      ),
                      onTap: () {
                        setState(() => _selectedUpiOption = app['id'] as String);
                      },
                    ),
                  );
                }),

                if (_selectedUpiOption == 'bhim') ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF0C80DF)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Enter Virtual Payment Address (UPI ID)',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _upiIdController,
                          decoration: const InputDecoration(
                            hintText: 'Enter your UPI ID',
                            prefixIcon: Icon(Icons.alternate_email_rounded, size: 18),
                            filled: true,
                            fillColor: Color(0xFFF8FAFC),
                            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

              const SizedBox(height: 20),

              // Razorpay Trust Footer
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_rounded, size: 14, color: Color(0xFF64748B)),
                    const SizedBox(width: 6),
                    Text(
                      'Secured 256-bit Encrypted Checkout by Razorpay',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Processing Indicator / Success Alert / Pay Button
              if (_isProcessing) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      const CircularProgressIndicator(
                        strokeWidth: 3,
                        color: Color(0xFF0C80DF),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _statusMessage,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (_paymentSuccess) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFF10B981)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 48),
                      const SizedBox(height: 8),
                      Text(
                        'Payment Successful! ₹10 Paid',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF065F46),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Transaction ID: $_txnId',
                        style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF047857)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Redirecting to Admin Approval Status...',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF059669),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  height: buttonHeight,
                  child: ElevatedButton(
                    onPressed: _handlePaymentAndRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0C80DF),
                      foregroundColor: Colors.white,
                      elevation: 2,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.payment_rounded, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Pay ₹10 via Razorpay UPI',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
