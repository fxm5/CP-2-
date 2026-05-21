import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cp1_project_story/signup_page.dart';

void main() {

  testWidgets('Signup page UI elements exist', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SignupPage(),
      ),
    );

    expect(find.byType(TextField), findsNWidgets(5));
    expect(find.byType(Checkbox), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
  });

  testWidgets('User can enter signup data', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SignupPage(),
      ),
    );
    await tester.enterText(find.byType(TextField).at(0), 'John Doe');
    await tester.enterText(find.byType(TextField).at(1), 'test@gmail.com');
    await tester.enterText(find.byType(TextField).at(2), '99999999');
    await tester.enterText(find.byType(TextField).at(3), '123456');
    await tester.enterText(find.byType(TextField).at(4), '123456');

    expect(find.text('John Doe'), findsOneWidget);
    expect(find.text('test@gmail.com'), findsOneWidget);
  });

  testWidgets('Password visibility toggle works', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SignupPage(),
      ),
    );

    expect(find.byIcon(Icons.visibility_off), findsWidgets);

    await tester.tap(find.byIcon(Icons.visibility_off).first);
    await tester.pump();

    expect(find.byIcon(Icons.visibility), findsWidgets);
  });

  testWidgets('Checkbox toggle works', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SignupPage(),
      ),
    );

    final checkbox = find.byType(Checkbox);

    expect(tester.widget<Checkbox>(checkbox).value, false);

    await tester.tap(checkbox);
    await tester.pump();

    expect(tester.widget<Checkbox>(checkbox).value, true);
  });
}
