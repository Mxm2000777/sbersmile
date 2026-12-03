import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar(
    this.name, {
    super.key,
    this.size = 36,
    this.photo,
    this.gradient,
  });

  final String name;
  final double size;
  final Uint8List? photo;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final fallback = name.trim().isEmpty
        ? Icon(
            Icons.person_outline_rounded,
            color: Colors.white,
            size: size / 2,
          )
        : Text(
            name.trim().characters.first.toUpperCase(),
            style: TextStyle(
              color: Colors.white,
              fontSize: size >= 48 ? 18 : 14,
              fontWeight: FontWeight.w700,
            ),
          );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size == 64 ? 22 : size / 2),
          gradient:
              gradient ??
              const LinearGradient(
                colors: [Color(0xFF129426), Color(0xFF47E4C0)],
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
              ),
        ),
        child: switch (photo) {
          final image? => Image.memory(
            image,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          ),
          null => fallback,
        },
      ),
    );
  }
}

class ProfilePanel extends StatelessWidget {
  const ProfilePanel({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class ProfileButton extends StatelessWidget {
  const ProfileButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(44),
      visualDensity: VisualDensity.standard,
      backgroundColor: HomeColors.sberGreen,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: Theme.of(context).textTheme.labelLarge
          ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
    ),
    child: Text.rich(
      TextSpan(
        text: label,
        children: [
          if (icon case final trailing?) ...[
            const TextSpan(text: '  '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Icon(trailing, color: Colors.white, size: 16),
            ),
          ],
        ],
      ),
      textAlign: TextAlign.center,
    ),
  );
}

String profileCount(int count, String one, String few, String many) {
  final form = switch ((count % 100, count % 10)) {
    (>= 11 && <= 14, _) => many,
    (_, 1) => one,
    (_, >= 2 && <= 4) => few,
    _ => many,
  };
  return '$count $form';
}
