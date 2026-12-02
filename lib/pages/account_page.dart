import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/firebase_game.dart';
import '../core/game_notifications.dart';
import '../core/game_service.dart';
import '../core/go_game.dart';
import '../core/http_game_service.dart';
import '../core/models.dart';
import '../widgets/account_dashboard.dart';
import 'go_sign_in_page.dart';
import '../widgets/app_shell.dart';
import '../widgets/sber_cat.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  late Future<(AccountData, AccountOverview)?> _account = _load();
  bool _processingPayment = false;
  bool _settingsOpen = false;

  Future<(AccountData, AccountOverview)?> _load() async {
    final service = GameService.instance;
    final account = await service.getAccount();
    return account == null
        ? null
        : (account, await service.getAccountOverview());
  }

  void _reload() => setState(() {
    _account = _load();
  });

  Future<void> _edit() async {
    final saved = await context.push<bool>(Routes.accountEdit);
    if (mounted && saved == true) _reload();
  }

  Future<void> _open(String route, {Object? extra}) async {
    await context.push(route, extra: extra);
    if (mounted) _reload();
  }

  Future<void> _payment() async {
    if (_processingPayment) return;
    setState(() => _processingPayment = true);
    try {
      await GameService.instance.collectAccountPaymentXp();
      GameNotifications.refresh();
      if (!mounted) return;
      await _open(Routes.rating, extra: true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось начислить XP. Попробуйте ещё раз.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _processingPayment = false);
    }
  }

  Future<void> _settings(AccountData account) async {
    if (_settingsOpen) return;
    _settingsOpen = true;
    try {
      final result = await showModalBottomSheet<AccountData>(
        context: context,
        isScrollControlled: true,
        builder: (context) => _AccountSettings(
          account: account,
          onEdit: () {
            Navigator.pop(context);
            _edit();
          },
        ),
      );
      if (!mounted || result == null) return;
      await GameService.instance.updateAccountPreferences(
        notificationsEnabled: result.notificationsEnabled,
        profileVisible: result.profileVisible,
      );
      if (account.notificationsEnabled != result.notificationsEnabled) {
        GameNotifications.preferenceChanged(result.notificationsEnabled);
      }
      if (mounted) _reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Не удалось сохранить настройки. Попробуйте ещё раз.',
            ),
          ),
        );
      }
    } finally {
      _settingsOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: Scaffold(
      backgroundColor: HomeColors.designBackground,
      body: FutureBuilder<(AccountData, AccountOverview)?>(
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
          final data = snapshot.data;
          if (data == null) return _AccountSignIn(onSelect: _edit);
          final (account, overview) = data;
          return AppShell(
            child: Scaffold(
              backgroundColor: HomeColors.designBackground,
              appBar: AppBar(
                backgroundColor: HomeColors.designBackground,
                centerTitle: true,
                title: const Text(
                  'Личный кабинет',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                leading: IconButton(
                  tooltip: 'Назад',
                  onPressed: () => context.canPop()
                      ? context.pop()
                      : context.go(Routes.home),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                actions: [
                  if (GoSignInPage.signOutAction(context) case final signOut?)
                    IconButton(
                      tooltip: 'Выйти из аккаунта',
                      icon: const Icon(Icons.logout),
                      onPressed: () {
                        context.go(Routes.home);
                        signOut();
                      },
                    ),
                  IconButton(
                    tooltip: 'Настройки аккаунта',
                    onPressed: () => _settings(account),
                    icon: const Icon(Icons.settings_outlined, size: 20),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              body: SafeArea(
                top: false,
                bottom: false,
                child: AccountDashboard(
                  account: account,
                  overview: overview,
                  onLevel: () => _open(Routes.levelDetails),
                  onStreak: () => _open(Routes.streakDetails),
                  onAchievements: () => _open(Routes.activity),
                  onRating: () => _open(Routes.rating, extra: true),
                  onSettings: () => _settings(account),
                  onPayment:
                      (usesFirebaseGame || goApiBaseUrl.isNotEmpty) &&
                          GameService.instance is HttpGameService
                      ? null
                      : _payment,
                  processingPayment: _processingPayment,
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _AccountSettings extends StatefulWidget {
  const _AccountSettings({required this.account, required this.onEdit});

  final AccountData account;
  final VoidCallback onEdit;

  @override
  State<_AccountSettings> createState() => _AccountSettingsState();
}

class _AccountSettingsState extends State<_AccountSettings> {
  late bool _notifications = widget.account.notificationsEnabled;
  late bool _visible = widget.account.profileVisible;

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Настройки аккаунта',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                title: const Text('Уведомления'),
                value: _notifications,
                onChanged: (value) => setState(() => _notifications = value),
              ),
              SwitchListTile(
                title: const Text('Видимость профиля'),
                value: _visible,
                onChanged: (value) => setState(() => _visible = value),
              ),
              TextButton(
                onPressed: widget.onEdit,
                child: const Text('Редактировать'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(
                  context,
                  widget.account.copyWith(
                    notificationsEnabled: _notifications,
                    profileVisible: _visible,
                  ),
                ),
                child: const Text('Сохранить настройки'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _AccountSignIn extends StatelessWidget {
  const _AccountSignIn({required this.onSelect});

  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final gap = (constraints.maxHeight - 560).clamp(24.0, 150.0).toDouble();
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      tooltip: 'Назад',
                      icon: const Icon(Icons.chevron_left_rounded),
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(Routes.home),
                    ),
                  ),
                  SizedBox(height: gap),
                  const SberCat(message: 'Выбери способ входа'),
                  SizedBox(height: gap),
                  Row(
                    children: [
                      Expanded(
                        child: _SignInTile(onTap: onSelect, byCard: true),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SignInTile(onTap: onSelect, byCard: false),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _SignInTile extends StatelessWidget {
  const _SignInTile({required this.onTap, required this.byCard});

  final VoidCallback onTap;
  final bool byCard;

  @override
  Widget build(BuildContext context) {
    final foreground = byCard ? Colors.white : HomeColors.textPrimary;
    return Material(
      type: MaterialType.transparency,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: byCard
              ? const LinearGradient(
                  colors: [Color(0xFF0DA4A3), Color(0xFFA0CE62)],
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                )
              : HomeColors.homeTileGradient,
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 116),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 25,
                        height: 25,
                        decoration: BoxDecoration(
                          color: byCard ? Colors.white : HomeColors.textPrimary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          byCard ? Icons.credit_card : Icons.arrow_forward,
                          color: byCard ? HomeColors.sberGreen : Colors.white,
                          size: 14,
                        ),
                      ),
                      Icon(Icons.chevron_right, color: foreground, size: 18),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    byCard ? 'Войти\nпо номеру карты' : 'Войти\nпо логину',
                    style: TextStyle(
                      color: foreground,
                      fontSize: 13,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
