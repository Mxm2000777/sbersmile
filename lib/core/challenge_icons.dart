import 'package:material_ui/material_ui.dart';

import 'models.dart';

const challengeIcons = {
  'calendar': ('Календарь', Icons.calendar_month_outlined),
  'fire': ('Огонь', Icons.local_fire_department_outlined),
  'cart': ('Корзина', Icons.shopping_cart_outlined),
  'bolt': ('Молния', Icons.bolt_outlined),
  'rocket': ('Ракета', Icons.rocket_launch_outlined),
  'clock': ('Часы', Icons.access_time),
  'star': ('Звезда', Icons.star_outline_rounded),
  'medal': ('Медаль', Icons.workspace_premium_outlined),
};

const challengeIconColors = {
  'blue': ('Синий', Color(0xFF2E80FF), Color(0xFF60B2FF)),
  'green': ('Зелёный', Color(0xFF10AF25), Color(0xFF38E0C5)),
  'purple': ('Фиолетовый', Color(0xFF8F59FF), Color(0xFFB994FF)),
  'orange': ('Оранжевый', Color(0xFFFF862C), Color(0xFFFFBA78)),
};

(String, Color, Color)? challengePalette(Challenge challenge) =>
    challengeIconColors[challenge.iconColor] ??
    switch (challenge.id) {
      'ch-coffee-streak' => challengeIconColors['orange'],
      'ch-cafe' => challengeIconColors['green'],
      'ch-friday' => challengeIconColors['purple'],
      'ch-level' => challengeIconColors['blue'],
      _ => null,
    };

IconData challengeIcon(Challenge challenge) =>
    challengeIcons[challenge.icon]?.$2 ??
    switch (challenge.id) {
      'ch-coffee-streak' => Icons.local_fire_department_outlined,
      'ch-cafe' => Icons.shopping_cart_outlined,
      'ch-friday' => Icons.bolt_outlined,
      'ch-level' => Icons.rocket_launch_outlined,
      'ch-lunch' => Icons.access_time,
      'ch-weekend' => Icons.star_outline_rounded,
      'ch-cash' => Icons.workspace_premium_outlined,
      _ => Icons.calendar_month_outlined,
    };
