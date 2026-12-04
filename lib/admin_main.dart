import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'core/app_theme.dart';
import 'core/go_game.dart';
import 'core/http_game_service.dart';
import 'widgets/admin_management.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MaterialApp(
      title: 'Сберсмайл — управление демо',
      debugShowCheckedModeBanner: false,
      theme: _adminTheme(),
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
  final _random = Random.secure();
  HttpGameService? _api;
  Future<(AdminMetrics, DateTime)>? _metrics;
  Map<String, AdminDemoUser> _users = {};
  String? _selected;
  String? _message;
  String? _notice;
  Timer? _noticeTimer;
  (String, int, String)? _pendingPayment;
  bool _sendUds = false;
  bool _otherPayment = false;
  bool _busy = false;

  @override
  void dispose() {
    _noticeTimer?.cancel();
    _api?.close();
    for (final controller in [_email, _password, _amount]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _perform(Future<String> Function() operation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
      _notice = null;
    });
    _noticeTimer?.cancel();
    try {
      final message = await operation();
      if (!mounted || message.isEmpty) return;
      if (_api == null) {
        _message = message;
      } else {
        _notice = message;
        _noticeTimer = Timer(const Duration(seconds: 8), () {
          if (mounted) setState(() => _notice = null);
        });
      }
    } on GameApiException catch (error) {
      if (error.statusCode == 401 && _api != null) {
        _clearSession();
        _message = 'Сессия истекла. Войдите снова.';
      } else {
        _message = switch (error.statusCode) {
          401 => 'Проверьте почту и пароль или войдите снова.',
          403 => 'У этой учётной записи нет доступа к админке.',
          409 => 'Логин или код уже используется.',
          422 when error.code == 'referral_code_not_found' =>
            'Рефкод пригласившего не найден.',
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
    final Uri baseUrl;
    try {
      baseUrl = goApiUri();
    } on FormatException catch (error) {
      return goApiBaseUrl.isEmpty ? error.message : 'Проверьте адрес Go API.';
    } on StateError {
      return 'Для подключения к Go нужен HTTPS или локальный адрес эмулятора.';
    }
    final login = HttpGameService(baseUrl: baseUrl);
    try {
      final (token, role) = await login.authenticateGo(
        email: _email.text.trim(),
        password: _password.text,
      );
      if (!mounted) return '';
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
    return '';
  }

  Future<String> _signOut() async {
    _clearSession();
    return '';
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
    _metrics = _api
        ?.getAdminMetrics(userId: _selected)
        .then((metrics) => (metrics, DateTime.now()));
    _metrics?.ignore();
  }

  Future<String> _pay() async {
    final selected = _selected;
    final rubles = int.tryParse(_amount.text);
    if (selected == null || rubles == null || rubles < 1 || rubles > 1000000) {
      _message =
          'Выберите участника и укажите целую сумму от 1 до 1 000 000 ₽.';
      return '';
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
        'Тестовая оплата записана\n+$gained XP, всего $total XP, стрик $streak дн. · ${_users[selected]!.name}';
    if (!_sendUds) return message;
    _sendUds = false;
    return '$message\n${switch (uds) {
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
    String? hint,
    String? helper,
  }) => TextField(
    controller: controller,
    enabled: !_busy && (controller != _amount || _pendingPayment == null),
    obscureText: password,
    autocorrect: !password,
    enableSuggestions: !password,
    keyboardType: numeric ? TextInputType.number : TextInputType.text,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
    ),
  );

  Widget _section(
    String title,
    List<Widget> children, {
    String? subtitle,
    IconData? icon,
    double padding = 28,
  }) => Card(
    child: Padding(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (title.isNotEmpty) _heading(title, subtitle: subtitle, icon: icon),
          ...children,
        ],
      ),
    ),
  );

  String _percent(double? value) => value == null
      ? '—'
      : '${(value * 100).toStringAsFixed(1).replaceFirst('.', ',')} %';

  Widget _metricsSection() => _section('', [
    FutureBuilder<(AdminMetrics, DateTime)>(
      future: _metrics,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Column(
            spacing: 16,
            children: [
              _metricsHeader(null, loading: true),
              const LinearProgressIndicator(semanticsLabel: 'Загрузка метрик'),
            ],
          );
        }
        final metrics = snapshot.data?.$1;
        if (metrics == null) {
          return Column(
            spacing: 16,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _metricsHeader(null),
              const Text('Не удалось загрузить метрики.'),
            ],
          );
        }
        final rows = [
          (
            'MAU',
            '${metrics.mau}',
            'Активные пользователи за последние 30 дней',
            null,
          ),
          (
            'Retention D7',
            _percent(metrics.retentionD7),
            'Вернулись на 7-й день после регистрации',
            null,
          ),
          (
            'Retention D30',
            _percent(metrics.retentionD30),
            'Вернулись на 30-й день после регистрации',
            null,
          ),
          (
            'Доля оплат улыбкой',
            _percent(metrics.smileShare),
            'По сумме оплат · ${_users[_selected]?.name ?? 'Все участники'}',
            metrics.smileShare,
          ),
          (
            'Вовлечённость',
            _percent(metrics.engagement),
            'Пользователи с завершённым достижением',
            metrics.engagement,
          ),
        ];
        final updated = TimeOfDay.fromDateTime(snapshot.data!.$2);
        final time = MaterialLocalizations.of(context)
            .formatTimeOfDay(updated, alwaysUse24HourFormat: true);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _metricsHeader('Обновлено в $time'),
            const SizedBox(height: 12),
            for (final (label, value, description, ratio) in rows) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 5,
                  children: [
                    Text(description),
                    if (ratio != null)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 240),
                        child: LinearProgressIndicator(
                          value: ratio.clamp(0, 1),
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(8),
                          backgroundColor: _paleGreen,
                          semanticsLabel: label,
                        ),
                      ),
                  ],
                ),
                trailing: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (label != 'Вовлечённость') const Divider(color: _border),
            ],
          ],
        );
      },
    ),
    Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        spacing: 8,
        children: [
          Icon(Icons.info_outline, color: Color(0xFF2167CB), size: 18),
          Expanded(
            child: Text(
              'Retention по 7 последним полным когортам. «—» означает, что данных пока нет.',
              style: TextStyle(color: Color(0xFF2167CB), fontSize: 13),
            ),
          ),
        ],
      ),
    ),
  ]);

  Widget _metricsHeader(String? subtitle, {bool loading = false}) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    runSpacing: 12,
    children: [
      _heading('Метрики', subtitle: subtitle),
      FilledButton.tonal(
        onPressed: _busy || loading ? null : () => setState(_loadMetrics),
        child: const Text('Обновить метрики'),
      ),
    ],
  );

  Widget _paymentSection() => _section(
    'Тестовая оплата',
    [
      InputDecorator(
        decoration: const InputDecoration(labelText: 'Участник'),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            isDense: true,
            itemHeight: 56,
            menuMaxHeight: 360,
            borderRadius: BorderRadius.circular(16),
            value: _selected,
            hint: const Text(
              'Выберите участника для оплаты',
              overflow: TextOverflow.ellipsis,
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('Все участники')),
              for (final entry in _users.entries)
                DropdownMenuItem(
                  value: entry.key,
                  child: _participant(
                    entry.value,
                    selected: _selected == entry.key,
                  ),
                ),
            ],
            onChanged: _busy || _users.isEmpty || _pendingPayment != null
                ? null
                : (value) => setState(() {
                    _selected = value == '' ? null : value;
                    _loadMetrics();
                  }),
            selectedItemBuilder: (context) => [
              const Text('Все участники'),
              for (final user in _users.values)
                Text(
                  [
                    user.name,
                    if (user.login case final login? when login.isNotEmpty)
                      login,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _busy || _pendingPayment != null
              ? null
              : () => _perform(() async {
                  _users = await _api!.getDemoUsers();
                  if (!_users.containsKey(_selected)) _selected = null;
                  if (mounted) _loadMetrics();
                  return _users.isEmpty
                      ? 'Список пока пуст\nУчастник появится после заполнения профиля в приложении.'
                      : 'Список участников обновлён.';
                }),
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Обновить список'),
        ),
      ),
      _field(
        _amount,
        'Сумма в рублях',
        numeric: true,
        helper: 'Целое число от 1 до 1 000 000 ₽',
      ),
      DropdownButtonFormField<bool>(
        initialValue: _otherPayment,
        decoration: const InputDecoration(labelText: 'Способ оплаты'),
        items: const [
          DropdownMenuItem(value: false, child: Text('Улыбкой')),
          DropdownMenuItem(value: true, child: Text('Обычная оплата')),
        ],
        onChanged: _busy || _pendingPayment != null
            ? null
            : (value) => setState(() {
                _otherPayment = value ?? false;
                if (_otherPayment) _sendUds = false;
              }),
      ),
      if (!_otherPayment)
        Material(
          color: const Color(0xFFF0EAFB),
          borderRadius: BorderRadius.circular(16),
          child: SwitchListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            secondary: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.card_giftcard_outlined,
                color: Color(0xFF7847D7),
                size: 19,
              ),
            ),
            title: const Text('Подарить 50 баллов UDS'),
            subtitle: const Text(
              'Реальные бонусы участнику за демонстрацию. Покупка в UDS не создаётся.',
            ),
            value: _sendUds,
            onChanged: _busy || _pendingPayment != null
                ? null
                : (value) => setState(() => _sendUds = value),
          ),
        ),
      FilledButton(
        onPressed: _busy || _selected == null ? null : () => _perform(_pay),
        child: Text(
          _pendingPayment != null
              ? 'Повторить отправку чека'
              : _otherPayment
              ? 'Записать обычную оплату'
              : 'Оплатить улыбкой',
        ),
      ),
    ],
    subtitle: 'Запишет оплату участнику демо-стенда',
    icon: Icons.credit_card_outlined,
  );

  Widget _participant(AdminDemoUser user, {required bool selected}) {
    final words = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    final initials = words
        .take(2)
        .map((word) => word.characters.first)
        .join()
        .toUpperCase();
    final details = [
      if (user.login case final login? when login.isNotEmpty) login,
      if (user.level case final level?) 'ур. $level',
      if (user.xp case final xp?) '$xp XP',
    ].join(' · ');
    return Container(
      decoration: BoxDecoration(
        color: selected ? _paleGreen : null,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        spacing: 10,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: _background,
            foregroundColor: _ink,
            child: Text(initials, style: const TextStyle(fontSize: 12)),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (details.isNotEmpty)
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
              ],
            ),
          ),
          if (selected) const Icon(Icons.check, color: _green, size: 18),
        ],
      ),
    );
  }

  Widget _error(String message) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFECEC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SelectableText(
        message,
        style: const TextStyle(color: Color(0xFF891D22)),
      ),
    ),
  );

  Widget _signInView(BoxConstraints bounds) {
    final wide = bounds.maxWidth >= 940;
    final mascot = Image.asset(
      'assets/admin-cat.png',
      width: wide ? 405 : 145,
      height: wide ? 535 : 175,
      excludeFromSemantics: true,
    );
    final form = SizedBox(
      width: 480,
      child: _section('', [
        Align(
          alignment: Alignment.centerLeft,
          child: _badge(Icons.lock_outline, size: 52),
        ),
        Text(
          'Вход для команды',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const Text('Доступ только для сотрудников с правами администратора'),
        _field(_email, 'Электронная почта', hint: 'name@company.ru'),
        _field(_password, 'Пароль', password: true),
        if (_message case final message?) _error(message),
        if (_busy) const LinearProgressIndicator(semanticsLabel: 'Вход'),
        FilledButton(
          onPressed: _busy ? null : () => _perform(_signIn),
          child: const Text('Войти'),
        ),
      ], padding: wide ? 40 : 24),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: max(0, bounds.maxHeight - 48)),
        child: Center(
          child: wide
              ? ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Row(
                    spacing: 32,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: mascot,
                        ),
                      ),
                      form,
                    ],
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [mascot, form],
                ),
        ),
      ),
    );
  }

  Widget _managementSection() => _section(
    'Управление',
    [
      AdminManagement(
        api: _api!,
        busy: _busy,
        perform: _perform,
        onUserCreated: (id, name, login) {
          if (!mounted) return;
          _users[id] = (name: name, login: login, level: null, xp: null);
          _loadMetrics();
        },
      ),
    ],
    subtitle: 'Демо-контент и справочники стенда',
    icon: Icons.grid_view_rounded,
  );

  Widget _dashboard() => Stack(
    children: [
      ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 20,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        'Панель демо-стенда',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const Text(
                        'Создавайте демо-контент, следите за метриками и проводите тестовые оплаты',
                        style: TextStyle(color: _muted),
                      ),
                    ],
                  ),
                  if (_busy)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Выполняется запрос',
                    ),
                  if (_message case final message?) _error(message),
                  _managementSection(),
                  LayoutBuilder(
                    builder: (context, bounds) {
                      if (bounds.maxWidth < 850) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 20,
                          children: [_metricsSection(), _paymentSection()],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 20,
                        children: [
                          Expanded(flex: 13, child: _metricsSection()),
                          Expanded(flex: 9, child: _paymentSection()),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      if (_notice case final notice?)
        Positioned(
          top: 8,
          left: 16,
          right: 16,
          child: Center(child: _toast(notice)),
        ),
    ],
  );

  Widget _toast(String notice) {
    final lines = notice.split('\n');
    return Semantics(
      liveRegion: true,
      child: Material(
        color: _ink,
        elevation: 8,
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                const CircleAvatar(
                  radius: 14,
                  backgroundColor: _green,
                  child: Icon(Icons.check, color: Colors.white, size: 17),
                ),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lines.first,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (lines.length > 1)
                        SelectableText(
                          lines.skip(1).join('\n'),
                          style: const TextStyle(
                            color: Color(0xFFCED3DC),
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _notice = null),
                  tooltip: 'Закрыть уведомление',
                  color: Colors.white,
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _api == null
        ? null
        : AppBar(
            titleSpacing: 24,
            title: Image.asset(
              'assets/sbersmile-wordmark.png',
              height: 44,
              fit: BoxFit.contain,
              semanticLabel: 'СберУлыбка',
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 24),
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _perform(_signOut),
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text('Выйти'),
                ),
              ),
            ],
          ),
    body: _api == null
        ? LayoutBuilder(builder: (_, bounds) => _signInView(bounds))
        : _dashboard(),
  );
}

