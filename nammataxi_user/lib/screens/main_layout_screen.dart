import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../providers/navigation_provider.dart';
import 'activity/activity_screen.dart';
import 'home/home_screen.dart';
import 'profile/profile_screen.dart';
import 'wallet/wallet_screen.dart';

class MainLayoutScreen extends StatelessWidget {
  const MainLayoutScreen({super.key});

  static const List<Widget> _screens = [
    HomeScreen(),
    ActivityScreen(),
    WalletScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final navProvider = Provider.of<NavigationProvider>(context);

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
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: navProvider.currentIndex,
          onDestinationSelected: (index) => navProvider.setIndex(index),
          backgroundColor: AppColors.white,
          indicatorColor: AppColors.primaryYellow.withOpacity(0.3),
          elevation: 0,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            NavigationDestination(
              icon: const Icon(
                Icons.local_taxi_outlined,
                color: AppColors.textSecondary,
              ),
              selectedIcon: const Icon(
                Icons.local_taxi_rounded,
                color: AppColors.primaryRed,
              ),
              label: 'Rides',
            ),
            NavigationDestination(
              icon: const Icon(
                Icons.history_rounded,
                color: AppColors.textSecondary,
              ),
              selectedIcon: const Icon(
                Icons.history_rounded,
                color: AppColors.primaryRed,
              ),
              label: 'Activity',
            ),
            NavigationDestination(
              icon: const Icon(
                Icons.account_balance_wallet_outlined,
                color: AppColors.textSecondary,
              ),
              selectedIcon: const Icon(
                Icons.account_balance_wallet_rounded,
                color: AppColors.primaryRed,
              ),
              label: 'Wallet',
            ),
            NavigationDestination(
              icon: const Icon(
                Icons.person_outline_rounded,
                color: AppColors.textSecondary,
              ),
              selectedIcon: const Icon(
                Icons.person_rounded,
                color: AppColors.primaryRed,
              ),
              label: 'Account',
            ),
          ],
        ),
      ),
    );
  }
}
