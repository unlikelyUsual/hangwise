import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hangwise/state/providers.dart';

/// Shown only while an admin is acting as another user.
class ActingAsBanner extends ConsumerWidget {
  const ActingAsBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admin = ref.watch(adminSessionProvider);
    final persona = ref.watch(personaProvider);
    if (admin == null || persona == null || persona.id == admin.id) {
      return const SizedBox.shrink();
    }
    return Material(
      color: const Color(0xFFFFF3CD),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Admin acting as ${persona.label} (${persona.role})',
                style: const TextStyle(fontSize: 12),
              ),
            ),
            TextButton(
              key: const Key('back-to-admin'),
              onPressed: () {
                ref.read(personaProvider.notifier).select(admin);
                context.go('/admin');
              },
              child: const Text('Back to admin'),
            ),
          ],
        ),
      ),
    );
  }
}
