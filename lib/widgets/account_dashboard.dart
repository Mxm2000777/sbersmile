import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/models.dart';
import '../core/game_service.dart';
import '../core/go_game.dart';
import '../core/http_game_service.dart';
import 'uds_balance_card.dart';
import 'profile_widgets.dart';

class AccountDashboard extends StatelessWidget {
  const AccountDashboard({
    super.key,
    required this.account,
    required this.overview,
    required this.photo,
    required this.onPhoto,
    required this.onLevel,
    required this.onStreak,
    required this.onAchievements,
    required this.onRating,
    required this.onSettings,
    required this.onPayment,
    required this.processingPayment,
  });

  final AccountData account;
  final AccountOverview overview;
  final Uint8List? photo;
  final VoidCallback? onPhoto;
  final VoidCallback onLevel;
  final VoidCallback onStreak;
  final VoidCallback onAchievements;
  final VoidCallback onRating;
  final VoidCallback onSettings;
  final VoidCallback? onPayment;
  final bool processingPayment;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 3, 16, 20),
    children: [
      if (GameService.instance case HttpGameService api
          when goApiBaseUrl.isNotEmpty)
        UdsBalanceCard(api: api, profile: true),
      Row(
        children: [
          Tooltip(
            message: 'Изменить фото',
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: onPhoto,
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  ProfileAvatar(account.name, size: 64, photo: photo),
                  const ExcludeSemantics(
                    child: CircleAvatar(
                      radius: 11,
                      backgroundColor: Colors.white,
                      child: Icon(
                        Icons.photo_camera_outlined,
                        size: 14,
                        color: HomeColors.sberGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    account.handle == null
                        ? account.email
                        : '@${account.handle}',
                    ?account.city,
                  ].join(' '),
                  style: const TextStyle(fontSize: 13),
                ),
                if (account.sberIdConnected)
                  const Text(
                    'Сбер ID подключён',
                    style: TextStyle(
                      color: Color(0xFF087D26),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 22),
      _AccountLevel(profile: overview.profile, onTap: onLevel),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: _AccountMetric(
              title: profileCount(overview.streakDays, 'день', 'дня', 'дней'),
              subtitle: 'Серия оплат',
              icon: Icons.local_fire_department_outlined,
              fill: const Color(0xFFFFEFE3),
              ink: const Color(0xFFFF702C),
              onTap: onStreak,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _AccountMetric(
              title:
                  '${overview.claimedAchievements} из ${overview.totalAchievements}',
              subtitle: 'Достижения',
              icon: Icons.workspace_premium_outlined,
              fill: const Color(0xFFF0EAFF),
              ink: HomeColors.purpleAccent,
              onTap: onAchievements,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      ProfilePanel(
        onTap: onRating,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFE2F3E7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.workspace_premium_outlined,
                color: HomeColors.purpleAccent,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    overview.rank == null
                        ? 'Рейтинг'
                        : '${overview.rank} место в рейтинге',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Среди участников за всё время',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 24),
          ],
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        'История активности',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 10),
      ProfilePanel(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: overview.activity.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Активности пока нет'),
              )
            : Column(
                children: [
                  for (final event in overview.activity)
                    _HistoryRow(event: event),
                ],
              ),
      ),
      const SizedBox(height: 12),
      ProfilePanel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            _AccountOption(
              label: 'Уведомления',
              description: account.notificationsEnabled
                  ? 'Опыт, награды и изменения рейтинга'
                  : 'Уведомления отключены',
              icon: Icons.notifications_none_rounded,
              onTap: onSettings,
            ),
            _AccountOption(
              label: 'Видимость профиля',
              description: account.profileVisible
                  ? 'Имя и XP видны в общем рейтинге'
                  : 'Профиль скрыт для других участников',
              icon: Icons.verified_user_outlined,
              onTap: onSettings,
            ),
          ],
        ),
      ),
      if (onPayment != null) ...[
        const SizedBox(height: 12),
        ProfilePanel(
          child: ProfileButton(
            label: processingPayment
                ? 'Начисляем XP…'
                : overview.canCollectPaymentXp
                ? 'Оплата +50 XP'
                : 'XP за оплату начислены',
            onPressed: !processingPayment && overview.canCollectPaymentXp
                ? onPayment
                : null,
          ),
        ),
      ],
    ],
  );
}

class _AccountLevel extends StatelessWidget {
  const _AccountLevel({required this.profile, required this.onTap});

  final UserProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final maxLevel = profile.level >= UserProfile.levelNames.length;
    final nextTitle = UserProfile
        .levelNames[profile.level.clamp(0, UserProfile.levelNames.length - 1)];
    final remaining = (profile.xpToNextLevel - profile.xp).clamp(
      0,
      double.infinity,
    );
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(gradient: HomeColors.homeCardGradient),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Уровень ${profile.level} ${profile.levelTitle}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Text.rich(
                  TextSpan(
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                    children: [
                      TextSpan(
                        text: '${profile.xp}',
                        style: const TextStyle(
                          fontSize: 34,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(text: ' / ${profile.xpToNextLevel} XP'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: profile.levelProgress,
                  minHeight: 6,
                  color: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 14),
                Text(
                  maxLevel
                      ? 'Достигнут максимальный уровень'
                      : 'Ещё $remaining XP до уровня ${profile.level + 1} «$nextTitle»',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountMetric extends StatelessWidget {
  const _AccountMetric({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.fill,
    required this.ink,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color fill;
  final Color ink;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ProfilePanel(
    color: fill,
    padding: const EdgeInsets.all(14),
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: ink),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(fontSize: 13)),
      ],
    ),
  );
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.event});

  final AccountActivity event;

  @override
  Widget build(BuildContext context) {
    final isPayment = event.kind == AccountActivityKind.smilePayment;
    final time = event.at.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(time.year, time.month, time.day);
    final day = date == today
        ? 'Сегодня'
        : date == DateTime(now.year, now.month, now.day - 1)
        ? 'Вчера'
        : '${time.day.toString().padLeft(2, '0')}.${time.month.toString().padLeft(2, '0')}.${time.year}';
    final clock =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(
            isPayment
                ? Icons.face_retouching_natural_outlined
                : Icons.local_fire_department_outlined,
            size: 20,
            color: isPayment ? HomeColors.textPrimary : const Color(0xFFFF702C),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPayment ? 'Оплата улыбкой' : 'Новый день серии',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text('$day, $clock', style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '+${event.xp} XP',
            style: const TextStyle(
              color: Color(0xFF087D26),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountOption extends StatelessWidget {
  const _AccountOption({
    required this.label,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minVerticalPadding: 8,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    horizontalTitleGap: 12,
    minLeadingWidth: 20,
    leading: Icon(icon, size: 19, color: const Color(0xFF216EFF)),
    title: Text(
      label,
      style: const TextStyle(
        color: Color(0xFF216EFF),
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    ),
    subtitle: Text(
      description,
      style: const TextStyle(fontSize: 12, height: 1.3),
    ),
    onTap: onTap,
  );
}
