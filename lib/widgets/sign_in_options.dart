import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import 'sber_cat.dart';

const _background = Color(0xFFEFF1F4);
const _border = Color(0xFFDEE2E8);
const _muted = Color(0xFF626D7B);

class SignInOptions extends StatelessWidget {
  const SignInOptions({
    super.key,
    required this.onCard,
    required this.onLogin,
    this.onBack,
  });

  final VoidCallback onCard;
  final VoidCallback onLogin;
  final VoidCallback? onBack;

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
                  if (onBack != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: 'Назад',
                        icon: const Icon(Icons.chevron_left_rounded),
                        onPressed: onBack,
                      ),
                    ),
                  SizedBox(height: gap),
                  const SberCat(
                    message: 'Выбери способ входа',
                    pose: SberCatPose.signIn,
                  ),
                  SizedBox(height: gap),
                  Row(
                    children: [
                      Expanded(child: _SignInTile(onTap: onCard, byCard: true)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SignInTile(onTap: onLogin, byCard: false),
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
