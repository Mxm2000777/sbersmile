import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/models.dart';

const rewardPurple = Color(0xFF8757FF);
const rewardLavender = Color(0xFFF0EAFF);
const rewardMint = Color(0xFFE2F3E7);
const rewardGreen = Color(0xFF087D26);
const rewardGrey = Color(0xFFEFF1F4);

class RewardIcon extends StatelessWidget {
  const RewardIcon(this.name, {super.key, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: SvgPicture.asset('assets/rewards/$name.svg'),
  );
}

class RewardLogo extends StatelessWidget {
  const RewardLogo(this.reward, {super.key});

  final Reward reward;

  static const _logos = {
    'okko',
    'drinkit',
    'samokat',
    'zvuk',
    'taxi',
    'health',
  };

  @override
  Widget build(BuildContext context) {
    final logo = reward.logo;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14.4),
      child: SizedBox.square(
        dimension: 48,
        child: _logos.contains(logo)
            ? DecoratedBox(
                decoration: BoxDecoration(
                  gradient: logo == 'zvuk'
                      ? const LinearGradient(
                          colors: [Color(0xFF1F1F22), Color(0xFF4A4A55)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        )
                      : null,
                ),
                child: Transform.scale(
                  scale: logo == 'taxi' ? 1.3592 : 1,
                  child: Image.asset(
                    'assets/rewards/$logo.png',
                    fit: BoxFit.cover,
                  ),
                ),
              )
            : ColoredBox(
                color: rewardLavender,
                child: Center(
                  child: Text(
                    reward.emoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
      ),
    );
  }
}

class RewardPanel extends StatelessWidget {
  const RewardPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class RewardAction extends StatelessWidget {
  const RewardAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.secondary = false,
  });

  final String label;
  final String icon;
  final VoidCallback? onPressed;
  final bool secondary;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    icon: RewardIcon(icon, size: 20),
    label: Text(label, textAlign: TextAlign.center),
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      visualDensity: VisualDensity.standard,
      backgroundColor: secondary
          ? const Color(0xFFC5E0CF)
          : HomeColors.sberGreen,
      foregroundColor: secondary ? rewardGreen : Colors.white,
      textStyle: Theme.of(context).textTheme.labelLarge
          ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

String rewardDate(DateTime date, {bool short = false, bool year = true}) {
  const months = [
    'января',
    'февраля',
    'марта',
    'апреля',
    'мая',
    'июня',
    'июля',
    'августа',
    'сентября',
    'октября',
    'ноября',
    'декабря',
  ];
  const shortMonths = [
    'янв',
    'фев',
    'мар',
    'апр',
    'мая',
    'июн',
    'июл',
    'авг',
    'сен',
    'окт',
    'ноя',
    'дек',
  ];
  final local = date.toLocal();
  final month = (short ? shortMonths : months)[local.month - 1];
  return '${local.day} $month${!short && year ? ' ${local.year}' : ''}';
}

String rewardStatusLabel(RewardStatus status) => switch (status) {
  RewardStatus.available => 'Доступна',
  RewardStatus.locked => 'Скоро откроется',
  RewardStatus.active => 'Активна',
  RewardStatus.used => 'Использована',
  RewardStatus.expired => 'Истекла',
};
