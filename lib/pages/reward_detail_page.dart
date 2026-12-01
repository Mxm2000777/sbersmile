import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_service.dart';
import '../core/models.dart';

class RewardDetailPage extends StatefulWidget {
  final String id;
  const RewardDetailPage({super.key, required this.id});

  @override
  State<RewardDetailPage> createState() => _RewardDetailPageState();
}

class _RewardDetailPageState extends State<RewardDetailPage> {
  late Future<Reward?> _reward = _load();
  Future<Reward?> _load() async {
    for (final r in await GameService.instance.getRewards()) {
      if (r.id == widget.id && r.claimed) return r;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Награда'),
        leading: IconButton(
          tooltip: 'Назад',
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.rewards),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
      ),
      body: FutureBuilder<Reward?>(
        future: _reward,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() {
                  _reward = _load();
                }),
                child: const Text('Не удалось загрузить. Повторить'),
              ),
            );
          }
          final r = snapshot.data;
          if (r == null) {
            return const Center(child: Text('Награда пока недоступна'));
          }
          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Icon(
                  Icons.card_giftcard_outlined,
                  size: 72,
                  color: Color(0xFF8A55FF),
                ),
                const SizedBox(height: 24),
                Text(r.title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),
                Text(r.brand),
                const SizedBox(height: 12),
                Text(r.description),
                const SizedBox(height: 24),
                if (r.id.startsWith('achievement-')) ...[
                  const Text('Демонстрационный промокод'),
                  const SizedBox(height: 8),
                  const SelectableText(
                    'SMILE-MUSIC-DEMO',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () async {
                      try {
                        await Clipboard.setData(
                          const ClipboardData(text: 'SMILE-MUSIC-DEMO'),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Промокод скопирован'),
                            ),
                          );
                        }
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Не удалось скопировать промокод'),
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('Скопировать'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    ),
  );
}
