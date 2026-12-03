import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_notifications.dart';
import '../core/game_service.dart';
import '../core/models.dart';
import '../widgets/app_shell.dart';
import '../widgets/profile_widgets.dart';

class RatingPage extends StatefulWidget {
  const RatingPage({super.key, this.fromAccount = false});

  final bool fromAccount;

  @override
  State<RatingPage> createState() => _RatingPageState();
}

class _RatingPageState extends State<RatingPage> {
  late Future<Leaderboard> _leaderboard = _load();

  Future<Leaderboard> _load() async {
    final leaderboard = await GameService.instance.getLeaderboard();
    GameNotifications.refresh();
    return leaderboard;
  }

  Future<void> _refresh() async {
    final request = _load();
    setState(() {
      _leaderboard = request;
    });
    try {
      await request;
    } catch (_) {
      // FutureBuilder displays the error and offers a retry.
    }
  }

  Future<void> _account() async {
    if (widget.fromAccount && context.canPop()) {
      context.pop();
      return;
    }
    await context.push(Routes.account);
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: Scaffold(
      backgroundColor: HomeColors.designBackground,
      appBar: AppBar(
        backgroundColor: HomeColors.designBackground,
        centerTitle: true,
        title: const Text(
          'Рейтинг',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          tooltip: 'Назад',
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.home),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 20), child: CrownIcon()),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: FutureBuilder<Leaderboard>(
          future: _leaderboard,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: _refresh,
                  child: const Text('Не удалось загрузить рейтинг. Повторить'),
                ),
              );
            }
            final leaderboard = snapshot.data;
            if (leaderboard == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final current = leaderboard.currentUser;
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                children: [
                  if (current != null) ...[
                    ProfilePanel(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          ProfileAvatar(current.name, photo: current.avatar),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  current.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (leaderboard.handle case final handle?)
                                  Text(
                                    '@$handle',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _RatingSummary(
                      entry: current,
                      paymentXp: leaderboard.latestPaymentXp,
                    ),
                    const SizedBox(height: 12),
                  ],
                  const Text(
                    'Таблица лидеров',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  ProfilePanel(
                    padding: const EdgeInsets.all(6),
                    child: leaderboard.entries.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('В рейтинге пока нет участников'),
                          )
                        : Column(
                            children: [
                              for (final entry in leaderboard.entries)
                                _LeaderboardRow(
                                  entry: entry,
                                  paymentXp: entry.isCurrentUser
                                      ? leaderboard.latestPaymentXp
                                      : 0,
                                ),
                            ],
                          ),
                  ),
                  if (current != null && leaderboard.latestPaymentXp > 0) ...[
                    const SizedBox(height: 12),
                    _RatingUpdate(
                      entry: current,
                      profileVisible: leaderboard.profileVisible,
                    ),
                  ],
                  const SizedBox(height: 12),
                  ProfileButton(
                    label: 'В личный кабинет',
                    icon: Icons.south_rounded,
                    onPressed: _account,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

String _positionChange(int change) {
  if (change == 0) return '';
  final label = profileCount(change.abs(), 'позиция', 'позиции', 'позиций');
  return '${change > 0 ? '↑' : '↓'} $label';
}

class _RatingSummary extends StatelessWidget {
  const _RatingSummary({required this.entry, required this.paymentXp});

  final LeaderboardEntry entry;
  final int paymentXp;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: HomeColors.homeCardGradient,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ВСЕ УЧАСТНИКИ',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11,
            letterSpacing: 0.4,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              '${entry.rank}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 48,
                height: 1.05,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Твоё место в рейтинге',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${entry.score} XP ${entry.levelTitle}',
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (paymentXp > 0 || entry.positionChange != 0) ...[
          const SizedBox(height: 14),
          Text(
            [
              if (entry.positionChange != 0)
                _positionChange(entry.positionChange),
              if (paymentXp > 0) '+$paymentXp XP за последнюю оплату',
            ].join(' '),
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ],
      ],
    ),
  );
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.entry, required this.paymentXp});

  final LeaderboardEntry entry;
  final int paymentXp;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 56),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: entry.isCurrentUser ? const Color(0xFFE2F3E7) : null,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Text(
          '${entry.rank}',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 14),
        ProfileAvatar(entry.name, photo: entry.avatar),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.isCurrentUser ? '${entry.name} · Ты' : entry.name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                entry.positionChange == 0 && paymentXp == 0
                    ? entry.levelTitle
                    : [
                        if (entry.positionChange != 0)
                          _positionChange(entry.positionChange),
                        if (paymentXp > 0) '+$paymentXp XP',
                      ].join(' · '),
                style: TextStyle(
                  fontSize: 11,
                  color: entry.positionChange < 0
                      ? const Color(0xFFD73337)
                      : entry.positionChange > 0 || paymentXp > 0
                      ? const Color(0xFF087D26)
                      : HomeColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${entry.score}',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const Text(
              'XP',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF087D26),
              ),
            ),
          ],
        ),
        const SizedBox(width: 20),
      ],
    ),
  );
}

class _RatingUpdate extends StatelessWidget {
  const _RatingUpdate({required this.entry, required this.profileVisible});

  final LeaderboardEntry entry;
  final bool profileVisible;

  @override
  Widget build(BuildContext context) => ProfilePanel(
    color: const Color(0xFFE2F3E7),
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.check_rounded, size: 18, color: Color(0xFF087D26)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Рейтинг обновлён',
                style: TextStyle(
                  color: Color(0xFF087D26),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Теперь у тебя ${entry.score} XP и ${entry.rank}-е место.\n${profileVisible ? 'Эти же результаты видят другие участники.' : 'Твой профиль скрыт для других участников.'}',
          style: const TextStyle(fontSize: 13, height: 1.35),
        ),
      ],
    ),
  );
}
