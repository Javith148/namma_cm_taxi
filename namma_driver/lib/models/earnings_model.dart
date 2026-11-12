class DailyEarningItem {
  final String dayName;
  final double amount;
  final int trips;
  final bool isToday;

  const DailyEarningItem({
    required this.dayName,
    required this.amount,
    required this.trips,
    this.isToday = false,
  });
}

class EarningsSummary {
  final double todayTotal;
  final int todayTrips;
  final double todayOnlineHours;
  final double weeklyTotal;
  final double monthlyTotal;
  final double walletBalance;
  final int incentiveTargetTrips;
  final int incentiveCompletedTrips;
  final double incentiveBonusAmount;
  final List<DailyEarningItem> weeklyBreakdown;

  const EarningsSummary({
    required this.todayTotal,
    required this.todayTrips,
    required this.todayOnlineHours,
    required this.weeklyTotal,
    required this.monthlyTotal,
    required this.walletBalance,
    required this.incentiveTargetTrips,
    required this.incentiveCompletedTrips,
    required this.incentiveBonusAmount,
    required this.weeklyBreakdown,
  });

  static EarningsSummary sampleSummary = const EarningsSummary(
    todayTotal: 1450.0,
    todayTrips: 8,
    todayOnlineHours: 5.4,
    weeklyTotal: 11680.0,
    monthlyTotal: 46250.0,
    walletBalance: 3840.0,
    incentiveTargetTrips: 10,
    incentiveCompletedTrips: 8,
    incentiveBonusAmount: 300.0,
    weeklyBreakdown: [
      DailyEarningItem(dayName: 'Mon', amount: 1650, trips: 9),
      DailyEarningItem(dayName: 'Tue', amount: 1420, trips: 8),
      DailyEarningItem(dayName: 'Wed', amount: 1890, trips: 11),
      DailyEarningItem(dayName: 'Thu', amount: 1530, trips: 9),
      DailyEarningItem(dayName: 'Fri', amount: 2100, trips: 12),
      DailyEarningItem(dayName: 'Sat', amount: 1640, trips: 10),
      DailyEarningItem(dayName: 'Sun', amount: 1450, trips: 8, isToday: true),
    ],
  );
}
