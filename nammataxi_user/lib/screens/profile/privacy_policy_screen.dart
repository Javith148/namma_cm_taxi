import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Privacy Policy',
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
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      size: 16,
                      color: Color(0xFF059669),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Your Privacy Matters • Updated October 2026',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF047857),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Namma Taxi Privacy Policy',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'This policy explains how Namma Taxi collects, utilizes, safeguards, and respects your personal data when using our mobility services across Tamil Nadu.',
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
                title: 'Information We Collect',
                content:
                    'When you register and use Namma Taxi, we collect information necessary to provide seamless rides. This includes your name, verified phone number, email address, gender, date of birth, and trip preferences. Financial details like bank credentials or card numbers are processed directly through PCI-DSS certified Razorpay gateways and are never stored on our servers.',
              ),

              const SizedBox(height: 14),

              // Section 2
              _buildSectionCard(
                sectionNumber: '2',
                title: 'Real-Time Location & GPS Usage',
                content:
                    'Location access is fundamental to taxi hailing. We collect real-time device GPS coordinates only when the app is active or when a ride is in progress. This enables us to match you with the nearest driver, calculate exact distance & meter fares, and share live location with your emergency guardians when you trigger SOS.',
              ),

              const SizedBox(height: 14),

              // Section 3
              _buildSectionCard(
                sectionNumber: '3',
                title: 'How We Utilize Your Data',
                content:
                    'Your data is strictly utilized for core service fulfillment: facilitating ride bookings, dispatching drivers, processing invoices, providing customer care via Tamil & English AI chatbot, and preventing fraud or abuse. We do not sell or monetize your personal information to third-party advertisers.',
              ),

              const SizedBox(height: 14),

              // Section 4
              _buildSectionCard(
                sectionNumber: '4',
                title: 'Information Sharing & Safety Protocols',
                content:
                    'During an active ride, only necessary details (first name, pickup location, drop destination) are shared with your allocated driver. In emergency situations where the SOS button is triggered, live trip telemetry is shared with our 24/7 security team and authorized law enforcement authorities for passenger safety.',
              ),

              const SizedBox(height: 14),

              // Section 5
              _buildSectionCard(
                sectionNumber: '5',
                title: 'Data Security & Encryption',
                content:
                    'We implement industry-grade security protocols, including 256-bit SSL encryption, tokenized authentication sessions, and hardened databases to protect your sensitive information from unauthorized access, alteration, or disclosure.',
              ),

              const SizedBox(height: 14),

              // Section 6
              _buildSectionCard(
                sectionNumber: '6',
                title: 'Your Privacy Rights & Account Controls',
                content:
                    'You retain full authority over your personal data. You can inspect, update, or edit your profile directly from the Edit Profile screen at any time. You can also request complete deletion of your account and ride history by writing to privacy@nammataxi.com.',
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
                      Icons.lock_outline_rounded,
                      color: Color(0xFF059669),
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Committed to data security and digital sovereignty under the Digital Personal Data Protection Act, 2023.',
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
                  color: Color(0xFFECFDF5),
                ),
                child: Center(
                  child: Text(
                    sectionNumber,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF059669),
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

