import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/auth/view/company_steps.dart';
import 'package:aqvionai/features/auth/view/legal_texts.dart';
import 'package:aqvionai/features/auth/view/registration_screen.dart';
import 'package:aqvionai/features/auth/view/server_login_screen.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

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

  testWidgets('free trial is sent once its fields are right',
      (tester) async {
    await open(tester, 'Start free trial');
    expect(find.text('Organisation name'), findsNothing);

    await submit(tester, 'Start free trial');
    expect(find.text('Enter your name'), findsNWidgets(2));
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Enter a password'), findsOneWidget);
    expect(find.text('Accept the Terms and Conditions to register'),
        findsOneWidget);
    expect(find.text('Accept the Disclaimer to register'), findsOneWidget);
    expect(backend.registrations, isEmpty);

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
    expect(backend.registrations.single, {
      'plan': 'TRIAL',
      'name': 'Amit Verma',
      'email': 'amit@mail.example',
      'password': 'a-test-password',
      'termsVersion': termsVersion,
      'companyName': null,
      'website': null,
      'teamSize': null,
      'country': null,
      'tier': null,
    });
    expect(find.text('Confirm your email'), findsOneWidget);
    expect(find.textContaining('amit@mail.example'), findsOneWidget);

    await tapAndSettle(tester, find.text('Send a new link'));
    expect(backend.registrations.last, {'email': 'amit@mail.example'});
    expect(find.textContaining('A new link was requested'), findsOneWidget);
    expect(await storage.readAll(), isEmpty);
  });

  testWidgets('a company also gives its details, and can go back to login',
      (tester) async {
    await open(tester, 'Register as Enterprise');
    await submit(tester, 'Continue');
    expect(find.text('Enter the organisation name'), findsOneWidget);
    expect(find.text('Choose the number of users'), findsOneWidget);
    expect(find.text('Choose the country'), findsOneWidget);

    await fill(tester, {
      'Enter organisation name': 'My Company',
      'Enter your name': 'Priya Sharma',
      'name@example.com': 'priya@company.example',
      'Enter password': 'a-test-password',
      'Enter it again': 'a-test-password',
    });
    await choose(tester, 'Number of users', '11 to 50');
    await choose(tester, 'Country', 'Algeria');
    await tapVisible(tester, find.byType(Checkbox).first);
    await tapVisible(tester, find.byType(Checkbox).last);
    await submit(tester, 'Continue');
    expect(find.textContaining('priya@company.example'), findsOneWidget);
    await submit(tester, 'Skip for now');

    // Going back keeps everything that was entered.
    await tapVisible(tester, find.text('Back'));
    await tapVisible(tester, find.text('Back'));
    expect(find.text('My Company'), findsOneWidget);
    expect(find.text('11 to 50'), findsOneWidget);
    await submit(tester, 'Continue');
    await submit(tester, 'Skip for now');

    await submit(tester, 'Finish registration');
    expect(backend.registrations, isEmpty, reason: 'no plan chosen yet');
    await tapVisible(tester, find.text('Beta'));
    backend.fieldErrors = {'email': 'must be a valid email address'};
    await submit(tester, 'Finish registration');
    expect(find.text('email must be a valid email address'), findsOneWidget);
    backend.fieldErrors = null;
    await submit(tester, 'Finish registration');
    expect(
        backend.registrations.single,
        allOf(
            containsPair('plan', 'ENTERPRISE'),
            containsPair('companyName', 'My Company'),
            containsPair('teamSize', '11 to 50'),
            containsPair('country', 'Algeria'),
            containsPair('tier', 'BETA')));
    expect(find.textContaining('once it is approved'), findsOneWidget);
    await tapVisible(tester, find.text('Back to login'));
    expect(find.byType(ServerLoginScreen), findsOneWidget);
  });

  testWidgets('a company can pay right after registering', (tester) async {
    backend.confirmationRequired = false;
    await open(tester, 'Register as Enterprise');
    await fill(tester, {
      'Enter organisation name': 'My Company',
      'Enter your name': 'Priya Sharma',
      'name@example.com': 'priya@company.example',
      'Enter password': 'a-test-password',
      'Enter it again': 'a-test-password',
    });
    await choose(tester, 'Number of users', '11 to 50');
    await choose(tester, 'Country', 'Algeria');
    await tapVisible(tester, find.byType(Checkbox).first);
    await tapVisible(tester, find.byType(Checkbox).last);
    await submit(tester, 'Continue');
    await submit(tester, 'Skip for now');
    await tapVisible(tester, find.text('Beta'));
    await submit(tester, 'Finish registration');
    expect(find.text('Go to login'), findsOneWidget);

    await tester.ensureVisible(find.text('Pay now'));
    await tester.tap(find.text('Pay now'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(backend.startedPayments.single, {
      'username': 'priya@company.example',
      'password': 'a-test-password',
    });
    expect(openedPages, ['https://rzp.example/1']);
    expect(find.text('Waiting for your payment…'), findsOneWidget);

    backend.paymentStatus = 'PAID';
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Payment history'), findsNothing, reason: 'no login yet');
    await tapAndSettle(tester, find.text('OK'));
    expect(find.text('Your organisation is active until 15 February 2027.'),
        findsOneWidget);
    await tapVisible(tester, find.text('Go to login'));
    expect(find.byType(ServerLoginScreen), findsOneWidget);
  });

  for (final (type, button, result) in [
    (Plan.trial, 'Start free trial', 'Your account is ready'),
    (Plan.enterprise, 'Continue', 'Registration received'),
  ]) {
    testWidgets('${type.name} without confirmation leads back to login',
        (tester) async {
      backend.confirmationRequired = false;
      await open(
          tester,
          type == Plan.trial ? 'Start free trial' : 'Register as Enterprise');
      await fill(tester, {
        if (type == Plan.enterprise) 'Enter organisation name': 'My Company',
        'Enter your name': 'Amit Verma',
        'name@example.com': 'amit@mail.example',
        'Enter password': 'a-test-password',
        'Enter it again': 'a-test-password',
      });
      if (type == Plan.enterprise) {
        await choose(tester, 'Number of users', '11 to 50');
        await choose(tester, 'Country', 'Algeria');
      }
      await tapVisible(tester, find.byType(Checkbox).first);
      await tapVisible(tester, find.byType(Checkbox).last);
      await submit(tester, button);
      if (type == Plan.enterprise) {
        await submit(tester, 'Skip for now');
        await tapVisible(tester, find.text('Alpha'));
        await submit(tester, 'Finish registration');
      }
      expect(find.text(result), findsOneWidget);
      expect(find.text('Send a new link'), findsNothing);
      await tapVisible(tester, find.text('Go to login'));
      expect(find.byType(ServerLoginScreen), findsOneWidget);
    });
  }

  testWidgets('switching between trial and company keeps what was typed',
      (tester) async {
    useScreenSize(tester, const Size(1440, 1300));
    await showSettled(
        tester, const RegistrationScreen(type: Plan.enterprise));
    await fill(tester, {
      'Enter organisation name': 'My Company',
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
        tester, const RegistrationScreen(type: Plan.trial));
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
    for (final type in Plan.values) {
      testWidgets('${type.name} fits ${size.width} x ${size.height}',
          (tester) async {
        useScreenSize(tester, size);
        await showSettled(tester, RegistrationScreen(type: type));
        expect(find.text('Back to login'), findsOneWidget);
      });
    }
  }

  for (final size in const [Size(1440, 900), Size(390, 844), Size(320, 480)]) {
    testWidgets('email code and plans fit ${size.width} x ${size.height}',
        (tester) async {
      useScreenSize(tester, size);
      await showSettled(
          tester,
          Theme(
            data: serversTheme,
            child: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    EmailCodeStep(
                        email: 'a.long.address@company-name.example',
                        onBack: () {},
                        onSkip: () {}),
                    TierStep(
                        selected: Tier.gamma,
                        onSelected: (_) {},
                        onBack: () {},
                        onFinish: () {}),
                  ],
                ),
              ),
            ),
          ));
      expect(find.text('Gamma'), findsOneWidget);
    });
  }
}
