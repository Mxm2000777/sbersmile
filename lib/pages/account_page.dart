import 'dart:typed_data';

import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_notifications.dart';
import '../core/game_service.dart';
import '../core/http_game_service.dart';
import '../core/mock_game_service.dart';
import '../core/models.dart';
import '../core/profile_avatars.dart';
import '../widgets/account_dashboard.dart';
import '../widgets/app_shell.dart';
import 'go_sign_in_page.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

typedef _AccountView = ({
  AccountData account,
  AccountOverview overview,
  String avatarKey,
  Uint8List? photo,
});

enum _PhotoAction { choose, remove }

class _AccountPageState extends State<AccountPage> {
  late Future<_AccountView?> _account = _load();
  bool _processingPayment = false;
  bool _settingsOpen = false;
  bool _changingPhoto = false;

  Future<_AccountView?> _load() async {
    final service = GameService.instance;
    final account = await service.getAccount();
    if (account == null) return null;
    final overview = await service.getAccountOverview();
    final key = ProfileAvatars.keyFor(overview.profile.id);
    return (
      account: account,
      overview: overview,
      avatarKey: key,
      photo: service is HttpGameService
          ? overview.profile.avatar
          : await ProfileAvatars.read(key),
    );
  }

  void _reload() => setState(() {
    _account = _load();
  });

  Future<void> _changePhoto(_AccountView current) async {
    if (_changingPhoto) return;
    setState(() => _changingPhoto = true);
    final previous = _account;
    final service = GameService.instance;
    try {
      final action = await showModalBottomSheet<_PhotoAction>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Выбрать фото'),
                subtitle: service is HttpGameService
                    ? const Text('Фото видно в рейтинге, если профиль открыт')
                    : null,
                onTap: () => Navigator.pop(context, _PhotoAction.choose),
              ),
              if (current.photo != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Удалить фото'),
                  onTap: () => Navigator.pop(context, _PhotoAction.remove),
                ),
            ],
          ),
        ),
      );
      if (!mounted || action == null) return;
      Uint8List? photo;
      if (action == _PhotoAction.choose) {
        final file = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        );
        if (file == null) return;
        if (await file.length() > ProfileAvatars.maxFileBytes) {
          throw const FormatException('Выберите фото размером до 20 МБ.');
        }
        photo = await ProfileAvatars.thumbnail(
          await file.readAsBytes(),
          forUpload: service is HttpGameService,
        );
      }
      if (!mounted || !identical(service, GameService.instance)) return;
      if (service is HttpGameService) {
        photo = await service.saveAvatar(photo);
      } else {
        await ProfileAvatars.save(current.avatarKey, photo);
      }
      if (!mounted || !identical(_account, previous)) return;
      setState(
        () => _account = Future.value((
          account: current.account,
          overview: current.overview,
          avatarKey: current.avatarKey,
          photo: photo,
        )),
      );
    } on FormatException catch (error) {
      _photoError(error.message);
    } on GameApiException {
      _photoError('Не удалось обновить фото на сервере. Попробуйте ещё раз.');
    } catch (_) {
      _photoError('Не удалось сохранить фото. Попробуйте другое изображение.');
    } finally {
      if (mounted) setState(() => _changingPhoto = false);
    }
  }

  void _photoError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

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
      body: FutureBuilder<_AccountView?>(
        future: _account,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data;
          if (data == null) {
            final canCreateDemo =
                !snapshot.hasError && GameService.instance is MockGameService;
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    canCreateDemo
                        ? 'Демо-профиль ещё не создан'
                        : 'Не удалось загрузить аккаунт',
                  ),
                  TextButton(
                    onPressed: canCreateDemo ? _edit : _reload,
                    child: Text(
                      canCreateDemo ? 'Создать демо-профиль' : 'Повторить',
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go(Routes.home),
                    child: const Text('Назад'),
                  ),
                ],
              ),
            );
          }
          final (:account, :overview, :photo, avatarKey: _) = data;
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
                      onPressed: signOut,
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
                  photo: photo,
                  onPhoto: _changingPhoto ? null : () => _changePhoto(data),
                  onLevel: () => _open(Routes.levelDetails),
                  onStreak: () => _open(Routes.streakDetails),
                  onAchievements: () => _open(Routes.activity),
                  onRating: () => _open(Routes.rating, extra: true),
                  onSettings: () => _settings(account),
                  onPayment: GameService.instance is HttpGameService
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
              if (GoSignInPage.configurePin(context, widget.account.name)
                  case final configure?)
                ListTile(
                  leading: const Icon(Icons.pin_outlined),
                  title: const Text('Задать или изменить PIN-код'),
                  subtitle: const Text('Для входа на этом устройстве'),
                  onTap: configure,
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
