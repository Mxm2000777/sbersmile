import 'package:material_ui/material_ui.dart';

class ProfilePinPage extends StatefulWidget {
  const ProfilePinPage({
    super.key,
    required this.name,
    required this.submit,
    this.setup = false,
  });

  final String name;
  final bool setup;
  final Future<String?> Function(String) submit;

  @override
  State<ProfilePinPage> createState() => _ProfilePinPageState();
}

class _ProfilePinPageState extends State<ProfilePinPage> {
  static const letters = [
    '',
    '',
    'а б в г',
    'д е ж з',
    'и й к л',
    'м н о п',
    'р с т у',
    'ф х ц ч',
    'ш щ ъ ы',
    'ь э ю я',
  ];
  String digits = '';
  String? first;
  String? error;
  bool busy = false;

  Future<void> enter(String digit) async {
    if (busy) return;
    setState(() {
      digits += digit;
      error = null;
    });
    if (digits.length < 5) return;
    if (widget.setup && first == null) {
      setState(() {
        first = digits;
        digits = '';
      });
      return;
    }
    if (widget.setup && first != digits) {
      setState(() {
        error = 'Коды различаются. Задайте код заново.';
        first = null;
        digits = '';
      });
      return;
    }
    setState(() => busy = true);
    String? message;
    try {
      message = await widget.submit(digits);
    } catch (_) {
      message = 'Не удалось открыть защищённое хранилище.';
    }
    if (!mounted) return;
    if (message == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        error = message;
        digits = '';
        busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF097222),
            Color(0xFF239D45),
            Color(0xFF26ABAC),
            Color(0xFF237DB5),
          ],
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) => SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 420,
                  minHeight: bounds.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Image.asset(
                            'assets/sbersmile-wordmark.png',
                            width: 128,
                          ),
                          const SizedBox(height: 18),
                          Text(
                            widget.setup
                                ? 'PIN-код профиля'
                                : 'Добрый день,\n${widget.name}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.setup
                                ? (first == null
                                      ? 'Придумайте код из 5 цифр'
                                      : 'Повторите PIN-код')
                                : 'Введите PIN-код',
                            style: const TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 12),
                          Semantics(
                            label: 'Введено ${digits.length} из 5 цифр',
                            child: Row(
                              spacing: 4,
                              children: [
                                for (var i = 0; i < 5; i++)
                                  Container(
                                    width: 40,
                                    height: 44,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: Colors.white24,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: i < digits.length
                                        ? const Icon(
                                            Icons.circle,
                                            size: 10,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                              ],
                            ),
                          ),
                          if (error != null)
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                error!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 32),
                        child: Column(
                          spacing: 8,
                          children: [
                            for (final row in const [
                              ['1', '2', '3'],
                              ['4', '5', '6'],
                              ['7', '8', '9'],
                              ['back', '0', 'delete'],
                            ])
                              Row(
                                spacing: 8,
                                children: [
                                  for (final key in row)
                                    Expanded(
                                      child: SizedBox(
                                        height: 64,
                                        child: key == 'delete'
                                            ? IconButton(
                                                tooltip: 'Удалить цифру',
                                                color: Colors.white,
                                                onPressed:
                                                    busy || digits.isEmpty
                                                    ? null
                                                    : () => setState(
                                                        () => digits = digits
                                                            .substring(
                                                              0,
                                                              digits.length - 1,
                                                            ),
                                                      ),
                                                icon: const Icon(
                                                  Icons.backspace_outlined,
                                                ),
                                              )
                                            : key == 'back'
                                            ? TextButton(
                                                onPressed: busy
                                                    ? null
                                                    : () => Navigator.pop(
                                                        context,
                                                        false,
                                                      ),
                                                child: Text(
                                                  widget.setup
                                                      ? 'Отмена'
                                                      : 'Не могу войти',
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              )
                                            : FilledButton(
                                                style: FilledButton.styleFrom(
                                                  backgroundColor:
                                                      Colors.white24,
                                                  foregroundColor: Colors.white,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          16,
                                                        ),
                                                    side: const BorderSide(
                                                      color: Colors.white38,
                                                    ),
                                                  ),
                                                ),
                                                onPressed: busy
                                                    ? null
                                                    : () => enter(key),
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        key,
                                                        style: const TextStyle(
                                                          fontSize: 28,
                                                          height: 1.1,
                                                        ),
                                                      ),
                                                      if (letters[int.parse(
                                                            key,
                                                          )]
                                                          .isNotEmpty)
                                                        ExcludeSemantics(
                                                          child: Text(
                                                            letters[int.parse(
                                                              key,
                                                            )],
                                                            style:
                                                                const TextStyle(
                                                                  fontSize: 10,
                                                                ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
