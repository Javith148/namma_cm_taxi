import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/earnings_provider.dart';
import '../providers/language_provider.dart';
import '../providers/navigation_provider.dart';
import 'duty/duty_radar_screen.dart';
import 'earnings/earnings_screen.dart';
import 'profile/driver_profile_screen.dart';
import 'ratings/driver_ratings_screen.dart';
import 'trips/trip_history_screen.dart';

class MainLayoutScreen extends StatelessWidget {
  const MainLayoutScreen({super.key});

  static const List<Widget> _screens = [
    DutyRadarScreen(),
    EarningsScreen(),
    TripHistoryScreen(),
    DriverRatingsScreen(),
    DriverProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final navProvider = Provider.of<NavigationProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      body: IndexedStack(
        index: navProvider.currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          border: const Border(
            top: BorderSide(color: AppColors.border, width: 1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: navProvider.currentIndex,
          onDestinationSelected: (index) {
            navProvider.setIndex(index);
            if (index == 1) {
              final auth = Provider.of<AuthProvider>(context, listen: false);
              Provider.of<EarningsProvider>(context, listen: false).fetchLiveEarnings(
                phone: auth.driverPhone ?? auth.currentDriver?.phone,
                driverId: auth.currentDriver?.id,
              );
            }
          },
          backgroundColor: AppColors.white,
          indicatorColor: AppColors.primaryYellow.withOpacity(0.35),
          elevation: 0,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.explore_outlined, color: AppColors.textSecondary),
              selectedIcon: const Icon(Icons.explore_rounded, color: AppColors.secondaryRed),
              label: lang.tr('radar'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.textSecondary),
              selectedIcon: const Icon(Icons.account_balance_wallet_rounded, color: AppColors.secondaryRed),
              label: lang.tr('earnings'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.history_rounded, color: AppColors.textSecondary),
              selectedIcon: const Icon(Icons.history_rounded, color: AppColors.secondaryRed),
              label: lang.tr('trips'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.star_outline_rounded, color: AppColors.textSecondary),
              selectedIcon: const Icon(Icons.star_rounded, color: AppColors.secondaryRed),
              label: lang.tr('ratings'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded, color: AppColors.textSecondary),
              selectedIcon: const Icon(Icons.person_rounded, color: AppColors.secondaryRed),
              label: lang.tr('account'),
            ),
          ],
        ),
      ),
    );
  }
}
