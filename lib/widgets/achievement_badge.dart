import 'package:material_ui/material_ui.dart';

import '../core/models.dart';

Color achievementColor(Achievement a) => switch (a.category) {
  'bolt' => const Color(0xFF8A55FF),
  'fire' => const Color(0xFFFF7D2B),
  'flag' || 'map' || 'calendar' => const Color(0xFF3988FF),
  'crown' => const Color(0xFFFFC117),
  _ => const Color(0xFF20A438),
};

IconData achievementIcon(Achievement a) => switch (a.category) {
  'bolt' => Icons.bolt_outlined,
  'star' => Icons.star_border_rounded,
  'fire' => Icons.local_fire_department_outlined,
  'flag' => Icons.flag_outlined,
  'crown' => Icons.workspace_premium_outlined,
  'clock' => Icons.schedule_rounded,
  'cart' => Icons.shopping_cart_outlined,
  'map' => Icons.map_outlined,
  'calendar' => Icons.calendar_today_outlined,
  _ => Icons.sentiment_satisfied_alt_rounded,
};

String achievementDate(DateTime date) {
  const months = [
    'января',
    'февраля',
    'марта',
    'апреля',
    'мая',
    'июня',
    'июля',
    'августа',
    'сентября',
    'октября',
    'ноября',
    'декабря',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class AchievementBadge extends StatelessWidget {
  final Achievement achievement;
  final double size;
  final bool golden;

  const AchievementBadge({
    super.key,
    required this.achievement,
    this.size = 56,
    this.golden = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = golden
        ? const Color(0xFFFFC517)
        : achievementColor(achievement);
    final locked = achievement.locked && !golden;
    return ExcludeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Opacity(
            opacity: !golden && size > 60 && !achievement.unlocked && !locked
                ? 0.65
                : 1,
            child: Container(
              width: size,
              height: size,
              padding: EdgeInsets.all(size * 0.13),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: locked
                      ? [const Color(0xFFE6E9EE), const Color(0xFFE6E9EE)]
                      : [
                          color,
                          Color.lerp(
                            color,
                            golden ? const Color(0xFFFFE875) : Colors.white,
                            0.4,
                          )!,
                        ],
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: locked
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.22),
                ),
                child: Icon(
                  achievementIcon(achievement),
                  size: size * 0.34,
                  color: locked ? const Color(0xFFAFB7C3) : Colors.white,
                ),
              ),
            ),
          ),
          if (locked && size <= 60)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFAFB7C3),
                ),
                child: const Icon(
                  Icons.lock_outline,
                  size: 10,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
