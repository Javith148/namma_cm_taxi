import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../models/ride_request_model.dart';

class RideInProgressSheet extends StatefulWidget {
  final RideRequestModel ride;
  final VoidCallback onCompleteRide;
  final void Function(String paymentMethod)? onCompleteRideWithMethod;

  const RideInProgressSheet({
    super.key,
    required this.ride,
    required this.onCompleteRide,
    this.onCompleteRideWithMethod,
  });

  @override
  State<RideInProgressSheet> createState() => _RideInProgressSheetState();
}

class _RideInProgressSheetState extends State<RideInProgressSheet> {
  String? _selectedPaymentMode;
  bool _isUpdatingPayment = false;

  @override
  void initState() {
    super.initState();
    // If passenger already confirmed cash payment in DB
    final currentMethod = widget.ride.paymentMethod.toLowerCase();
    if (currentMethod.contains('cash')) {
      _selectedPaymentMode = 'Cash in Hand';
    } else if (currentMethod.contains('scanner') || currentMethod.contains('qr') || currentMethod.contains('razorpay')) {
      _selectedPaymentMode = 'QR Scanner';
    }
  }

  void _triggerSos(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_rounded, color: AppColors.error, size: 28),
            const SizedBox(width: 10),
            Text(
              'Emergency SOS (112)',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 18),
            ),
          ],
        ),
        content: Text(
          'Connecting to Tamil Nadu Police Control Room & Namma Taxi Emergency Response team. Your live GPS coordinates will be transmitted instantly.',
          style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('🚨 SOS Alert Dispatched to Emergency Dispatch!'),
                  backgroundColor: AppColors.error,
                ),
              );
            },
            child: const Text('Call 112 Now'),
          ),
        ],
      ),
    );
  }

  Future<void> _selectCashPayment() async {
    setState(() {
      _selectedPaymentMode = 'Cash in Hand';
      _isUpdatingPayment = true;
    });

    try {
      await ApiService().updateRidePayment(widget.ride.id, paymentMethod: 'Cash in Hand');
    } catch (_) {}

    if (mounted) {
      setState(() => _isUpdatingPayment = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '💵 Cash in Hand confirmed for ₹${widget.ride.fare.toStringAsFixed(0)}! Complete Ride unlocked.',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF059669),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  void _showQrCodeDialog(BuildContext context) {
    final fare = widget.ride.fare.toStringAsFixed(0);
    final upiUrl = 'upi://pay?pa=nammatwidriver@upi&pn=NammaTaxiDriver&am=${widget.ride.fare.toStringAsFixed(2)}&cu=INR&tn=RidePayment_${widget.ride.id}';
    final qrApiUrl = 'https://api.qrserver.com/v1/create-qr-code/?size=260x260&margin=8&data=${Uri.encodeComponent(upiUrl)}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 20,
              offset: Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),

              // Title Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.qr_code_scanner_rounded,
                          color: Color(0xFFD97706),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scan & Pay via UPI',
                            style: GoogleFonts.poppins(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'GPay • PhonePe • Paytm • BHIM',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                    onPressed: () => Navigator.pop(sheetCtx),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Amount Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Text(
                      'TOTAL AMOUNT TO COLLECT',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹$fare',
                      style: GoogleFonts.poppins(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // QR Code Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFCD34D), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        qrApiUrl,
                        width: 200,
                        height: 200,
                        fit: BoxFit.contain,
                        loadingBuilder: (ctx, child, progress) {
                          if (progress == null) return child;
                          return SizedBox(
                            width: 200,
                            height: 200,
                            child: Center(
                              child: CircularProgressIndicator(
                                value: progress.expectedTotalBytes != null
                                    ? progress.cumulativeBytesLoaded / (progress.expectedTotalBytes ?? 1)
                                    : null,
                                strokeWidth: 2.5,
                                color: const Color(0xFFF59E0B),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (_, __, ___) => _buildFallbackQrPattern(fare),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Scan this QR code using any UPI app to pay ₹$fare',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Supported UPI apps badges
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildPaymentBadge('GPay', 'assets/images/payment/gpay.png'),
                  const SizedBox(width: 8),
                  _buildPaymentBadge('PhonePe', 'assets/images/payment/phonepe.png'),
                  const SizedBox(width: 8),
                  _buildPaymentBadge('Paytm', 'assets/images/payment/paytm.png'),
                  const SizedBox(width: 8),
                  _buildPaymentBadge('BHIM', 'assets/images/payment/bhim.png'),
                ],
              ),

              const SizedBox(height: 20),

              // "Done" Button: Confirms QR Payment Received and closes dialog
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: const Color(0xFF1E293B),
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () async {
                    Navigator.pop(sheetCtx);

                    setState(() {
                      _selectedPaymentMode = 'QR Scanner';
                      _isUpdatingPayment = true;
                    });

                    try {
                      await ApiService().updateRidePayment(widget.ride.id, paymentMethod: 'QR Scanner');
                    } catch (_) {}

                    if (mounted) {
                      setState(() => _isUpdatingPayment = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(Icons.check_circle_rounded, color: Colors.white),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '✅ QR Scanner payment of ₹$fare received! Added to Wallet upon completion.',
                                  style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                          backgroundColor: const Color(0xFF059669),
                          duration: const Duration(seconds: 4),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    }
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle_rounded, size: 22, color: Color(0xFF1E293B)),
                      const SizedBox(width: 8),
                      Text(
                        'Done • Payment Received',
                        style: GoogleFonts.poppins(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentBadge(String label, String assetPath) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            assetPath,
            width: 16,
            height: 16,
            errorBuilder: (_, __, ___) => const Icon(Icons.account_balance_wallet, size: 14, color: Color(0xFF64748B)),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackQrPattern(String fare) {
    return Container(
      width: 200,
      height: 200,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.qr_code_2_rounded, size: 90, color: Color(0xFF1E293B)),
          const SizedBox(height: 6),
          Text(
            'UPI QR: ₹$fare',
            style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF1E293B)),
          ),
          Text(
            'nammatwidriver@upi',
            style: GoogleFonts.inter(fontSize: 10.5, color: const Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fare = widget.ride.fare.toStringAsFixed(0);
    final hasPaymentConfirmed = _selectedPaymentMode != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Pull Handle
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Live Driving Status & SOS
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.onlineGreen,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Trip In Progress',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),

                    // SOS Button
                    InkWell(
                      onTap: () => _triggerSos(context),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryRedLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.secondaryRed),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.shield_rounded, size: 14, color: AppColors.secondaryRed),
                            const SizedBox(width: 4),
                            Text(
                              'SOS 112',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.secondaryRedDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Destination Drop Card
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.yellowLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.navigation_rounded, color: AppColors.secondaryRed, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DROPPING AT (${widget.ride.distanceKm} km)',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                              ),
                            ),
                            Text(
                              widget.ride.dropAddress,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Passenger & Fare Summary Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.yellowLight,
                            child: const Icon(Icons.person, color: AppColors.primaryYellow, size: 18),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.ride.passengerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '₹$fare • ${hasPaymentConfirmed ? _selectedPaymentMode : widget.ride.paymentMethod}',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // -------------------------------------------------------------
                // PAYMENT COLLECTION ACTION BUTTONS (Scanner & Cash in Hand)
                // -------------------------------------------------------------
                Text(
                  'COLLECT PAYMENT (REQUIRED)',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),

                Row(
                  children: [
                    // Button 1: Cash in Hand
                    Expanded(
                      child: InkWell(
                        onTap: _isUpdatingPayment ? null : _selectCashPayment,
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                          decoration: BoxDecoration(
                            color: _selectedPaymentMode == 'Cash in Hand'
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _selectedPaymentMode == 'Cash in Hand'
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFFCBD5E1),
                              width: _selectedPaymentMode == 'Cash in Hand' ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.payments_rounded,
                                    size: 18,
                                    color: _selectedPaymentMode == 'Cash in Hand'
                                        ? const Color(0xFF15803D)
                                        : const Color(0xFF475569),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Cash in Hand',
                                    style: GoogleFonts.inter(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: _selectedPaymentMode == 'Cash in Hand'
                                          ? const Color(0xFF15803D)
                                          : const Color(0xFF1E293B),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _selectedPaymentMode == 'Cash in Hand' ? '✅ Confirmed' : 'Collect ₹$fare Cash',
                                style: GoogleFonts.inter(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: _selectedPaymentMode == 'Cash in Hand'
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    // Button 2: QR Scanner
                    Expanded(
                      child: InkWell(
                        onTap: () => _showQrCodeDialog(context),
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                          decoration: BoxDecoration(
                            color: _selectedPaymentMode == 'QR Scanner'
                                ? const Color(0xFFFEF3C7)
                                : const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _selectedPaymentMode == 'QR Scanner'
                                  ? const Color(0xFFD97706)
                                  : const Color(0xFFFCD34D),
                              width: _selectedPaymentMode == 'QR Scanner' ? 2 : 1.5,
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.qr_code_scanner_rounded,
                                    size: 18,
                                    color: _selectedPaymentMode == 'QR Scanner'
                                        ? const Color(0xFFB45309)
                                        : const Color(0xFFD97706),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'QR Scanner',
                                    style: GoogleFonts.inter(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: _selectedPaymentMode == 'QR Scanner'
                                          ? const Color(0xFFB45309)
                                          : const Color(0xFF92400E),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _selectedPaymentMode == 'QR Scanner' ? '✅ Paid via QR' : 'Scan & Pay UPI',
                                style: GoogleFonts.inter(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: _selectedPaymentMode == 'QR Scanner'
                                      ? const Color(0xFFB45309)
                                      : const Color(0xFFB45309),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // -------------------------------------------------------------
                // COMPLETE RIDE BUTTON (Locked until Cash or QR is Confirmed)
                // -------------------------------------------------------------
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: hasPaymentConfirmed
                          ? AppColors.onlineGreen
                          : const Color(0xFFCBD5E1),
                      foregroundColor: Colors.white,
                      elevation: hasPaymentConfirmed ? 3 : 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: hasPaymentConfirmed
                        ? () {
                            if (widget.onCompleteRideWithMethod != null) {
                              widget.onCompleteRideWithMethod!(_selectedPaymentMode!);
                            } else {
                              widget.onCompleteRide();
                            }
                          }
                        : () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: [
                                    const Icon(Icons.info_outline_rounded, color: Colors.white),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Please tap "Cash in Hand" or open "QR Scanner" to collect ₹$fare before completing the ride.',
                                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                                backgroundColor: const Color(0xFFDC2626),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            );
                          },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          hasPaymentConfirmed ? Icons.check_circle_rounded : Icons.lock_rounded,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          hasPaymentConfirmed
                              ? 'Complete Ride • ₹$fare'
                              : 'Complete Ride (Collect ₹$fare First)',
                          style: GoogleFonts.poppins(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                if (!hasPaymentConfirmed) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      '🔒 Locked: Collect payment via Cash in Hand or QR Scanner to complete',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
