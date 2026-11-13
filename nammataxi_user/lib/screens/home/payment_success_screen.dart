import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';

/// Payment & Ride Confirmation Success Screen
/// Recreated from user reference design with rich smooth animations,
/// glowing sunburst, city skyline, asphalt road, cruising taxi,
/// dashed trajectory path, destination pin, and charcoal fare card.
class PaymentSuccessScreen extends StatefulWidget {
  final double fare;
  final String currency;
  final String? bookingId;
  final String driverName;
  final String vehicleName;
  final String vehicleNumber;
  final int etaMinutes;
  final String? paymentId;
  final String paymentMethod;
  final VoidCallback? onViewDetails;

  const PaymentSuccessScreen({
    super.key,
    this.fare = 24.80,
    this.currency = '₹',
    this.bookingId,
    this.driverName = 'Rajesh Kumar',
    this.vehicleName = 'Taxi',
    this.vehicleNumber = 'TN 38 BZ 9821',
    this.etaMinutes = 4,
    this.paymentId,
    this.paymentMethod = 'Online / UPI',
    this.onViewDetails,
  });

  /// Convenient static helper to show this screen as a full-page modal/route
  static Future<bool?> push(
    BuildContext context, {
    double fare = 24.80,
    String currency = '₹',
    String? bookingId,
    String driverName = 'Rajesh Kumar',
    String vehicleName = 'Taxi',
    String vehicleNumber = 'TN 38 BZ 9821',
    int etaMinutes = 4,
    String? paymentId,
    String paymentMethod = 'Online / UPI',
    VoidCallback? onViewDetails,
  }) {
    return Navigator.push<bool>(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (context, animation, secondaryAnimation) =>
            FadeTransition(
          opacity: animation,
          child: PaymentSuccessScreen(
            fare: fare,
            currency: currency,
            bookingId: bookingId,
            driverName: driverName,
            vehicleName: vehicleName,
            vehicleNumber: vehicleNumber,
            etaMinutes: etaMinutes,
            paymentId: paymentId,
            paymentMethod: paymentMethod,
            onViewDetails: onViewDetails,
          ),
        ),
      ),
    );
  }

  @override
  State<PaymentSuccessScreen> createState() => _PaymentSuccessScreenState();
}

