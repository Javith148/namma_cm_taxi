import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/ride_request_model.dart';

class RideCompletedDialog extends StatefulWidget {
  final RideRequestModel ride;
  final VoidCallback onDismiss;

  const RideCompletedDialog({
    super.key,
    required this.ride,
    required this.onDismiss,
  });

  @override
  State<RideCompletedDialog> createState() => _RideCompletedDialogState();
}

class _RideCompletedDialogState extends State<RideCompletedDialog> {
  int _passengerRating = 5;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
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

            const SizedBox(height: 16),

            // Success Badge
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.onlineGreenLight,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 44,
              ),
            ),

            const SizedBox(height: 14),

            Text(
              'Ride Completed!',
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Ride completed successfully',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.secondaryRedDark,
              ),
            ),

            const SizedBox(height: 20),

            // Fare Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Text(
                    'TOTAL FARE',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₹${widget.ride.fare.toStringAsFixed(0)}',
                    style: GoogleFonts.poppins(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(top: 4, bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.yellowLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Payment: ${widget.ride.paymentMethod}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondaryRedDark,
                      ),
                    ),
                  ),
                  const Divider(),
                  _buildFareBreakdownRow('Base Fare', '₹50.00'),
                  const SizedBox(height: 4),
                  _buildFareBreakdownRow(
                    'Distance (${widget.ride.distanceKm} km)',
                    '₹${(widget.ride.fare - 50.0).toStringAsFixed(2)}',
                  ),
                  const SizedBox(height: 4),
                  _buildFareBreakdownRow(
                    'Platform Commission (0%)',
                    '₹0.00 (Zero Fee!)',
                    highlightGreen: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Rate Passenger
            Text(
              'Rate ${widget.ride.passengerName}',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final starNum = index + 1;
                return IconButton(
                  icon: Icon(
                    starNum <= _passengerRating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: Colors.amber,
                    size: 32,
                  ),
                  onPressed: () {
                    setState(() => _passengerRating = starNum);
                  },
                );
              }),
            ),

            const SizedBox(height: 18),

            // Collect & Return Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryYellow,
                  foregroundColor: Colors.black,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: widget.onDismiss,
                child: Text(
                  'Collect Payment & Go to Radar',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFareBreakdownRow(String label, String value, {bool highlightGreen = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: highlightGreen ? AppColors.success : AppColors.textSecondary,
            fontWeight: highlightGreen ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: highlightGreen ? AppColors.success : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
