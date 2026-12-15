import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/local_session_providers.dart';
import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/user_preferences.dart';
import '../../../domain/services/firebase_auth_service.dart';
import '../../../domain/services/notification_service.dart';

/// Database-backed avatar provider taake HomeScreen aur ProfileScreen dono sync aur persistent rahein.
final profileAvatarProvider = StreamProvider<Uint8List?>((ref) async* {
  final profileId = ref.watch(activeProfileIdProvider);
  final repo = ref.watch(plannerRepositoryProvider);
  yield await repo.getProfileAvatar(profileId);
  await for (final _ in repo.onAvatarChanged) {
    yield await repo.getProfileAvatar(profileId);
  }
});

String profileInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _pickAvatar(
    BuildContext context,
    WidgetRef ref,
    String profileId,
  ) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.image,
      );
      if (files.isEmpty) return;
      final bytes = await files.first.xFile.readAsBytes();
      if (bytes.isNotEmpty) {
        await ref.read(plannerRepositoryProvider).saveProfileAvatar(profileId, bytes);
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load selected image.')),
      );
    }
  }

  Future<void> _showPhotoOptions(
    BuildContext context,
    WidgetRef ref,
    String profileId,
    Uint8List? currentAvatar,
  ) async {
    if (currentAvatar == null) {
      await _pickAvatar(context, ref, profileId);
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose new photo'),
            onTap: () async {
              Navigator.pop(ctx);
              await _pickAvatar(context, ref, profileId);
            },
          ),
          ListTile(
            leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error),
            title: Text(
              'Remove photo',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
            onTap: () async {
              Navigator.pop(ctx);
              await ref.read(plannerRepositoryProvider).saveProfileAvatar(profileId, null);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _editNameDialog(
    BuildContext context,
    WidgetRef ref,
    UserPreferences prefs,
  ) async {
    final controller = TextEditingController(text: prefs.displayName);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your Name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Student Name',
            hintText: 'e.g., Ali Hassan',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      await ref.read(plannerRepositoryProvider).savePreferences(
            prefs.copyWith(displayName: controller.text.trim()),
          );
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profileId = ref.watch(activeProfileIdProvider);
    final firebaseUser = ref.watch(firebaseUserProvider).asData?.value;
    final prefs = ref.watch(userPreferencesProvider).asData?.value ??
        UserPreferences(profileId: profileId);
    final avatarBytes = ref.watch(profileAvatarProvider).asData?.value;
    final repo = ref.read(plannerRepositoryProvider);

    final effectiveName = prefs.displayName.isNotEmpty
        ? prefs.displayName
        : (firebaseUser?.displayName ?? '');
    final initials = profileInitials(effectiveName);
    final signedInEmail = firebaseUser?.email;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                // Interactive Student Identity Card (Persistent Photo + Editable Name + Firebase Status)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _showPhotoOptions(context, ref, profileId, avatarBytes),
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundColor: colors.primaryContainer,
                                foregroundColor: colors.onPrimaryContainer,
                                backgroundImage: avatarBytes != null
                                    ? MemoryImage(avatarBytes)
                                    : null,
                                child: avatarBytes == null
                                    ? (initials.isNotEmpty
                                        ? Text(
                                            initials,
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          )
                                        : const Icon(Icons.person_outline, size: 28))
                                    : null,
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: colors.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: colors.surface,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.camera_alt_outlined,
                                    size: 12,
                                    color: colors.onPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => _editNameDialog(context, ref, prefs),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          effectiveName.isEmpty
                                              ? 'Add your name'
                                              : effectiveName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                        color: colors.primary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                signedInEmail == null
                                    ? 'Guest Mode · Local Storage'
                                    : '$signedInEmail · Signed In',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: signedInEmail != null
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                  fontWeight: signedInEmail != null ? FontWeight.w600 : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (signedInEmail == null)
                          TextButton(
                            onPressed: () => context.push('/auth/signin'),
                            child: const Text('Sign in'),
                          )
                        else
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: const Text('Active', style: TextStyle(fontSize: 12)),
                            backgroundColor: colors.primaryContainer,
                            side: BorderSide.none,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Academic Quick Access
                Text(
                  'Academic Tools',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(Icons.calculate_outlined, color: colors.primary),
                        title: const Text('GPA & Marks Calculator'),
                        subtitle: const Text('HEC 4.0 Scale · Semester GPA, CGPA & Final Target'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/gpa'),
                      ),
                      Divider(height: 1, color: colors.outlineVariant),
                      ListTile(
                        leading: Icon(Icons.menu_book_outlined, color: colors.primary),
                        title: const Text('Subjects & Courses'),
                        subtitle: const Text('Manage courses, codes, and semesters'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/subjects'),
                      ),
                      Divider(height: 1, color: colors.outlineVariant),
                      ListTile(
                        leading: Icon(Icons.view_week_outlined, color: colors.primary),
                        title: const Text('Class Timetable'),
                        subtitle: const Text('Weekly lectures, overlap check & free gaps'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/timetable'),
                      ),
                      Divider(height: 1, color: colors.outlineVariant),
                      ListTile(
                        leading: Icon(Icons.assignment_outlined, color: colors.primary),
                        title: const Text('Assignments, Quizzes & Exams'),
                        subtitle: const Text('Rooms, dates, and syllabus checklists'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/events'),
                      ),
                      Divider(height: 1, color: colors.outlineVariant),
                      ListTile(
                        leading: Icon(Icons.timer_outlined, color: colors.primary),
                        title: const Text('Focus Timer (Pomodoro)'),
                        subtitle: const Text('Classic 25/5, Deep Flow 50/10, Continuous'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/focus'),
                      ),
                      Divider(height: 1, color: colors.outlineVariant),
                      ListTile(
                        leading: Icon(Icons.note_alt_outlined, color: colors.primary),
                        title: const Text('Academic Notes'),
                        subtitle: const Text('Course-linked Markdown & derivation notes'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/notes'),
                      ),
                      Divider(height: 1, color: colors.outlineVariant),
                      ListTile(
                        leading: Icon(Icons.auto_awesome_outlined, color: colors.primary),
                        title: const Text('Study Planner (AI / Local Fallback)'),
                        subtitle: const Text('Generate editable study schedules with consent'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/ai-planner'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Appearance & Goal
                Text(
                  'Preferences',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Theme', style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(value: ThemeMode.system, label: Text('System')),
                            ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                            ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                          ],
                          selected: {prefs.themeMode},
                          onSelectionChanged: (selection) {
                            repo.savePreferences(prefs.copyWith(themeMode: selection.first));
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Daily Focus Goal', style: TextStyle(fontWeight: FontWeight.w600)),
                            Text('${prefs.dailyGoalMinutes} min'),
                          ],
                        ),
                        Slider(
                          value: prefs.dailyGoalMinutes.toDouble().clamp(15, 360),
                          min: 15,
                          max: 360,
                          divisions: 69,
                          label: '${prefs.dailyGoalMinutes} min',
                          onChanged: (v) {
                            repo.savePreferences(prefs.copyWith(dailyGoalMinutes: v.round()));
                          },
                        ),
                        Divider(height: 24, color: colors.outlineVariant),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Class & Deadline Reminders',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Android alerts 10 min before classes & before deadlines',
                          ),
                          value: prefs.notificationsEnabled,
                          onChanged: (enabled) async {
                            if (enabled && NotificationService.isSupported) {
                              await NotificationService.requestPermission();
                            }
                            await repo.savePreferences(
                              prefs.copyWith(notificationsEnabled: enabled),
                            );
                            if (!enabled) {
                              await NotificationService.cancelAll();
                            }
                          },
                        ),
                        if (prefs.notificationsEnabled) ...[
                          ValueListenableBuilder<String>(
                            valueListenable: NotificationService.statusNotifier,
                            builder: (_, status, _) {
                              if (status.isEmpty) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Text(
                                  status,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                            },
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () async {
                                  if (!NotificationService.isSupported) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Smart reminders fire on Android phones (test after installing APK).',
                                          ),
                                        ),
                                      );
                                    }
                                    return;
                                  }
                                  final sent = await NotificationService.showTestNotification();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          sent
                                              ? 'Instant test sent!'
                                              : 'Please allow notification permission in Android settings.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.notifications_active_outlined, size: 18),
                                label: const Text('Instant Test'),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () async {
                                  if (!NotificationService.isSupported) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Scheduled alarm tests run on Android phones.',
                                          ),
                                        ),
                                      );
                                    }
                                    return;
                                  }
                                  final ok = await NotificationService.scheduleTestAlarm(
                                    delaySeconds: 15,
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          ok
                                              ? 'Scheduled for 15s! Switch to WhatsApp or press Home to test.'
                                              : 'Could not schedule alarm. Check notification permission.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.alarm_on_outlined, size: 18),
                                label: const Text('Test 15s Alarm'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Data Governance & Account Actions
                Text(
                  'Data & Account',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(Icons.download_outlined, color: colors.primary),
                        title: const Text('Export & Backup (CSV / JSON)'),
                        subtitle: const Text('Export tasks or restore a versioned JSON backup'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/export'),
                      ),
                      Divider(height: 1, color: colors.outlineVariant),
                      ListTile(
                        leading: Icon(Icons.science_outlined, color: colors.primary),
                        title: const Text('Load Sample Semester Data'),
                        subtitle: const Text('Populate demo courses, tasks, timetable & exam'),
                        onTap: () async {
                          await repo.seedSampleSemester(profileId);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Sample semester data added!')),
                            );
                          }
                        },
                      ),
                      Divider(height: 1, color: colors.outlineVariant),
                      ListTile(
                        leading: Icon(Icons.logout, color: colors.error),
                        title: Text(
                          signedInEmail != null ? 'Sign Out' : 'Return to Entry Screen',
                        ),
                        subtitle: const Text('Keeps all local planner data safely on this device'),
                        onTap: () async {
                          await FirebaseAuthService.signOut();
                          await ref.read(localSessionRepositoryProvider).leaveGuestMode();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}