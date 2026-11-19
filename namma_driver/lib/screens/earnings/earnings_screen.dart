import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bank_provider.dart';
import '../../providers/earnings_provider.dart';
import '../../providers/language_provider.dart';
import 'bank_account_screen.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  final ApiService _apiService = ApiService();
  int _selectedDayIndex = (DateTime.now().weekday - 1).clamp(0, 6); // Current Day default

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final earningsProv = Provider.of<EarningsProvider>(context, listen: false);
      final authProv = Provider.of<AuthProvider>(context, listen: false);
      final phone = authProv.driverPhone ?? authProv.currentDriver?.phone;
      final driverId = authProv.currentDriver?.id;
      await earningsProv.fetchLiveEarnings(phone: phone, driverId: driverId);
    });
  }

  void _handleInstantWithdrawClick(BuildContext context) {
    final bankProvider = Provider.of<BankProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    bankProvider.loadBankDetails(authProvider);

    // If driver doesn't have bank details saved, load from driver registration in authProvider
    final driver = authProvider.currentDriver;
    final hasBank = bankProvider.isBankConfigured ||
        (driver != null && (driver.bankAccount != null || driver.hasBankConfigured));

    if (!hasBank) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.account_balance_rounded, color: AppColors.secondaryRed, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  lang.isTamil ? 'வங்கி விவரங்கள் தேவை' : 'Bank Details Required',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 17),
                ),
              ),
            ],
          ),
          content: Text(
            lang.isTamil
                ? 'பணத்தை உங்கள் வங்கிக் கணக்கிற்கு மாற்ற, தயவுசெய்து உங்கள் கணக்கு எண் மற்றும் IFSC குறியீட்டை உள்ளிடவும்.'
                : 'To withdraw earnings to your bank account, please enter your bank account number and IFSC code.',
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(lang.isTamil ? 'ரத்து செய்' : 'Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BankAccountScreen()),
                );
              },
              child: Text(lang.isTamil ? 'வங்கி விவரங்களை சேர் ➔' : 'Add Bank Details ➔'),
            ),
          ],
        ),
      );
      return;
    }

    _showInstantWithdrawDrawer(
      context,
      Provider.of<EarningsProvider>(context, listen: false),
      bankProvider,
      authProvider,
      lang,
    );
  }

  void _showInstantWithdrawDrawer(
    BuildContext context,
    EarningsProvider earnings,
    BankProvider bankProvider,
    AuthProvider authProvider,
    LanguageProvider lang,
  ) {
    final driver = authProvider.currentDriver;
    final bank = bankProvider.bankAccount ?? driver?.bankAccount;

    final bankName = bank?.bankName.isNotEmpty == true
        ? bank!.bankName
        : (driver?.bankAccount?.bankName ?? 'State Bank of India');
    final rawAcc = bank?.accountNumber ?? driver?.bankAccount?.accountNumber ?? '987654321045';
    final maskedAcc = rawAcc.length > 4 ? '•••• •••• ${rawAcc.substring(rawAcc.length - 4)}' : rawAcc;
    final ifsc = bank?.ifscCode ?? driver?.bankAccount?.ifscCode ?? 'SBIN0001234';
    final holder = bank?.accountHolderName ?? driver?.name ?? 'Driver Partner';

    final amountController = TextEditingController(
      text: earnings.walletBalance > 0
          ? earnings.walletBalance.toStringAsFixed(0)
          : '500',
    );
    bool isProcessing = false;
    String errorMessage = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.90,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(color: Colors.black26, blurRadius: 24, offset: Offset(0, -6)),
                ],
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Drag Handle
                    Center(
                      child: Container(
                        width: 42,
                        height: 4.5,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),

                    // Header with Razorpay Security Badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.account_balance_wallet_rounded,
                                  color: Color(0xFFDC2626),
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      lang.isTamil ? 'உடனடி பணப்பரிமாற்றம்' : 'Instant Transfer',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      lang.isTamil ? 'உடனடி வங்கி பரிமாற்றம் • Razorpay' : 'Instant Bank Payout • Razorpay',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetCtx),
                          icon: const Icon(Icons.close_rounded, size: 20),
                          color: const Color(0xFF64748B),
                        ),
                      ],
                    ),

                  const SizedBox(height: 16),

                  // Available Balance Strip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          lang.isTamil ? 'கிடைக்கக்கூடிய வாலெட் இருப்பு:' : 'Available Wallet Balance:',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                        Text(
                          '₹${earnings.walletBalance.toStringAsFixed(2)}',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Amount Input
                  Text(
                    lang.isTamil ? 'பரிமாற்றத் தொகை' : 'Withdrawal Amount',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),

                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      prefixText: '₹ ',
                      prefixStyle: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFDC2626),
                      ),
                      hintText: lang.isTamil ? 'தொகையை உள்ளிடவும்' : 'Enter amount',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 2),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Quick Select Chips
                  Row(
                    children: [500, 1000, 2000].map((amt) {
                      return Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                            ),
                            onPressed: () {
                              setSheetState(() {
                                amountController.text = amt.toString();
                              });
                            },
                            child: Text(
                              '₹$amt',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList()
                      ..add(
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                side: const BorderSide(color: Color(0xFFDC2626)),
                                backgroundColor: const Color(0xFFFEF2F2),
                              ),
                              onPressed: () {
                                setSheetState(() {
                                  amountController.text = earnings.walletBalance.toInt().toString();
                                });
                              },
                              child: Text(
                                lang.isTamil ? 'முழுவதும்' : 'All',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFFDC2626),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ),

                  const SizedBox(height: 16),

                  // Verified Registered Bank Account Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Icon(
                            Icons.account_balance_rounded,
                            color: Color(0xFF059669),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    bankName,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.verified, color: Color(0xFF059669), size: 15),
                                ],
                              ),
                              Text(
                                'A/C: $maskedAcc • IFSC: $ifsc',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                'Holder: $holder',
                                style: GoogleFonts.inter(
                                  fontSize: 10.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (errorMessage.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      errorMessage,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.red,
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Confirm Withdraw Button (Razorpay Payout)
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isProcessing
                          ? null
                          : () async {
                              final amt = double.tryParse(amountController.text.trim()) ?? 0.0;
                              if (amt <= 0) {
                                setSheetState(() {
                                  errorMessage = lang.isTamil
                                      ? 'செல்லுபடியாகும் தொகையை உள்ளிடவும்.'
                                      : 'Please enter a valid amount.';
                                });
                                return;
                              }
                              if (amt > earnings.walletBalance) {
                                setSheetState(() {
                                  errorMessage = lang.isTamil
                                      ? 'போதிய இருப்பு இல்லை.'
                                      : 'Insufficient wallet balance.';
                                });
                                return;
                              }

                              setSheetState(() {
                                isProcessing = true;
                                errorMessage = '';
                              });

                              // Call Backend Wallet Payout API
                              final result = await _apiService.withdrawWallet(
                                amount: amt,
                                phone: driver?.phone,
                              );

                              if (!context.mounted) return;

                              if (result['status'] == true) {
                                final txnId = result['transaction_id']?.toString() ??
                                    'pout_rzp_${Random().nextInt(899999) + 100000}';
                                final newBalance = (result['wallet_balance'] as num?)?.toDouble() ??
                                    (earnings.walletBalance - amt);

                                earnings.setWalletBalance(newBalance);
                                Navigator.pop(sheetCtx);

                                _showWithdrawSuccessDialog(
                                  context,
                                  amt: amt,
                                  txnId: txnId,
                                  bankName: bankName,
                                  maskedAcc: maskedAcc,
                                  newBalance: newBalance,
                                  lang: lang,
                                );
                              } else {
                                setSheetState(() {
                                  isProcessing = false;
                                  errorMessage = result['message']?.toString() ??
                                      (lang.isTamil ? 'பரிமாற்றம் தோல்வியடைந்தது.' : 'Withdrawal failed. Please try again.');
                                });
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 3,
                      ),
                      child: isProcessing
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.flash_on_rounded, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  lang.isTamil ? 'வங்கிக்கு மாற்று ➔' : 'Transfer via Razorpay Payout ➔',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

  void _showWithdrawSuccessDialog(
    BuildContext context, {
    required double amt,
    required String txnId,
    required String bankName,
    required String maskedAcc,
    required double newBalance,
    required LanguageProvider lang,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.all(22),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: Color(0xFFECFDF5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF059669),
                size: 40,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              lang.isTamil ? 'பணப்பரிமாற்றம் வெற்றிகரமாக முடிந்தது!' : 'Withdrawal Successful!',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              lang.isTamil
                  ? '₹${amt.toStringAsFixed(2)} உடனடியாக உங்கள் வங்கிக் கணக்கிற்கு மாற்றப்பட்டது.'
                  : '₹${amt.toStringAsFixed(2)} has been transferred instantly to your bank account via Razorpay Payout.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 16),

            // Receipt Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(lang.isTamil ? 'பரிவர்த்தனை எண்:' : 'Transaction ID:', style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted)),
                      Text(txnId, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(lang.isTamil ? 'வங்கிக் கணக்கு:' : 'Bank Account:', style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted)),
                      Text('$bankName ($maskedAcc)', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(lang.isTamil ? 'மீதமுள்ள இருப்பு:' : 'Remaining Balance:', style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted)),
                      Text('₹${newBalance.toStringAsFixed(2)}', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFF059669))),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: Text(lang.isTamil ? 'சரி' : 'Done', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final earnings = Provider.of<EarningsProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);

    // Dynamic Weekly Analytics Data (Monday to Sunday) - Inactive earlier days strictly 0
    final dayNames = lang.isTamil
        ? ['திங்', 'செவ்', 'புத', 'வியா', 'வெள்', 'சனி', 'ஞாயி']
        : ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final now = DateTime.now();
    final currentWeekday = now.weekday; // 1 = Monday, ..., 7 = Sunday

    final List<Map<String, dynamic>> weeklyAnalytics = List.generate(7, (i) {
      final dayNumber = i + 1;
      final isToday = dayNumber == currentWeekday;
      // Earlier or inactive days strictly show 0.0 amount and 0 trips
      final amt = isToday ? earnings.todayTotal : 0.0;
      final trips = isToday ? earnings.todayTrips : 0;
      return {
        'day': dayNames[i],
        'amount': amt,
        'trips': trips,
        'isToday': isToday,
      };
    });

    final maxVal = weeklyAnalytics.map((e) => (e['amount'] as num).toDouble()).reduce(max);
    final maxDayAmount = maxVal > 0 ? maxVal : 1.0;
    final totalWeeklyAmount = weeklyAnalytics.map((e) => (e['amount'] as num).toDouble()).reduce((a, b) => a + b);
    final totalWeeklyTrips = weeklyAnalytics.map((e) => (e['trips'] as num).toInt()).reduce((a, b) => a + b);

    final selectedDay = weeklyAnalytics[_selectedDayIndex.clamp(0, weeklyAnalytics.length - 1)];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          lang.isTamil ? 'வருமானம் & வாலெட்' : 'Earnings & Wallet',
          style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.secondaryRed),
            onPressed: () {
              final earningsProv = Provider.of<EarningsProvider>(context, listen: false);
              final authProv = Provider.of<AuthProvider>(context, listen: false);
              earningsProv.fetchLiveEarnings(
                phone: authProv.driverPhone ?? authProv.currentDriver?.phone,
                driverId: authProv.currentDriver?.id,
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.secondaryRed,
        onRefresh: () async {
          final earningsProv = Provider.of<EarningsProvider>(context, listen: false);
          final authProv = Provider.of<AuthProvider>(context, listen: false);
          await earningsProv.fetchLiveEarnings(
            phone: authProv.driverPhone ?? authProv.currentDriver?.phone,
            driverId: authProv.currentDriver?.id,
          );
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Gradient Metallic Wallet Balance Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFFC107), // Vibrant Taxi Yellow
                    Color(0xFFFFB300), // Taxi Amber
                    Color(0xFFFFA000), // Golden Yellow
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.withOpacity(0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'WALLET BALANCE',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.black54,
                          letterSpacing: 1.2,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '0% Commission • 100% Direct',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '₹${earnings.walletBalance.toStringAsFixed(2)}',
                    style: GoogleFonts.poppins(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Instant Withdraw CTA Button (Item 7: Instant withdraw to bank, Passbook removed)
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => _handleInstantWithdrawClick(context),
                      icon: const Icon(Icons.flash_on_rounded, color: Colors.amber, size: 20),
                      label: Text(
                        lang.isTamil ? 'உடனடி பணம் எடு' : 'Instant Withdraw',
                        style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Today's Stats Metric Row
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    'Today',
                    '₹${earnings.todayTotal.toStringAsFixed(0)}',
                    '${earnings.todayTrips} Rides',
                    Icons.payments_rounded,
                    const Color(0xFFDC2626),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildMetricCard(
                    'This Week',
                    '₹${totalWeeklyAmount.toStringAsFixed(0)}',
                    '$totalWeeklyTrips Rides',
                    Icons.calendar_view_week_rounded,
                    const Color(0xFFD97706),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildMetricCard(
                    lang.isTamil ? 'மாதாந்திரம்' : 'Monthly',
                    '₹${earnings.monthlyTotal.toStringAsFixed(0)}',
                    '${earnings.monthlyTrips} ${lang.isTamil ? 'சவாரிகள்' : 'Rides'}',
                    Icons.trending_up_rounded,
                    const Color(0xFF059669),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            // Item 6: Weekly Overview Analytics Chart (Mon - Sun Breakdown)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'வாராந்திர பகுப்பாய்வு (Weekly Overview)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Mon - Sun trips & revenue analysis',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '₹${totalWeeklyAmount.toStringAsFixed(0)} / $totalWeeklyTrips Rides',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFDC2626),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Interactive Weekly Bar Chart Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Bar Columns Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(weeklyAnalytics.length, (index) {
                      final item = weeklyAnalytics[index];
                      final amt = (item['amount'] as num).toDouble();
                      final trips = (item['trips'] as num).toInt();
                      final isToday = item['isToday'] == true;
                      final isSelected = _selectedDayIndex == index;

                      final heightFraction = amt <= 0.0 ? 0.06 : (amt / maxDayAmount).clamp(0.15, 1.0);

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedDayIndex = index;
                          });
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Fare Text on Top
                            Text(
                              amt <= 0.0
                                  ? '₹0'
                                  : (amt >= 1000
                                      ? '₹${(amt / 1000).toStringAsFixed(1)}k'
                                      : '₹${amt.toStringAsFixed(0)}'),
                              style: GoogleFonts.inter(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: isSelected || isToday
                                    ? const Color(0xFFDC2626)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 4),

                            // Trips Badge Pill
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFDC2626)
                                    : (isToday ? const Color(0xFFFEF2F2) : const Color(0xFFF1F5F9)),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '$trips',
                                style: GoogleFonts.inter(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  color: isSelected
                                      ? Colors.white
                                      : (isToday ? const Color(0xFFDC2626) : const Color(0xFF475569)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),

                            // Bar
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: 26,
                              height: 100 * heightFraction,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isSelected
                                      ? [const Color(0xFFDC2626), const Color(0xFFB91C1C)]
                                      : (isToday
                                          ? [const Color(0xFFFFC107), const Color(0xFFFFA000)]
                                          : [const Color(0xFFE2E8F0), const Color(0xFFCBD5E1)]),
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                border: isSelected
                                    ? Border.all(color: Colors.white, width: 2)
                                    : null,
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFFDC2626).withOpacity(0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Day Label
                            Text(
                              item['day'] as String,
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: isSelected || isToday ? FontWeight.w800 : FontWeight.w600,
                                color: isSelected
                                    ? const Color(0xFFDC2626)
                                    : (isToday ? AppColors.textPrimary : const Color(0xFF64748B)),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  const SizedBox(height: 12),

                  // Selected Day Detail Strip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.analytics_rounded, size: 18, color: Color(0xFFDC2626)),
                            const SizedBox(width: 8),
                            Text(
                              '${selectedDay['day']} Analytics:',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            (selectedDay['trips'] as num).toInt() > 0
                                ? '₹${(selectedDay['amount'] as num).toStringAsFixed(0)} • ${selectedDay['trips']} Rides (Avg ₹${((selectedDay['amount'] as num) / (selectedDay['trips'] as num)).toStringAsFixed(0)}/trip)'
                                : '₹0 • 0 Rides (No trips)',
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: (selectedDay['trips'] as num).toInt() > 0
                                  ? const Color(0xFF059669)
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // Daily Incentive Goal Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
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
                            const Icon(Icons.stars_rounded, color: Color(0xFFDC2626), size: 24),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Daily Ride Incentive Goal',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '+₹${earnings.incentiveBonusAmount.toStringAsFixed(0)} Bonus',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFFB45309),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Complete ${earnings.incentiveTargetTrips} rides today to unlock direct cash bonus!',
                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (earnings.todayTrips / earnings.incentiveTargetTrips).clamp(0.0, 1.0),
                      minHeight: 10,
                      backgroundColor: const Color(0xFFF1F5F9),
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${earnings.todayTrips} / ${earnings.incentiveTargetTrips} Rides Completed',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${max(0, earnings.incentiveTargetTrips - earnings.todayTrips)} rides left for bonus',
                        style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    ),
  );
  }

  Widget _buildMetricCard(String title, String amount, String subtitle, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(height: 8),
          Text(
            title,
            style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 10, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
