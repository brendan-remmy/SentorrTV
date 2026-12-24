import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentorr/ui/components/app_shell.dart';
import 'package:sentorr/ui/components/buttons.dart';
import 'package:sentorr/ui/components/inputs.dart';
import 'package:sentorr/ui/components/interactive.dart';
import 'package:sentorr/ui/pages/launch/launch_states.dart';
import 'package:sentorr/ui/pages/player/seek_bar.dart';
import 'package:sentorr/ui/shared/layout/adaptive.dart';
import 'package:sentorr/ui/shared/theme/theme.dart';

void main() {
  testWidgets('remote selects and scrolls to a focused action', (tester) async {
    var selected = false;
    await tester.pumpWidget(
      AdaptiveScope(
        input: InputMode.remote,
        child: MaterialApp(
          theme: buildSentorrTheme(Brightness.dark),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 1100),
                  Interactive(
                    onTap: () => selected = true,
                    semanticLabel: 'Open title',
                    builder: (_, _) =>
                        const SizedBox(height: 60, child: Text('Open title')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    Focus.of(tester.element(find.text('Open title'))).requestFocus();
    await tester.pumpAndSettle();
    expect(find.text('Open title').hitTestable(), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(selected, isTrue);
  });

  testWidgets('remote seeks with the focused player bar', (tester) async {
    Duration? seek;
    await tester.pumpWidget(
      AdaptiveScope(
        input: InputMode.remote,
        child: MaterialApp(
          theme: buildSentorrTheme(Brightness.dark),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 400,
                child: SeekBar(
                  position: const Duration(seconds: 30),
                  duration: const Duration(minutes: 2),
                  downloaded: const [],
                  onSeek: (value) => seek = value,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Focus.of(
      tester.element(
        find.descendant(
          of: find.byType(SeekBar),
          matching: find.byType(GestureDetector),
        ),
      ),
    ).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(seek, const Duration(seconds: 40));
  });

  testWidgets('remote moves between page content and left side nav', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: AdaptiveScope(
          input: InputMode.remote,
          child: MaterialApp(
            theme: buildSentorrTheme(Brightness.dark),
            home: AppShell(
              pages: {
                AppDestination.home: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 72, left: 32),
                    child: SButton.primary(
                      label: 'Play hero',
                      autofocus: true,
                      onPressed: () {},
                    ),
                  ),
                ),
                AppDestination.search: const Center(child: Text('Search page')),
                AppDestination.lists: const SizedBox.shrink(),
                AppDestination.downloads: const SizedBox.shrink(),
                AppDestination.settings: const SizedBox.shrink(),
              },
              titlePage: (_) => const SizedBox.shrink(),
              personPage: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Pressing Left from the content area moves focus into SideNav.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();

    expect(find.text('Search page'), findsOneWidget);
  });

  testWidgets('remote navigates launch dialog actions when key listener wraps', (
    tester,
  ) async {
    var interrupted = false;
    var cancelled = false;
    var played = false;
    await tester.pumpWidget(
      AdaptiveScope(
        input: InputMode.remote,
        child: MaterialApp(
          theme: buildSentorrTheme(Brightness.dark),
          home: Scaffold(
            body: Center(
              child: Focus(
                canRequestFocus: false,
                skipTraversal: true,
                onKeyEvent: (_, _) {
                  interrupted = true;
                  return KeyEventResult.ignored;
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SButton.ghost(label: 'Show more', onPressed: () {}),
                    const SizedBox(height: 16),
                    LaunchActions(
                      onCancel: () => cancelled = true,
                      primary: SButton.primary(
                        label: 'Play',
                        autofocus: true,
                        onPressed: () => played = true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // Left moves from Play to Cancel and triggers the outer key listener.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(interrupted, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(cancelled, isTrue);
    expect(played, isFalse);
  });

  testWidgets('remote navigates past STextField until Select opens editing', (
    tester,
  ) async {
    final fieldFocus = FocusNode();
    addTearDown(fieldFocus.dispose);
    var nextPressed = false;
    String? submitted;

    await tester.pumpWidget(
      AdaptiveScope(
        input: InputMode.remote,
        child: MaterialApp(
          theme: buildSentorrTheme(Brightness.dark),
          home: Scaffold(
            body: Column(
              children: [
                STextField(
                  focusNode: fieldFocus,
                  hint: 'Search',
                  onSubmitted: (value) => submitted = value,
                ),
                const SizedBox(height: 16),
                SButton.primary(
                  label: 'Next item',
                  onPressed: () => nextPressed = true,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    fieldFocus.requestFocus();
    await tester.pump();
    // Without pressing Select, TextField stays read-only and D-pad moves past.
    expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(nextPressed, isTrue);

    // Move back up and press Select to open editing, then submit.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isFalse);

    await tester.enterText(find.byType(TextField), 'Dune');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(submitted, 'Dune');
    expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
  });
}
