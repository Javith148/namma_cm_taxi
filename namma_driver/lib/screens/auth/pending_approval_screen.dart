import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/driver_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/navigation_provider.dart';
import '../main_layout_screen.dart';
import 'driver_login_screen.dart';
import 'driver_registration_screen.dart';

class PendingApprovalScreen extends StatefulWidget {
  const PendingApprovalScreen({super.key});

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  bool _isChecking = false;
  bool _isAutoChecking = false;
  bool _hasNavigated = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _autoPollApproval();
    });
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _autoPollApproval();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _autoPollApproval() async {
    if (!mounted || _isAutoChecking || _hasNavigated) return;
    _isAutoChecking = true;
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      await auth.refreshApprovalStatus();
      if (!mounted) return;
      if (auth.isAccountDeleted || !auth.isLoggedIn) {
        _pollTimer?.cancel();
        return;
      }
      if (auth.isApproved && mounted && !_hasNavigated) {
        _navigateToHome();
      }
    } catch (_) {
    } finally {
      _isAutoChecking = false;
    }
  }

  void _navigateToHome() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    _pollTimer?.cancel();
    Provider.of<NavigationProvider>(context, listen: false).resetToHome();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🎉 Congratulations! Your account has been approved by the Admin.'),
        backgroundColor: AppColors.success,
      ),
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainLayoutScreen()),
      (route) => false,
    );
  }

  Future<void> _checkStatus(AuthProvider auth) async {
    setState(() => _isChecking = true);
    await auth.refreshApprovalStatus();
    if (!mounted) return;
    setState(() => _isChecking = false);

    if (auth.isApproved && mounted) {
      _navigateToHome();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            auth.isRejected
                ? 'Your application needs attention. Please review the rejection reason.'
                : 'Verification in progress. Admin will approve your account within 24 hours.',
          ),
          backgroundColor: auth.isRejected ? AppColors.error : const Color(0xFF0C80DF),
        ),
      );
    }
  }

  void _showHelpBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryYellow.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.support_agent_rounded,
                    color: AppColors.secondaryRed,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Driver Partner Helpline',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Coimbatore City Operations Team',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _buildHelpItem(
                    Icons.access_time_filled_rounded,
                    'Approval Timeline',
                    'Within 24 hours of document submission',
                  ),
                  const Divider(height: 18),
                  _buildHelpItem(
                    Icons.phone_rounded,
                    'Toll-Free Helpline',
                    '1800-NAMMA-CAB (9 AM - 8 PM)',
                  ),
                  const Divider(height: 18),
                  _buildHelpItem(
                    Icons.location_on_rounded,
                    'Branch Office',
                    'Namma CM Taxi Partner Hub, Coimbatore, TN',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHelpItem(IconData icon, String title, String subtitle) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.secondaryRed),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final driver = auth.currentDriver;
    final isRejected = auth.isRejected;

    final media = MediaQuery.of(context);
    final width = media.size.width;
    final isTablet = width > 600;
    final hPadding = isTablet ? 36.0 : 20.0;
    final buttonHeight = media.size.height < 700 ? 48.0 : 52.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Verification Status',
          style: GoogleFonts.poppins(
            fontSize: isTablet ? 20 : 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Support',
            icon: const Icon(Icons.help_outline_rounded, color: AppColors.textPrimary),
            onPressed: () => _showHelpBottomSheet(context),
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded, color: AppColors.secondaryRed),
            onPressed: () async {
              await auth.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const DriverLoginScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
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
              // ==============================================================
              // HERO STATUS CARD: 24 HOURS APPROVAL GUARANTEE
              // ==============================================================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isRejected ? AppColors.error : const Color(0xFFF59E0B),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isRejected
                          ? AppColors.error.withValues(alpha: 0.08)
                          : const Color(0xFFF59E0B).withValues(alpha: 0.1),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Icon Badge
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isRejected
                            ? const Color(0xFFFEE2E2)
                            : const Color(0xFFFEF3C7),
                        border: Border.all(
                          color: isRejected ? AppColors.error : const Color(0xFFF59E0B),
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        isRejected ? Icons.error_outline_rounded : Icons.schedule_rounded,
                        size: 38,
                        color: isRejected ? AppColors.error : const Color(0xFFD97706),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Main Status Title
                    Text(
                      isRejected ? 'Application Needs Attention' : 'Application Under Review',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: isTablet ? 22 : 19,
                        fontWeight: FontWeight.w800,
                        color: isRejected ? AppColors.error : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // 24 HOURS APPROVAL NOTICE PILL
                    if (!isRejected) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFF59E0B)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.verified_rounded, size: 15, color: Color(0xFFB45309)),
                            const SizedBox(width: 6),
                            Text(
                              'Approved within 24 Hours',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFFB45309),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Description Message
                    Text(
                      isRejected
                          ? (driver?.rejectionReason.isNotEmpty == true
                              ? driver!.rejectionReason
                              : 'Some of your uploaded documents were unclear. Please re-upload to proceed.')
                          : 'Your registration and documents have been submitted to the Admin Panel. Verification will be completed within 24 hours. Once approved, you can immediately go online and start accepting passenger rides.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),

                    if (isRejected) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.secondaryRed,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const DriverRegistrationScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.replay_rounded, size: 18),
                          label: const Text('Re-upload Documents & Re-submit'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ==============================================================
              // DRIVER APPLICATION DETAILS CARD
              // ==============================================================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Driver Partner Summary',
                          style: GoogleFonts.poppins(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: Text(
                            driver?.id ?? 'DRV-TN-1',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF1D4ED8),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    _buildDetailRow('Driver Name', driver?.name ?? 'Driver Partner'),
                    const SizedBox(height: 8),
                    _buildDetailRow('Mobile Number', '+91 ${driver?.phone ?? '-'}'),
                    const SizedBox(height: 8),
                    _buildDetailRow('Vehicle Category', driver?.vehicleCategory ?? 'Daily Ride (Mini Cab)'),
                    const SizedBox(height: 8),
                    _buildDetailRow('Vehicle Plate', driver?.vehicleNumber.isNotEmpty == true ? driver!.vehicleNumber : 'TN 38 -- ----'),
                    const SizedBox(height: 8),
                    _buildDetailRow('Operating District', driver?.city ?? 'Coimbatore'),
                    const SizedBox(height: 8),
                    _buildDetailRow('Verification Fee', '₹10 Paid (Complete ✓)'),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ==============================================================
              // VERIFICATION JOURNEY TIMELINE (5 STEPS)
              // ==============================================================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Verification Progress',
                          style: GoogleFonts.poppins(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Step 4 of 5',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildProgressStep(
                      stepNum: 1,
                      title: 'Personal & Vehicle Details',
                      subtitle: 'Submitted successfully',
                      isCompleted: true,
                    ),
                    _buildProgressStep(
                      stepNum: 2,
                      title: 'Documents Upload',
                      subtitle: 'Stored in server media folder',
                      isCompleted: true,
                    ),
                    _buildProgressStep(
                      stepNum: 3,
                      title: 'Bank KYC Details & ₹10 Fee',
                      subtitle: 'Configured for direct payout',
                      isCompleted: true,
                    ),
                    _buildProgressStep(
                      stepNum: 4,
                      title: 'Admin Document Verification',
                      subtitle: isRejected ? 'Verification Failed' : 'In Progress (Within 24 Hours)',
                      isActive: !isRejected,
                      isFailed: isRejected,
                    ),
                    _buildProgressStep(
                      stepNum: 5,
                      title: 'Duty Activation & Ride Access',
                      subtitle: 'Unlocks automatically upon approval',
                      isLast: true,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ==============================================================
              // UPLOADED VERIFICATION DOCUMENTS LIST
              // ==============================================================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Uploaded Documents',
                          style: GoogleFonts.poppins(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Saved in Server Media',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF166534),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildDocPreviewItem('Driver Passport Photo', driver?.profilePhotoPath),
                    _buildDocPreviewItem('Driving License (Front)', driver?.licenseFrontPath),
                    _buildDocPreviewItem('Driving License (Back)', driver?.licenseBackPath),
                    _buildDocPreviewItem('Vehicle RC Book', driver?.rcBookPath),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ==============================================================
              // REFRESH STATUS BUTTON (LIVE CHECK FROM DB)
              // ==============================================================
              SizedBox(
                width: double.infinity,
                height: buttonHeight,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryYellow,
                    foregroundColor: Colors.black,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isChecking ? null : () => _checkStatus(auth),
                  icon: _isChecking
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.black),
                        )
                      : const Icon(Icons.refresh_rounded, size: 20),
                  label: Text(
                    _isChecking ? 'Checking Admin Server...' : 'Check Approval Status',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Helpline Action Pill
              Center(
                child: TextButton.icon(
                  onPressed: () => _showHelpBottomSheet(context),
                  icon: const Icon(Icons.headset_mic_rounded, size: 16, color: AppColors.textSecondary),
                  label: Text(
                    'Need assistance? Contact Coimbatore Operations Team',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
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

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressStep({
    required int stepNum,
    required String title,
    required String subtitle,
    bool isCompleted = false,
    bool isActive = false,
    bool isFailed = false,
    bool isLast = false,
  }) {
    Color iconColor = const Color(0xFF9CA3AF);
    IconData icon = Icons.circle_outlined;

    if (isCompleted) {
      iconColor = AppColors.success;
      icon = Icons.check_circle_rounded;
    } else if (isFailed) {
      iconColor = AppColors.error;
      icon = Icons.cancel_rounded;
    } else if (isActive) {
      iconColor = const Color(0xFFD97706);
      icon = Icons.pending_rounded;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Icon(icon, color: iconColor, size: 22),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: isCompleted ? AppColors.success : const Color(0xFFE5E7EB),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: isActive || isCompleted ? FontWeight.w700 : FontWeight.w600,
                      color: isActive ? const Color(0xFFD97706) : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      color: isActive
                          ? const Color(0xFFD97706)
                          : (isCompleted ? AppColors.success : AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocPreviewItem(String title, String? filePath) {
    final bool hasFile = filePath != null && filePath.isNotEmpty;
    final bool isNetwork = hasFile && (filePath.startsWith('http://') || filePath.startsWith('https://'));
    final bool isLocal = hasFile && !isNetwork && File(filePath).existsSync();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              if (isNetwork)
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.network(
                    filePath,
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _buildFallbackDocIcon(),
                  ),
                )
              else if (isLocal)
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.file(
                    File(filePath),
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _buildFallbackDocIcon(),
                  ),
                )
              else
                _buildFallbackDocIcon(),
              const SizedBox(width: 12),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: hasFile ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              hasFile ? 'Uploaded ✓' : 'Pending',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: hasFile ? const Color(0xFF166534) : AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackDocIcon() {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.yellowLight,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Icon(
        Icons.description_rounded,
        color: AppColors.secondaryRed,
        size: 20,
      ),
    );
  }
}
