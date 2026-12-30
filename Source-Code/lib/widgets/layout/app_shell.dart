import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../services/responsive.dart';
import '../../themes/app_colors.dart';
import '../../themes/theme_extensions.dart';
import '../common/app_dialog.dart';

/// Adaptive 5-tab navigation shell with preserved state and Android back handling.
///
/// Tabs:
/// 0. Home        (`/dashboard`)
/// 1. Vehicles    (`/vehicles`)
/// 2. Tyre Health (`/checks`)
/// 3. Maintenance (`/maintenance`)
/// 4. Profile     (`/profile`)
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    (
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    (
      label: 'Vehicles',
      icon: Icons.directions_car_outlined,
      selectedIcon: Icons.directions_car_filled_rounded,
    ),
    (
      label: 'Tyre Health',
      icon: Icons.tire_repair_outlined,
      selectedIcon: Icons.tire_repair_rounded,
    ),
    (
      label: 'Maintenance',
      icon: Icons.build_outlined,
      selectedIcon: Icons.build_rounded,
    ),
    (
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  Future<void> _handleBackNavigation(BuildContext context) async {
    if (navigationShell.currentIndex != 0) {
      navigationShell.goBranch(0);
      return;
    }

    final shouldExit = await AppDialog.confirm(
      context,
      title: 'Exit TyreTrack?',
      message: 'Are you sure you want to close the application?',
      confirmLabel: 'Exit',
      cancelLabel: 'Stay',
      icon: Icons.exit_to_app_rounded,
    );
    if (shouldExit) {
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = Responsive.isCompact(context);
    final isDark = context.theme.brightness == Brightness.dark;
    final borderColor = context.statusColors.cardBorder;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBackNavigation(context);
      },
      child: isCompact
          ? Scaffold(
              body: navigationShell,
              bottomNavigationBar: _ModernBottomNav(
                currentIndex: navigationShell.currentIndex,
                onSelected: _onDestinationSelected,
                isDark: isDark,
                borderColor: borderColor,
              ),
            )
          : Scaffold(
              body: Row(
                children: [
                  NavigationRail(
                    selectedIndex: navigationShell.currentIndex,
                    onDestinationSelected: _onDestinationSelected,
                    labelType: NavigationRailLabelType.all,
                    leading: const Padding(
                      padding: EdgeInsets.only(top: 12, bottom: 20),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.navy900,
                        child: Icon(
                          Icons.tire_repair_rounded,
                          color: AppColors.green400,
                          size: 22,
                        ),
                      ),
                    ),
                    destinations: [
                      for (final dest in _destinations)
                        NavigationRailDestination(
                          icon: Icon(dest.icon),
                          selectedIcon: Icon(dest.selectedIcon),
                          label: Text(dest.label),
                        ),
                    ],
                  ),
                  VerticalDivider(width: 1, color: borderColor),
                  Expanded(child: navigationShell),
                ],
              ),
            ),
    );
  }
}

class _ModernBottomNav extends StatelessWidget {
  const _ModernBottomNav({
    required this.currentIndex,
    required this.onSelected,
    required this.isDark,
    required this.borderColor,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;
  final bool isDark;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final barBg = isDark ? AppColors.navy900 : AppColors.white;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: barBg,
        border: Border(top: BorderSide(color: borderColor)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy950.withValues(alpha: isDark ? 0.45 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              for (var i = 0; i < AppShell._destinations.length; i++)
                Expanded(
                  child: _BottomNavItem(
                    label: AppShell._destinations[i].label,
                    icon: AppShell._destinations[i].icon,
                    selectedIcon: AppShell._destinations[i].selectedIcon,
                    selected: i == currentIndex,
                    isDark: isDark,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeIconColor = isDark ? AppColors.green400 : AppColors.green700;
    final inactiveColor = isDark ? AppColors.slate400 : AppColors.slate500;
    final activeLabelColor = isDark ? AppColors.white : AppColors.navy900;
    final pillColor = isDark
        ? AppColors.green500.withValues(alpha: 0.2)
        : AppColors.green100;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: selected ? pillColor : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: AnimatedScale(
              duration: const Duration(milliseconds: 180),
              scale: selected ? 1.08 : 1.0,
              child: Icon(
                selected ? selectedIcon : icon,
                size: 21,
                color: selected ? activeIconColor : inactiveColor,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? activeLabelColor : inactiveColor,
            ),
          ),
        ],
      ),
    );
  }
}
