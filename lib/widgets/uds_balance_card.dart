import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/http_game_service.dart';

class UdsBalanceCard extends StatefulWidget {
  const UdsBalanceCard({super.key, required this.api, this.profile = false});
  final HttpGameService api;
  final bool profile;

  @override
  State<UdsBalanceCard> createState() => _UdsBalanceCardState();
}

class _UdsBalanceCardState extends State<UdsBalanceCard> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _result;
  bool _linked = false;

  @override
  void initState() {
    super.initState();
    if (widget.profile) _load();
  }

  Future<void> _load() async {
    _busy = true;
    try {
      _linked = await widget.api.hasUdsLink();
    } on GameApiException {
      _result = 'Не удалось проверить привязку UDS.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    if (_busy || _code.text.length != 6) return;
    setState(() {
      _busy = true;
      _result = null;
    });
    final code = _code.text;
    _code.clear();
    String message;
    try {
      if (widget.profile) {
        await widget.api.linkUds(code);
        _linked = true;
        message = 'Карта привязана';
      } else {
        final (company, points) = await widget.api.udsBalance(code);
        message = '${company.isEmpty ? "UDS" : company} · Баланс: $points';
      }
    } on GameApiException catch (error) {
      message = switch (error.statusCode) {
        409 => 'Карта или профиль уже имеют другую привязку.',
        422 => 'Карта не найдена. Проверьте участие в программе и введите свежий код UDS.',
        429 => 'Слишком много попыток. Попробуйте через минуту.',
        _ => 'Не удалось получить баланс UDS. Попробуйте позже.',
      };
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _result = message;
      });
    }
  }

  Future<void> _unlink() async {
    if (_busy || !_linked) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Сбросить привязку UDS?'),
        content: const Text(
          'Чтобы снова получать начисления на карту, введите свежий код UDS.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Сбросить'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    setState(() {
      _busy = true;
      _result = null;
    });
    try {
      await widget.api.unlinkUds();
      if (!mounted) return;
      _code.clear();
      setState(() {
        _linked = false;
        _result = 'Привязка сброшена. Введите свежий код UDS.';
      });
    } on GameApiException {
      if (mounted) {
        setState(() {
          _result = 'Не удалось сбросить привязку UDS. Попробуйте ещё раз.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Карта партнёра UDS',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (_linked) ...[
            const Text('Карта UDS привязана к профилю'),
            TextButton(
              onPressed: _busy ? null : _unlink,
              child: Text(_busy ? 'Сбрасываем…' : 'Сбросить привязку UDS'),
            ),
          ],
          if (!_linked)
            TextField(
              controller: _code,
              enabled: !_busy,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Код из приложения UDS',
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _lookup(),
            ),
          if (!_linked)
            FilledButton(
              onPressed: !_busy && _code.text.length == 6 ? _lookup : null,
              child: Text(
                _busy
                    ? 'Проверяем…'
                    : widget.profile
                    ? 'Привязать карту для начислений'
                    : 'Проверить баланс',
              ),
            ),
          if (_result case final result?)
            Semantics(liveRegion: true, child: Text(result)),
        ],
      ),
    ),
  );
}
