import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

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
                  const _ProfileIllustration(),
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

class _ProfileIllustration extends StatelessWidget {
  const _ProfileIllustration();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Выбери способ входа',
    image: true,
    child: const SizedBox(
      width: 280,
      height: 254,
      child: Stack(
        children: [
          Positioned(
            left: -55,
            top: -202,
            width: 390,
            height: 874,
            child: Image(
              image: AssetImage('assets/profile-entry.png'),
              excludeFromSemantics: true,
            ),
          ),
        ],
      ),
    ),
  );
}
