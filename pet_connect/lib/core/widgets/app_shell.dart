import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import 'app_logo.dart';
import 'motion.dart';
import 'responsive.dart';

class NavItem {
  const NavItem(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Main navigation for the owner, provider and admin apps.
/// Phones: bottom bar. Tablets: compact rail. Desktops: labelled sidebar,
/// with the page content centred at a readable width.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell, required this.items, this.area = ''});

  final StatefulNavigationShell shell;
  final List<NavItem> items;

  /// Shown under the logo in the sidebar ("Pet owner", "Provider", "Admin").
  final String area;

  void _go(int i) {
    tapFeedback();
    shell.goBranch(i, initialLocation: i == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    if (width < Breakpoints.tablet) {
      return Scaffold(
        body: shell,
        bottomNavigationBar: Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
            boxShadow: AppColors.floatingShadow,
          ),
          child: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _go,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              for (final item in items)
                NavigationDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Pop(from: 0.6, child: Icon(item.selectedIcon)),
                    label: item.label),
            ],
          ),
        ),
      );
    }

    final content = Center(
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 980), child: shell),
    );

    if (width < Breakpoints.desktop) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: _go,
              labelType: NavigationRailLabelType.all,
              leading: const Padding(padding: EdgeInsets.only(top: 8, bottom: 16), child: AppLogo(size: 36)),
              destinations: [
                for (final item in items)
                  NavigationRailDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: Text(item.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: content),
          ],
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 248,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(right: BorderSide(color: AppColors.border)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: AppLogo(size: 30, showName: true, nameSize: 17),
                ),
                if (area.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                    child: Text(area, style: Theme.of(context).textTheme.bodySmall),
                  ),
                const SizedBox(height: 28),
                for (var i = 0; i < items.length; i++)
                  _SideItem(item: items[i], selected: i == shell.currentIndex, onTap: () => _go(i)),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      const Icon(PhosphorIconsRegular.shieldCheck, size: 14, color: AppColors.textSubtle),
                      const SizedBox(width: 6),
                      Text('Secured by Supabase', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({required this.item, required this.selected, required this.onTap});

  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryText : AppColors.textMuted;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? AppColors.primaryLight : Colors.transparent,
        borderRadius: BorderRadius.circular(Radii.button),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.button),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(selected ? item.selectedIcon : item.icon, size: 20, color: color),
                const SizedBox(width: 12),
                Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.text : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const ownerTabs = [
  NavItem(PhosphorIconsRegular.house, PhosphorIconsFill.house, 'Home'),
  NavItem(PhosphorIconsRegular.magnifyingGlass, PhosphorIconsBold.magnifyingGlass, 'Explore'),
  NavItem(PhosphorIconsRegular.calendarBlank, PhosphorIconsFill.calendarBlank, 'Bookings'),
  NavItem(PhosphorIconsRegular.user, PhosphorIconsFill.user, 'Profile'),
];

const providerTabs = [
  NavItem(PhosphorIconsRegular.squaresFour, PhosphorIconsFill.squaresFour, 'Dashboard'),
  NavItem(PhosphorIconsRegular.calendarBlank, PhosphorIconsFill.calendarBlank, 'Bookings'),
  NavItem(PhosphorIconsRegular.wallet, PhosphorIconsFill.wallet, 'Money'),
  NavItem(PhosphorIconsRegular.storefront, PhosphorIconsFill.storefront, 'Business'),
];

const adminTabs = [
  NavItem(PhosphorIconsRegular.squaresFour, PhosphorIconsFill.squaresFour, 'Overview'),
  NavItem(PhosphorIconsRegular.users, PhosphorIconsFill.users, 'Users'),
  NavItem(PhosphorIconsRegular.shieldCheck, PhosphorIconsFill.shieldCheck, 'Providers'),
  NavItem(PhosphorIconsRegular.gear, PhosphorIconsFill.gear, 'Settings'),
];
