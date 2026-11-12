import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';

class DutyStatusBar extends StatelessWidget {
  final bool isOnline;
  final String driverName;
  final String city;
  final ValueChanged<bool> onToggleDuty;
  final VoidCallback onSimulateRide;

  const DutyStatusBar({
    super.key,
    required this.isOnline,
    required this.driverName,
    required this.city,
    required this.onToggleDuty,
    required this.onSimulateRide,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Driver Avatar & Greeting
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isOnline ? AppColors.yellowLight : AppColors.offlineGreyLight,
                  border: Border.all(
                    color: isOnline ? AppColors.primaryYellow : AppColors.offlineGrey,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.drive_eta_rounded,
                    color: isOnline ? AppColors.secondaryRed : AppColors.offlineGrey,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Welcome $driverName 👋',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isOnline ? AppColors.onlineGreen : AppColors.offlineGrey,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isOnline ? '$city • On Duty' : '$city • Offline',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isOnline ? AppColors.success : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),

          // Actions: Simulate Demo Ride + Online Toggle
          Row(
            children: [
              // Test Demo Trigger (Quick button for agent/user test)
              if (isOnline)
                IconButton(
                  tooltip: 'Simulate Incoming Ride Request',
                  icon: const Icon(Icons.flash_on_rounded, color: AppColors.secondaryRed, size: 22),
                  onPressed: onSimulateRide,
                ),

              // Duty Pill Switch
              InkWell(
                onTap: () => onToggleDuty(!isOnline),
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isOnline ? AppColors.onlineGreen : AppColors.offlineGreyLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isOnline ? AppColors.onlineGreen : AppColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isOnline ? Icons.power_settings_new_rounded : Icons.pause_circle_outline_rounded,
                        size: 16,
                        color: isOnline ? Colors.white : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isOnline ? 'ONLINE' : 'GO ONLINE',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isOnline ? Colors.white : AppColors.textPrimary,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
