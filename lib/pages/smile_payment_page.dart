import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../widgets/home_connect_card.dart';

class SmilePaymentPage extends StatelessWidget {
  const SmilePaymentPage({super.key});

  static const _steps = [
    (
      'Подключите биометрию',
      'В СберБанк Онлайн: Профиль → Оплата улыбкой. 2 минуты',
    ),
    (
      'Найдите терминал с оплатой улыбкой',
      'Ищите наклейку «Оплата улыбкой» на терминале',
    ),
    (
      'Скажите кассиру «улыбкой»',
      'Посмотрите в камеру терминала и подтвердите',
    ),
    ('Получите XP', 'После оплаты придёт пуш с результатом'),
  ];

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: Scaffold(
      backgroundColor: HomeColors.designBackground,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: HomeColors.designBackground,
        title: const Text(
          'Оплата улыбкой',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          tooltip: 'Назад',
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.home),
          icon: const CircleAvatar(
            backgroundColor: Colors.white,
            foregroundColor: HomeColors.textPrimary,
            child: Icon(Icons.chevron_left),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [Color(0xFFE0F4E9), Color(0xFFCEEEF0)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: const Column(
              children: [
                SmilePaymentIcon(large: true),
                SizedBox(height: 8),
                Text(
                  'Платите улыбкой без карты и телефона',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    height: 1.05,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Покупка подтверждается биометрией\nдостаточно посмотреть в камеру терминала',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: HomeColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                for (final (index, step) in _steps.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: HomeColors.sberGreen,
                          foregroundColor: Colors.white,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.$1,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                step.$2,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            tileColor: const Color(0xFFE2F3E7),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            leading: const CircleAvatar(
              backgroundColor: Colors.white,
              foregroundColor: HomeColors.sberGreen,
              child: Icon(Icons.verified_user_outlined, size: 16),
            ),
            title: const Text(
              'Оплата подтверждается только вашим лицом, карта и телефон не нужны',
              style: TextStyle(fontSize: 13),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: _buttonStyle(),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Подключение в СберБанк Онлайн'),
                content: const Text(
                  'Откройте СберБанк Онлайн и перейдите в раздел «Профиль» → «Оплата улыбкой».',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Понятно'),
                  ),
                ],
              ),
            ),
            child: const Text('Подключить в СберБанк Онлайн'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: _buttonStyle(secondary: true),
            onPressed: () => context.push(Routes.storesMap),
            child: const Text('Где принимают оплату улыбкой'),
          ),
        ],
      ),
    ),
  );

  ButtonStyle _buttonStyle({bool secondary = false}) => FilledButton.styleFrom(
    minimumSize: const Size.fromHeight(56),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    backgroundColor: secondary ? const Color(0xFFC5E0CF) : HomeColors.sberGreen,
    foregroundColor: secondary ? const Color(0xFF147422) : Colors.white,
  );
}
