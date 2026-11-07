import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/app_localizations.dart';
import '../../features/onboarding/presentation/cubit/academic_profile_cubit.dart';

class MainScaffoldShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainScaffoldShell({
    super.key,
    required this.navigationShell,
  });

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final profile = context.watch<AcademicProfileCubit>().state;

    // If student has not completed academic setup, gate the main shell and direct to setup
    if (!profile.hasCompletedSetup) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.go('/academic-setup');
        }
      });
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryRoyalBlue),
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: AppColors.borderSubtle, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _onTap,
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFEFF6FF),
          elevation: 0,
          height: 65,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.analytics_outlined, size: 22, color: AppColors.textMuted),
              selectedIcon: const Icon(Icons.analytics, size: 22, color: AppColors.primaryRoyalBlue),
              label: s.tabAnalytics,
            ),
            NavigationDestination(
              icon: const Icon(Icons.lightbulb_outline, size: 22, color: AppColors.textMuted),
              selectedIcon: const Icon(Icons.lightbulb, size: 22, color: AppColors.primaryRoyalBlue),
              label: s.tabHub,
            ),
            NavigationDestination(
              icon: const Icon(Icons.info_outline, size: 22, color: AppColors.textMuted),
              selectedIcon: const Icon(Icons.info, size: 22, color: AppColors.primaryRoyalBlue),
              label: s.tabAbout,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline, size: 22, color: AppColors.textMuted),
              selectedIcon: const Icon(Icons.person, size: 22, color: AppColors.primaryRoyalBlue),
              label: s.tabProfile,
            ),
          ],
        ),
      ),
    );
  }
}

