import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

class HomeConnectCard extends StatelessWidget {
  const HomeConnectCard({super.key, required this.onConnectTap});

  final VoidCallback onConnectTap;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            SmilePaymentIcon(),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Подключите оплату улыбкой',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '2 минуты в СберБанк Онлайн\nи первая оплата принесёт 50 XP',
                    style: TextStyle(
                      color: HomeColors.textSecondary,
                      fontSize: 13,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: onConnectTap,
          style: FilledButton.styleFrom(
            backgroundColor: HomeColors.sberGreen,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: const Text('Подключить'),
        ),
      ],
    ),
  );
}

class SmilePaymentIcon extends StatelessWidget {
  const SmilePaymentIcon({super.key, this.large = false});

  final bool large;

  @override
  Widget build(BuildContext context) => Container(
    width: large ? 120 : 36,
    height: large ? 120 : 36,
    decoration: BoxDecoration(
      color: large ? Colors.white : HomeColors.sberGreen,
      borderRadius: BorderRadius.circular(large ? 36 : 10),
    ),
    child: IconTheme(
      data: IconThemeData(color: large ? HomeColors.sberGreen : Colors.white),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.crop_free_rounded, size: large ? 64 : 25),
          Icon(Icons.sentiment_satisfied_alt_outlined, size: large ? 40 : 14),
        ],
      ),
    ),
  );
}
