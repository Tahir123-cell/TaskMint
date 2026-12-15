import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_mint/app/providers/local_session_providers.dart';
import 'package:task_mint/app/providers/planner_providers.dart';
import 'package:task_mint/main.dart';

void main() {
  testWidgets('TaskMint app renders splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localSessionProvider.overrideWith((ref) => const Stream.empty()),
          themeModeProvider.overrideWithValue(ThemeMode.light),
        ],
        child: const MyApp(),
      ),
    );

    expect(find.text('TaskMint'), findsOneWidget);
  });
}