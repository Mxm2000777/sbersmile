import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_service.dart';
import '../core/http_game_service.dart';

class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key});

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  final _input = TextEditingController();
  final _messages = <({String role, String content})>[];
  late Future<bool> _available = _checkAvailability();
  bool _sending = false;
  String? _error;

  Future<bool> _checkAvailability() async {
    final service = GameService.instance;
    return service is HttpGameService && await service.isAssistantEnabled();
  }

  Future<void> _send() async {
    final service = GameService.instance;
    final text = _input.text.trim();
    if (_sending || text.isEmpty || service is! HttpGameService) return;
    if (text.runes.length > 700) {
      setState(() => _error = 'Сократите сообщение до 700 символов.');
      return;
    }

    setState(() {
      _error = null;
      _sending = true;
      _input.clear();
      _messages.add((role: 'user', content: text));
    });
    final start = _messages.length > 5 ? _messages.length - 5 : 0;
    try {
      final reply = await service.askAssistant([
        for (final message in _messages.skip(start))
          {'role': message.role, 'content': message.content},
      ]);
      if (!mounted) return;
      setState(() {
        _messages.add((role: 'assistant', content: reply));
        _sending = false;
      });
    } on GameApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.removeLast();
        _input.text = text;
        _sending = false;
        _error = switch ((error.failure, error.statusCode)) {
          (_, 429) => 'Слишком много сообщений. Попробуйте через минуту.',
          (_, 503) => 'GigaChat пока не подключён.',
          (GameApiFailure.timeout, _) ||
          (_, 504) => 'GigaChat долго отвечает. Попробуйте ещё раз.',
          _ => 'Не удалось получить ответ. Попробуйте ещё раз.',
        };
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: Scaffold(
      backgroundColor: HomeColors.designBackground,
      appBar: AppBar(
        title: const Text('GigaChat'),
        leading: IconButton(
          tooltip: 'Назад',
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.home),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: FutureBuilder<bool>(
          future: _available,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Не удалось открыть GigaChat'),
                    TextButton(
                      onPressed: () =>
                          setState(() => _available = _checkAvailability()),
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              );
            }
            if (snapshot.data != true) {
              return const Center(child: Text('GigaChat пока не подключён'));
            }
            return _chat();
          },
        ),
      ),
    ),
  );

  Widget _chat() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Text(
          'Сообщения отправляются в GigaChat. '
          'Не вводите личные и платёжные данные.',
        ),
      ),
      Expanded(
        child: _messages.isEmpty
            ? const Center(child: Text('Спросите, например, что такое стрик'))
            : ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[_messages.length - index - 1];
                  final isUser = message.role == 'user';
                  final colors = Theme.of(context).colorScheme;
                  return Align(
                    alignment: isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 450),
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isUser ? colors.primaryContainer : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: SelectableText(message.content),
                    ),
                  );
                },
              ),
      ),
      if (_sending)
        const LinearProgressIndicator(semanticsLabel: 'GigaChat отвечает'),
      if (_error case final error?)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Semantics(liveRegion: true, child: Text(error)),
        ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _input,
                enabled: !_sending,
                maxLength: 700,
                minLines: 1,
                maxLines: 3,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: const InputDecoration(labelText: 'Сообщение'),
              ),
            ),
            IconButton(
              tooltip: 'Отправить',
              onPressed: _sending ? null : _send,
              icon: const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    ],
  );
}
