import 'package:material_ui/material_ui.dart';

import '../core/models.dart';

/// Account fields and submission state; the page supplies the save operation.
class AccountForm extends StatefulWidget {
  final AccountData? initialAccount;
  final Future<void> Function(String name, String email) onSave;

  const AccountForm({super.key, this.initialAccount, required this.onSave});

  @override
  State<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<AccountForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initialAccount?.name);
  late final _email = TextEditingController(text: widget.initialAccount?.email);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_name.text.trim(), _email.text.trim());
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Не удалось сохранить аккаунт. Попробуйте ещё раз.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Имя',
              hintText: 'Как к вам обращаться',
            ),
            validator: AccountData.validateName,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            readOnly: _saving,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _email,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'name@example.ru',
              errorMaxLines: 3,
            ),
            validator: AccountData.validateEmail,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            readOnly: _saving,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 24),
          if (_error != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
            const SizedBox(height: 16),
          ],
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 12),
                      Flexible(child: Text('Сохраняем…')),
                    ],
                  )
                : Text(
                    widget.initialAccount == null
                        ? 'Создать аккаунт'
                        : 'Сохранить изменения',
                  ),
          ),
        ],
      ),
    ),
  );
}
