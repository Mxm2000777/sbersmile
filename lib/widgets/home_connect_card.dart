import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

class HomeConnectCard extends StatelessWidget {
  final VoidCallback onConnectTap;

  const HomeConnectCard({super.key, required this.onConnectTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [HomeColors.heroMintTop, HomeColors.heroMintBottom],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        children: [
          // TODO: Вставить виджет с котом сюда (и при желании облачко «Погладь меня, я мурлычу»)
          const SizedBox(height: 136),

          // Белая внутренняя карточка подключения
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: HomeColors.cardWhite,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: HomeColors.sberGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.crop_free_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                          Icon(
                            Icons.sentiment_satisfied_alt_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Подключите оплату улыбкой',
                            style: TextStyle(
                              color: HomeColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '2 минуты в СберБанк Онлайн\nи первая оплата принесёт 50 XP',
                            style: TextStyle(
                              color: HomeColors.textSecondary,
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: HomeColors.sberGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: onConnectTap,
                    child: const Text('Подключить'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
