import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/services/firebase_auth_service.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _emailCtrl = TextEditingController();
  bool _sent = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendReset() async {
    final email = _emailCtrl.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Please enter a valid email address.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await FirebaseAuthService.sendPasswordResetEmail(email);
      if (!mounted) return;
      setState(() => _sent = true);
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
      appBar: AppBar(title: const Text('Back to sign in')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Reset password',
                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter your email address and we’ll send you a password reset link.',
                  style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                if (_sent)
                  Card(
                    color: colors.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.mark_email_read_outlined, color: colors.primary),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Reset link sent! Check your inbox or spam folder.',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => context.pop(),
                            child: const Text('Back to sign in'),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  if (_error != null) ...[
                    Card(
                      color: colors.errorContainer,
                      child: ListTile(
                        leading: Icon(Icons.error_outline, color: colors.error),
                        title: Text(_error!, style: TextStyle(color: colors.onErrorContainer)),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submitting ? null : _sendReset(),
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      hintText: 'student@university.edu',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _submitting ? null : _sendReset,
                    child: Text(_submitting ? 'Sending…' : 'Send reset link'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}