import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app_theme.dart';
import 'core/challenge_icons.dart';
import 'core/firebase_game.dart';
import 'core/go_game.dart';
import 'core/http_game_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MaterialApp(
      title: 'СберУлыбка — управление демо',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const _AdminPage(),
    ),
  );
}

class _AdminPage extends StatefulWidget {
  const _AdminPage();

  @override
  State<_AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<_AdminPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _amount = TextEditingController(text: '150');
  final _title = TextEditingController(text: 'Две оплаты улыбкой');
  final _target = TextEditingController(text: '2');
  final _days = TextEditingController(text: '7');
  final _reward = TextEditingController(text: 'Демо-промокод');
  final _random = Random.secure();
  FirebaseAuth? _auth;
  HttpGameService? _api;
  Future<AdminMetrics>? _metrics;
  Map<String, String> _users = {};
  String? _selected;
  String _challengeIcon = 'calendar';
  String? _message;
  (String, int, String)? _pendingPayment;
  bool _sendUds = false;
  bool _otherPayment = false;
  bool _busy = false;

  @override
  void dispose() {
    _api?.close();
    for (final controller in [
      _email,
      _password,
      _amount,
      _title,
      _target,
      _days,
      _reward,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _perform(Future<String> Function() operation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      _message = await operation();
    } on FirebaseAuthException {
      _message = 'Не удалось войти. Проверьте адрес и пароль.';
    } on GameApiException catch (error) {
      if (error.statusCode == 401 && _api != null && goApiBaseUrl.isNotEmpty) {
        _clearSession();
        _message = 'Сессия истекла. Войдите снова.';
      } else {
        _message = switch (error.statusCode) {
          401 => 'Проверьте почту и пароль или войдите снова.',
          403 => 'У этой учётной записи нет доступа к админке.',
          429 => 'Слишком много запросов. Попробуйте через минуту.',
          _ => 'Запрос не выполнен. Проверьте данные и повторите.',
        };
      }
    } catch (error) {
      debugPrint('Admin request failed: ${error.runtimeType}');
      _message = 'Не удалось связаться с сервером. Проверьте запуск стенда.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String> _signIn() async {
    if (goApiBaseUrl.isNotEmpty) {
      final baseUrl = goApiUri();
      final login = HttpGameService(baseUrl: baseUrl);
      try {
        final (token, role) = await login.authenticateGo(
          email: _email.text.trim(),
          password: _password.text,
        );
        if (role != 'admin') {
          return 'У этой учётной записи нет доступа к админке.';
        }
        return await _openAdmin(
          HttpGameService(baseUrl: baseUrl, accessToken: () => token),
        );
      } finally {
        login.close();
        if (mounted) _password.clear();
      }
    }

    final auth = _auth ??= await initializeGameAuth();
    final credentials = await auth.signInWithEmailAndPassword(
      email: _email.text.trim(),
      password: _password.text,
    );
    if (!mounted) return '';
    _password.clear();
    final user = credentials.user!;
    if ((await user.getIdTokenResult(true)).claims?['admin'] != true) {
      await auth.signOut();
      return 'У этой учётной записи нет доступа к админке.';
    }
    return _openAdmin(
      HttpGameService(
        baseUrl: Uri.parse(gameApiBaseUrl),
        accessToken: () => auth.currentUser?.getIdToken(),
      ),
    );
  }

  Future<String> _openAdmin(HttpGameService api) async {
    try {
      _users = await api.getDemoUsers();
    } catch (_) {
      api.close();
      rethrow;
    }
    if (mounted) {
      _api = api;
      _loadMetrics();
    } else {
      api.close();
    }
    return 'Вход выполнен.';
  }

  Future<String> _signOut() async {
    await _auth?.signOut();
    _clearSession();
    return 'Вы вышли из админки.';
  }

  void _clearSession() {
    _api?.close();
    _api = null;
    _metrics = null;
    _pendingPayment = null;
    _sendUds = false;
    _otherPayment = false;
    _selected = null;
    _users = {};
  }

  void _loadMetrics() {
    if (goApiBaseUrl.isEmpty) return;
    _metrics = _api?.getAdminMetrics(userId: _selected);
    _metrics?.ignore();
  }

  Future<void> _selectChallengeIcon() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Выбрать иконку'),
        children: [
          for (final entry in challengeIcons.entries)
            ListTile(
              leading: Icon(entry.value.$2),
              title: Text(entry.value.$1),
              selected: entry.key == _challengeIcon,
              trailing: entry.key == _challengeIcon
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.pop(context, entry.key),
            ),
        ],
      ),
    );
    if (mounted && selected != null) {
      setState(() => _challengeIcon = selected);
    }
  }

