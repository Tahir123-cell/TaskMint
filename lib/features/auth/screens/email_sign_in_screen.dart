import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/local_session_providers.dart';
import '../../../app/providers/planner_providers.dart';
import '../../../domain/services/firebase_auth_service.dart';

class EmailSignInScreen extends ConsumerStatefulWidget {
  const EmailSignInScreen({super.key});

  @override
  ConsumerState<EmailSignInScreen> createState() => _EmailSignInScreenState();
}

class _EmailSignInScreenState extends ConsumerState<EmailSignInScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (!email.contains('@') || password.length < 6) {
      setState(() {
        _error = 'Enter a valid email and a password of at least 6 characters.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final cred = await FirebaseAuthService.signInWithEmail(
        email: email,
        password: password,
      );
      await ref.read(localSessionRepositoryProvider).enterGuestMode();
      final profileId = ref.read(activeProfileIdProvider);
      final repo = ref.read(plannerRepositoryProvider);
      final prefs = await repo.getPreferences(profileId);
      final firebaseName = (cred.user?.displayName ?? '').trim();

      await repo.savePreferences(prefs.copyWith(
        accountEmail: cred.user?.email ?? email,
        displayName: prefs.displayName.isEmpty && firebaseName.isNotEmpty
            ? firebaseName
            : prefs.displayName,
      ));

      if (!mounted) return;
      context.go('/auth/guest-migration');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = FirebaseAuthService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final cred = await FirebaseAuthService.signInWithGoogle();
      if (cred == null) return;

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
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Back')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Sign in',
                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  'Sign in to link your subjects, tasks, and study sessions.',
                  style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Card(
                    color: colors.errorContainer,
                    child: ListTile(
                      leading: Icon(Icons.error_outline, color: colors.error),
                      title: Text(_error!, style: TextStyle(color: colors.onErrorContainer)),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'student@university.edu',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submitting ? null : _submit(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      tooltip: _obscure ? 'Show password' : 'Hide password',
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: _submitting ? null : () => context.push('/auth/reset-password'),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: Text(_submitting ? 'Signing in…' : 'Sign in'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _submitting ? null : _signInWithGoogle,
                  icon: const Icon(Icons.login),
                  label: const Text('Continue with Google'),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('New to TaskMint?', style: theme.textTheme.bodyMedium),
                    TextButton(
                      onPressed: _submitting ? null : () => context.push('/auth/signup'),
                      child: const Text('Create account'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}