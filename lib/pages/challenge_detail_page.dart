import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/challenge_icons.dart';
import '../core/game_service.dart';
import '../core/go_game.dart';
import '../core/http_game_service.dart';
import '../widgets/uds_balance_card.dart';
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
    final palette = challengePalette(c);
    final expired = c.expired;
    final active = _joined && !expired;
    final progress = c.progress;
    final target = (c.paymentTarget ?? 5).clamp(1, 999);
    final progressCount = (progress.clamp(0, 1) * target).round();

    return Theme(
      data: AppTheme.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Container(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          MediaQuery.paddingOf(context).top + 8,
                          16,
                          expired ? 62 : 16,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomLeft,
                            end: Alignment.topRight,
                            colors: expired
                                ? const [Color(0xFFADB4BC), Color(0xFF858C94)]
                                : [
                                    palette?.$2 ?? const Color(0xFF255EEE),
                                    palette?.$3 ?? const Color(0xFF60AEFA),
                                  ],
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
                                  onPressed: () async {
                                    try {
                                      await SharePlus.instance.share(
                                        ShareParams(
                                          text:
                                              '${c.title}\n${_description(c)}',
                                        ),
                                      );
                                    } catch (_) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Не удалось поделиться',
                                                ),
                                              ),
                                            );
                                      }
                                    }
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Center(
                              child: Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: .2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Icon(
                                  expired && !challengeIcons.containsKey(c.icon)
                                      ? Icons.access_time_rounded
                                      : challengeIcon(c),
                                  color: Colors.white,
                                  size: 34,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Center(
                              child: Container(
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
                            ),
                            const SizedBox(height: 12),
                            Center(
                              child: Text(
                                c.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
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
                          offset: Offset(0, expired ? -44 : 0),
                          child: _ProgressPanel(
                            expired: expired,
                            target: target,
                            progressCount: progressCount,
                            expiresAt: c.expiresAt,
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          expired ? 0 : 16,
                          16,
                          12,
                        ),
                        child: _DetailsPanel(challenge: c),
                      ),
                    ),
                    if (GameService.instance case HttpGameService api
                        when goApiBaseUrl.isNotEmpty)
                      SliverToBoxAdapter(child: UdsBalanceCard(api: api)),
                    if (!active && !expired)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: _panelShadow,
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
                                    'Уже участвуют 12 480 человек, среди них 3 ваших друга',
                                    style: const TextStyle(
                                      color: HomeColors.sberGreenDark,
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
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _joining
                        ? null
                        : expired
                        ? () => context.go(Routes.activityChallenges)
                        : active
                        ? () => context.pop(true)
                        : _join,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: HomeColors.sberGreen,
                      foregroundColor: Colors.white,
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
  final int target;
  final int progressCount;
  final DateTime expiresAt;
  const _ProgressPanel({
    required this.expired,
    required this.target,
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
            Flexible(
              child: Text(
                expired ? 'Итоговый прогресс' : 'Ваш прогресс',
                style: const TextStyle(fontSize: 15),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$progressCount из $target',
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
        if (target <= 7)
          Row(
            children: List.generate(
              target,
              (i) => Expanded(
                child: Container(
                  height: 44,
                  margin: EdgeInsets.only(right: i == target - 1 ? 0 : 6),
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
          )
        else
          LinearProgressIndicator(value: progressCount / target),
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
                : '◷ До конца: ${_timeLeft(expiresAt)}',
            style: TextStyle(color: const Color(0xFF347DF4), fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

String _timeLeft(DateTime end) {
  final minutes = end.difference(DateTime.now()).inMinutes.clamp(0, 9999999);
  return '${minutes ~/ 1440} д ${minutes ~/ 60 % 24} ч ${minutes % 60} мин';
}

const _panelShadow = [
  BoxShadow(color: Color(0x12000000), blurRadius: 18, offset: Offset(0, 6)),
];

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
      boxShadow: _panelShadow,
    ),
    child: Column(
      children: [
        _DetailRow(
          icon: Icons.face_retouching_natural,
          color: const Color(0xFF21A956),
          title: 'Условие',
          value: _condition(challenge),
        ),
        _DetailRow(
          icon: Icons.calendar_today_outlined,
          color: const Color(0xFF347DF4),
          title: (challenge.expired || challenge.joined) ? 'Период' : 'Срок',
          value: (challenge.expired || challenge.joined)
              ? _periodLabel(challenge)
              : '${challenge.daysLeft} дней с момента участия',
        ),
        _DetailRow(
          icon: Icons.card_giftcard_outlined,
          color: const Color(0xFF8759FF),
          title: 'Награда',
          value: challenge.rewardTitle.isEmpty
              ? '+${challenge.xpReward} XP'
              : challenge.rewardTitle,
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
