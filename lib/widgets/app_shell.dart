import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';

class AppShell extends StatelessWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  static const _tabs = [
    _TabItem(
      route: Routes.home,
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Главная',
    ),
    _TabItem(
      route: Routes.activity,
      icon: Icons.bolt_outlined,
      activeIcon: Icons.bolt_rounded,
      label: 'Активность',
    ),
    _TabItem(
      route: Routes.rating,
      icon: Icons.leaderboard_outlined,
      activeIcon: Icons.leaderboard_rounded,
      label: 'Рейтинг',
    ),
    _TabItem(
      route: Routes.rewards,
      icon: Icons.card_giftcard_outlined,
      activeIcon: Icons.card_giftcard_rounded,
      label: 'Награды',
    ),
  ];

  int _currentIndex(String location) {
    for (var i = _tabs.length - 1; i >= 0; i--) {
      if (location.startsWith(_tabs[i].route)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final currentIndex = _currentIndex(location);
    final light = location == Routes.levelDetails;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: light ? Colors.white : AppColors.surface,
          border: Border(
            top: BorderSide(
              color: light ? const Color(0xFFE1E4E9) : AppColors.border,
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 60,
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final tab = _tabs[i];
                final active = i == currentIndex;
                return Expanded(
                  child: _NavItem(
                    tab: tab,
                    active: active,
                    color: light
                        ? (active
                              ? HomeColors.sberGreen
                              : HomeColors.textSecondary)
                        : (active
                              ? AppColors.accentGreenBright
                              : AppColors.textMuted),
                    onTap: () {
                      if (!active || location != tab.route) {
                        context.go(tab.route);
                      }
                    },
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem {
  final String route;
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _TabItem({
    required this.route,
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class _NavItem extends StatelessWidget {
  final _TabItem tab;
  final bool active;
  final VoidCallback onTap;
  final Color color;

  const _NavItem({
    required this.tab,
    required this.active,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Icon(
              active ? tab.activeIcon : tab.icon,
              key: ValueKey(active),
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            tab.label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
