import 'package:material_ui/material_ui.dart';

enum SberCatPose { idle, petting, signIn }

class SberCat extends StatelessWidget {
  const SberCat({
    super.key,
    required this.message,
    this.pose = SberCatPose.idle,
    this.onPet,
  });

  static const pettingDuration = Duration(milliseconds: 5200);

  final String message;
  final SberCatPose pose;
  final VoidCallback? onPet;

  @override
  Widget build(BuildContext context) {
    final asset = switch (pose) {
      SberCatPose.idle => 'assets/cats/idle.webp',
      SberCatPose.petting => 'assets/cats/petting.webp',
      SberCatPose.signIn => 'assets/cats/sign-in.webp',
    };
    final content = SizedBox(
      width: 280,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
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
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              asset,
              height: pose == SberCatPose.signIn ? 206 : 168,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              excludeFromSemantics: true,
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
