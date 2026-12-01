import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/models.dart';

class StreakCalendar extends StatefulWidget {
  final StreakData streak;

  const StreakCalendar({super.key, required this.streak});

  @override
  State<StreakCalendar> createState() => _StreakCalendarState();
}

class _StreakCalendarState extends State<StreakCalendar> {
  late DateTime _month;
  static const _orange = Color(0xFFFF7528);
  static const _soft = Color(0xFFFFF0E6);
  static const _gold = Color(0xFFFFC318);
  static const _months = [
    'Январь',
    'Февраль',
    'Март',
    'Апрель',
    'Май',
    'Июнь',
    'Июль',
    'Август',
    'Сентябрь',
    'Октябрь',
    'Ноябрь',
    'Декабрь',
  ];

  DateTime get _today => widget.streak.today ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _month = DateTime(_today.year, _today.month);
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final offset = _month.weekday - 1;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final rows = ((offset + days) / 7).ceil();
    final canGoForward = _month.isBefore(DateTime(_today.year, _today.month));
    final canGoBack = _month.isAfter(DateTime(_today.year - 1, _today.month));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_months[_month.month - 1]} ${_month.year}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Предыдущий месяц',
                onPressed: canGoBack
                    ? () => setState(
                        () => _month = DateTime(_month.year, _month.month - 1),
                      )
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                tooltip: 'Следующий месяц',
                onPressed: canGoForward
                    ? () => setState(
                        () => _month = DateTime(_month.year, _month.month + 1),
                      )
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final day in ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'])
                Expanded(
                  child: Text(
                    day,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: day == 'Сб' || day == 'Вс'
                          ? _orange
                          : HomeColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          for (var row = 0; row < rows; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var column = 0; column < 7; column++)
                    Expanded(
                      child: _dayCell(row * 7 + column - offset + 1, days),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _legend('Оплата', _soft),
              _legend('Без оплаты', HomeColors.background),
              _legend('Сегодня', Colors.white, outlined: true),
              _legend('Награда', _gold),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dayCell(int day, int days) {
    if (day < 1 || day > days) return const SizedBox(height: 44);
    final date = DateTime(_month.year, _month.month, day);
    final paid = widget.streak.paymentDates.any((d) => _sameDay(d, date));
    final rewarded = widget.streak.rewardDates.any((d) => _sameDay(d, date));
    final today = _sameDay(date, _today);
    final future = date.isAfter(_today);
    final color = rewarded
        ? Colors.white
        : paid || today
        ? _orange
        : HomeColors.textSecondary;
    return Semantics(
      label:
          '$day ${_months[_month.month - 1]} ${_month.year}'
          '${today ? ", сегодня" : ""}, '
          '${rewarded
              ? "награда, оплата"
              : paid
              ? "оплата"
              : future
              ? "будущий день"
              : "без оплаты"}',
      child: ExcludeSemantics(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            color: rewarded
                ? _gold
                : paid
                ? _soft
                : Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: today ? Border.all(color: _orange, width: 1.5) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (rewarded)
                Icon(Icons.card_giftcard_outlined, size: 13, color: color),
              Text(
                '$day',
                style: TextStyle(
                  fontSize: rewarded ? 12 : 14,
                  color: future ? HomeColors.textMuted : color,
                ),
              ),
              if (paid && !rewarded)
                Container(
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: _orange,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legend(String label, Color color, {bool outlined = false}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: outlined ? Border.all(color: _orange, width: 1.5) : null,
        ),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: const TextStyle(fontSize: 11, color: HomeColors.textSecondary),
      ),
    ],
  );
}
