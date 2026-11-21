import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/planner_providers.dart';

class GuestMigrationScreen extends ConsumerWidget {
  const GuestMigrationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final firebaseUser = ref.watch(firebaseUserProvider).asData?.value;
    final prefs = ref.watch(userPreferencesProvider).asData?.value;
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const [];
    final tasks = ref.watch(tasksProvider).asData?.value ?? const [];
    final events = ref.watch(academicEventsProvider).asData?.value ?? const [];
    final notes = ref.watch(notesProvider).asData?.value ?? const [];
    final email = firebaseUser?.email ?? prefs?.accountEmail ?? 'your account';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Signed in as $email',
                  style: theme.textTheme.labelMedium?.copyWith(color: colors.primary),
                ),
                const SizedBox(height: 6),
                Text(
                  'Bring guest work into your account?',
                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your local planner on this device stays safe and works offline anytime.',
                  style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.smartphone),
                    title: const Text('Local planner on this device'),
                    subtitle: Text(
                      '${subjects.length} subjects · ${tasks.length} tasks · ${events.length} events · ${notes.length} notes',
                    ),
                    trailing: const Chip(label: Text('Offline-Ready')),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  color: colors.primaryContainer,
                  child: ListTile(
                    leading: Icon(Icons.verified_user_outlined, color: colors.primary),
                    title: Text(email),
                    subtitle: const Text('Connected with Firebase Authentication'),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Local planner linked to your account.')),
                    );
                    context.go('/home');
                  },
                  child: const Text('Continue to planner'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}