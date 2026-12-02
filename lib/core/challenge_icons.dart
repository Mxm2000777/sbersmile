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