const _green = Color(0xFF1E9B35);
const _paleGreen = Color(0xFFE0F2E5);
const _background = Color(0xFFEFF1F4);
const _border = Color(0xFFDEE2E8);
const _ink = Color(0xFF202124);
const _muted = Color(0xFF626D7B);

ThemeData _adminTheme() {
  final base = ThemeData(
    fontFamily: AppTheme.fontFamily,
    colorScheme: ColorScheme.fromSeed(seedColor: _green).copyWith(
      primary: _green,
      onPrimary: Colors.white,
      secondaryContainer: _paleGreen,
      onSecondaryContainer: const Color(0xFF087523),
      surface: Colors.white,
      onSurface: _ink,
      onSurfaceVariant: _muted,
      outline: _border,
    ),
    scaffoldBackgroundColor: _background,
  );
  OutlineInputBorder outline(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color),
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: const TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 72,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      shadowColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _background,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: outline(_border),
      enabledBorder: outline(_border),
      focusedBorder: outline(_green),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 42),
        side: const BorderSide(color: _border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
  );
}

Widget _badge(IconData icon, {double size = 40}) => Container(
  width: size,
  height: size,
  decoration: BoxDecoration(
    color: _paleGreen,
    borderRadius: BorderRadius.circular(12),
  ),
  child: Icon(icon, size: 21, color: _green),
);

Widget _heading(String title, {String? subtitle, IconData? icon}) => Row(
  mainAxisSize: MainAxisSize.min,
  spacing: 12,
  children: [
    if (icon != null) _badge(icon),
    Flexible(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          if (subtitle != null)
            Text(subtitle, style: const TextStyle(color: _muted, fontSize: 13)),
        ],
      ),
    ),
  ],
);
