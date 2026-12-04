import 'package:material_ui/material_ui.dart';

import '../core/challenge_icons.dart';
import '../core/http_game_service.dart';

class AdminManagement extends StatelessWidget {
  const AdminManagement({
    super.key,
    required this.api,
    required this.busy,
    required this.perform,
    required this.onUserCreated,
  });

  final HttpGameService api;
  final bool busy;
  final Future<void> Function(Future<String> Function()) perform;
  final void Function(String id, String name, String login) onUserCreated;

  Future<void> _createUser(BuildContext context) => perform(() async {
    final cities = await api.getAdminCities();
    if (!context.mounted) return '';
    final fields = await _form(
      context,
      'Создать демо-пользователя',
      (context, values) => [
        _pair(
          context,
          _text(
            values,
            'username',
            'Имя пользователя',
            maxLength: 50,
            minLength: 2,
          ),
          _choice(values, 'city', 'Город', {
            for (final city in cities) city: city,
          }),
        ),
        _text(
          values,
          'external_id',
          'Логин (external_id)',
          maxLength: 64,
          helper: 'Используйте латинские буквы, цифры или email.',
          validate: (value) =>
              RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9._@+-]*$').hasMatch(value)
              ? null
              : 'Используйте латинские буквы, цифры или email.',
        ),
        _text(
          values,
          'password',
          'Пароль',
          password: true,
          minLength: 8,
          maxLength: 256,
        ),
        _text(
          values,
          'ref_code',
          'Рефкод пригласившего (необязательно)',
          maxLength: 16,
          hint: 'Например, ANNA-7Q2X',
        ),
      ],
    );
    if (fields == null) return '';
    final user = await api.createDemoUser(fields);
    onUserCreated(user.id, user.name, fields['external_id']!.toLowerCase());
    return 'Демо-пользователь «${user.name}» создан\nЕго рефкод: ${user.referralCode ?? '—'}';
  });

  Future<void> _createAchievement(BuildContext context) => perform(() async {
    final fields = await _form(
      context,
      'Создать достижение',
      (context, values) => [
        _text(
          values,
          'name',
          'Название',
          maxLength: 100,
          minLength: 1,
          hint: 'Например, «Десять улыбок»',
        ),
        _text(
          values,
          'code',
          'Уникальный код',
          maxLength: 64,
          minLength: 1,
          hint: 'ten_smiles',
          helper: 'Латиница, цифры, дефис и _',
        ),
        _text(
          values,
          'description',
          'Описание',
          maxLength: 500,
          lines: 3,
          hint: 'Коротко: что нужно сделать участнику',
        ),
        _choice(values, 'category', 'Условие', const {
          'payment': 'Оплаты улыбкой',
          'streak': 'Дни серии оплат',
        }, initial: 'payment'),
        _pair(
          context,
          _number(
            values,
            'target_count',
            'Цель',
            initial: 1,
            min: 1,
            max: 10000,
          ),
          _number(
            values,
            'xp_reward',
            'Награда XP',
            initial: 50,
            min: 0,
            max: 1000,
          ),
        ),
      ],
    );
    if (fields == null) return '';
    await api.createAdminAchievement({
      ...fields,
      'target_count': int.parse(fields['target_count']!),
      'xp_reward': int.parse(fields['xp_reward']!),
    });
    return 'Достижение «${fields['name']}» создано\nУчастники увидят его в каталоге достижений';
  });

  Future<void> _createChallenge(BuildContext context) => perform(() async {
    final goal = ValueNotifier((payments: '2', days: '7'));
    final fields = await _form(
      context,
      'Создать челлендж',
      (context, values) => [
        _text(
          values,
          'title',
          'Название',
          initial: 'Две оплаты улыбкой',
          maxLength: 100,
          minLength: 1,
        ),
        _text(
          values,
          'description',
          'Описание',
          maxLength: 500,
          lines: 3,
          hint: 'Что нужно сделать участнику',
        ),
        _pair(
          context,
          _choice(values, 'icon', 'Иконка', {
            for (final entry in challengeIcons.entries)
              entry.key: entry.value.$1,
          }, initial: 'calendar'),
          _choice(
            values,
            'icon_color',
            'Цвет иконки',
            {
              for (final entry in challengeIconColors.entries)
                entry.key: entry.value.$1,
            },
            initial: 'blue',
            swatches: {
              for (final entry in challengeIconColors.entries)
                entry.key: entry.value.$2,
            },
          ),
        ),
        _pair(
          context,
          _number(
            values,
            'payment_target',
            'Число оплат',
            initial: 2,
            min: 1,
            max: 100,
            onChanged: (value) =>
                goal.value = (payments: value, days: goal.value.days),
          ),
          _number(
            values,
            'days',
            'Срок в днях',
            initial: 7,
            min: 1,
            max: 90,
            onChanged: (value) =>
                goal.value = (payments: goal.value.payments, days: value),
          ),
        ),
        _pair(
          context,
          _number(
            values,
            'xp_reward',
            'Награда XP',
            initial: 25,
            min: 0,
            max: 1000,
          ),
          _text(
            values,
            'reward_title',
            'Название награды',
            initial: 'Демо-промокод',
            maxLength: 100,
            minLength: 1,
          ),
        ),
        ValueListenableBuilder(
          valueListenable: goal,
          builder: (context, goal, _) => Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF0EAFB),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'Оплат улыбкой — ${int.tryParse(goal.payments) ?? '—'}. Срок — ${int.tryParse(goal.days) ?? '—'} дн.',
            ),
          ),
        ),
      ],
    ).whenComplete(goal.dispose);
    if (fields == null) return '';
    final target = int.parse(fields['payment_target']!);
    final description = fields['description']!;
    await api.publishDemoChallenge({
      'title': fields['title'],
      'icon': fields['icon'],
      'icon_color': fields['icon_color'],
      'description': description.isEmpty
          ? 'Цель челленджа — $target оплат улыбкой.'
          : description,
      'payment_target': target,
      'reward_title': fields['reward_title'],
      'xp_reward': int.parse(fields['xp_reward']!),
      'expires_at': DateTime.now()
          .toUtc()
          .add(Duration(days: int.parse(fields['days']!)))
          .toIso8601String(),
    });
    return 'Челлендж «${fields['title']}» опубликован\nОн уже доступен во вкладке «Доступные»';
  });

  void _showTeams(BuildContext context) => _showList(
    context,
    'Команды',
    api.getAdminTeams(),
    'Команды появятся после регистрации по рефкоду.',
    (context, team, _) => ExpansionTile(
      title: Text(team.creator.name),
      subtitle: Text('Приглашённых: ${team.members.length}'),
      children: [
        if (team.creator.referralCode case final code?)
          ListTile(title: SelectableText('Рефкод: $code')),
        for (final member in team.members)
          ListTile(
            title: Text(member.name),
            subtitle: member.city.isEmpty ? null : Text(member.city),
          ),
      ],
    ),
  );

  void _showRatings(BuildContext context) => _showList(
    context,
    'Рейтинг городов по сумме XP',
    api.getAdminCityRatings(),
    'В рейтинге пока нет участников.',
    (context, rating, index) {
      final city = rating.city == '—' ? 'Без города' : rating.city;
      return ListTile(
        title: Text('${index + 1}. $city'),
        subtitle: Text(
          '${rating.users} участников · средний уровень ${rating.avgLevel.toStringAsFixed(1)}'
          '\nСредний XP: ${rating.avgXp.toStringAsFixed(0)} · стрик до ${rating.maxStreak} дн.',
        ),
        trailing: Text('${rating.totalXp} XP'),
        onTap: () => _showList(
          context,
          '$city · топ-50 по XP',
          api.getAdminCityLeaders(rating.city),
          'В этом городе пока нет участников.',
          (context, leader, index) => ListTile(
            title: Text('${index + 1}. ${leader.name}'),
            subtitle: Text(
              'Уровень ${leader.level} · стрик до ${leader.maxStreak} дн.',
            ),
            trailing: Text('${leader.xp} XP'),
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final columns = bounds.maxWidth >= 1000
          ? 5
          : bounds.maxWidth >= 520
          ? 2
          : 1;
      final width = (bounds.maxWidth - 12 * (columns - 1)) / columns;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final (label, action) in <(String, VoidCallback)>[
            ('Создать демо-пользователя', () => _createUser(context)),
            ('Создать достижение', () => _createAchievement(context)),
            ('Создать челлендж', () => _createChallenge(context)),
            ('Команды', () => _showTeams(context)),
            ('Рейтинги по городам', () => _showRatings(context)),
          ])
            SizedBox(
              width: width,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  shape: const StadiumBorder(),
                ),
                onPressed: busy ? null : action,
                child: Text(label, textAlign: TextAlign.center),
              ),
            ),
        ],
      );
    },
  );
}

