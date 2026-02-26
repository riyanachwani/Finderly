import 'package:finderly/auth/auth_widgets.dart';
import 'package:finderly/state/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ForgotPassword extends StatefulWidget {
  const ForgotPassword({super.key});

  @override
  State<ForgotPassword> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPassword> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    try {
      await context.read<AuthController>().sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) showAuthError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final busy = context.watch<AuthController>().busy;
    if (_sent) {
      return AuthScaffold(
        title: 'Check your inbox',
        subtitle:
            'If an account uses ${_email.text.trim()}, a link to reset the '
            'password is on its way.',
        children: [
          Icon(Icons.mark_email_read_rounded,
              size: 88, color: theme.colorScheme.secondary),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to log in'),
          ),
        ],
      );
    }
    return AuthScaffold(
      title: 'Reset your password',
      subtitle: 'Enter the email you signed up with and we will send a link.',
      children: [
        Form(
          key: _form,
          child: TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            validator: AuthValidators.email,
            onFieldSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.alternate_email_rounded),
            ),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: busy ? null : _submit,
          child: busy
              ? const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5))
              : const Text('Send reset link'),
        ),
      ],
    );
  }
}
