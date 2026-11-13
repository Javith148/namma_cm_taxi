import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../auth/login_screen.dart';
import '../main_layout_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _driveController;
  bool _navigated = false;
  Future<void>? _authFuture;

  @override
  void initState() {
    super.initState();

    // Steady, calm cruising speed across the entire half-circle road
    _driveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );

    _driveController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _navigateNext();
      }
    });

    // Wait for first frame paint + image decoding + cold-boot settle before starting car
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _authFuture = Provider.of<AuthProvider>(context, listen: false).checkAuthStatus();

      await Future.wait([
        precacheImage(const AssetImage('assets/vehicles/cab_top.png'), context),
        precacheImage(const AssetImage('assets/images/app_logo.png'), context),
      ]);

      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      _driveController.forward();
    });
  }

  Future<void> _navigateNext() async {
    if (_navigated || !mounted) return;
    _navigated = true;

    if (_authFuture != null) {
      await _authFuture;
    }
    if (!mounted) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final targetScreen = authProvider.isLoggedIn
        ? const MainLayoutScreen()
        : const LoginScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, animation, secondaryAnimation) =>
            FadeTransition(opacity: animation, child: targetScreen),
      ),
    );
  }

  @override
  void dispose() {
    _driveController.dispose();
    super.dispose();
  }

  /// Builds a smooth, wide half-circle arch road from bottom-left to bottom-right.
  Path _buildHalfCircleRoadPath(Size size) {
    final w = size.width;
    final h = size.height;

    final cx = w * 0.5;
    final cy = h * 0.96;
    final rx = w * 0.54; // extends slightly off-edge left & right so road flows offscreen
    final ry = h * 0.78;

    final path = Path();
    const steps = 80;
    const startAngle = math.pi + 0.08;
    const endAngle = -0.08;

    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final theta = startAngle + (endAngle - startAngle) * t;
      final x = cx + rx * math.cos(theta);
      final y = cy - ry * math.sin(theta);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFFFFC107), // Taxi Golden Yellow
              Color(0xFFF59E0B), // Rich Amber
              Color(0xFFDC2626), // Namma Crimson Red
              Color(0xFF991B1B), // Deep Red
            ],
            stops: [0.0, 0.35, 0.72, 1.0],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 26),

              // Brand Icon Pill at Top
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.14),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: Image.asset(
                        'assets/images/app_logo.png',
                        width: 28,
                        height: 28,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'NAMMA ',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: AppColors.secondaryRed,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      'CM TAXI',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF1E293B),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(flex: 2),

              // Bold Hero Typography matching the Yellow & Red Theme
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    Text(
                      'FAST • SAFE • RELIABLE',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFFFF8E1),
                        letterSpacing: 2.2,
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.28),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'NAMMA CM',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                        color: Colors.white,
                        letterSpacing: 1.2,
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.32),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'TAXI',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                        color: const Color(0xFFFFE082),
                        letterSpacing: 2.5,
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Text(
                        'Your Ride, Just a Tap Away',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(flex: 1),

              // Wide Half-Circle Road with Strong Shadow & Large Cruising Taxi
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final roadHeight = math.min(width * 0.72, 300.0);
                  final roadSize = Size(width, roadHeight);
                  final roadPath = _buildHalfCircleRoadPath(roadSize);
                  final metrics = roadPath.computeMetrics().toList();
                  final metric = metrics.isNotEmpty ? metrics.first : null;

                  return SizedBox(
                    width: width,
                    height: roadHeight,
                    child: AnimatedBuilder(
                      animation: _driveController,
                      builder: (context, child) {
                        Offset cabPos = Offset(-80, roadHeight * 0.85);
                        double cabAngle = 0.0;

                        if (metric != null && metric.length > 0) {
                          final dist = _driveController.value * metric.length;
                          final tangent = metric.getTangentForOffset(dist);
                          if (tangent != null) {
                            cabPos = tangent.position;
                            final dx = tangent.vector.dx;
                            final dy = tangent.vector.dy;
                            // cab_top.png faces UP (-pi/2); add pi/2 to align clockwise with tangent vector
                            cabAngle = math.atan2(dy, dx) + (math.pi / 2);
                          }
                        }

                        const cabSize = 94.0;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            CustomPaint(
                              size: roadSize,
                              painter: _HalfCircleRoadPainter(roadPath: roadPath),
                            ),
                            Positioned(
                              left: cabPos.dx - (cabSize / 2),
                              top: cabPos.dy - (cabSize / 2),
                              child: Transform.rotate(
                                angle: cabAngle,
                                child: Container(
                                  width: cabSize,
                                  height: cabSize,
                                  decoration: BoxDecoration(
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.42),
                                        blurRadius: 14,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Image.asset(
                                    'assets/vehicles/cab_top.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _HalfCircleRoadPainter extends CustomPainter {
  final Path roadPath;

  const _HalfCircleRoadPainter({required this.roadPath});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Deep realistic ambient drop shadow beneath the wide half-circle road
    final outerShadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 76
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    canvas.drawPath(roadPath.shift(const Offset(0, 12)), outerShadowPaint);

    // 2. Crisp tighter contact shadow directly under road edge
    final tightShadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 66
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawPath(roadPath.shift(const Offset(0, 5)), tightShadowPaint);

    // 3. Bright golden-cream outer curb border
    final curbPaint = Paint()
      ..color = const Color(0xFFFFECB3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 62
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(roadPath, curbPaint);

    // 4. Wide dark charcoal asphalt highway surface
    final asphaltPaint = Paint()
      ..color = const Color(0xFF1C1C1E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 52
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(roadPath, asphaltPaint);

    // 5. Bold dashed center lane divider
    final dashPaint = Paint()
      ..color = const Color(0xFFFFF8E1).withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    for (final metric in roadPath.computeMetrics()) {
      const dashLength = 18.0;
      const gapLength = 14.0;
      double distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        final segment = metric.extractPath(distance, next);
        canvas.drawPath(segment, dashPaint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HalfCircleRoadPainter oldDelegate) =>
      oldDelegate.roadPath != roadPath;
}
