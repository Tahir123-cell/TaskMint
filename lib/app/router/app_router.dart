import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/local_session.dart';
import '../../domain/services/firebase_auth_service.dart';
import '../../features/academic_events/screens/academic_events_screen.dart';
import '../../features/ai_planning/screens/ai_planner_screen.dart';
import '../../features/auth/screens/create_account_screen.dart';
import '../../features/auth/screens/email_sign_in_screen.dart';
import '../../features/auth/screens/entry_choices_screen.dart';
import '../../features/auth/screens/guest_migration_screen.dart';
import '../../features/auth/screens/reset_password_screen.dart';
import '../../features/calendar/screens/calendar_screen.dart';
import '../../features/export_backup/screens/export_backup_screen.dart';
import '../../features/focus/screens/focus_timer_screen.dart';
import '../../features/gpa/screens/gpa_calculator_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/notes/screens/notes_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/onboarding/screens/splash_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/progress/screens/progress_screen.dart';
import '../../features/subjects/screens/subjects_screen.dart';
import '../../features/tasks/screens/task_detail_screen.dart';
import '../../features/tasks/screens/tasks_screen.dart';
import '../../features/timetable/screens/timetable_screen.dart';
import '../../shared/widgets/app_shell.dart';
import '../providers/local_session_providers.dart';
import '../providers/planner_providers.dart';

const _splash = '/';
const _onboarding = '/onboarding';
const _entryChoices = '/start';
const _home = '/home';

String? _redirectForSession(AsyncValue<LocalSession> state, String path) {
  final session = state.asData?.value;
  if (session == null) {
    return path == _splash ? null : _splash;
  }
  if (!session.onboardingCompleted) {
    return path == _onboarding ? null : _onboarding;
  }
  if (session.activeGuestProfileId == null) {
    if (path == _entryChoices || path.startsWith('/auth/')) return null;
    return _entryChoices;
  }
  if (path == _splash || path == _onboarding || path == _entryChoices) {
    return _home;
  }
  return null;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final sessionState = ValueNotifier(ref.read(localSessionProvider));
  ref.listen<AsyncValue<LocalSession>>(localSessionProvider, (_, next) {
    sessionState.value = next;
  });

  final router = GoRouter(
    initialLocation: _splash,
    refreshListenable: sessionState,
    redirect: (context, state) => _redirectForSession(sessionState.value, state.uri.path),
    routes: [
      GoRoute(
        path: _splash,
        builder: (context, state) => const _StartupScreen(),
      ),
      GoRoute(
        path: _onboarding,
        builder: (context, state) => const _SessionActionScreen(onboarding: true),
      ),
      GoRoute(
        path: _entryChoices,
        builder: (context, state) => const _SessionActionScreen(onboarding: false),
      ),
      GoRoute(
        path: '/auth/signin',
        builder: (context, state) => const EmailSignInScreen(),
      ),
      GoRoute(
        path: '/auth/signup',
        builder: (context, state) => const CreateAccountScreen(),
      ),
      GoRoute(
        path: '/auth/reset-password',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/auth/guest-migration',
        builder: (context, state) => const GuestMigrationScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: _home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tasks',
                builder: (context, state) => const TasksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/progress',
                builder: (context, state) => const ProgressScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/tasks/:id',
        builder: (context, state) => TaskDetailScreen(taskId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/subjects',
        builder: (context, state) => const SubjectsScreen(),
      ),
      GoRoute(
        path: '/timetable',
        builder: (context, state) => const TimetableScreen(),
      ),
      GoRoute(
        path: '/events',
        builder: (context, state) => const AcademicEventsScreen(),
      ),
      GoRoute(
        path: '/focus',
        builder: (context, state) => FocusTimerScreen(
          initialTaskId: state.uri.queryParameters['taskId'],
          initialSubjectId: state.uri.queryParameters['subjectId'],
          initialMinutes: int.tryParse(state.uri.queryParameters['minutes'] ?? ''),
          plannedSessionId: state.uri.queryParameters['sessionId'],
        ),
      ),
      GoRoute(
        path: '/notes',
        builder: (context, state) => const NotesScreen(),
      ),
      GoRoute(
        path: '/gpa',
        builder: (context, state) => const GpaCalculatorScreen(),
      ),
      GoRoute(
        path: '/ai-planner',
        builder: (context, state) => const AiPlannerScreen(),
      ),
      GoRoute(
        path: '/export',
        builder: (context, state) => const ExportBackupScreen(),
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    sessionState.dispose();
  });
  return router;
});

class _StartupScreen extends ConsumerWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(localSessionProvider);
    if (session.hasError) {
      return SplashScreen.failure(
        onRetry: () => ref.invalidate(appDatabaseProvider),
      );
    }
    return const SplashScreen();
  }
}

class _SessionActionScreen extends ConsumerStatefulWidget {
  const _SessionActionScreen({required this.onboarding});

  final bool onboarding;

  @override
  ConsumerState<_SessionActionScreen> createState() => _SessionActionScreenState();
}

class _SessionActionScreenState extends ConsumerState<_SessionActionScreen> {
  bool _saving = false;
  String? _error;

  Future<void> _continue() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final repository = ref.read(localSessionRepositoryProvider);
      if (widget.onboarding) {
        await repository.completeOnboarding();
      } else {
        await repository.enterGuestMode();
      }
    } catch (_) {
      if (!mounted) return;
      if (widget.onboarding) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save your progress. Please try again.')),
        );
      } else {
        _error = 'Could not open your guest planner. Please try again.';
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _continueWithGoogle() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final cred = await FirebaseAuthService.signInWithGoogle();
      if (cred == null) return; // User canceled Google account picker

      await ref.read(localSessionRepositoryProvider).enterGuestMode();
      final profileId = ref.read(activeProfileIdProvider);
      final repo = ref.read(plannerRepositoryProvider);
      final prefs = await repo.getPreferences(profileId);
      final googleName = (cred.user?.displayName ?? '').trim();

      await repo.savePreferences(prefs.copyWith(
        accountEmail: cred.user?.email,
        displayName: prefs.displayName.isEmpty && googleName.isNotEmpty
            ? googleName
            : prefs.displayName,
      ));

      if (!mounted) return;
      context.go('/auth/guest-migration');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = FirebaseAuthService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onboarding) {
      return AbsorbPointer(
        absorbing: _saving,
        child: OnboardingScreen(onFinished: _continue),
      );
    }
    return EntryChoicesScreen(
      onContinueAsGuest: _continue,
      onContinueWithEmail: () => context.push('/auth/signin'),
      onContinueWithGoogle: _continueWithGoogle,
      isBusy: _saving,
      errorMessage: _error,
    );
  }
}