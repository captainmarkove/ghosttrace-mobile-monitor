// Widget tests: the screens behave correctly for a user.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghosttrace_mobile/main.dart';
import 'package:ghosttrace_mobile/services/auth_service.dart';
import 'package:ghosttrace_mobile/services/monitor_service.dart';
import 'package:ghosttrace_mobile/widgets/common_widgets.dart';

Future<void> _login(WidgetTester tester, String email, String password) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  MonitorService.instance.reset();
  AuthService.instance.signOut();
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(const GhostTraceApp());
  await tester.pump(const Duration(milliseconds: 2000));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), password);
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.pump(const Duration(milliseconds: 900));
  await tester.pumpAndSettle();
}

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(rootBundle.load('assets/fonts/$file'));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFont('Inter', [
      'Inter-Regular.ttf',
      'Inter-Medium.ttf',
      'Inter-SemiBold.ttf',
      'Inter-Bold.ttf',
    ]);
    await _loadFont('JetBrainsMono', [
      'JetBrainsMono-Regular.ttf',
      'JetBrainsMono-Bold.ttf',
    ]);
  });

  testWidgets('splash opens the login screen', (tester) async {
    await tester.pumpWidget(const GhostTraceApp());
    expect(find.text('Mobile Monitor'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsWidgets);
  });

  testWidgets('empty login form shows validation messages', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GhostTraceApp());
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter a password'), findsOneWidget);
  });

  testWidgets('wrong password shows an error banner', (tester) async {
    await _login(tester, 'jamshaid@ghosttrace.local', 'wrong-pass');
    expect(find.text('Incorrect email or password.'), findsOneWidget);
  });

  testWidgets('lead logs in and sees the overview', (tester) async {
    await _login(tester, 'jamshaid@ghosttrace.local', 'lead123');
    expect(find.text('Environment status'), findsOneWidget);
    expect(find.text('Open alerts'), findsOneWidget);
  });

  testWidgets('analyst acknowledges an alert with a note', (tester) async {
    await _login(tester, 'faizan@ghosttrace.local', 'analyst123');
    await tester.tap(find.text('Alerts').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AlertTile).first);
    await tester.pumpAndSettle();

    final ackButton = find.widgetWithText(FilledButton, 'Acknowledge');
    await tester.scrollUntilVisible(ackButton, 300);
    await tester.tap(ackButton);
    await tester.pumpAndSettle();

    // Too short: validation message, dialog stays open
    await tester.enterText(find.byType(TextFormField), 'ab');
    await tester.tap(find.widgetWithText(FilledButton, 'Acknowledge').last);
    await tester.pump();
    expect(find.text('Analyst note must be at least 5 characters'),
        findsOneWidget);

    await tester.enterText(
        find.byType(TextFormField), 'Checked the process tree');
    await tester.tap(find.widgetWithText(FilledButton, 'Acknowledge').last);
    await tester.pumpAndSettle();
    expect(find.text('Checked the process tree'), findsOneWidget);
  });

  testWidgets('analyst sees no approve buttons, lead does', (tester) async {
    await _login(tester, 'faizan@ghosttrace.local', 'analyst123');
    await tester.tap(find.text('Response').last);
    await tester.pumpAndSettle();
    expect(find.text('Approve'), findsNothing);
    expect(find.textContaining('Only the Security Lead'), findsOneWidget);

    await _login(tester, 'jamshaid@ghosttrace.local', 'lead123');
    await tester.tap(find.text('Response').last);
    await tester.pumpAndSettle();
    expect(find.text('Approve'), findsWidgets);
  });

  testWidgets('host search filters the list', (tester) async {
    await _login(tester, 'jamshaid@ghosttrace.local', 'lead123');
    await tester.tap(find.text('Hosts').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'db-core');
    await tester.pumpAndSettle();
    expect(find.text('db-core-02'), findsOneWidget);
    expect(find.text('web-gw-01'), findsNothing);
  });
}
