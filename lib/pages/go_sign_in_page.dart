import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_service.dart';
import '../core/go_game.dart';
import '../core/http_game_service.dart';
import '../core/models.dart';
import '../widgets/sign_in_options.dart';

class GoSignInPage extends StatefulWidget {
  const GoSignInPage({super.key, required this.app});

  final Widget app;

  static VoidCallback? signOutAction(BuildContext context) {
    final session = context.findAncestorStateOfType<_GoSignInPageState>();
    final api = session?._api;
    if (session == null || api == null) return null;
    return () async {
      try {
        await session._endSession(api);
      } catch (_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось выйти. Попробуйте ещё раз.'),
          ),
        );
      }
    };
  }

  @override
  State<GoSignInPage> createState() => _GoSignInPageState();
}

class _GoSignInPageState extends State<GoSignInPage> {
  static const _storage = FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _initialService = GameService.instance;
  HttpGameService? _api;
  String? _storedSessionKey;
  bool _restoring = true;
  bool _endingSession = false;
  bool _register = false;
  bool _showForm = false;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    unawaited(_restoreSession());
  }

  String _sessionKey(Uri baseUrl) => 'sbersmile.player-session.v1:$baseUrl';

  bool _isCurrentToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      final expiration = payload is Map ? payload['exp'] : null;
      return expiration is int &&
          expiration > DateTime.now().millisecondsSinceEpoch ~/ 1000;
    } on FormatException {
      return false;
    }
  }

  Future<void> _restoreSession() async {
    try {
      if (kIsWeb) return;
      final baseUrl = goApiUri();
      final key = _sessionKey(baseUrl);
      final token = await _storage.read(key: key);
      if (!mounted || token == null) return;
      if (_isCurrentToken(token)) {
        _startSession(baseUrl, token, storedKey: key);
      } else {
        await _storage.delete(key: key);
      }
    } catch (error) {
      debugPrint('Could not restore player session: ${error.runtimeType}');
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  void _startSession(Uri baseUrl, String token, {String? storedKey}) {
    late final HttpGameService api;
    api = HttpGameService(
      baseUrl: baseUrl,
      accessToken: () => token,
      onUnauthorized: () => unawaited(
        _endSession(api, message: 'Сессия истекла. Войдите снова.'),
      ),
    );
    _storedSessionKey = storedKey;
    GameService.instance = _api = api;
  }

  Future<void> _endSession(HttpGameService api, {String? message}) async {
    if (!mounted || _api != api || _endingSession) return;
    _endingSession = true;
    try {
      if (_storedSessionKey case final key?) {
        try {
          await _storage.delete(key: key);
        } catch (_) {
          if (message == null) rethrow;
        }
      }
      if (!mounted || _api != api) return;
      api.close();
      GameService.instance = _initialService;
      appRouter.go(Routes.home);
      setState(() {
        _api = null;
        _storedSessionKey = null;
        _register = false;
        _showForm = message != null;
        _message = message;
      });
    } finally {
      _endingSession = false;
    }
  }

  void _backToOptions() {
    if (_busy) return;
    _password.clear();
    setState(() {
      _showForm = false;
      _register = false;
      _message = null;
    });
  }

  Future<void> _cardInfo(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Вход по номеру карты'),
      content: const Text(
        'Вход по карте пока недоступен. Используйте почту и пароль.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Закрыть'),
        ),
      ],
    ),
  );

  Future<void> _signIn() async {
    if (_busy) return;
    final email = _email.text.trim();
    final name = _register ? _name.text.trim() : null;
    final password = _password.text;
    final message =
        (_register
            ? AccountData.validateEmail(email)
            : email.isEmpty
            ? 'Введите логин или почту.'
            : null) ??
        (name == null ? null : AccountData.validateName(name)) ??
        (password.length < 8
            ? 'В пароле должно быть не меньше 8 символов.'
            : null);
    if (message != null) {
      setState(() => _message = message);
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });
    HttpGameService? login;
    try {
      final baseUrl = goApiUri();
      login = HttpGameService(baseUrl: baseUrl);
      final (token, role) = await login.authenticateGo(
        email: email,
        password: password,
        name: name,
      );
      if (!mounted) return;
      if (role != 'user') {
        setState(() {
          _message = 'Для этой учётной записи откройте админку.';
        });
        return;
      }
      String? storedKey;
      if (!kIsWeb) {
        final key = _sessionKey(baseUrl);
        try {
          await _storage.write(key: key, value: token);
          storedKey = key;
        } catch (error) {
          debugPrint('Could not save player session: ${error.runtimeType}');
        }
      }
      if (!mounted) return;
      _startSession(baseUrl, token, storedKey: storedKey);
    } on GameApiException catch (error) {
      _message = switch ((error.failure, error.statusCode)) {
        (GameApiFailure.network, _) =>
          'Нет соединения с сервером. Проверьте интернет и повторите.',
        (GameApiFailure.timeout, _) =>
          'Сервер не ответил вовремя. Попробуйте ещё раз.',
        (GameApiFailure.invalidResponse, _) =>
          'Сервер вернул неожиданный ответ. Попробуйте позже.',
        (_, 400) when _register =>
          'Проверьте имя, почту и пароль для регистрации.',
        (_, 401) => 'Проверьте почту и пароль.',
        (_, 409) => 'Аккаунт уже существует. Войдите с паролем.',
        (_, 429) => 'Слишком много попыток. Попробуйте через минуту.',
        (_, final status?) when status >= 500 =>
          'Сервис временно недоступен (HTTP $status). Попробуйте позже.',
        (_, final status?) => 'Запрос не выполнен (HTTP $status).',
        _ => 'Запрос не выполнен. Попробуйте ещё раз.',
      };
    } on FormatException catch (error) {
      _message = goApiBaseUrl.isEmpty
          ? error.message
          : 'Проверьте адрес Go API.';
    } on StateError {
      _message =
          'Для подключения к Go нужен HTTPS или локальный адрес эмулятора.';
    } on ArgumentError {
      _message = 'Проверьте адрес Go API.';
    } finally {
      login?.close();
      if (mounted) {
        _password.clear();
        setState(() => _busy = false);
      }
    }
  }

  @override
  void dispose() {
    if (GameService.instance == _api) GameService.instance = _initialService;
    _api?.close();
    _email.dispose();
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _api != null
      ? widget.app
      : MaterialApp(
          title: 'Сберсмайл',
          theme: AppTheme.light,
          debugShowCheckedModeBanner: false,
          home: _restoring
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : !_showForm
              ? Scaffold(
                  backgroundColor: HomeColors.designBackground,
                  body: Builder(
                    builder: (context) => SignInOptions(
                      onCard: () => _cardInfo(context),
                      onLogin: () => setState(() => _showForm = true),
                    ),
                  ),
                )
              : PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, _) {
                    if (!didPop) _backToOptions();
                  },
                  child: Scaffold(
                    appBar: AppBar(
                      title: const Text('Сберсмайл'),
                      leading: IconButton(
                        tooltip: 'Назад',
                        onPressed: _busy ? null : _backToOptions,
                        icon: const Icon(Icons.arrow_back),
                      ),
                    ),
                    body: SafeArea(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: ListView(
                            shrinkWrap: true,
                            padding: const EdgeInsets.all(24),
                            children: [
                              if (_register)
                                TextField(
                                  controller: _name,
                                  enabled: !_busy,
                                  decoration: const InputDecoration(
                                    labelText: 'Имя',
                                  ),
                                ),
                              TextField(
                                controller: _email,
                                enabled: !_busy,
                                keyboardType: _register
                                    ? TextInputType.emailAddress
                                    : TextInputType.text,
                                decoration: InputDecoration(
                                  labelText: _register
                                      ? 'Почта'
                                      : 'Логин или почта',
                                ),
                              ),
                              TextField(
                                controller: _password,
                                enabled: !_busy,
                                obscureText: true,
                                autocorrect: false,
                                enableSuggestions: false,
                                onSubmitted: (_) => _signIn(),
                                decoration: const InputDecoration(
                                  labelText: 'Пароль',
                                ),
                              ),
                              if (_message case final message?)
                                Padding(
                                  padding: const EdgeInsets.only(top: 16),
                                  child: Semantics(
                                    liveRegion: true,
                                    child: Text(message),
                                  ),
                                ),
                              const SizedBox(height: 24),
                              FilledButton(
                                onPressed: _busy ? null : _signIn,
                                child: Text(
                                  _busy
                                      ? 'Подождите…'
                                      : _register
                                      ? 'Создать аккаунт'
                                      : 'Войти',
                                ),
                              ),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => setState(() {
                                        _register = !_register;
                                        _message = null;
                                      }),
                                child: Text(
                                  _register
                                      ? 'У меня есть аккаунт'
                                      : 'Регистрация',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        );
}
