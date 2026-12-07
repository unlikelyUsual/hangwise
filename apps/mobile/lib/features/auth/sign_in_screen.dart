import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hangwise/demo/personas.dart';
import 'package:hangwise/state/providers.dart';

/// Looks like a normal login: an email field and Continue.
///
/// There is no email backend yet, so Continue says so instead of pretending to
/// sign in. Testers sign in as admin and pick a fictional persona on the admin
/// screen, which sends the development headers the API expects.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _continue() {
    final value = _email.text.trim();
    setState(() {
      _message = value.contains('@') && value.contains('.')
          ? 'Email sign-in is not set up yet, so no code was sent. Sign in as admin to pick a fictional person.'
          : 'Enter a valid email address.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 16),
                Text('Sign in to Hangwise', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                const Text('Public dates, on your terms. Sign in to see companions, bookings, and messages.'),
                const SizedBox(height: 24),
                TextField(
                  key: const Key('sign-in-email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _continue(),
                  decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('sign-in-continue'),
                  onPressed: _continue,
                  child: const Text('Continue'),
                ),
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Text(_message!, key: const Key('sign-in-message'), style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 28),
                OutlinedButton(
                  key: const Key('sign-in-admin'),
                  onPressed: () => ref.read(personaProvider.notifier).select(DemoPersona.admin),
                  child: const Text('Sign in as admin (act as any user)'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