Widget _pair(BuildContext context, Widget first, Widget second) {
  if (MediaQuery.sizeOf(context).width < 480) {
    return Column(spacing: 16, children: [first, second]);
  }
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 16,
    children: [
      Expanded(child: first),
      Expanded(child: second),
    ],
  );
}

Future<Map<String, String>?> _form(
  BuildContext context,
  String title,
  List<Widget> Function(BuildContext, Map<String, String>) fields,
) {
  final key = GlobalKey<FormState>();
  final values = <String, String>{};
  return showDialog<Map<String, String>>(
    context: context,
    builder: (context) => AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      titlePadding: const EdgeInsets.fromLTRB(32, 24, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(32, 8, 32, 16),
      actionsPadding: const EdgeInsets.fromLTRB(32, 4, 32, 24),
      title: Row(
        spacing: 8,
        children: [
          Expanded(child: Text(title)),
          IconButton.filledTonal(
            onPressed: () => Navigator.pop(context),
            tooltip: 'Закрыть',
            icon: const Icon(Icons.close, size: 18),
          ),
        ],
      ),
      scrollable: true,
      content: SizedBox(
        width: 496,
        child: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: fields(context, values),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () {
            final form = key.currentState!;
            if (!form.validate()) return;
            form.save();
            Navigator.pop(context, values);
          },
          child: const Text('Создать'),
        ),
      ],
    ),
  );
}