class _PaymentSuccessScreenState extends State<PaymentSuccessScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _idleLoopController;

  // Staggered Entrance Animations
  late Animation<double> _checkScaleAnimation;
  late Animation<double> _sunburstAnimation;
  late Animation<double> _cityOpacityAnimation;
  late Animation<double> _carDriveAnimation;
  late Animation<double> _trajectoryAnimation;
  late Animation<double> _pinScaleAnimation;
  late Animation<double> _contentSlideAnimation;
  late Animation<double> _contentFadeAnimation;
  late Animation<double> _cardSlideAnimation;

  @override
  void initState() {
    super.initState();

    // 1. Main entrance choreographer (2.4s total)
    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    // 2. Idle gentle loop (car micro-bounce and sunburst breathing)
    _idleLoopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    // Staggered intervals:
    // a. Checkmark pop in with elastic bounce (0% -> 35%)
    _checkScaleAnimation = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.00, 0.35, curve: Curves.elasticOut),
    );

    // b. Sunburst rays radiation (15% -> 50%)
    _sunburstAnimation = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.15, 0.50, curve: Curves.easeOutQuad),
    );

    // c. City skyline silhouette fade in (10% -> 40%)
    _cityOpacityAnimation = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.10, 0.40, curve: Curves.easeIn),
    );

    // d. Yellow taxi cab driving onto the road (20% -> 70%)
    _carDriveAnimation = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.20, 0.70, curve: Curves.easeOutCubic),
    );

    // e. Dashed golden trajectory arc drawing (45% -> 85%)
    _trajectoryAnimation = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.45, 0.85, curve: Curves.easeInOut),
    );

    // f. Destination pin drop & elastic bounce (70% -> 95%)
    _pinScaleAnimation = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.70, 0.95, curve: Curves.elasticOut),
    );

    // g. Status pill & text entrance (55% -> 85%)
    _contentSlideAnimation = Tween<double>(begin: 20.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.55, 0.85, curve: Curves.easeOutCubic),
      ),
    );
    _contentFadeAnimation = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.55, 0.85, curve: Curves.easeIn),
    );

    // h. Bottom Slate Fare Card & Yellow Button slide up (65% -> 100%)
    _cardSlideAnimation = Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.65, 1.00, curve: Curves.easeOutCubic),
      ),
    );

    // Start entrance animation
    _mainController.forward();
  }

  @override
  void dispose() {
    _mainController.dispose();
    _idleLoopController.dispose();
    super.dispose();
  }

  void _replayAnimation() {
    _mainController.reset();
    _mainController.forward();
  }

  void _handleViewRideDetails() {
    if (widget.onViewDetails != null) {
      widget.onViewDetails!();
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedFare = widget.currency == '₹'
        ? '${widget.currency}${widget.fare.toStringAsFixed(widget.fare.truncateToDouble() == widget.fare ? 0 : 2)}'
        : '${widget.currency}${widget.fare.toStringAsFixed(2)}';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // -------------------------------------------------------------
            // TOP HEADER BAR (Logo Box | "ride" / "NAMMA CM TAXI" | Secure Payment)
            // -------------------------------------------------------------
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              child: Row(
                children: [
                  // Yellow square rounded vehicle icon
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFC107),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFFC107).withOpacity(0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.local_taxi_rounded,
                        color: Color(0xFF111827),
                        size: 24,
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Brand / Ride Heading
                  Text(
                    'ride',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFF59E0B),
                      letterSpacing: -0.3,
                    ),
                  ),

                  const Spacer(),

                  // Secure Payment Pill Badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFE5E7EB),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.verified_user_rounded,
                          color: Color(0xFFF59E0B),
                          size: 13,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Secure payment',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // -------------------------------------------------------------
            // ANIMATED ILLUSTRATION CANVAS
            // (Sunburst + Success Circle + Skyline + Road + Cruising Car + Arc)
            // -------------------------------------------------------------
            Expanded(
              flex: 5,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return AnimatedBuilder(
                    animation: Listenable.merge([
                      _mainController,
                      _idleLoopController,
                    ]),
                    builder: (context, child) {
                      return CustomPaint(
                        size: Size(constraints.maxWidth, constraints.maxHeight),
                        painter: _PaymentIllustrationPainter(
                          checkScale: _checkScaleAnimation.value,
                          sunburstProgress: _sunburstAnimation.value,
                          cityOpacity: _cityOpacityAnimation.value,
                          carDriveProgress: _carDriveAnimation.value,
                          trajectoryProgress: _trajectoryAnimation.value,
                          pinScale: _pinScaleAnimation.value,
                          idleBobbing:
                              (math.sin(_idleLoopController.value * 2 * math.pi) *
                                  1.8),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // -------------------------------------------------------------
            // STATUS BADGE & DESCRIPTIVE SUBTITLE
            // -------------------------------------------------------------
            AnimatedBuilder(
              animation: _mainController,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _contentSlideAnimation.value),
                  child: Opacity(
                    opacity: _contentFadeAnimation.value,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        children: [
                          // Yellow Pill: "RIDE BOOKED · YOU'RE ON YOUR WAY"
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 7),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      const Color(0xFFF59E0B).withOpacity(0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              "RIDE BOOKED · YOU'RE ON YOUR WAY",
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFFD97706),
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Explanatory Subtitle
                          Text(
                            'Your ride is confirmed and paid for. Your taxi is heading to you now.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              color: const Color(0xFF9CA3AF),
                              fontWeight: FontWeight.w500,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 18),

            // -------------------------------------------------------------
            // BOTTOM SECTION: SLATE FARE CARD + YELLOW ACTION BUTTON + REPLAY
            // -------------------------------------------------------------
            AnimatedBuilder(
              animation: _mainController,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _cardSlideAnimation.value),
                  child: Opacity(
                    opacity: _cardSlideAnimation.value == 50.0
                        ? 0.0
                        : ((50.0 - _cardSlideAnimation.value) / 50.0)
                            .clamp(0.0, 1.0),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Sleek Charcoal / Slate Card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(22.0),
                            decoration: BoxDecoration(
                              color: const Color(0xFF374151), // Dark Slate
                              borderRadius: BorderRadius.circular(24.0),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.18),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                // Row 1: TOTAL FARE + Amount + "Paid in full"
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'TOTAL FARE',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF9CA3AF),
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          formattedFare,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 28,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF1F2937),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: const Color(0xFF4B5563),
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.check_circle_rounded,
                                            color: Color(0xFF34D399), // Emerald
                                            size: 15,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            'Paid in full',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFFE5E7EB),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 18),
                                Container(
                                  height: 1,
                                  color:
                                      const Color(0xFF4B5563).withOpacity(0.6),
                                ),
                                const SizedBox(height: 16),

                                // Row 2: "Taxi assigned" + "Arriving in X min"
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.local_taxi_rounded,
                                          color: Color(0xFFD1D5DB),
                                          size: 16,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${widget.vehicleName} assigned',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFFE5E7EB),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.access_time_rounded,
                                          color: Color(0xFFD1D5DB),
                                          size: 16,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Arriving in ${widget.etaMinutes} min',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFFE5E7EB),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Large Yellow Action Button: "View ride details →"
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _handleViewRideDetails,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFC107),
                                foregroundColor: const Color(0xFF111827),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                shadowColor: Colors.transparent,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'View ride details',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 18,
                                    color: Color(0xFF111827),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // "↺ Replay the moment" Replay Action
                          GestureDetector(
                            onTap: _replayAnimation,
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16.0, vertical: 6.0),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.replay_rounded,
                                    size: 14,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Replay the moment',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF9CA3AF),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// VECTOR ILLUSTRATION CUSTOM PAINTER
// =============================================================================
class _PaymentIllustrationPainter extends CustomPainter {
  final double checkScale;
  final double sunburstProgress;
  final double cityOpacity;
  final double carDriveProgress;
  final double trajectoryProgress;
  final double pinScale;
  final double idleBobbing;

  _PaymentIllustrationPainter({
    required this.checkScale,
    required this.sunburstProgress,
    required this.cityOpacity,
    required this.carDriveProgress,
    required this.trajectoryProgress,
    required this.pinScale,
    required this.idleBobbing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Center coordinates for the glowing checkmark disc
    final checkCenter = Offset(w * 0.50, h * 0.20);

    // -------------------------------------------------------------------------
    // 1. RADIATING SUNBURST RAYS & GLOWING AURA
    // -------------------------------------------------------------------------
    if (checkScale > 0.05) {
      // Ambient radial glow behind the checkmark
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFEF08A).withOpacity(0.55 * checkScale),
            const Color(0xFFFDE047).withOpacity(0.20 * checkScale),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(
          Rect.fromCircle(center: checkCenter, radius: 64 * checkScale),
        );
      canvas.drawCircle(checkCenter, 64 * checkScale, glowPaint);

      // Radiating golden rays (10 rays)
      final rayCount = 10;
      final rayPaint = Paint()
        ..color = const Color(0xFFF59E0B)
            .withOpacity(((1.0 - sunburstProgress * 0.3) * checkScale).clamp(0.0, 0.75))
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;

      final innerR = 34.0 * checkScale;
      final outerR = (44.0 + sunburstProgress * 10.0) * checkScale;

      for (int i = 0; i < rayCount; i++) {
        // Skip bottom-most rays to keep the skyline clean
        final angle = (i * (2 * math.pi / rayCount)) - (math.pi / 2);
        if (angle > math.pi * 0.25 && angle < math.pi * 0.75) continue;

        final p1 = Offset(
          checkCenter.dx + innerR * math.cos(angle),
          checkCenter.dy + innerR * math.sin(angle),
        );
        final p2 = Offset(
          checkCenter.dx + outerR * math.cos(angle),
          checkCenter.dy + outerR * math.sin(angle),
        );
        canvas.drawLine(p1, p2, rayPaint);
      }
    }

    // -------------------------------------------------------------------------
    // 2. CITY SKYLINE SILHOUETTE (Dark charcoal buildings with lit windows)
    // -------------------------------------------------------------------------
    if (cityOpacity > 0.02) {
      _drawCitySkyline(canvas, size, cityOpacity);
    }

    // -------------------------------------------------------------------------
    // 3. ASPHALT ROADWAY (Curved dark road with dashed center markings)
    // -------------------------------------------------------------------------
    _drawAsphaltRoad(canvas, size);

    // -------------------------------------------------------------------------
    // 4. GOLDEN DASHED TRAJECTORY ARC
    // -------------------------------------------------------------------------
    final carX = -70.0 + (w * 0.22 - (-70.0)) * carDriveProgress;
    final carY = _roadTopY(carX + 26, size) - 18.0 + idleBobbing;
    final pinTarget = Offset(w * 0.82, h * 0.55);

    if (trajectoryProgress > 0.05) {
      _drawTrajectoryArc(
        canvas: canvas,
        start: Offset(carX + 46, carY + 8),
        end: pinTarget,
        progress: trajectoryProgress,
        size: size,
      );
    }

    // -------------------------------------------------------------------------
    // 5. DESTINATION MAP PIN MARKER (Teardrop pin with center target)
    // -------------------------------------------------------------------------
    if (pinScale > 0.05) {
      _drawDestinationPin(canvas, pinTarget, pinScale);
    }

    // -------------------------------------------------------------------------
    // 6. SIDE-VIEW YELLOW TAXI CAB (Vector with wheels, windows, TAXI board)
    // -------------------------------------------------------------------------
    if (carDriveProgress > 0.01) {
      _drawTaxiCab(
        canvas: canvas,
        carX: carX,
        carY: carY,
        size: size,
      );
    }

    // -------------------------------------------------------------------------
    // 7. GOLDEN SUCCESS CIRCLE & THICK CHECKMARK (Rendered on top for clarity)
    // -------------------------------------------------------------------------
    if (checkScale > 0.05) {
      _drawSuccessCheckmark(canvas, checkCenter, checkScale);
    }
  }

  /// Height of the sloping asphalt road at any given X coordinate
  double _roadTopY(double x, Size size) {
    // Gentle upward slope from left (0.84*h) to right (0.74*h)
    return size.height * 0.84 - (x / size.width) * (size.height * 0.10);
  }

  void _drawCitySkyline(Canvas canvas, Size size, double opacity) {
    final w = size.width;
    final h = size.height;

    // Building definitions: [xPercent, widthPercent, heightPx, color]
    final buildings = [
      [0.08, 0.11, h * 0.26, const Color(0xFF4B5563)],
      [0.20, 0.13, h * 0.35, const Color(0xFF374151)],
      [0.34, 0.15, h * 0.44, const Color(0xFF1F2937)],
      [0.50, 0.14, h * 0.38, const Color(0xFF111827)],
      [0.65, 0.12, h * 0.41, const Color(0xFF374151)],
      [0.78, 0.11, h * 0.29, const Color(0xFF4B5563)],
      [0.90, 0.08, h * 0.22, const Color(0xFF6B7280)],
    ];

    for (final b in buildings) {
      final bx = w * (b[0] as double);
      final bw = w * (b[1] as double);
      final bh = b[2] as double;
      final color = (b[3] as Color).withOpacity(opacity);

      final rect = Rect.fromLTWH(bx, h * 0.84 - bh, bw, bh + 30);
      final rrect = RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.circular(3),
        topRight: const Radius.circular(3),
      );

      canvas.drawRRect(rrect, Paint()..color = color);

      // Lit / unlit architectural windows
      final windowPaint = Paint();
      final winCols = 3;
      final winRows = 6;
      final winW = 3.5;
      final winH = 4.5;
      final padX = (bw - (winCols * winW)) / (winCols + 1);

      for (int r = 0; r < winRows; r++) {
        final wy = rect.top + 10 + r * 11;
        if (wy > h * 0.75) break;

        for (int c = 0; c < winCols; c++) {
          final wx = bx + padX + c * (winW + padX);
          final isLit = ((r * 3 + c + (b[0] as double) * 10).toInt() % 3 == 0);
          windowPaint.color = isLit
              ? const Color(0xFFFDE047).withOpacity(0.40 * opacity)
              : const Color(0xFFE5E7EB).withOpacity(0.12 * opacity);

          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(wx, wy, winW, winH),
              const Radius.circular(0.8),
            ),
            windowPaint,
          );
        }
      }
    }
  }

  void _drawAsphaltRoad(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Dark asphalt roadway polygon
    final roadPath = Path()
      ..moveTo(0, _roadTopY(0, size))
      ..lineTo(w, _roadTopY(w, size))
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final roadPaint = Paint()..color = const Color(0xFF1E2024);
    canvas.drawPath(roadPath, roadPaint);

    // Subtle curb highlight line
    final curbPaint = Paint()
      ..color = const Color(0xFF374151)
      ..strokeWidth = 2.0;
    canvas.drawLine(
      Offset(0, _roadTopY(0, size)),
      Offset(w, _roadTopY(w, size)),
      curbPaint,
    );

    // White dashed center line along road
    final dashPaint = Paint()
      ..color = Colors.white.withOpacity(0.70)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    const dashWidth = 10.0;
    const dashSpace = 8.0;
    double currentX = 10.0;

    while (currentX < w - 10) {
      final y1 = _roadTopY(currentX, size) + 16.0;
      final y2 = _roadTopY(currentX + dashWidth, size) + 16.0;
      canvas.drawLine(
        Offset(currentX, y1),
        Offset(currentX + dashWidth, y2),
        dashPaint,
      );
      currentX += dashWidth + dashSpace;
    }
  }

  void _drawTrajectoryArc({
    required Canvas canvas,
    required Offset start,
    required Offset end,
    required double progress,
    required Size size,
  }) {
    final w = size.width;
    final h = size.height;

    // Cubic bezier curve rising smoothly from car towards destination pin
    final fullPath = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        w * 0.50,
        start.dy - 10,
        w * 0.65,
        h * 0.62,
        end.dx,
        end.dy,
      );

    for (final metric in fullPath.computeMetrics()) {
      final extracted = metric.extractPath(0, metric.length * progress);

      // Draw dashed trajectory
      final dashPaint = Paint()
        ..color = const Color(0xFFF59E0B)
        ..strokeWidth = 2.8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      // Outer glow for trajectory
      final glowPaint = Paint()
        ..color = const Color(0xFFFDE68A).withOpacity(0.40)
        ..strokeWidth = 5.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(extracted, glowPaint);
      canvas.drawPath(extracted, dashPaint);
    }
  }

  void _drawDestinationPin(Canvas canvas, Offset target, double scale) {
    canvas.save();
    canvas.translate(target.dx, target.dy);
    canvas.scale(scale);

    // Soft drop shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawOval(
      const Rect.fromLTWH(-8, 1, 16, 5),
      shadowPaint,
    );

    // Teardrop Pin Path
    final pinPath = Path()
      ..moveTo(0, 0)
      ..cubicTo(-9, -12, -9, -24, 0, -24)
      ..cubicTo(9, -24, 9, -12, 0, 0)
      ..close();

    // Fill Yellow Pin
    canvas.drawPath(pinPath, Paint()..color = const Color(0xFFFFC107));

    // Pin Black Border
    canvas.drawPath(
      pinPath,
      Paint()
        ..color = const Color(0xFF111827)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    // Pin Inner Black Target Circle
    canvas.drawCircle(
      const Offset(0, -14),
      4.0,
      Paint()..color = const Color(0xFF111827),
    );

    canvas.restore();
  }

  void _drawTaxiCab({
    required Canvas canvas,
    required double carX,
    required double carY,
    required Size size,
  }) {
    canvas.save();
    canvas.translate(carX, carY);

    // 1. Soft wheel shadow under taxi
    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(2, 20, 52, 5),
        const Radius.circular(3),
      ),
      shadowPaint,
    );

    // 2. Headlight Warm Beam casting onto the road
    final beamPath = Path()
      ..moveTo(52, 11)
      ..lineTo(105, 3)
      ..lineTo(115, 23)
      ..lineTo(52, 17)
      ..close();

    final beamPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFFDE047).withOpacity(0.40),
          Colors.transparent,
        ],
        stops: const [0.0, 1.0],
      ).createShader(const Rect.fromLTWH(52, 3, 65, 20));
    canvas.drawPath(beamPath, beamPaint);

    // 3. Lower Taxi Body (Vibrant Yellow rounded chassis)
    final bodyRect = RRect.fromRectAndCorners(
      const Rect.fromLTWH(2, 8, 52, 12),
      topLeft: const Radius.circular(5),
      topRight: const Radius.circular(6),
      bottomLeft: const Radius.circular(3),
      bottomRight: const Radius.circular(3),
    );
    canvas.drawRRect(bodyRect, Paint()..color = const Color(0xFFFFC107));

    // Dark chassis outline
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = const Color(0xFF111827)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // 4. Cabin & Windows (Upper body)
    final cabinPath = Path()
      ..moveTo(10, 8)
      ..lineTo(16, 0)
      ..lineTo(38, 0)
      ..lineTo(45, 8)
      ..close();

    // Dark window tint
    canvas.drawPath(cabinPath, Paint()..color = const Color(0xFF111827));

    // Front & Rear Glass Dividers (Window Panes)
    final windowPanePaint = Paint()..color = const Color(0xFF374151);
    // Rear side window
    canvas.drawPath(
      Path()
        ..moveTo(13, 7)
        ..lineTo(18, 2)
        ..lineTo(25, 2)
        ..lineTo(25, 7)
        ..close(),
      windowPanePaint,
    );
    // Front side window
    canvas.drawPath(
      Path()
        ..moveTo(27, 7)
        ..lineTo(27, 2)
        ..lineTo(36, 2)
        ..lineTo(42, 7)
        ..close(),
      windowPanePaint,
    );

    // 5. Roof Taxi Board (Yellow & Black Sign)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(23, -4, 12, 4),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0xFF111827),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(24, -3.5, 10, 3),
        const Radius.circular(1),
      ),
      Paint()..color = const Color(0xFFFFC107),
    );

    // 6. Front Headlight Lens & Red Taillight
    // Headlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(51, 10, 3, 4),
        const Radius.circular(1),
      ),
      Paint()..color = const Color(0xFFFFFBEB),
    );
    // Taillight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(1, 10, 2.5, 4),
        const Radius.circular(1),
      ),
      Paint()..color = const Color(0xFFDC2626),
    );

    // 7. Wheels & Tires
    _drawWheel(canvas, 14, 19);
    _drawWheel(canvas, 42, 19);

    canvas.restore();
  }

  void _drawWheel(Canvas canvas, double cx, double cy) {
    // Outer black tire
    canvas.drawCircle(
      Offset(cx, cy),
      5.8,
      Paint()..color = const Color(0xFF111827),
    );
    // Silver rim
    canvas.drawCircle(
      Offset(cx, cy),
      3.0,
      Paint()..color = const Color(0xFF9CA3AF),
    );
    // Hub center
    canvas.drawCircle(
      Offset(cx, cy),
      1.2,
      Paint()..color = const Color(0xFF111827),
    );
  }

  void _drawSuccessCheckmark(Canvas canvas, Offset center, double scale) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);

    // Soft yellow glow shadow
    canvas.drawCircle(
      Offset.zero,
      27,
      Paint()
        ..color = const Color(0xFFF59E0B).withOpacity(0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Yellow Circular Disc
    canvas.drawCircle(
      Offset.zero,
      26,
      Paint()..color = const Color(0xFFFFC107),
    );

    // Black Disc Border
    canvas.drawCircle(
      Offset.zero,
      26,
      Paint()
        ..color = const Color(0xFF111827)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );

    // Bold Black Checkmark
    final checkPath = Path()
      ..moveTo(-9, 0)
      ..lineTo(-2, 7)
      ..lineTo(10, -5);

    canvas.drawPath(
      checkPath,
      Paint()
        ..color = const Color(0xFF111827)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PaymentIllustrationPainter oldDelegate) {
    return oldDelegate.checkScale != checkScale ||
        oldDelegate.sunburstProgress != sunburstProgress ||
        oldDelegate.cityOpacity != cityOpacity ||
        oldDelegate.carDriveProgress != carDriveProgress ||
        oldDelegate.trajectoryProgress != trajectoryProgress ||
        oldDelegate.pinScale != pinScale ||
        oldDelegate.idleBobbing != idleBobbing;
  }
}
