import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_task_manager/screens/login_screen.dart';

void main() {
  testWidgets('login screen shows the redesigned authentication flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.byIcon(Icons.task_alt_rounded), findsOneWidget);
  });
}
