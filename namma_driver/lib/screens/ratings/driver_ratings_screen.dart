import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';

class DriverRatingsScreen extends StatefulWidget {
  const DriverRatingsScreen({super.key});

  @override
  State<DriverRatingsScreen> createState() => _DriverRatingsScreenState();
}

class _DriverRatingsScreenState extends State<DriverRatingsScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  double _avgRating = 5.0;
  int _totalReviews = 0;
  Map<String, dynamic> _breakdown = {};
  Map<String, dynamic> _compliments = {};
  List<dynamic> _reviews = [];

  @override
  void initState() {
    super.initState();
    _loadRatings();
  }

  Future<void> _loadRatings() async {
    setState(() => _isLoading = true);
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final phone = auth.driverPhone ?? auth.currentDriver?.phone;
      final driverId = auth.currentDriver?.id;
      final res = await _apiService.getDriverRatings(phone: phone, driverId: driverId);
      if (res != null && res['status'] == true && res['data'] is Map) {
        final data = res['data'] as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _avgRating = (data['rating'] as num?)?.toDouble() ?? 5.0;
            _totalReviews = (data['total_reviews'] as num?)?.toInt() ?? 0;
            _breakdown = (data['breakdown'] is Map) ? data['breakdown'] as Map<String, dynamic> : {};
            _compliments = (data['compliments'] is Map) ? data['compliments'] as Map<String, dynamic> : {};
            _reviews = (data['reviews'] is List) ? data['reviews'] as List<dynamic> : [];
            _isLoading = false;
          });
        }
        return;
      }
    } catch (e) {
      debugPrint('Error loading driver ratings: $e');
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          lang.isTamil ? 'மதிப்பீடு & விமர்சனங்கள்' : 'Ratings & Passenger Reviews',
          style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.secondaryRed),
            onPressed: _loadRatings,
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.secondaryRed,
        onRefresh: _loadRatings,
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.secondaryRed),
              )
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Rating Hero Score Card
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Colors.white, Color(0xFFFFFBEB)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.amber.withOpacity(0.08),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // Left: Large Rating Score
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                _avgRating.toStringAsFixed(1),
                                style: GoogleFonts.poppins(
                                  fontSize: 46,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary,
                                  height: 1.1,
                                ),
                              ),
                              Row(
                                children: List.generate(
                                  5,
                                  (index) => Icon(
                                    (index < _avgRating.floor())
                                        ? Icons.star_rounded
                                        : (index < _avgRating
                                            ? Icons.star_half_rounded
                                            : Icons.star_outline_rounded),
                                    color: Colors.amber,
                                    size: 19,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _totalReviews > 0
                                      ? '$_totalReviews Trips'
                                      : 'New Driver Partner',
                                  style: GoogleFonts.inter(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF92400E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 22),

                          // Right: Star Rating Progress Bars
                          Expanded(
                            child: Column(
                              children: [
                                _buildStarBar('5 ★', _getStarFraction('5'), _getStarCount('5')),
                                _buildStarBar('4 ★', _getStarFraction('4'), _getStarCount('4')),
                                _buildStarBar('3 ★', _getStarFraction('3'), _getStarCount('3')),
                                _buildStarBar('2 ★', _getStarFraction('2'), _getStarCount('2')),
                                _buildStarBar('1 ★', _getStarFraction('1'), _getStarCount('1')),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Driver Badges
                    Text(
                      'Earned Performance Badges',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildBadgeCard(
                          Icons.workspace_premium_rounded,
                          'Top Rated',
                          _avgRating >= 4.5 ? 'Active ★★★★★' : 'Target: 4.8★',
                          const Color(0xFFFEF2F2),
                          AppColors.secondaryRed,
                        ),
                        const SizedBox(width: 10),
                        _buildBadgeCard(
                          Icons.verified_rounded,
                          'Zero Cancel',
                          '100% Ride Complete',
                          const Color(0xFFECFDF5),
                          const Color(0xFF059669),
                        ),
                        const SizedBox(width: 10),
                        _buildBadgeCard(
                          Icons.clean_hands_rounded,
                          'Clean Ride',
                          'Hygienic Vehicle',
                          const Color(0xFFEFF6FF),
                          const Color(0xFF2563EB),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // Passenger Compliments Section
                    Text(
                      'Passenger Compliments',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _compliments.isNotEmpty
                        ? Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _compliments.entries.map((entry) {
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.02),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.favorite_rounded,
                                      size: 15,
                                      color: Color(0xFFDC2626),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      entry.key,
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '×${entry.value}',
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF475569),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          )
                        : Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.thumb_up_alt_outlined, color: Colors.amber, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Compliments given by passengers will appear here automatically.',
                                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
                                  ),
                                ),
                              ],
                            ),
                          ),

                    const SizedBox(height: 24),

                    // Passenger Reviews Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recent Reviews from Riders',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${_reviews.length} reviews',
                          style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (_reviews.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: const BoxDecoration(
                                color: Color(0xFFFEF3C7),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.star_rate_rounded,
                                size: 36,
                                color: Color(0xFFD97706),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No Reviews Yet',
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Passenger ratings and ride feedback will appear here in real-time as you complete trips.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      )
                    else
                      ..._reviews.map((rev) => _buildReviewCard(rev)),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }

  double _getStarFraction(String starKey) {
    if (_breakdown.containsKey(starKey)) {
      final item = _breakdown[starKey];
      if (item is Map && item['percentage'] != null) {
        return ((item['percentage'] as num).toDouble() / 100.0).clamp(0.0, 1.0);
      }
    }
    return starKey == '5' ? 1.0 : 0.0;
  }

  int _getStarCount(String starKey) {
    if (_breakdown.containsKey(starKey)) {
      final item = _breakdown[starKey];
      if (item is Map && item['count'] != null) {
        return (item['count'] as num).toInt();
      }
    }
    return 0;
  }

  Widget _buildStarBar(String label, double fraction, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(
              label,
              style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 7,
                backgroundColor: const Color(0xFFF1F5F9),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 20,
            child: Text(
              '$count',
              textAlign: TextAlign.right,
              style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgeCard(IconData icon, String title, String subtitle, Color bgColor, Color iconColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 9.5, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewCard(dynamic rev) {
    final Map<String, dynamic> item = (rev is Map) ? Map<String, dynamic>.from(rev) : {};
    final userName = (item['user_name'] ?? 'Passenger').toString();
    final rating = (item['rating'] as num?)?.toInt() ?? 5;
    final date = (item['date'] ?? '').toString();
    final timeAgo = (item['time_ago'] ?? '').toString();
    final compliments = (item['compliments'] is List) ? (item['compliments'] as List) : [];
    final pickup = (item['pickup_address'] ?? '').toString();
    final drop = (item['drop_address'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: const Color(0xFFFEE2E2),
                      child: Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : 'P',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFDC2626),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            timeAgo.isNotEmpty ? timeAgo : date,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(fontSize: 10.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Colors.amber, size: 15),
                    const SizedBox(width: 3),
                    Text(
                      '$rating.0',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF92400E),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (pickup.isNotEmpty || drop.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.route_rounded, size: 14, color: Color(0xFF64748B)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '$pickup ➔ $drop',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF475569)),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (compliments.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: compliments.map((c) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Text(
                    c.toString(),
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF991B1B),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
