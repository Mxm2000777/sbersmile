import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import 'profile_widgets.dart';

class HomeHeader extends StatelessWidget {
  final String name;
  final Uint8List? photo;
  final VoidCallback onNotificationTap;
  final VoidCallback onAccountTap;

  const HomeHeader({
    super.key,
    required this.name,
    this.photo,
    required this.onNotificationTap,
    required this.onAccountTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasName = name.trim().isNotEmpty;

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
              child: ProfileAvatar(
                name,
                size: 48,
                photo: photo,
                gradient: const LinearGradient(
                  colors: [
                    HomeColors.sberGreenBright,
                    HomeColors.sberGreenDark,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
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
              Image.asset(
                'assets/sbersmile-wordmark.png',
                width: 144,
                height: 48,
                alignment: Alignment.centerLeft,
                fit: BoxFit.contain,
                semanticLabel: 'Сберсмайл',
              ),
              const SizedBox(height: 1),
              Text(
                hasName ? 'Привет, $name!' : 'Добро пожаловать!',
                style: const TextStyle(
                  color: HomeColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Уведомления',
          onPressed: onNotificationTap,
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: HomeColors.textPrimary,
            size: 20,
          ),
        ),
      ],
    );
  }
}
