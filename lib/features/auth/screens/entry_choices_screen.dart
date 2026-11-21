import 'package:flutter/material.dart';

class EntryChoicesScreen extends StatelessWidget {
  const EntryChoicesScreen({
    super.key,
    required this.onContinueAsGuest,
    this.onContinueWithGoogle,
    this.onContinueWithEmail,
    this.isOffline = false,
    this.isBusy = false,
    this.errorMessage,
  });

  final VoidCallback onContinueAsGuest;
  final VoidCallback? onContinueWithGoogle;
  final VoidCallback? onContinueWithEmail;
  final bool isOffline;
  final bool isBusy;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final onlineActionsEnabled = !isOffline && !isBusy;
    final secondaryButtonStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(64, 48),
      backgroundColor: colors.surfaceContainerLow,
      shape: const StadiumBorder(),
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 36, 16, 32),
                  sliver: SliverFillRemaining(
                    hasScrollBody: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: colors.primary,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(Icons.eco, color: colors.onPrimary),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Choose how to start',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Start right away on this device or sign in to sync across devices.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (isOffline)
                          Semantics(
                            liveRegion: true,
                            child: Card(
                              margin: EdgeInsets.zero,
                              color: colors.surfaceContainer,
                              child: const ListTile(
                                leading: Icon(Icons.wifi_off),
                                title: Text('You’re offline'),
                                subtitle: Text(
                                  'Google and email sign-in require an internet connection. Guest mode works offline.',
                                ),
                              ),
                            ),
                          ),
                        const Spacer(),
                        const SizedBox(height: 24),
                        Card(
                          margin: EdgeInsets.zero,
                          color: colors.surfaceContainerLow,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: colors.outlineVariant),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                FilledButton(
                                  onPressed: isBusy ? null : onContinueAsGuest,
                                  child: const Text('Continue as guest'),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 4,
                                  children: [
                                    Icon(
                                      Icons.smartphone,
                                      size: 16,
                                      color: colors.onSurfaceVariant,
                                    ),
                                    const Text('Your planner stays on this device.'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: onlineActionsEnabled ? onContinueWithGoogle : null,
                          style: secondaryButtonStyle,
                          icon: const Icon(Icons.account_circle_outlined),
                          label: const Text('Continue with Google'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: onlineActionsEnabled ? onContinueWithEmail : null,
                          style: secondaryButtonStyle,
                          icon: const Icon(Icons.mail_outline),
                          label: const Text('Continue with email'),
                        ),
                        if (isBusy) ...[
                          const SizedBox(height: 16),
                          const LinearProgressIndicator(
                            semanticsLabel: 'Please wait',
                          ),
                        ],
                        if (errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              errorMessage!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.error,
                              ),
                            ),
                          ),
                        ] else if (!isOffline && !isBusy &&
                            (onContinueWithGoogle == null || onContinueWithEmail == null)) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Dimmed sign-in options are not set up yet.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const Spacer(),
                      ],
                    ),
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
