import 'package:material_ui/material_ui.dart';

class SberCat extends StatelessWidget {
  const SberCat({super.key, required this.message, this.onPet});

  // Add the finished illustration to pubspec.yaml and set its asset path here.
  static const String? _imageAsset = null;

  final String message;
  final VoidCallback? onPet;

  @override
  Widget build(BuildContext context) {
    final asset = _imageAsset;
    final content = SizedBox(
      width: 280,
      height: 240,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          if (asset != null)
            Image.asset(asset, width: 144, height: 188, fit: BoxFit.contain),
          Positioned(
            top: 0,
            left: 0,
            right: 24,
            child: Align(
              alignment: Alignment.centerLeft,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF078D24),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.05,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (onPet == null) return content;
    return Semantics(
      button: true,
      label: 'Погладить СберКота',
      child: InkWell(onTap: onPet, child: content),
    );
  }
}
