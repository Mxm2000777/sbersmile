import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

const _background = Color(0xFFEFF1F4);
const _border = Color(0xFFDEE2E8);
const _muted = Color(0xFF626D7B);

class SignInOptions extends StatelessWidget {
  const SignInOptions({
    super.key,
    required this.onCard,
    required this.onLogin,
    required this.onRegister,
  });

  final VoidCallback onCard;
  final VoidCallback onLogin;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) => SignInLayout(
    title: 'Вход в Сберсмайл',
    description: 'Выберите способ входа или создайте аккаунт.',
    icon: Icons.lock_outline,
    children: [
      FilledButton(onPressed: onLogin, child: const Text('Войти по логину')),
      OutlinedButton.icon(
        onPressed: onCard,
        icon: const Icon(Icons.credit_card_outlined, size: 19),
        label: const Text('Войти по номеру карты'),
      ),
      TextButton(onPressed: onRegister, child: const Text('Создать аккаунт')),
    ],
  );
}

class SignInLayout extends StatelessWidget {
  const SignInLayout({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.children,
    this.onBack,
    this.showBack = false,
  });

  final String title;
  final String description;
  final IconData icon;
  final List<Widget> children;
  final VoidCallback? onBack;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    OutlineInputBorder outline(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );

    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: HomeColors.sberGreen,
          onPrimary: Colors.white,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _background,
          border: outline(_border),
          enabledBorder: outline(_border),
          focusedBorder: outline(HomeColors.sberGreen),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 16,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 48),
            side: const BorderSide(color: _border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, bounds) {
              final wide = bounds.maxWidth >= 900;
              final card = SizedBox(
                width: 480,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(wide ? 40 : 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F2E5),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                icon,
                                size: 23,
                                color: HomeColors.sberGreen,
                              ),
                            ),
                            if (showBack)
                              IconButton(
                                onPressed: onBack,
                                tooltip: 'Назад',
                                icon: const Icon(Icons.arrow_back_rounded),
                              ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 28,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              description,
                              style: const TextStyle(color: _muted),
                            ),
                          ],
                        ),
                        ...children,
                      ],
                    ),
                  ),
                ),
              );
              final mascot = Image.asset(
                'assets/admin-cat.png',
                height: wide ? 480 : (bounds.maxHeight >= 700 ? 164 : 112),
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              );
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (bounds.maxHeight - 40)
                        .clamp(0, double.infinity)
                        .toDouble(),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1050),
                      child: wide
                          ? Row(
                              spacing: 24,
                              children: [
                                Expanded(child: mascot),
                                card,
                              ],
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 8,
                              children: [
                                if (bounds.maxHeight >= 540) mascot,
                                card,
                              ],
                            ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
