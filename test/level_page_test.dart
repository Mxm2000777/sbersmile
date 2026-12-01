import 'package:flutter_test/flutter_test.dart';
import 'package:hti8/core/models.dart';

void main() {
  test('Level progress stays in range and handles a missing XP target', () {
    UserProfile profile(int xp, int target) => UserProfile(
      id: 'test',
      name: 'Тест',
      level: 3,
      xp: xp,
      xpToNextLevel: target,
      totalPayments: 0,
      avatarEmoji: '',
    );

    expect(profile(450, 600).levelProgress, 0.75);
    expect(profile(0, 600).levelProgress, 0);
    expect(profile(-10, 600).levelProgress, 0);
    expect(profile(700, 600).levelProgress, 1);
    expect(profile(100, 0).levelProgress, 1);
    expect(profile(450, 600).levelTitle, 'Исследователь');
  });
}
