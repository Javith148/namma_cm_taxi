import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../providers/language_provider.dart';
import '../providers/navigation_provider.dart';
import 'activity/activity_screen.dart';
import 'home/home_screen.dart';
import 'profile/profile_screen.dart';
import 'support/support_screen.dart';

class MainLayoutScreen extends StatelessWidget {
  const MainLayoutScreen({super.key});

  static const List<Widget> _screens = [
    HomeScreen(),
    ActivityScreen(),
    SupportScreen(),
    ProfileScreen(),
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
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: navProvider.currentIndex,
          onDestinationSelected: (index) => navProvider.setIndex(index),
          backgroundColor: AppColors.white,
          indicatorColor: AppColors.primaryYellow.withValues(alpha: 0.3),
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
              label: lang.tr('rides'),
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
              label: lang.tr('activity'),
            ),
            NavigationDestination(
              icon: const Icon(
                Icons.support_agent_outlined,
                color: AppColors.textSecondary,
              ),
              selectedIcon: const Icon(
                Icons.support_agent_rounded,
                color: AppColors.primaryRed,
              ),
              label: lang.tr('support'),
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
              label: lang.tr('account'),
            ),
          ],
        ),
      ),
    );
  }
}
