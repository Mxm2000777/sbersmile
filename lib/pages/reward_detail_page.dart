import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_service.dart';
import '../core/models.dart';
import '../widgets/reward_widgets.dart';

class RewardDetailPage extends StatefulWidget {
  const RewardDetailPage({
    super.key,
    required this.id,
    this.showPromocode = false,
  });

  final String id;
  final bool showPromocode;

  @override
  State<RewardDetailPage> createState() => _RewardDetailPageState();
}

class _RewardDetailPageState extends State<RewardDetailPage> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late Future<Reward?> _reward = GameService.instance.getReward(widget.id);
  bool _claiming = false;

  void _reload() => setState(() {
    _reward = GameService.instance.getReward(widget.id);
  });

  void _message(String text, {bool success = false}) {
    if (!mounted) return;
    _messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          backgroundColor: const Color(0xE6595C60),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Row(
            children: [
              if (success) ...[
                const CircleAvatar(
                  radius: 12,
                  backgroundColor: HomeColors.sberGreen,
                  child: RewardIcon('check_white', size: 14),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(text, style: const TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> _claim() async {
    if (_claiming) return;
    setState(() => _claiming = true);
    try {
      await GameService.instance.claimRewardPromocode(widget.id);
      if (!mounted) return;
      _reload();
      await context.push(Routes.rewardPromocode(widget.id));
    } catch (_) {
      _message('Не удалось получить награду. Попробуйте ещё раз.');
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }

  Future<void> _copy(String code) async {
    try {
      await Clipboard.setData(ClipboardData(text: code));
      _message('Промокод скопирован', success: true);
    } catch (_) {
      _message('Не удалось скопировать промокод');
    }
  }

  Future<void> _share(BuildContext buttonContext, Reward reward) async {
    try {
      final box = buttonContext.findRenderObject() as RenderBox?;
      final code = widget.showPromocode ? reward.promocode : null;
      await SharePlus.instance.share(
        ShareParams(
          text:
              '${reward.brand}: ${reward.title}${code == null ? '' : '\nПромокод: $code'}',
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      _message('Не удалось открыть меню «Поделиться»');
    }
  }

  Future<void> _openService(Uri url) async {
    try {
      if (url.scheme == 'https' &&
          url.host.isNotEmpty &&
          await launchUrl(url, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      // Some platforms do not provide an external handler.
    }
    _message('Не удалось открыть сервис');
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: ScaffoldMessenger(
      key: _messenger,
      child: FutureBuilder<Reward?>(
        future: _reward,
        builder: (context, snapshot) {
          final reward = snapshot.data;
          final title = widget.showPromocode ? 'Промокод' : 'Награда';
          return Scaffold(
            backgroundColor: HomeColors.designBackground,
            appBar: AppBar(
              backgroundColor: HomeColors.designBackground,
              centerTitle: true,
              title: Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              leading: Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Center(
                  child: SizedBox.square(
                    dimension: 40,
                    child: IconButton(
                      tooltip: 'Назад',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                      ),
                      icon: const RewardIcon('back', size: 22),
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(Routes.rewards),
                    ),
                  ),
                ),
              ),
              actions: [
                if (reward != null)
                  Builder(
                    builder: (buttonContext) => IconButton(
                      tooltip: 'Поделиться',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                      ),
                      icon: const RewardIcon('share', size: 20),
                      onPressed: () => _share(buttonContext, reward),
                    ),
                  ),
                const SizedBox(width: 16),
              ],
            ),
            body: SafeArea(
              bottom: false,
              child: switch (snapshot) {
                _ when snapshot.hasError => Center(
                  child: TextButton(
                    onPressed: _reload,
                    child: const Text('Не удалось загрузить. Повторить'),
                  ),
                ),
                _
                    when snapshot.connectionState != ConnectionState.done &&
                        reward == null =>
                  const Center(child: CircularProgressIndicator()),
                _ when reward == null => const Center(
                  child: Text('Награда пока недоступна'),
                ),
                _ when widget.showPromocode => _promocode(reward),
                _ => _details(reward),
              },
            ),
          );
        },
      ),
    ),
  );

  Widget _details(Reward reward) {
    final end = reward.expiresAt;
    final status = reward.status;
    final source = reward.sourceDetails ?? reward.source;
    final savings = reward.savings ?? reward.benefit;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              colors: [Color(0xFF0DA4A3), Color(0xFFA0CE62)],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ),
          ),
          child: Column(
            children: [
              RewardLogo(reward),
              const SizedBox(height: 8),
              Text(
                reward.brand,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                reward.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (savings != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    savings,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        RewardPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Что вы получите',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                reward.details ?? reward.description,
                style: const TextStyle(fontSize: 12, height: 1.25),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (source != null ||
            reward.terms != null ||
            end != null ||
            status != RewardStatus.available) ...[
          RewardPanel(
            child: _RewardFacts(
              items: [
                if (source != null)
                  (
                    'check',
                    reward.locked ? 'Как открыть' : 'Получено за',
                    source,
                  ),
                if (reward.terms case final terms?) ('info', 'Условия', terms),
                if (end != null)
                  (
                    'calendar',
                    'Срок действия',
                    '${status == RewardStatus.available ? 'Забрать до ' : ''}${rewardDate(end)}',
                  ),
                if (status != RewardStatus.available)
                  ('shield', 'Статус', rewardStatusLabel(status)),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (status == RewardStatus.available)
          RewardAction(
            label: _claiming ? 'Получаем награду…' : 'Забрать награду',
            icon: 'gift_action',
            onPressed: _claiming ? null : _claim,
          )
        else if (reward.claimed && reward.promocode != null)
          RewardAction(
            label: 'Посмотреть промокод',
            icon: 'gift_action',
            onPressed: () => context.push(Routes.rewardPromocode(reward.id)),
          ),
      ],
    );
  }

  Widget _promocode(Reward reward) {
    final code = reward.promocode;
    if (!reward.claimed || code == null) {
      return const Center(child: Text('Промокод пока недоступен'));
    }
    final active = reward.status == RewardStatus.active;
    final serviceUrl = reward.serviceUrl;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 56),
      children: [
        RewardPanel(
          radius: 28,
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFBC43FF), Color(0xFF6849FF)],
                      begin: Alignment.bottomLeft,
                      end: Alignment.topRight,
                    ),
                  ),
                  child: const RewardIcon('star', size: 32),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                reward.brand,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                reward.title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 16),
              CustomPaint(
                painter: const _PromocodeBorder(),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 74),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          code,
                          style: const TextStyle(
                            color: rewardPurple,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (active)
                        IconButton(
                          tooltip: 'Скопировать промокод',
                          onPressed: () => _copy(code),
                          icon: const RewardIcon('copy_purple', size: 20),
                        ),
                    ],
                  ),
                ),
              ),
              if (active) ...[
                const SizedBox(height: 16),
                RewardAction(
                  label: 'Скопировать',
                  icon: 'copy_white',
                  onPressed: () => _copy(code),
                ),
                if (serviceUrl != null) ...[
                  const SizedBox(height: 8),
                  RewardAction(
                    label: 'Перейти в сервис',
                    icon: 'arrow_green',
                    secondary: true,
                    onPressed: () => _openService(serviceUrl),
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        RewardPanel(
          child: _RewardFacts(
            items: [
              if (reward.instructions case final how?)
                ('info', 'Как применить', how),
              if (reward.expiresAt case final end?)
                ('clock', 'Действует до', rewardDate(end)),
              ('shield', 'Статус', rewardStatusLabel(reward.status)),
            ],
          ),
        ),
      ],
    );
  }
}

class _RewardFacts extends StatelessWidget {
  const _RewardFacts({required this.items});

  final List<(String, String, String)> items;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, (icon, label, value)) in items.indexed) ...[
        if (index > 0) const SizedBox(height: 24),
        Row(
          children: [
            const SizedBox(width: 10),
            RewardIcon(icon, size: 20),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(fontSize: 13, height: 1.2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ],
  );
}

class _PromocodeBorder extends CustomPainter {
  const _PromocodeBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final outline = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      const Radius.circular(16),
    );
    final border = Path()..addRRect(outline);
    final paint = Paint()
      ..color = rewardPurple
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final segment in border.computeMetrics()) {
      for (var start = 0.0; start < segment.length; start += 9) {
        canvas.drawPath(
          segment.extractPath(start, math.min(start + 5, segment.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PromocodeBorder oldDelegate) => false;
}