  Future<String> _publish() async {
    final title = _title.text.trim();
    final reward = _reward.text.trim();
    final target = int.tryParse(_target.text);
    final days = int.tryParse(_days.text);
    if (title.isEmpty ||
        reward.isEmpty ||
        target == null ||
        target < 1 ||
        target > 100 ||
        days == null ||
        days < 1 ||
        days > 90) {
      return 'Укажите название, награду, число оплат от 1 до 100 и срок от 1 до 90 дней.';
    }
    await _api!.publishDemoChallenge({
      'title': title,
      'icon': _challengeIcon,
      'description': 'Цель челленджа — $target оплат улыбкой.',
      'payment_target': target,
      'reward_title': reward,
      'xp_reward': 25,
      'expires_at': DateTime.now()
          .toUtc()
          .add(Duration(days: days))
          .toIso8601String(),
    });
    return 'Челлендж «$title» опубликован.';
  }

  Future<String> _pay() async {
    final selected = _selected;
    final rubles = int.tryParse(_amount.text);
    if (selected == null || rubles == null || rubles < 1 || rubles > 1000000) {
      return 'Выберите участника и укажите целую сумму от 1 до 1 000 000 ₽.';
    }
    final previous = _pendingPayment;
    final eventId =
        previous != null && previous.$1 == selected && previous.$2 == rubles
        ? previous.$3
        : base64UrlEncode(List.generate(18, (_) => _random.nextInt(256)));
    _pendingPayment = (selected, rubles, eventId);
    final (gained, total, streak, uds) = await _api!.simulateDemoPayment(
      userId: selected,
      eventId: eventId,
      amountKopecks: rubles * 100,
      sendUds: _sendUds,
      otherPayment: _otherPayment,
    );
    _pendingPayment = null;
    if (mounted) _loadMetrics();
    if (_otherPayment) return 'Обычная тестовая оплата записана.';
    final message =
        'Тестовая оплата записана. +$gained XP, всего $total XP, стрик $streak дн.';
    if (!_sendUds) return message;
    _sendUds = false;
    return '$message ${switch (uds) {
      'accepted' => 'UDS принял подарок в 50 баллов. Баланс обновится после обработки.',
      'unknown' => 'Статус подарка неизвестен. Проверьте историю участника в UDS.',
      'rejected' => 'UDS отклонил подарок. Проверьте права ключа в UDS Business.',
      'unlinked' => 'Карта UDS не привязана.',
      _ => 'Отправка в UDS выключена на сервере.',
    }}';
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool password = false,
    bool numeric = false,
    int? maxLength,
  }) => TextField(
    controller: controller,
    enabled: !_busy && (controller != _amount || _pendingPayment == null),
    obscureText: password,
    autocorrect: !password,
    enableSuggestions: !password,
    keyboardType: numeric ? TextInputType.number : TextInputType.text,
    maxLength: maxLength,
    decoration: InputDecoration(labelText: label),
  );

  Widget _section(String title, List<Widget> children) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          ...children,
        ],
      ),
    ),
  );

  String _percent(double? value) => value == null
      ? '—'
      : '${(value * 100).toStringAsFixed(1).replaceFirst('.', ',')} %';

  Widget _metricsSection() => _section('Метрики', [
    FutureBuilder<AdminMetrics>(
      future: _metrics,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator(
            semanticsLabel: 'Загрузка метрик',
          );
        }
        final metrics = snapshot.data;
        if (metrics == null) {
          return const Text('Не удалось загрузить метрики.');
        }
        final rows = [
          (
            'MAU',
            '${metrics.mau}',
            'Активные пользователи за последние 30 дней',
          ),
          (
            'Retention D7',
            _percent(metrics.retentionD7),
            'Вернулись на 7-й день после регистрации',
          ),
          (
            'Retention D30',
            _percent(metrics.retentionD30),
            'Вернулись на 30-й день после регистрации',
          ),
          (
            'Доля оплат улыбкой',
            _percent(metrics.smileShare),
            'По сумме оплат · ${_users[_selected] ?? 'Все участники'}',
          ),
          (
            'Вовлечённость',
            _percent(metrics.engagement),
            'Пользователи с завершённым достижением',
          ),
        ];
        return Column(
          children: [
            for (final (label, value, description) in rows)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(label),
                subtitle: Text(description),
                trailing: Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
          ],
        );
      },
    ),
    const Text(
      'Retention по 7 последним полным когортам. «—» означает, что данных пока нет.',
    ),
    TextButton(
      onPressed: _busy ? null : () => setState(_loadMetrics),
      child: const Text('Обновить метрики'),
    ),
  ]);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Image.asset(
        'assets/sbersmile-wordmark.png',
        height: 24,
        fit: BoxFit.contain,
        semanticLabel: 'СберУлыбка',
      ),
      actions: [
        if (_api != null)
          TextButton(
            onPressed: _busy ? null : () => _perform(_signOut),
            child: const Text('Выйти'),
          ),
      ],
    ),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_message case final message?)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Semantics(liveRegion: true, child: Text(message)),
              ),
            if (_api == null)
              _section('Вход для команды', [
                _field(_email, 'Электронная почта'),
                _field(_password, 'Пароль', password: true),
                FilledButton(
                  onPressed: _busy ? null : () => _perform(_signIn),
                  child: const Text('Войти'),
                ),
              ])
            else ...[
              if (_metrics != null) _metricsSection(),
              _section('Тестовая оплата', [
                DropdownButton<String>(
                  isExpanded: true,
                  value: _selected,
                  hint: const Text('Выберите участника для оплаты'),
                  items: [
                    if (goApiBaseUrl.isNotEmpty)
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Все участники'),
                      ),
                    for (final entry in _users.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                  ],
                  onChanged: _busy || _users.isEmpty || _pendingPayment != null
                      ? null
                      : (value) => setState(() {
                          _selected = value == '' ? null : value;
                          _loadMetrics();
                        }),
                  selectedItemBuilder: goApiBaseUrl.isEmpty
                      ? null
                      : (context) => [
                          const Text('Все участники'),
                          for (final name in _users.values)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(name),
                            ),
                        ],
                ),
                TextButton(
                  onPressed: _busy || _pendingPayment != null
                      ? null
                      : () => _perform(() async {
                          _users = await _api!.getDemoUsers();
                          if (!_users.containsKey(_selected)) _selected = null;
                          if (mounted) _loadMetrics();
                          return _users.isEmpty
                              ? 'Участник появится после заполнения профиля в приложении.'
                              : 'Список участников обновлён.';
                        }),
                  child: const Text('Обновить список'),
                ),
                _field(_amount, 'Сумма в рублях', numeric: true),
                if (goApiBaseUrl.isNotEmpty)
                  DropdownButtonFormField<bool>(
                    initialValue: _otherPayment,
                    decoration: const InputDecoration(
                      labelText: 'Способ оплаты',
                    ),
                    items: const [
                      DropdownMenuItem(value: false, child: Text('Улыбкой')),
                      DropdownMenuItem(
                        value: true,
                        child: Text('Обычная оплата'),
                      ),
                    ],
                    onChanged: _busy || _pendingPayment != null
                        ? null
                        : (value) => setState(() {
                            _otherPayment = value ?? false;
                            if (_otherPayment) _sendUds = false;
                          }),
                  ),
                if (goApiBaseUrl.isNotEmpty && !_otherPayment)
                  CheckboxListTile(
                    title: const Text('Подарить 50 баллов UDS'),
                    subtitle: const Text(
                      'Реальные бонусы участнику за демонстрацию. Покупка в UDS не создаётся.',
                    ),
                    value: _sendUds,
                    onChanged: _busy || _pendingPayment != null
                        ? null
                        : (value) => setState(() => _sendUds = value ?? false),
                  ),
                FilledButton(
                  onPressed: _busy || _selected == null
                      ? null
                      : () => _perform(_pay),
                  child: Text(
                    _pendingPayment != null
                        ? 'Повторить отправку чека'
                        : _otherPayment
                        ? 'Записать обычную оплату'
                        : 'Оплатить улыбкой',
                  ),
                ),
              ]),
              _section('Публикация челленджа', [
                _field(_title, 'Название', maxLength: 100),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _selectChallengeIcon,
                  icon: Icon(challengeIcons[_challengeIcon]!.$2),
                  label: Text(
                    'Выбрать иконку (${challengeIcons[_challengeIcon]!.$1})',
                  ),
                ),
                _field(_target, 'Цель по числу оплат', numeric: true),
                _field(_days, 'Срок в днях', numeric: true),
                _field(_reward, 'Награда', maxLength: 100),
                FilledButton(
                  onPressed: _busy ? null : () => _perform(_publish),
                  child: const Text('Опубликовать'),
                ),
              ]),
            ],
          ],
        ),
      ),
    ),
  );
}
