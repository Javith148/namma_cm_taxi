import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_colors.dart';

class RideStartedSplashScreen extends StatefulWidget {
  final String rideOtp;
  final String driverName;
  final String vehicleName;
  final String vehicleNumber;
  final IconData vehicleIcon;
  final String pickupLocation;
  final String dropLocation;

  const RideStartedSplashScreen({
    super.key,
    required this.rideOtp,
    required this.driverName,
    required this.vehicleName,
    required this.vehicleNumber,
    required this.vehicleIcon,
    this.pickupLocation = 'Pickup Location',
    this.dropLocation = 'Drop Location',
  });

  @override
  State<RideStartedSplashScreen> createState() =>
      _RideStartedSplashScreenState();
}

class _RideStartedSplashScreenState extends State<RideStartedSplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _vehicleController;
  late Animation<double> _vehicleAnimation;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  Timer? _autoCloseTimer;
  int _countdownSeconds = 2;
  Timer? _countdownTimer;

  bool get _isAuto {
    final lower = widget.vehicleName.toLowerCase();
    return lower.contains('auto') ||
        widget.vehicleIcon == Icons.electric_rickshaw;
  }

  bool get _isBike {
    final lower = widget.vehicleName.toLowerCase();
    return lower.contains('bike') || widget.vehicleIcon == Icons.two_wheeler;
  }

  Color get _accentColor {
    if (_isAuto) return const Color(0xFFF59E0B); // Amber / Auto Yellow
    if (_isBike) return const Color(0xFFEF4444); // Red
    return const Color(0xFF2563EB); // Royal Blue
  }

  @override
  void initState() {
    super.initState();

    // 1. Vehicle smooth Left-to-Right gliding animation
    _vehicleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _vehicleAnimation = CurvedAnimation(
      parent: _vehicleController,
      curve: Curves.easeInOutCubic,
    );

    _vehicleController.forward();

    // 2. Subtle fade in for content
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );

    _fadeController.forward();

    // Snappy 2.5s countdown and auto-navigation to live route
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_countdownSeconds > 1) {
        setState(() {
          _countdownSeconds--;
        });
      } else {
        timer.cancel();
      }
    });

    _autoCloseTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    });
  }

  @override
  void dispose() {
    _vehicleController.dispose();
    _fadeController.dispose();
    _autoCloseTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final otpDigits = widget.rideOtp.isNotEmpty
        ? widget.rideOtp.split('')
        : ['7', '3', '9', '2'];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = constraints.maxWidth;

            return FadeTransition(
              opacity: _fadeAnimation,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 12),

                    // Top Badge: Clean Minimalist Pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF10B981),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'NAMMA TAXI • LIVE TRIP',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF475569),
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Green Success Check Circle
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF86EFAC),
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Color(0xFF15803D),
                        size: 32,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Clean, Professional Typography
                    Text(
                      'OTP Verified',
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'உங்க பயணம் தொடங்கியது • Safe Journey!',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF059669),
                      ),
                    ),

                    const Spacer(),

                    // 3. ELEGANT, CLEAN VEHICLE ANIMATION (LEFT TO RIGHT ACROSS SCREEN)
                    SizedBox(
                      height: 150,
                      width: double.infinity,
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          // Sleek Minimalist Road Line
                          Positioned(
                            left: 20,
                            right: 20,
                            bottom: 28,
                            child: Container(
                              height: 3,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE2E8F0),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),

                          // Left Pickup Point Pin
                          Positioned(
                            left: 8,
                            bottom: 14,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF10B981),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.my_location_rounded,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'PICKUP',
                                  style: GoogleFonts.inter(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF94A3B8),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Right Destination Flag Pin
                          Positioned(
                            right: 8,
                            bottom: 14,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFEF4444),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.flag_rounded,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'DROP',
                                  style: GoogleFonts.inter(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF94A3B8),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Animated Moving Vehicle (Large, Prominent, gliding Left to Right)
                          AnimatedBuilder(
                            animation: _vehicleAnimation,
                            builder: (context, child) {
                              const vehicleBoxWidth = 150.0;
                              // Starts from offscreen left (-vehicleBoxWidth) and moves towards offscreen right (screenWidth + 20)
                              final currentX = -vehicleBoxWidth +
                                  (screenWidth + vehicleBoxWidth + 30) *
                                      _vehicleAnimation.value;

                              return Positioned(
                                left: currentX,
                                bottom: 18,
                                child: _buildCleanVehicle(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),

                    // 4. Clean Route & Driver Summary Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          // Driver & Vehicle row
                          Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Icon(
                                  widget.vehicleIcon,
                                  color: _accentColor,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.driverName,
                                      style: GoogleFonts.poppins(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF0F172A),
                                      ),
                                    ),
                                    Text(
                                      '${widget.vehicleName} • ${widget.vehicleNumber}',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // OTP Digits
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: otpDigits.map((digit) {
                                  return Container(
                                    margin: const EdgeInsets.only(left: 3),
                                    width: 22,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: const Color(0xFFCBD5E1)),
                                    ),
                                    child: Center(
                                      child: Text(
                                        digit,
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),
                          const Divider(height: 1, color: Color(0xFFE2E8F0)),
                          const SizedBox(height: 12),

                          // Route summary (Pickup -> Drop)
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFF10B981),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  widget.pickupLocation,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 14,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFFEF4444),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  widget.dropLocation,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Continue Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop(true);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F172A),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Go to Live Route ($_countdownSeconds s)',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Clean, professional vehicle graphic moving from left to right
  Widget _buildCleanVehicle() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Category Label Tag above vehicle
        Container(
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            widget.vehicleName.toUpperCase(),
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.8,
            ),
          ),
        ),
        const SizedBox(height: 6),

        // Aerodynamic Speed Trails + Prominent Vehicle Chassis
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Dynamic subtle wind/speed streaks trailing behind
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  width: 22,
                  height: 2.5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: LinearGradient(
                      colors: [
                        _accentColor.withValues(alpha: 0.0),
                        _accentColor.withValues(alpha: 0.5),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 34,
                  height: 3,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: LinearGradient(
                      colors: [
                        _accentColor.withValues(alpha: 0.0),
                        _accentColor.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 18,
                  height: 2.5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: LinearGradient(
                      colors: [
                        _accentColor.withValues(alpha: 0.0),
                        _accentColor.withValues(alpha: 0.4),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 6),

            // Prominent Vehicle Icon Box
            Container(
              width: 96,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFE2E8F0),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _accentColor.withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  widget.vehicleIcon,
                  size: 50,
                  color: _accentColor,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
