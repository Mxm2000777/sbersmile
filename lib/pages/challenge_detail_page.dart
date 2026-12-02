import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_service.dart';
import '../core/models.dart';

class ChallengeDetailPage extends StatefulWidget {
  final Challenge challenge;
  const ChallengeDetailPage({super.key, required this.challenge});

  @override
  State<ChallengeDetailPage> createState() => _ChallengeDetailPageState();
}

class _ChallengeDetailPageState extends State<ChallengeDetailPage> {
  late bool _joined = widget.challenge.joined;
  bool _joining = false;

  Future<void> _join() async {
    setState(() => _joining = true);
    try {
      await GameService.instance.joinChallenge(widget.challenge.id);
      if (!mounted) return;
      setState(() {
        _joined = true;
        _joining = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _joining = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось принять участие. Попробуйте ещё раз.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.challenge;
    final expired = c.expired;
    final active = _joined && !expired;
    final progress = c.progress;
    final progressCount = (progress * 5).round();

    return Theme(
      data: AppTheme.light,
      child: Scaffold(
        backgroundColor: HomeColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: expired
                                ? const [Color(0xFFADB4BC), Color(0xFF858C94)]
                                : const [Color(0xFF4389F8), Color(0xFF2F73F2)],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _RoundIcon(
                                  icon: Icons.arrow_back_ios_new_rounded,
                                  label: 'Назад',
                                  onPressed: () => context.pop(),
                                ),
                                _RoundIcon(
                                  icon: Icons.ios_share_rounded,
                                  label: 'Поделиться',
                                  onPressed: () {},
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Icon(
                                _challengeIcon(c.id),
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                expired
                                    ? '◷ Время истекло'
                                    : active
                                    ? 'ϟ Активен'
                                    : '⚑ Доступен',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              c.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _description(c),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (active || expired)
                      SliverToBoxAdapter(
                        child: Transform.translate(
                          offset: const Offset(0, -12),
                          child: _ProgressPanel(
                            expired: expired,
                            progress: progress,
                            progressCount: progressCount,
                            expiresAt: c.expiresAt,
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          active || expired ? 0 : 16,
                          16,
                          12,
                        ),
                        child: _DetailsPanel(challenge: c),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE4F5E9),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.favorite_border,
                                color: HomeColors.sberGreen,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  expired
                                      ? 'Срок закончился. Награда не начислена, но XP за каждую оплату остался у вас.'
                                      : 'Уже участвуют 12 480 человек, среди них 3 ваших друга',
                                  style: const TextStyle(
                                    color: HomeColors.textPrimary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _joining
                        ? null
                        : expired
                        ? () => context.go(Routes.activity)
                        : active
                        ? () => context.pop(true)
                        : _join,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: expired
                          ? const Color(0xFFE4F5E9)
                          : active
                          ? const Color(0xFFE4F5E9)
                          : HomeColors.sberGreen,
                      foregroundColor: expired || active
                          ? HomeColors.sberGreenDark
                          : Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _joining
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            expired
                                ? 'Смотреть доступные челленджи'
                                : active
                                ? 'Вернуться к челленджам'
                                : 'Участвовать',
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _description(Challenge c) => switch (c.id) {
  'ch-3days' => 'Оплатите улыбкой 5 покупок за 7 дней в любых магазинах, где принимают оплату биометрией',
  'ch-cafe' =>
    'Совершите покупки улыбкой в супермаркете, кафе и транспорте за 10 дней',
  'ch-lunch' => 'Совершите 4 оплаты улыбкой с 12 до 15 часов',
  _ => c.description,
};

IconData _challengeIcon(String id) => switch (id) {
  'ch-cafe' => Icons.shopping_cart_outlined,
  'ch-friday' => Icons.bolt_outlined,
  'ch-level' => Icons.rocket_launch_outlined,
  'ch-lunch' => Icons.access_time,
  'ch-weekend' => Icons.star_outline_rounded,
  'ch-cash' => Icons.workspace_premium_outlined,
  _ => Icons.calendar_month_outlined,
};

class _RoundIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  const _RoundIcon({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: Colors.white.withValues(alpha: .2),
      foregroundColor: Colors.white,
    ),
    icon: Icon(icon, size: 20),
  );
}

class _ProgressPanel extends StatelessWidget {
  final bool expired;
  final double progress;
  final int progressCount;
  final DateTime expiresAt;
  const _ProgressPanel({
    required this.expired,
    required this.progress,
    required this.progressCount,
    required this.expiresAt,
  });

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x12000000),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              expired ? 'Итоговый прогресс' : 'Ваш прогресс',
              style: const TextStyle(fontSize: 15),
            ),
            Text(
              '$progressCount из 5',
              style: TextStyle(
                color: expired
                    ? HomeColors.textSecondary
                    : const Color(0xFF347DF4),
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: List.generate(
            5,
            (i) => Expanded(
              child: Container(
                height: 44,
                margin: EdgeInsets.only(right: i == 4 ? 0 : 6),
                decoration: BoxDecoration(
                  color: i < progressCount
                      ? (expired
                            ? const Color(0xFFADB4BC)
                            : const Color(0xFF347DF4))
                      : const Color(0xFFF0F2F5),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Center(
                  child: i < progressCount
                      ? Icon(
                          Icons.face_retouching_natural,
                          color: Colors.white,
                          size: 22,
                        )
                      : Text(
                          '${i + 1}',
                          style: const TextStyle(
                            color: HomeColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: expired ? const Color(0xFFF1F3F5) : const Color(0xFFE7F0FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            expired
                ? 'ⓘ Срок закончился ${_expiredDateLabel(expiresAt)}. Награда не начислена, но XP за каждую оплату остался у вас.'
                : '◷ До конца: ${widgetDaysLeft(progress)}',
            style: TextStyle(
              color: expired
                  ? HomeColors.textSecondary
                  : const Color(0xFF347DF4),
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );
}

String widgetDaysLeft(double progress) =>
    progress >= .6 ? '2 дня 14 часов 08 минут' : '9 дней';

String _periodLabel(Challenge c) {
  final end = c.expiresAt;
  final start = end.subtract(const Duration(days: 7));
  final months = [
    '',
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
  if (start.month == end.month) {
    return '${start.day}–${end.day} ${months[end.month]} ${end.year}';
  }
  return '${start.day} ${months[start.month]} – ${end.day} ${months[end.month]} ${end.year}';
}

String _expiredDateLabel(DateTime d) {
  const months = [
    '',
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
  return '${d.day} ${months[d.month]}';
}

class _DetailsPanel extends StatelessWidget {
  final Challenge challenge;
  const _DetailsPanel({required this.challenge});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        _DetailRow(
          icon: Icons.face_retouching_natural,
          color: const Color(0xFF21A956),
          title: 'Условие',
          value: _condition(challenge),
        ),
        const Divider(height: 1, color: Color(0xFFE1E4E8)),
        _DetailRow(
          icon: Icons.calendar_today_outlined,
          color: const Color(0xFF347DF4),
          title: (challenge.expired || challenge.joined) ? 'Период' : 'Срок',
          value: (challenge.expired || challenge.joined)
              ? _periodLabel(challenge)
              : '${challenge.daysLeft} дней с момента участия',
        ),
        const Divider(height: 1, color: Color(0xFFE1E4E8)),
        _DetailRow(
          icon: Icons.card_giftcard_outlined,
          color: const Color(0xFF8759FF),
          title: 'Награда',
          value: '+${challenge.xpReward} XP и промокод −20% на такси',
          last: true,
        ),
      ],
    ),
  );
}

String _condition(Challenge c) =>
    c.id == 'ch-3days' ? '5 оплат улыбкой' : c.description;

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final bool last;
  const _DetailRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: last ? 14 : 12),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: color, size: 19),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: HomeColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: HomeColors.textPrimary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
