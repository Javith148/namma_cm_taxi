import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/navigation_provider.dart';
import '../auth/driver_login_screen.dart';
import '../earnings/bank_account_screen.dart';

class DriverProfileScreen extends StatelessWidget {
  const DriverProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final driver = authProvider.currentDriver;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Driver Profile & Account'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Official Driver ID Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFFC107),
                    Color(0xFFFFB300),
                    Color(0xFFFFA000),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryYellow.withOpacity(0.3),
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
                          const Icon(Icons.drive_eta_rounded, color: AppColors.secondaryRed, size: 26),
                          const SizedBox(width: 8),
                          Text(
                            'NAMMA CM DRIVER ID',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: AppColors.secondaryRedDark,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.verified, color: AppColors.success, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              'VERIFIED',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.white,
                          border: Border.all(color: AppColors.secondaryRed, width: 2),
                        ),
                        child: const Icon(Icons.person, size: 38, color: AppColors.secondaryRed),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              driver?.name ?? 'Suresh Kumar',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              'ID: ${driver?.id ?? 'DRV-TN-4521'}',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            Text(
                              'Phone: ${driver?.phone ?? '+91 98401 23456'}',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Colors.black26),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vehicle Registered',
                            style: GoogleFonts.inter(fontSize: 10, color: Colors.black54),
                          ),
                          Text(
                            driver?.vehicleNumber ?? 'TN 09 BK 4521',
                            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Vehicle Type',
                            style: GoogleFonts.inter(fontSize: 10, color: Colors.black54),
                          ),
                          Text(
                            driver?.vehicleModel.isNotEmpty == true
                                ? '${driver!.vehicleModel} (${driver.vehicleCategory})'
                                : (driver?.vehicleCategory ?? 'Cab'),
                            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Document Status Section
            Text(
              'KYC & Government Documents',
              style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            _buildDocTile('Driving License', driver?.licenseNumber.isNotEmpty == true ? driver!.licenseNumber : 'Not Provided', 'Uploaded ✓'),
            _buildDocTile('Vehicle RC Book', driver?.vehicleNumber.isNotEmpty == true ? driver!.vehicleNumber : 'Not Provided', 'Uploaded ✓'),
            _buildDocTile('Admin Review Status', driver?.accountStatus.name.toUpperCase() ?? 'PENDING', driver?.isApproved == true ? 'Approved ✓' : 'Under Review'),

            const SizedBox(height: 24),

            // Bank Account for Payout Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Bank Account & Passbook',
                  style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const BankAccountScreen()),
                    );
                  },
                  child: Text(
                    driver?.hasBankConfigured == true ? 'Edit' : 'Add Bank',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppColors.secondaryRed),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BankAccountScreen()),
                );
              },
              borderRadius: BorderRadius.circular(14),
              child: Builder(
                builder: (_) {
                  final bank = driver?.bankAccount;
                  final hasBank = bank != null && bank.isComplete;
                  final accNum = bank?.accountNumber ?? '';
                  final masked = accNum.length > 4
                      ? accNum.substring(accNum.length - 4)
                      : accNum;

                  return _buildDocTile(
                    (bank != null && bank.bankName.isNotEmpty)
                        ? bank.bankName
                        : 'Bank Account & Passbook Photo',
                    hasBank
                        ? 'A/C: ••••$masked (IFSC: ${bank.ifscCode})'
                        : 'Tap to upload passbook & bank details',
                    hasBank ? 'Verified ✓' : 'Action Required',
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // Welfare & Helpline
            Text(
              'Driver Support & Welfare',
              style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            _buildSupportTile(
              Icons.health_and_safety_rounded,
              'TN CM Driver Welfare Fund',
              'Medical insurance & accident cover of ₹5,00,000 enabled.',
            ),
            _buildSupportTile(
              Icons.support_agent_rounded,
              '24x7 Driver Emergency Helpline',
              'Toll-Free: 1800-425-4521 / SOS: 112',
            ),

            const SizedBox(height: 28),

            // Logout Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () async {
                  final navProvider = Provider.of<NavigationProvider>(context, listen: false);
                  await authProvider.logout();
                  navProvider.resetToHome();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const DriverLoginScreen()),
                      (route) => false,
                    );
                  }
                },
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text(
                  'Log Out',
                  style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildDocTile(String title, String subtitle, String status) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.description_rounded, size: 20, color: AppColors.secondaryRed),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(subtitle, style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.onlineGreenLight,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.success,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportTile(IconData icon, String title, String subtitle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: AppColors.yellowLight,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.secondaryRed, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700)),
                Text(subtitle, style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