TextFormField _text(
  Map<String, String> values,
  String key,
  String label, {
  String? initial,
  int? maxLength,
  int minLength = 0,
  bool password = false,
  bool numeric = false,
  int lines = 1,
  String? hint,
  String? helper,
  ValueChanged<String>? onChanged,
  String? Function(String)? validate,
}) => TextFormField(
  initialValue: initial,
  maxLength: maxLength,
  maxLines: lines,
  obscureText: password,
  autocorrect: !password,
  enableSuggestions: !password,
  keyboardType: numeric ? TextInputType.number : TextInputType.text,
  decoration: InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: helper,
    alignLabelWithHint: lines > 1,
  ),
  validator: (raw) {
    final value = password ? raw ?? '' : (raw ?? '').trim();
    if (value.runes.length < minLength) return 'Минимум $minLength символов.';
    return validate?.call(value);
  },
  onSaved: (raw) => values[key] = password ? raw ?? '' : (raw ?? '').trim(),
  onChanged: onChanged,
);

TextFormField _number(
  Map<String, String> values,
  String key,
  String label, {
  required int initial,
  required int min,
  required int max,
  ValueChanged<String>? onChanged,
}) => _text(
  values,
  key,
  label,
  initial: '$initial',
  numeric: true,
  onChanged: onChanged,
  validate: (value) {
    final number = int.tryParse(value);
    return number == null || number < min || number > max
        ? 'Введите целое число от $min до $max.'
        : null;
  },
);

DropdownButtonFormField<String> _choice(
  Map<String, String> values,
  String key,
  String label,
  Map<String, String> choices, {
  String? initial,
  Map<String, Color> swatches = const {},
}) => DropdownButtonFormField<String>(
  initialValue: initial,
  isExpanded: true,
  decoration: InputDecoration(labelText: label),
  items: [
    for (final entry in choices.entries)
      DropdownMenuItem(
        value: entry.key,
        child: Row(
          children: [
            if (swatches[entry.key] case final color?) ...[
              Icon(Icons.circle, size: 16, color: color),
              const SizedBox(width: 8),
            ],
            Text(entry.value),
          ],
        ),
      ),
  ],
  onChanged: choices.isEmpty ? null : (_) {},
  validator: (value) => value == null ? 'Выберите значение.' : null,
  onSaved: (value) => values[key] = value!,
);

void _showList<T>(
  BuildContext context,
  String title,
  Future<List<T>> future,
  String emptyMessage,
  Widget Function(BuildContext, T, int) row,
) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 520,
        height: 360,
        child: FutureBuilder<List<T>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data;
            if (data == null) return const Text('Не удалось загрузить список.');
            if (data.isEmpty) return Text(emptyMessage);
            return ListView.builder(
              itemCount: data.length,
              itemBuilder: (context, index) => row(context, data[index], index),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Закрыть'),
        ),
      ],
    ),
  );
}
