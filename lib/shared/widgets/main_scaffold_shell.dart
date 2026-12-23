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
        decoration: BoxDecoration(
          color: Theme.of(context).navigationBarTheme.backgroundColor ??
              Theme.of(context).colorScheme.surface,
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerColor, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  _NavCapsuleItem(
                    index: 0,
                    selected: navigationShell.currentIndex == 0,
                    icon: Icons.analytics_outlined,
                    selectedIcon: Icons.analytics,
                    label: s.tabAnalytics,
                    onTap: () => _onTap(0),
                  ),
                  _NavCapsuleItem(
                    index: 1,
                    selected: navigationShell.currentIndex == 1,
                    icon: Icons.lightbulb_outline,
                    selectedIcon: Icons.lightbulb,
                    label: s.tabHub,
                    onTap: () => _onTap(1),
                  ),
                  _NavCapsuleItem(
                    index: 2,
                    selected: navigationShell.currentIndex == 2,
                    icon: Icons.info_outline,
                    selectedIcon: Icons.info,
                    label: s.tabAbout,
                    onTap: () => _onTap(2),
                  ),
                  _NavCapsuleItem(
                    index: 3,
                    selected: navigationShell.currentIndex == 3,
                    icon: Icons.person_outline,
                    selectedIcon: Icons.person,
                    label: s.tabProfile,
                    onTap: () => _onTap(3),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavCapsuleItem extends StatelessWidget {
  final int index;
  final bool selected;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final VoidCallback onTap;

  const _NavCapsuleItem({
    required this.index,
    required this.selected,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mutedColor = isDark ? const Color(0xFFA89F91) : AppColors.textMuted;

    return Expanded(
      flex: selected ? 4 : 3,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: selected ? 12 : 4,
                vertical: selected ? 8 : 2,
              ),
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryRoyalBlue : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: selected
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(selectedIcon, size: 20, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 20, color: mutedColor),
                          const SizedBox(height: 2),
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: mutedColor,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

