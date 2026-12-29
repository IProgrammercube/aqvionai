import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/auth/view/registration_screen.dart';
import 'package:aqvionai/features/auth/view/server_login_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUp(resetFakes);

  Future<void> open(WidgetTester tester, String option) async {
    await showSettled(tester, const ServerLoginScreen());
    await tester.ensureVisible(find.text(option));
    await tapAndSettle(tester, find.text(option));
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, finder);
  }

  Future<void> submit(WidgetTester tester, String label) =>
      tapVisible(tester, find.widgetWithText(FilledButton, label));

  Future<void> choose(WidgetTester tester, String label, String value) async {
    await tapVisible(
        tester,
        find.descendant(
            of: find
                .ancestor(of: find.text(label), matching: find.byType(Column))
                .first,
            matching: find.byType(DropdownButtonFormField<String>)));
    await tapAndSettle(tester, find.text(value).last);
  }

  Future<void> fill(WidgetTester tester, Map<String, String> values) async {
    for (final MapEntry(key: hint, value: text) in values.entries) {
      await tester.enterText(find.widgetWithText(TextField, hint), text);
    }
  }

  testWidgets('free trial checks its fields and says nothing was sent',
      (tester) async {
    await open(tester, 'Start free trial');
    expect(find.text('Company name'), findsNothing);

    await submit(tester, 'Start free trial');
    expect(find.text('Enter your name'), findsNWidgets(2));
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Use at least 12 characters'), findsOneWidget);
    expect(find.text('Accept the Terms and Conditions to register'),
        findsOneWidget);
    expect(find.text('Accept the Disclaimer to register'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);

    await fill(tester, {
      'Enter your name': 'Amit Verma',
      'name@example.com': 'amit@mail.example',
      'Enter password': 'a-test-password',
      'Enter it again': 'another-password',
    });
    await tapVisible(tester, find.byType(Checkbox).first);
    expect(find.textContaining('Accept the Terms'), findsNothing);
    await submit(tester, 'Start free trial');
    expect(find.text('Accept the Disclaimer to register'), findsOneWidget);
    await tapVisible(tester, find.byType(Checkbox).last);
    await submit(tester, 'Start free trial');
    expect(find.text('The passwords are not the same'), findsOneWidget);

    await fill(tester, {'Enter it again': 'a-test-password'});
    await submit(tester, 'Start free trial');
    expect(find.textContaining('Nothing was sent or saved'), findsOneWidget);
    expect(await storage.readAll(), isEmpty);
  });

  testWidgets('a company also gives its details, and can go back to login',
      (tester) async {
    await open(tester, 'Register as Enterprise');
    await submit(tester, 'Send registration');
    expect(find.text('Enter the company name'), findsOneWidget);
    expect(find.text('Choose the number of users'), findsOneWidget);
    expect(find.text('Choose the country'), findsOneWidget);

    await fill(tester, {
      'Enter company name': 'My Company',
      'Enter your name': 'Priya Sharma',
      'name@example.com': 'priya@company.example',
      'Enter password': 'a-test-password',
      'Enter it again': 'a-test-password',
    });
    await choose(tester, 'Number of users', '11 to 50');
    await choose(tester, 'Country', 'Algeria');
    await tapVisible(tester, find.byType(Checkbox).first);
    await tapVisible(tester, find.byType(Checkbox).last);
    await submit(tester, 'Send registration');
    expect(find.text('Registration opens soon'), findsOneWidget);

    await tapAndSettle(tester, find.text('OK'));
    await tapVisible(tester, find.text('Back to login'));
    expect(find.byType(ServerLoginScreen), findsOneWidget);
  });

  testWidgets('switching between trial and company keeps what was typed',
      (tester) async {
    useScreenSize(tester, const Size(1440, 1300));
    await showSettled(
        tester, const RegistrationScreen(type: RegistrationType.enterprise));
    await fill(tester, {
      'Enter company name': 'My Company',
      'Enter your name': 'Priya Sharma',
    });
    await choose(tester, 'Number of users', '11 to 50');
    await tapAndSettle(tester, find.text('Free trial'));
    expect(find.text('First admin'), findsNothing);
    expect(find.text('Priya Sharma'), findsOneWidget);
    await tapAndSettle(tester, find.text('Company'));
    expect(find.text('My Company'), findsOneWidget);
    expect(find.text('11 to 50'), findsOneWidget);
  });

  testWidgets('terms and disclaimer can be read, and accepted there',
      (tester) async {
    useScreenSize(tester, const Size(1440, 1100));
    await showSettled(
        tester, const RegistrationScreen(type: RegistrationType.freeTrial));
    List<bool?> accepted() => [
          for (final box in tester.widgetList<Checkbox>(find.byType(Checkbox)))
            box.value,
        ];

    await tapAndSettle(tester, find.text('Terms and Conditions'));
    expect(find.text('3. Free trial'), findsOneWidget);
    await tapAndSettle(tester, find.text('Close'));
    expect(accepted(), [false, false]);

    await tapAndSettle(tester, find.text('Disclaimer'));
    expect(find.text('Backups'), findsOneWidget);
    await tapAndSettle(tester, find.text('Accept'));
    expect(accepted(), [false, true]);

    // A company accepts other texts.
    await tapAndSettle(tester, find.text('Company'));
    expect(accepted(), [false, false]);
    await tapAndSettle(tester, find.text('Terms and Conditions'));
    expect(find.text('3. Company accounts'), findsOneWidget);
  });

  for (final size in const [
    Size(1440, 900),
    Size(900, 420),
    Size(390, 844),
    Size(320, 480),
  ]) {
    for (final type in RegistrationType.values) {
      testWidgets('${type.name} fits ${size.width} x ${size.height}',
          (tester) async {
        useScreenSize(tester, size);
        await showSettled(tester, RegistrationScreen(type: type));
        expect(find.text('Back to login'), findsOneWidget);
      });
    }
  }
}
