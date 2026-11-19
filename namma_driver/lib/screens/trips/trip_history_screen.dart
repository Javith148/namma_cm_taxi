import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../models/trip_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/trip_provider.dart';

class TripHistoryScreen extends StatefulWidget {
  const TripHistoryScreen({super.key});

  @override
  State<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends State<TripHistoryScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  String _selectedFilter = 'All';
  List<Map<String, dynamic>> _dbTrips = [];

  @override
  void initState() {
    super.initState();
    _loadTripsFromDb();
  }

  Future<void> _loadTripsFromDb() async {
    setState(() => _isLoading = true);
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final phone = auth.driverPhone ?? auth.currentDriver?.phone;
      final driverId = auth.currentDriver?.id;
      final trips = await _apiService.getDriverTripHistory(phone: phone, driverId: driverId);
      if (mounted) {
        setState(() {
          _dbTrips = trips;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading driver trips: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tripProvider = Provider.of<TripProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);

    // Merge DB trips with any memory trips
    final List<Map<String, dynamic>> combinedTrips = [];

    // Add DB trips
    for (final t in _dbTrips) {
      combinedTrips.add(t);
    }

    // Add session trips from TripProvider if not already in combined
    for (final memoryTrip in tripProvider.tripsHistory) {
      final exists = combinedTrips.any((t) =>
          (t['booking_id'] ?? '').toString() == memoryTrip.id ||
          (t['id'] ?? '').toString() == memoryTrip.id);
      if (!exists) {
        combinedTrips.insert(0, {
          'booking_id': memoryTrip.id,
          'user_name': memoryTrip.passengerName,
          'user_phone': memoryTrip.passengerPhone,
          'pickup_address': memoryTrip.pickupAddress,
          'drop_address': memoryTrip.dropAddress,
          'distance_km': memoryTrip.distanceKm,
          'fare_amount': memoryTrip.fare,
          'payment_method': memoryTrip.paymentMode,
          'payment_status': 'completed',
          'status': 'completed',
          'created_at': memoryTrip.dateTime.toIso8601String(),
        });
      }
    }

    // Filter trips
    final filtered = combinedTrips.where((t) {
      final mode = (t['payment_method'] ?? '').toString().toLowerCase();
      final status = (t['status'] ?? 'completed').toString().toLowerCase();

      if (_selectedFilter == 'UPI') {
        return mode.contains('upi') || mode.contains('online') || mode.contains('razorpay');
      } else if (_selectedFilter == 'Cash') {
        return mode.contains('cash');
      } else if (_selectedFilter == 'Completed') {
        return status == 'completed';
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          lang.isTamil ? 'சவாரி வரலாறு' : 'Trip History',
          style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.secondaryRed),
            onPressed: _loadTripsFromDb,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips Container
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppColors.white,
            child: Row(
              children: [
                _buildFilterChip('All'),
                const SizedBox(width: 8),
                _buildFilterChip('Completed'),
                const SizedBox(width: 8),
                _buildFilterChip('UPI'),
                const SizedBox(width: 8),
                _buildFilterChip('Cash'),
              ],
            ),
          ),

          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          // Trip List
          Expanded(
            child: RefreshIndicator(
              color: AppColors.secondaryRed,
              onRefresh: _loadTripsFromDb,
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.secondaryRed),
                    )
                  : filtered.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(32),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(18),
                                      decoration: const BoxDecoration(
                                        color: AppColors.yellowLight,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.history_toggle_off_rounded,
                                        size: 46,
                                        color: AppColors.secondaryRed,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'சவாரிகள் ஏதுமில்லை (No Trips Found)',
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'பயணிகளின் சவாரிகளை ஏற்று முடித்தவுடன், உங்கள் பயண வரலாறு மற்றும் ரசீதுகள் இங்கு பதிவு செய்யப்படும்.',
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final trip = filtered[index];
                            return _buildTripCard(trip);
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return InkWell(
      onTap: () => setState(() => _selectedFilter = label),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFDC2626) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildTripCard(Map<String, dynamic> trip) {
    final bookingId = (trip['booking_id'] ?? trip['id'] ?? 'TRIP').toString();
    final passengerName = (trip['user_name'] ?? 'Passenger').toString();
    final pickup = (trip['pickup_address'] ?? 'Pickup').toString();
    final drop = (trip['drop_address'] ?? 'Drop').toString();
    final fare = (trip['fare_amount'] as num?)?.toDouble() ?? 0.0;
    final distance = (trip['distance_km'] as num?)?.toDouble() ?? 0.0;
    final paymentMode = (trip['payment_method'] ?? 'Online / UPI').toString();
    final isCash = paymentMode.toLowerCase().contains('cash');
    final isUpi = paymentMode.toLowerCase().contains('upi') ||
        paymentMode.toLowerCase().contains('razorpay') ||
        paymentMode.toLowerCase().contains('online') ||
        paymentMode.toLowerCase().contains('gpay') ||
        paymentMode.toLowerCase().contains('phonepe');
    final paymentDisplay = isCash
        ? 'Cash'
        : (isUpi ? 'Online / UPI' : paymentMode);
    final status = (trip['status'] ?? 'completed').toString().toUpperCase();
    final rawDate = trip['created_at']?.toString();

    String formattedDate = 'Recent';
    if (rawDate != null) {
      try {
        final dt = DateTime.parse(rawDate).toLocal();
        formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(dt);
      } catch (_) {}
    }

    final isCompleted = status == 'COMPLETED';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Booking ID, Status & Fare
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          bookingId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isCompleted ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isCompleted ? '✓ Completed' : status,
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isCompleted ? const Color(0xFF059669) : const Color(0xFFB45309),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '₹${fare.toStringAsFixed(0)}',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFFDC2626),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),
          Text(
            formattedDate,
            style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted),
          ),

          const SizedBox(height: 12),

          // Route Details
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  const Icon(Icons.radio_button_checked, size: 14, color: Color(0xFF10B981)),
                  Container(width: 2, height: 24, color: const Color(0xFFCBD5E1)),
                  const Icon(Icons.location_on_rounded, size: 14, color: Color(0xFFDC2626)),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pickup,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      drop,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),

          // Bottom Bar: Passenger & Payment Mode
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.person, size: 15, color: Color(0xFF64748B)),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        passengerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (distance > 0) ...[
                      const SizedBox(width: 6),
                      Text(
                        '• ${distance.toStringAsFixed(1)} km',
                        style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: isCash ? const Color(0xFFECFDF5) : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isCash ? const Color(0xFFA7F3D0) : const Color(0xFFBFDBFE),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isCash ? Icons.payments_rounded : Icons.qr_code_rounded,
                      size: 13,
                      color: isCash ? const Color(0xFF047857) : const Color(0xFF1D4ED8),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      paymentDisplay,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isCash ? const Color(0xFF047857) : const Color(0xFF1D4ED8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
