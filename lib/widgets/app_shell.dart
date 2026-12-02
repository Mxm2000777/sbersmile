import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';

class AppShell extends StatelessWidget {
  final Widget child;
  final bool showNavigation;
  const AppShell({super.key, required this.child, this.showNavigation = true});

  static const _tabs = [
    _TabItem(
      route: Routes.home,
      icon: Icon(Icons.home_outlined),
      activeIcon: Icon(Icons.home_rounded),
      label: 'Главная',
    ),
    _TabItem(
      route: Routes.activity,
      icon: Icon(Icons.workspace_premium_outlined),
      activeIcon: Icon(Icons.workspace_premium),
      label: 'Активность',
    ),
    _TabItem(
      route: Routes.rating,
      icon: CrownIcon(),
      activeIcon: CrownIcon(),
      label: 'Рейтинг',
    ),
    _TabItem(
      route: Routes.rewards,
      icon: Icon(Icons.card_giftcard_outlined),
      activeIcon: Icon(Icons.card_giftcard_rounded),
      label: 'Награды',
    ),
  ];

  int _currentIndex(String location) {
    if (location.startsWith('/achievements/')) return 1;
    for (var i = _tabs.length - 1; i >= 0; i--) {
      if (location.startsWith(_tabs[i].route)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final currentIndex = _currentIndex(location);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: child,
      bottomNavigationBar: !showNavigation
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE1E4E9))),
              ),
              child: Material(
                color: Colors.white,
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    height:
                        (40 + MediaQuery.textScalerOf(context).scale(11) * 1.5)
                            .clamp(64.0, double.infinity),
                    child: Row(
                      children: List.generate(_tabs.length, (i) {
                        final tab = _tabs[i];
                        final active = i == currentIndex;
                        return Expanded(
                          child: _NavItem(
                            tab: tab,
                            active: active,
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
            ),
    );
  }
}

class _TabItem {
  final String route;
  final Widget icon;
  final Widget activeIcon;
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

  const _NavItem({
    required this.tab,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? HomeColors.sberGreen : HomeColors.textSecondary;
    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 56,
              height: 28,
              decoration: BoxDecoration(
                color: active ? HomeColors.greenSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: ExcludeSemantics(
                child: IconTheme(
                  data: IconThemeData(color: color, size: 20),
                  child: Center(child: active ? tab.activeIcon : tab.icon),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tab.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CrownIcon extends StatelessWidget {
  const CrownIcon({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(20, 20),
    painter: _CrownPainter(IconTheme.of(context).color!),
  );
}

class _CrownPainter extends CustomPainter {
  final Color color;

  const _CrownPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final crown = Path()
      ..moveTo(4, 13)
      ..lineTo(3, 5)
      ..lineTo(7, 8)
      ..lineTo(10, 4)
      ..lineTo(13, 8)
      ..lineTo(17, 5)
      ..lineTo(16, 13)
      ..close();
    canvas.drawPath(crown, paint);
    canvas.drawLine(const Offset(4, 16), const Offset(16, 16), paint);
  }

  @override
  bool shouldRepaint(_CrownPainter oldDelegate) => oldDelegate.color != color;
}
