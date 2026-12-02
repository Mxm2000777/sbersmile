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
  'crown' => Icons.emoji_events_outlined,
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

class AchievementSpotlight extends StatelessWidget {
  const AchievementSpotlight({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 270,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-0.15, -0.05),
                  radius: 0.42,
                  colors: [
                    Color(0xB737D8B1),
                    Color(0x4137D8B1),
                    Color(0x0037D8B1),
                  ],
                  stops: [0.2, 0.62, 1],
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.1, 0.12),
                  radius: 0.43,
                  colors: [
                    Color(0xFFA3F136),
                    Color(0x9BA3F136),
                    Color(0x00A3F136),
                  ],
                  stops: [0.34, 0.62, 1],
                ),
              ),
            ),
          ),
          Container(
            width: 136,
            height: 136,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 34, color: const Color(0xFF20CA45)),
          ),
        ],
      ),
    ),
  );
}

class AchievementBadge extends StatelessWidget {
  final Achievement achievement;
  final double size;

  const AchievementBadge({
    super.key,
    required this.achievement,
    this.size = 56,
  });

  @override
  Widget build(BuildContext context) {
    final color = achievementColor(achievement);
    final locked = achievement.locked;
    return ExcludeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Opacity(
            opacity: size > 60 && !achievement.unlocked && !locked ? 0.65 : 1,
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
                          Color.lerp(color, _badgeHighlight(achievement), 0.4)!,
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

Color _badgeHighlight(Achievement achievement) =>
    switch (achievement.category) {
      'smile' || 'star' => const Color(0xFF40EBCA),
      'fire' => const Color(0xFFFFBF55),
      'crown' => const Color(0xFFFFF17E),
      _ => Colors.white,
    };
