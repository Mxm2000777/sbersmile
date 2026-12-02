import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_service.dart';
import '../core/models.dart';
import '../widgets/reward_widgets.dart';

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key});

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  late Future<List<Reward>> _rewards = GameService.instance.getRewards();
  bool _received = false;

  Future<void> _refresh() async {
    final request = GameService.instance.getRewards();
    setState(() {
      _rewards = request;
    });
    try {
      await request;
    } catch (_) {
      // FutureBuilder displays the error and the retry button.
    }
  }

  Future<void> _open(Reward reward) async {
    await context.push(Routes.reward(reward.id));
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: Scaffold(
      backgroundColor: HomeColors.designBackground,
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<List<Reward>>(
          future: _rewards,
          builder: (context, snapshot) {
            final rewards = snapshot.data ?? const <Reward>[];
            final available = rewards
                .where((r) => r.status == RewardStatus.available)
                .toList();
            final locked = rewards
                .where((r) => r.status == RewardStatus.locked)
                .toList();
            final received = rewards.where((r) => r.claimed).toList();
            final hasRewards =
                available.isNotEmpty ||
                locked.isNotEmpty ||
                received.isNotEmpty;
            const title = Padding(
              padding: EdgeInsets.only(top: 6, bottom: 4),
              child: Text(
                'Награды',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
            );
            final tabs = _RewardsTabs(
              received: _received,
              onChanged: (value) => setState(() => _received = value),
            );
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [
                  if (hasRewards && _received) ...[
                    tabs,
                    const SizedBox(height: 12),
                  ],
                  title,
                  if (hasRewards && !_received) ...[
                    const SizedBox(height: 12),
                    tabs,
                  ],
                  const SizedBox(height: 12),
                  if (snapshot.hasError)
                    Center(
                      child: TextButton(
                        onPressed: _refresh,
                        child: const Text(
                          'Не удалось загрузить награды. Повторить',
                        ),
                      ),
                    )
                  else if (snapshot.connectionState != ConnectionState.done &&
                      !snapshot.hasData)
                    const Center(child: CircularProgressIndicator())
                  else if (!hasRewards ||
                      (_received && received.isEmpty) ||
                      (!_received && available.isEmpty && locked.isEmpty))
                    const _EmptyRewards()
                  else if (_received) ...[
                    for (final reward in received) ...[
                      _RewardTile(reward: reward, onTap: () => _open(reward)),
                      const SizedBox(height: 12),
                    ],
                    if (received.any(
                      (reward) => reward.status == RewardStatus.used,
                    ))
                      const _UsedRewardNote(),
                  ] else ...[
                    if (available.isNotEmpty) ...[
                      _RewardsSummary(count: available.length),
                      const SizedBox(height: 12),
                    ],
                    for (final reward in available) ...[
                      _RewardTile(reward: reward, onTap: () => _open(reward)),
                      const SizedBox(height: 12),
                    ],
                    if (locked.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.fromLTRB(4, 8, 4, 12),
                        child: Text(
                          'Скоро откроются',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      for (final reward in locked) ...[
                        _RewardTile(reward: reward, onTap: () => _open(reward)),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ],
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _RewardsTabs extends StatelessWidget {
  const _RewardsTabs({required this.received, required this.onChanged});

  final bool received;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: const Color(0xFFE7EAEE),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        for (final (isReceived, label) in [
          (false, 'Доступные'),
          (true, 'Полученные'),
        ])
          Expanded(
            child: Semantics(
              selected: received == isReceived,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(38),
                  visualDensity: VisualDensity.standard,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  backgroundColor: received == isReceived
                      ? HomeColors.sberGreen
                      : Colors.transparent,
                  foregroundColor: received == isReceived
                      ? Colors.white
                      : const Color(0xFF62666A),
                ),
                onPressed: () => onChanged(isReceived),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _RewardsSummary extends StatelessWidget {
  const _RewardsSummary({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final noun = switch ((count % 100, count % 10)) {
      (>= 11 && <= 14, _) => 'наград',
      (_, 1) => 'награда',
      (_, >= 2 && <= 4) => 'награды',
      _ => 'наград',
    };
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: HomeColors.homeCardGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Можно забрать сейчас',
                  style: TextStyle(fontSize: 13, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count $noun',
                  style: const TextStyle(
                    fontSize: 22,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white.withValues(alpha: 0.22),
            child: const RewardIcon('gift_white', size: 28),
          ),
        ],
      ),
    );
  }
}

class _RewardTile extends StatelessWidget {
  const _RewardTile({required this.reward, required this.onTap});

  final Reward reward;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = reward.status;
    final expired = status == RewardStatus.expired;
    final end = reward.expiresAt;
    final subtitle = switch (status) {
      RewardStatus.expired when end != null =>
        'Срок действия закончился ${rewardDate(end, year: false)}',
      RewardStatus.active || RewardStatus.used when reward.promocode != null =>
        'Промокод: ${reward.promocode}',
      RewardStatus.locked => null,
      _ => reward.description,
    };
    final (label, icon, fill, ink) = switch (status) {
      RewardStatus.available => (
        reward.source ?? 'Доступна',
        'check_green',
        rewardMint,
        rewardGreen,
      ),
      RewardStatus.locked => (
        reward.source ?? 'Скоро откроется',
        'lock',
        rewardGrey,
        HomeColors.textSecondary,
      ),
      RewardStatus.used => (
        'Использована',
        'check_blue',
        const Color(0xFFE7EFFF),
        const Color(0xFF176DDE),
      ),
      RewardStatus.expired => (
        'Истекла',
        'clock_small',
        rewardGrey,
        HomeColors.textSecondary,
      ),
      RewardStatus.active => (
        'Активна',
        'check_green',
        rewardMint,
        rewardGreen,
      ),
    };
    return Opacity(
      opacity: expired ? 0.55 : 1,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    RewardLogo(reward),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reward.brand,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            reward.title,
                            style: const TextStyle(fontSize: 12, height: 1.2),
                          ),
                        ],
                      ),
                    ),
                    if (reward.benefit case final benefit?) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: expired ? rewardGrey : rewardLavender,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          benefit,
                          style: TextStyle(
                            color: expired
                                ? HomeColors.textSecondary
                                : rewardGreen,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _RewardChip(
                            label: label,
                            icon: icon,
                            fill: fill,
                            ink: ink,
                          ),
                          if (end != null &&
                              (status == RewardStatus.available ||
                                  status == RewardStatus.active))
                            _RewardChip(
                              label: 'до ${rewardDate(end, short: true)}',
                              icon: 'clock_small',
                              fill: rewardGrey,
                              ink: HomeColors.textSecondary,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    RewardIcon(
                      status == RewardStatus.locked || expired
                          ? 'chevron_muted'
                          : 'chevron',
                      size: 18,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RewardChip extends StatelessWidget {
  const _RewardChip({
    required this.label,
    required this.icon,
    required this.fill,
    required this.ink,
  });

  final String label;
  final String icon;
  final Color fill;
  final Color ink;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RewardIcon(icon, size: 14),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              height: 1.2,
              color: ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _EmptyRewards extends StatelessWidget {
  const _EmptyRewards();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 64, 24, 16),
    child: Column(
      children: [
        const CircleAvatar(
          radius: 60,
          backgroundColor: rewardLavender,
          child: RewardIcon('gift_purple', size: 56),
        ),
        const SizedBox(height: 12),
        const Text(
          'Наград пока нет',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        const Text(
          'Платите улыбкой, держите серию и выполняйте челленджи. Промокоды от сервисов Сбера появятся здесь',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            color: HomeColors.textSecondary,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 20),
        RewardAction(
          label: 'Смотреть челленджи',
          icon: 'arrow_green',
          secondary: true,
          onPressed: () => context.go(Routes.activityChallenges),
        ),
      ],
    ),
  );
}

class _UsedRewardNote extends StatelessWidget {
  const _UsedRewardNote();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFE6EEFC),
      borderRadius: BorderRadius.circular(20),
    ),
    child: const Row(
      children: [
        RewardIcon('clock_expired', size: 18),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            'Статус «Использована» показываем, только если сервис подтвердил применение промокода',
            style: TextStyle(fontSize: 13, height: 1.2),
          ),
        ),
      ],
    ),
  );
}
