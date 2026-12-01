import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_service.dart';
import '../core/models.dart';
import '../widgets/account_form.dart';

class AccountFormPage extends StatefulWidget {
  const AccountFormPage({super.key});

  @override
  State<AccountFormPage> createState() => _AccountFormPageState();
}

class _AccountFormPageState extends State<AccountFormPage> {
  late Future<AccountData?> _account = GameService.instance.getAccount();

  Future<void> _save(String name, String email) async {
    await GameService.instance.saveAccount(name: name, email: email);
    if (!mounted) return;
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(Routes.account);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Данные аккаунта'),
        leading: IconButton(
          tooltip: 'Назад',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.account),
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
                    onPressed: () => setState(() {
                      _account = GameService.instance.getAccount();
                    }),
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            );
          }
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        snapshot.data == null
                            ? 'Создание аккаунта'
                            : 'Редактирование аккаунта',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Демо-версия: данные сохраняются до перезапуска приложения. Email пока не подтверждается.',
                      ),
                      const SizedBox(height: 24),
                      AccountForm(initialAccount: snapshot.data, onSave: _save),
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
