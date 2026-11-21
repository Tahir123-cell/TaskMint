import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/local_session_providers.dart';
import '../../../app/providers/planner_providers.dart';
import '../../../domain/services/firebase_auth_service.dart';

class CreateAccountScreen extends ConsumerStatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  ConsumerState<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends ConsumerState<CreateAccountScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  bool get _hasMinLength => _passwordCtrl.text.length >= 8;
  bool get _hasNumber => RegExp(r'\d').hasMatch(_passwordCtrl.text);

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (!_hasMinLength || !_hasNumber) {
      setState(() => _error = 'Use at least 8 characters with one number to continue.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final name = _nameCtrl.text.trim();
      final cred = await FirebaseAuthService.createAccountWithEmail(
        email: email,
        password: _passwordCtrl.text,
        displayName: name,
      );

      await ref.read(localSessionRepositoryProvider).enterGuestMode();
      final profileId = ref.read(activeProfileIdProvider);
      final repo = ref.read(plannerRepositoryProvider);
      final prefs = await repo.getPreferences(profileId);
      await repo.savePreferences(prefs.copyWith(
        displayName: name.isNotEmpty ? name : prefs.displayName,
        accountEmail: cred.user?.email ?? email,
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
                  'Create account',
                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  'Save your academic planner with your Firebase account.',
                  style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Your name (optional)',
                    hintText: 'e.g. Amina',
                  ),
                ),
                const SizedBox(height: 14),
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
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _submitting ? null : _submit(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.error_outline, size: 18, color: colors.error),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(_error!, style: TextStyle(color: colors.error)),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                _RequirementRow(met: _hasMinLength, label: 'At least 8 characters'),
                const SizedBox(height: 6),
                _RequirementRow(met: _hasNumber, label: 'Includes at least 1 number'),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: Text(_submitting ? 'Creating account…' : 'Create account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RequirementRow extends StatelessWidget {
  const _RequirementRow({required this.met, required this.label});
  final bool met;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(
          met ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 18,
          color: met ? colors.primary : colors.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(color: colors.onSurfaceVariant)),
      ],
    );
  }
}