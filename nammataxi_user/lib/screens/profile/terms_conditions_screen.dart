import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Terms & Conditions',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.border, height: 1),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Badge & Last Updated
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      size: 16,
                      color: Color(0xFFD97706),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Effective Date: October 2026 • Version 2.4',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF92400E),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Welcome to Namma Taxi',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Please read these Terms and Conditions carefully before using our mobile application and platform services in Tamil Nadu.',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  height: 1.5,
                  color: const Color(0xFF475569),
                ),
              ),

              const SizedBox(height: 20),

              // Section 1
              _buildSectionCard(
                sectionNumber: '1',
                title: 'User Agreement & Acceptance',
                content:
                    'By downloading, accessing, or using the Namma Taxi User Application, you agree to be bound by these Terms and Conditions, our Privacy Policy, and any additional guidelines published within the app. If you do not agree to any part of these terms, you must refrain from using the platform.',
              ),

              const SizedBox(height: 14),

              // Section 2
              _buildSectionCard(
                sectionNumber: '2',
                title: 'User Account & Security',
                content:
                    'You are responsible for maintaining the confidentiality of your account credentials, login OTPs, and profile information. You agree to provide accurate, current, and complete details during registration and profile updates. Any activity originating from your registered account is your sole legal responsibility.',
              ),

              const SizedBox(height: 14),

              // Section 3
              _buildSectionCard(
                sectionNumber: '3',
                title: 'Transparent Meter & Upfront Fares',
                content:
                    'Namma Taxi is committed to honest, government-approved meter fares for auto rickshaws and fair per-kilometer upfront pricing for cabs. We do not enforce artificial surge multipliers. Standard waiting fees and toll charges are added strictly in accordance with local municipal regulations.',
              ),

              const SizedBox(height: 14),

              // Section 4
              _buildSectionCard(
                sectionNumber: '4',
                title: 'Payment & Gateway Processing',
                content:
                    'Payments can be made via Razorpay (UPI, GPay, PhonePe, Paytm, Debit/Credit Cards, NetBanking), Namma Taxi Wallet, or direct Cash to Driver at drop-off. Online payments are secured with 256-bit SSL encryption. In case of payment disputes or duplicate debits, refunds will be processed back to the original source within 15 to 30 minutes.',
              ),

              const SizedBox(height: 14),

              // Section 5
              _buildSectionCard(
                sectionNumber: '5',
                title: 'Cancellation & Waiting Time',
                content:
                    'Riders can cancel rides free of charge within 3 minutes of driver allocation. If a cancellation occurs after driver arrival or after 3 minutes, a nominal compensation fee may apply to support driver fuel expense. Drivers are requested to wait up to 5 minutes at the pickup spot.',
              ),

              const SizedBox(height: 14),

              // Section 6
              _buildSectionCard(
                sectionNumber: '6',
                title: 'Safety, SOS & Code of Conduct',
                content:
                    'We maintain zero tolerance towards abusive behavior, discrimination, or violation of traffic laws. Riders and drivers must treat each other with dignity. Emergency SOS buttons connect directly to our 24/7 safety dispatch team and local police control rooms.',
              ),

              const SizedBox(height: 14),

              // Section 7
              _buildSectionCard(
                sectionNumber: '7',
                title: 'Governing Law & Jurisdiction',
                content:
                    'These Terms and Conditions shall be governed by and construed in accordance with the laws of India. Any disputes arising out of or related to these terms shall be subject to the exclusive jurisdiction of the competent courts in Tamil Nadu, India.',
              ),

              const SizedBox(height: 20),

              // Footer Note
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.help_outline_rounded,
                      color: Color(0xFFD97706),
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Have questions about our Terms? Reach out anytime through the Support tab or email legal@nammataxi.com.',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: const Color(0xFF475569),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String sectionNumber,
    required String title,
    required String content,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFFFF9E6),
                ),
                child: Center(
                  child: Text(
                    sectionNumber,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFD97706),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            content,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              height: 1.55,
              color: const Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}

