import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_service.dart';
import '../core/models.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  late Future<AccountData?> _account = GameService.instance.getAccount();

  void _reload() => setState(() {
    _account = GameService.instance.getAccount();
  });

  Future<void> _edit() async {
    final saved = await context.push<bool>(Routes.accountEdit);
    if (mounted && saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Аккаунт'),
        leading: IconButton(
          tooltip: 'Назад',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.home),
        ),
      ),
      body: FutureBuilder<AccountData?>(
        future: _account,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Не удалось загрузить аккаунт'),
                  TextButton(
                    onPressed: _reload,
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            );
          }
          final account = snapshot.data;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: CircleAvatar(
                          radius: 36,
                          child: Icon(Icons.person_outline_rounded, size: 40),
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (account == null) ...[
                        Text(
                          'Создайте свой аккаунт',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Добавьте имя и email. Текущий игровой прогресс останется с вами.',
                        ),
                      ] else ...[
                        Text(
                          account.name,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        const Text('Email'),
                        const SizedBox(height: 4),
                        SelectableText(account.email),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _edit,
                        child: Text(
                          account == null ? 'Создать аккаунт' : 'Редактировать',
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Демо-аккаунт действует до перезапуска приложения. Регистрация на сервере пока недоступна.',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
