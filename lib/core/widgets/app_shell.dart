import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NavItem {
  const NavItem(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Bottom navigation used by the owner, provider and admin apps.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell, required this.items});

  final StatefulNavigationShell shell;
  final List<NavItem> items;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon),
              label: item.label,
            ),
        ],
      ),
    );
  }
}

const ownerTabs = [
  NavItem(Icons.home_outlined, Icons.home, 'Home'),
  NavItem(Icons.explore_outlined, Icons.explore, 'Explore'),
  NavItem(Icons.calendar_today_outlined, Icons.calendar_today, 'Bookings'),
  NavItem(Icons.person_outline, Icons.person, 'Profile'),
];

const providerTabs = [
  NavItem(Icons.grid_view_outlined, Icons.grid_view_rounded, 'Dashboard'),
  NavItem(Icons.calendar_today_outlined, Icons.calendar_today, 'Bookings'),
  NavItem(Icons.chat_bubble_outline, Icons.chat_bubble, 'Messages'),
  NavItem(Icons.person_outline, Icons.person, 'Profile'),
];

const adminTabs = [
  NavItem(Icons.grid_view_outlined, Icons.grid_view_rounded, 'Dashboard'),
  NavItem(Icons.people_outline, Icons.people, 'Users'),
  NavItem(Icons.verified_user_outlined, Icons.verified_user, 'Providers'),
  NavItem(Icons.settings_outlined, Icons.settings, 'Settings'),
];
