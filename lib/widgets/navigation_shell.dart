import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';

class NavigationShell extends StatelessWidget {
  final Widget child;

  const NavigationShell({Key? key, required this.child}) : super(key: key);

  int _calculateSelectedIndex(BuildContext context) {
    final String location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/dashboard')) return 0;
    if (location.startsWith('/transactions')) return 1;
    if (location.startsWith('/ai-chat')) return 2;
    if (location.startsWith('/analytics')) return 3;
    if (location.startsWith('/settings')) return 4;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/dashboard');
        break;
      case 1:
        context.go('/transactions');
        break;
      case 2:
        context.go('/ai-chat');
        break;
      case 3:
        context.go('/analytics');
        break;
      case 4:
        context.go('/settings');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedIndex = _calculateSelectedIndex(context);

    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: theme.brightness == Brightness.dark 
                  ? AppColors.darkBorder 
                  : AppColors.lightBorder,
              width: 1,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: (index) => _onItemTapped(index, context),
          backgroundColor: theme.brightness == Brightness.dark
              ? AppColors.darkBackground
              : AppColors.lightSurface,
          indicatorColor: theme.colorScheme.primary.withOpacity(0.15),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          height: 68,
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined, color: theme.colorScheme.onSurface.withOpacity(0.7)),
              selectedIcon: Icon(Icons.dashboard_rounded, color: theme.colorScheme.primary),
              label: 'Overview',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined, color: theme.colorScheme.onSurface.withOpacity(0.7)),
              selectedIcon: Icon(Icons.receipt_long_rounded, color: theme.colorScheme.primary),
              label: 'Expenses',
            ),
            NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline_rounded, color: theme.colorScheme.onSurface.withOpacity(0.7)),
              selectedIcon: Icon(Icons.chat_bubble_rounded, color: theme.colorScheme.primary),
              label: 'AI Chat',
            ),
            NavigationDestination(
              icon: Icon(Icons.analytics_outlined, color: theme.colorScheme.onSurface.withOpacity(0.7)),
              selectedIcon: Icon(Icons.analytics_rounded, color: theme.colorScheme.primary),
              label: 'Analytics',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined, color: theme.colorScheme.onSurface.withOpacity(0.7)),
              selectedIcon: Icon(Icons.settings_rounded, color: theme.colorScheme.primary),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
