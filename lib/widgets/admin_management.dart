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
  final void Function(String id, String name) onUserCreated;

  Future<void> _createUser(BuildContext context) => perform(() async {
    final cities = await api.getAdminCities();
    if (!context.mounted) return '';
    final fields = await _form(
      context,
      'Демо-регистрация',
      (values) => [
        _text(
          values,
          'username',
          'Имя пользователя',
          maxLength: 50,
          minLength: 2,
        ),
        _text(
          values,
          'external_id',
          'Логин (external_id)',
          maxLength: 64,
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
        _choice(values, 'city', 'Город', {
          for (final city in cities) city: city,
        }),
        _text(
          values,
          'ref_code',
          'Рефкод пригласившего (необязательно)',
          maxLength: 16,
        ),
      ],
    );
    if (fields == null) return '';
    final user = await api.createDemoUser(fields);
    onUserCreated(user.id, user.name);
    return 'Демо-пользователь «${user.name}» создан. Его рефкод: ${user.referralCode ?? '—'}.';
  });

  Future<void> _createAchievement(BuildContext context) => perform(() async {
    final fields = await _form(
      context,
      'Создать достижение',
      (values) => [
        _text(values, 'name', 'Название', maxLength: 100, minLength: 1),
        _text(values, 'code', 'Уникальный код', maxLength: 64, minLength: 1),
        _text(values, 'description', 'Описание', maxLength: 500),
        _choice(values, 'category', 'Условие', const {
          'payment': 'Оплаты улыбкой',
          'streak': 'Дни серии оплат',
        }),
        _number(values, 'target_count', 'Цель', initial: 1, min: 1, max: 10000),
        _number(
          values,
          'xp_reward',
          'Награда XP',
          initial: 50,
          min: 0,
          max: 1000,
        ),
      ],
    );
    if (fields == null) return '';
    await api.createAdminAchievement({
      ...fields,
      'target_count': int.parse(fields['target_count']!),
      'xp_reward': int.parse(fields['xp_reward']!),
    });
    return 'Достижение «${fields['name']}» создано.';
  });

  Future<void> _createChallenge(BuildContext context) => perform(() async {
    final fields = await _form(
      context,
      'Создать челлендж',
      (values) => [
        _text(
          values,
          'title',
          'Название',
          initial: 'Две оплаты улыбкой',
          maxLength: 100,
          minLength: 1,
        ),
        _text(values, 'description', 'Описание', maxLength: 500),
        _choice(values, 'icon', 'Иконка', {
          for (final entry in challengeIcons.entries) entry.key: entry.value.$1,
        }, initial: 'calendar'),
        _number(
          values,
          'payment_target',
          'Число оплат',
          initial: 2,
          min: 1,
          max: 100,
        ),
        _number(values, 'days', 'Срок в днях', initial: 7, min: 1, max: 90),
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
      ],
    );
    if (fields == null) return '';
    final target = int.parse(fields['payment_target']!);
    final description = fields['description']!;
    await api.publishDemoChallenge({
      'title': fields['title'],
      'icon': fields['icon'],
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
    return 'Челлендж «${fields['title']}» опубликован.';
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
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      OutlinedButton(
        onPressed: busy ? null : () => _createUser(context),
        child: const Text('Создать демо-пользователя'),
      ),
      OutlinedButton(
        onPressed: busy ? null : () => _createAchievement(context),
        child: const Text('Создать достижение'),
      ),
      OutlinedButton(
        onPressed: busy ? null : () => _createChallenge(context),
        child: const Text('Создать челлендж'),
      ),
      TextButton(
        onPressed: busy ? null : () => _showTeams(context),
        child: const Text('Команды'),
      ),
      TextButton(
        onPressed: busy ? null : () => _showRatings(context),
        child: const Text('Рейтинги по городам'),
      ),
    ],
  );
}

Future<Map<String, String>?> _form(
  BuildContext context,
  String title,
  List<Widget> Function(Map<String, String>) fields,
) {
  final key = GlobalKey<FormState>();
  final values = <String, String>{};
  return showDialog<Map<String, String>>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      scrollable: true,
      content: SizedBox(
        width: 440,
        child: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: fields(values),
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
  String? Function(String)? validate,
}) => TextFormField(
  initialValue: initial,
  maxLength: maxLength,
  obscureText: password,
  autocorrect: !password,
  enableSuggestions: !password,
  keyboardType: numeric ? TextInputType.number : TextInputType.text,
  decoration: InputDecoration(labelText: label),
  validator: (raw) {
    final value = password ? raw ?? '' : (raw ?? '').trim();
    if (value.runes.length < minLength) return 'Минимум $minLength символов.';
    return validate?.call(value);
  },
  onSaved: (raw) => values[key] = password ? raw ?? '' : (raw ?? '').trim(),
);

TextFormField _number(
  Map<String, String> values,
  String key,
  String label, {
  required int initial,
  required int min,
  required int max,
}) => _text(
  values,
  key,
  label,
  initial: '$initial',
  numeric: true,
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
}) => DropdownButtonFormField<String>(
  initialValue: initial,
  isExpanded: true,
  decoration: InputDecoration(labelText: label),
  items: [
    for (final entry in choices.entries)
      DropdownMenuItem(value: entry.key, child: Text(entry.value)),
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
