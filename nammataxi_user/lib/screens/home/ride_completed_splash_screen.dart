import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../../models/ride_history_item.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';

class RideCompletedSplashScreen extends StatefulWidget {
  final int fare;
  final String driverName;
  final String vehicleName;
  final String vehicleNumber;
  final IconData vehicleIcon;
  final String pickupLocation;
  final String dropLocation;
  final String paymentMethod;
  final String? paymentId;
  final double distanceKm;
  final String? vehicleId;
  final String? rideOtp;
  final String? driverPhoto;
  final String? driverPhone;
  final String? driverId;

  const RideCompletedSplashScreen({
    super.key,
    required this.fare,
    required this.driverName,
    required this.vehicleName,
    required this.vehicleNumber,
    required this.vehicleIcon,
    required this.pickupLocation,
    required this.dropLocation,
    required this.paymentMethod,
    this.paymentId,
    this.distanceKm = 1.8,
    this.vehicleId,
    this.rideOtp,
    this.driverPhoto,
    this.driverPhone,
    this.driverId,
  });

  @override
  State<RideCompletedSplashScreen> createState() =>
      _RideCompletedSplashScreenState();
}

class _RideCompletedSplashScreenState extends State<RideCompletedSplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  final StorageService _storageService = StorageService();
  late String _rideRecordId;

  int _selectedRating = 5;
  final Set<String> _selectedCompliments = {'Smooth Driving', 'On Time'};

  final List<String> _complimentsList = [
    'Smooth Driving',
    'On Time',
    'Polite Driver',
    'Clean Vehicle',
    'Safe Journey',
  ];

  @override
  void initState() {
    super.initState();

    _rideRecordId = 'RIDE_${DateTime.now().millisecondsSinceEpoch}';

    // Store completed ride immediately into local storage
    _persistCompletedRide();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutBack,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _persistCompletedRide() async {
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final item = RideHistoryItem(
        id: _rideRecordId,
        rideOtp: widget.rideOtp ?? '7392',
        vehicleId: widget.vehicleId ?? widget.vehicleName.toLowerCase(),
        vehicleName: widget.vehicleName,
        vehicleNumber: widget.vehicleNumber,
        driverName: widget.driverName,
        pickupLocation: widget.pickupLocation,
        dropLocation: widget.dropLocation,
        fare: widget.fare,
        distanceKm: widget.distanceKm,
        paymentMethod: widget.paymentMethod,
        paymentId: widget.paymentId,
        rating: _selectedRating,
        compliments: _selectedCompliments.toList(),
        completedAt: DateTime.now(),
        status: 'Completed',
      );

      // 1. Save to local storage cache
      await _storageService.saveCompletedRide(item);

      // 2. Persist to MySQL database table (namma_rides)
      await ApiService.recordBooking({
        'booking_id': _rideRecordId,
        'user_name': auth.displayName,
        'user_phone': auth.displayPhone,
        'driver_name': widget.driverName,
        'driver_phone': widget.driverPhone,
        'driver_id': widget.driverId,
        'vehicle_number': widget.vehicleNumber,
        'pickup_address': widget.pickupLocation,
        'drop_address': widget.dropLocation,
        'vehicle_category': widget.vehicleName,
        'vehicle_type_slug': widget.vehicleId ?? widget.vehicleName.toLowerCase(),
        'fare_amount': widget.fare,
        'distance_km': widget.distanceKm,
        'payment_method': widget.paymentMethod,
        'payment_status': 'completed',
        'rating': _selectedRating,
        'compliments': _selectedCompliments.toList(),
        'status': 'completed',
      });
      debugPrint('✅ [RideCompleted] Ride persisted to MySQL DB & Local Storage: $_rideRecordId');
    } catch (e) {
      debugPrint('Error persisting completed ride: $e');
    }
  }

  Future<void> _finishAndReturnHome() async {
    // Re-persist with the rider's final chosen rating & compliments
    await _persistCompletedRide();
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final rawPickup = widget.pickupLocation.isNotEmpty
        ? widget.pickupLocation.split(',').first.trim()
        : 'Pickup Point';
    final rawDrop = widget.dropLocation.isNotEmpty
        ? widget.dropLocation.split(',').first.trim()
        : 'Destination';
    final pickupName = lang.trLocation(rawPickup);
    final dropName = lang.trLocation(rawDrop);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 10),

                // 1. Animated Celebration Checkmark
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFDCFCE7),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.check_rounded,
                        color: Color(0xFF15803D),
                        size: 44,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // 2. Headline & Tamil + English "Thank You, Come Again"
                Text(
                  'Trip Completed!',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'நன்றி, மீண்டும் வருக! • Thank you, Come Again!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF059669),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hope you had a safe and comfortable ride with Namma Taxi',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),

                const SizedBox(height: 20),

                // 3. Hero Paid Fare Summary Card (NO BORDERS)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF9E6),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'TOTAL PAID',
                                  style: GoogleFonts.inter(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF92400E),
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        '₹${widget.fare}',
                                        style: GoogleFonts.poppins(
                                          fontSize: 32,
                                          fontWeight: FontWeight.w900,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'INR',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Verified Payment Tag (NO BORDERS, Responsive)
                          Flexible(
                            flex: 2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Builder(
                                builder: (context) {
                                  final isCash = widget.paymentMethod.toLowerCase().contains('cash');
                                  final isRazorpay = widget.paymentMethod.toLowerCase().contains('razorpay');
                                  final paymentLabel = isCash
                                      ? 'Cash Payment'
                                      : (isRazorpay
                                          ? 'Razorpay Paid'
                                          : (widget.paymentMethod.isNotEmpty
                                              ? widget.paymentMethod
                                              : 'Cash'));

                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isCash
                                            ? Icons.payments_rounded
                                            : Icons.check_circle_rounded,
                                        size: 14,
                                        color: const Color(0xFF15803D),
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          paymentLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.inter(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: const Color(0xFF15803D),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (widget.paymentId != null &&
                          widget.paymentId!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Transaction Ref: ${widget.paymentId}',
                            style: GoogleFonts.robotoMono(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF78350F),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 14),

                      // Route Recap inside Hero Card (NO BORDERS, Fully Responsive)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF10B981),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                pickupName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF334155),
                                ),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 12,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFFEF4444),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                dropName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '• ${widget.distanceKm.toStringAsFixed(1)} km',
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF059669),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // 4. Driver Profile & Interactive Rating Card (NO BORDERS)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    children: [
                      // Driver Info Header with Photo
                      Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFFFE082),
                              border: Border.all(color: const Color(0xFFF59E0B), width: 2),
                            ),
                            child: ClipOval(
                              child: (widget.driverPhoto != null && widget.driverPhoto!.isNotEmpty)
                                  ? Image.network(
                                      widget.driverPhoto!,
                                      fit: BoxFit.cover,
                                      width: 52,
                                      height: 52,
                                      errorBuilder: (_, __, ___) => Center(
                                        child: Text(
                                          widget.driverName.isNotEmpty ? widget.driverName[0].toUpperCase() : 'D',
                                          style: GoogleFonts.poppins(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                    )
                                  : Center(
                                      child: Text(
                                        widget.driverName.isNotEmpty ? widget.driverName[0].toUpperCase() : 'D',
                                        style: GoogleFonts.poppins(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lang.trDriver(widget.driverName),
                                  style: GoogleFonts.poppins(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                Text(
                                  '${lang.trVehicle(widget.vehicleName)} • ${widget.vehicleNumber}',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: Color(0xFFD97706),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '4.9',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFB45309),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),
                      Text(
                        lang.isTamil ? 'உங்கள் பயண அனுபவம் எப்படி இருந்தது?' : 'How was your ride experience?',
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Interactive 5 Stars (Responsive FittedBox)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (index) {
                            final starIndex = index + 1;
                            final isFilled = starIndex <= _selectedRating;

                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedRating = starIndex;
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 5),
                                child: Icon(
                                  isFilled
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  color: isFilled
                                      ? const Color(0xFFFFB300)
                                      : const Color(0xFFCBD5E1),
                                  size: 36,
                                ),
                              ),
                            );
                          }),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Quick Compliment Chips
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: _complimentsList.map((tag) {
                          final isSelected = _selectedCompliments.contains(tag);
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                if (isSelected) {
                                  _selectedCompliments.remove(tag);
                                } else {
                                  _selectedCompliments.add(tag);
                                }
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFECFDF5)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                tag,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? const Color(0xFF059669)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // 5. Back to Home Action Button (Taxi Yellow, NO BORDERS)
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _finishAndReturnHome,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryYellow,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.home_rounded,
                          size: 20,
                          color: Colors.black,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Back to Home',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    ),
  ),
);
  }
}
