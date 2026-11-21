import 'package:flutter/material.dart';

import '../../../shared/widgets/next_class_card.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _showFocus = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: colors.outlineVariant),
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  sliver: SliverFillRemaining(
                    hasScrollBody: false,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                liveRegion: true,
                                child: Text(_showFocus ? 'Step 2 of 2' : 'Step 1 of 2'),
                              ),
                            ),
                            TextButton(
                              onPressed: widget.onFinished,
                              child: const Text('Skip'),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_showFocus)
                                Card(
                                  margin: EdgeInsets.zero,
                                  shape: cardShape,
                                  color: colors.surfaceContainerLow,
                                  child: const _FocusPreview(),
                                )
                              else ...[
                                const NextClassCard(
                                  heading: 'Next class · CS 201',
                                  courseName: 'Data Structures',
                                  startsInLabel: 'In 35 min',
                                  scheduleLabel: '10:00–11:00 am · Lab B',
                                ),
                                const SizedBox(height: 12),
                                Card(
                                  margin: EdgeInsets.zero,
                                  shape: cardShape,
                                  color: colors.surfaceContainerLow,
                                  child: ListTile(
                                    leading: Icon(Icons.assignment_outlined, color: colors.primary),
                                    title: const Text('Submit lab report'),
                                    subtitle: const Text('CS 201 · Tue 20 Oct, 5:00 pm'),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 24),
                              Text(
                                _showFocus ? 'Make time to study.' : 'See what’s next.',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _showFocus
                                    ? 'Run a quiet focus timer linked to your coursework and pick up right where you left off.'
                                    : 'Open TaskMint between lectures to see your next room, open tasks, and upcoming deadlines in seconds.',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            OutlinedButton(
                              onPressed: _showFocus ? () => setState(() => _showFocus = false) : null,
                              child: const Text('Back'),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton(
                                onPressed: _showFocus
                                    ? widget.onFinished
                                    : () => setState(() => _showFocus = true),
                                child: Text(_showFocus ? 'Continue' : 'Next'),
                              ),
                            ),
                          ],
                        ),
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

class _FocusPreview extends StatelessWidget {
  const _FocusPreview();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Chip(
                avatar: Icon(Icons.timer_outlined, size: 16, color: colors.onPrimaryContainer),
                label: const Text('Focus'),
                labelStyle: TextStyle(color: colors.onPrimaryContainer),
                backgroundColor: colors.primaryContainer,
                shape: const StadiumBorder(),
                side: BorderSide.none,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              const Text('CS 201 · Trace binary search'),
            ],
          ),
          Divider(height: 24, color: colors.outlineVariant),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text('25:00', style: theme.textTheme.headlineMedium),
              const Text('5 min break after'),
            ],
          ),
        ],
      ),
    );
  }
}
