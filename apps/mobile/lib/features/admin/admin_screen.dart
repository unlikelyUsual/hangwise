import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hangwise/demo/personas.dart';
import 'package:hangwise/state/providers.dart';

/// Admin tester tools: pick a fictional user and use the app as that user.
/// The API still sees a normal demo user. Nothing here is a real admin console.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admin = ref.watch(adminSessionProvider);
    // The router only opens this for an admin session; render nothing while it redirects.
    if (admin == null) return const SizedBox.shrink();
    final users = DemoPersona.all.where((persona) => persona.role != 'admin');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Act as a user', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Signed in as ${admin.label}. Pick a fictional user to test the app as them. '
          'Use "Back to admin" in the yellow bar to return here.',
        ),
        const SizedBox(height: 16),
        for (final user in users)
          Card(
            child: ListTile(
              key: Key('act-as-${user.label}'),
              title: Text(user.label),
              subtitle: Text('${user.role} · ${user.description}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                ref.read(personaProvider.notifier).select(user);
                context.go('/discover');
              },
            ),
          ),
      ],
    );
  }
}
