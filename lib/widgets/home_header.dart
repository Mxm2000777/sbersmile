import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

class HomeHeader extends StatelessWidget {
  final String name;
  final bool hasUnreadNotifications;
  final VoidCallback onNotificationTap;
  final VoidCallback onAccountTap;

  const HomeHeader({
    super.key,
    required this.name,
    required this.hasUnreadNotifications,
    required this.onNotificationTap,
    required this.onAccountTap,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty
        ? name.trim().characters.first.toUpperCase()
        : 'А';

    return Row(
      children: [
        Tooltip(
          message: 'Аккаунт',
          child: Semantics(
            label: 'Аккаунт',
            button: true,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onAccountTap,
              child: ExcludeSemantics(
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        HomeColors.sberGreenBright,
                        HomeColors.sberGreenDark,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                  children: [
                    TextSpan(
                      text: 'Sber',
                      style: TextStyle(color: HomeColors.textPrimary),
                    ),
                    TextSpan(
                      text: 'Smile',
                      style: TextStyle(color: HomeColors.sberGreen),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 1),
              const Text(
                'Добро пожаловать!',
                style: TextStyle(
                  color: HomeColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: onNotificationTap,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: HomeColors.cardWhite,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: HomeColors.textPrimary,
                  size: 22,
                ),
                if (hasUnreadNotifications)
                  Positioned(
                    top: 10,
                    right: 11,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: HomeColors.notificationRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
