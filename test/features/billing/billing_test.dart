import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/auth/view/server_login_screen.dart';
import 'package:aqvionai/features/billing/view/billing_screen.dart';
import 'package:aqvionai/features/billing/view/payment_success_dialog.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/profile/view/profile_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUp(resetFakes);

  String endIn(Duration time) =>
      DateTime.now().add(time).toUtc().toIso8601String();

  Map<String, dynamic> company({String role = 'ADMIN'}) => {
        'name': 'Priya Sharma',
        'plan': 'ENTERPRISE',
        'company': 'My Company',
        'role': role,
        'tier': 'ALPHA',
      };

  /// The waiting view is animated, so it never settles.
  Future<void> press(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pump();
    await tester.tap(find.text(label));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  for (final size in const [Size(1248, 900), Size(360, 720)]) {
    testWidgets('admin pays in the browser and sees the new plan at $size',
        (tester) async {
      useScreenSize(tester, size);
      backend.account = company();
      await showSettled(tester, const BillingScreen());
      expect(find.text('Not paid yet'), findsOneWidget);
      expect(find.text('₹5.50 / 30 days', findRichText: true), findsOneWidget);
      expect(find.text('Solo'), findsNothing);
      expect(find.text('Pay ₹2 for Alpha'), findsOneWidget,
          reason: 'chosen in the registration');

      await tester.ensureVisible(find.text('Beta'));
      await tester.pump();
      await tapAndSettle(tester, find.text('Beta'));
      await press(tester, 'Pay ₹3 for Beta');
      expect(backend.startedPayments, [
        {'tier': 'BETA'},
      ]);
      expect(openedPages, ['https://rzp.example/1']);
      await tester.pump(const Duration(seconds: 7));
      expect(find.text('Waiting for your payment…'), findsOneWidget);
      await press(tester, 'Open the payment page again');
      expect(openedPages, hasLength(2));

      // A short interruption doesn't end the waiting.
      backend.offline = true;
      await tester.pump(const Duration(seconds: 4));
      backend
        ..offline = false
        ..paymentStatus = 'PAID'
        ..account = {
          ...company(),
          'tier': 'BETA',
          'paid': true,
          'expiresAt': endIn(const Duration(days: 30)),
        };
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.byType(PaymentSuccessDialog), findsOneWidget);
      expect(find.textContaining('Your Beta plan is active'), findsOneWidget);
      await tapAndSettle(tester, find.text('OK'));
      expect(find.text('Payment successful'), findsOneWidget);
      expect(find.text('Your plan is active until 15 February 2027.'),
          findsOneWidget);
      expect(find.text('Not paid yet'), findsNothing);
      await tester.ensureVisible(find.text('Beta, paid 16 January 2027'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an expired page, a closed browser and Cancel end nothing badly',
      (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    backend.account = {
      'plan': 'TRIAL',
      'expiresAt': endIn(const Duration(days: 5)),
    };
    browserWorks = false;
    await showSettled(tester, const BillingScreen());
    await press(tester, 'Pay ₹1 for Solo');
    expect(find.textContaining('could not be opened'), findsOneWidget);
    await press(tester, 'Cancel');
    await tester.pumpAndSettle();
    expect(find.text('Pay ₹1 for Solo'), findsOneWidget);

    await press(tester, 'Pay ₹1 for Solo');
    backend.paymentStatus = 'CLOSED';
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing was paid'), findsOneWidget);

    backend.paymentsEnabled = false;
    await tapAndSettle(tester, find.text('Try again'));
    expect(find.textContaining('Payments are not set up yet'), findsOneWidget);
  });

  testWidgets('the payment is reported on another screen, once',
      (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    backend.account = company();
    await showSettled(tester, const ServerLoginScreen());
    await login(tester, 'right');
    await tester.scrollUntilVisible(find.text('Plan & Billing'), 200,
        scrollable: find.byType(Scrollable).first);
    await tapAndSettle(tester, find.text('Plan & Billing'));
    await press(tester, 'Pay ₹2 for Alpha');
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    backend.paymentStatus = 'PAID';
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byType(PaymentSuccessDialog), findsOneWidget);
    await tapAndSettle(tester, find.text('Payment history'));
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Beta, paid 16 January 2027'), findsOneWidget);

    // The page can be used for the next payment.
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.text('Plan & Billing'));
    expect(find.text('Pay ₹2 for Alpha'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    expect(find.byType(PaymentSuccessDialog), findsNothing);
  });

  testWidgets('logging out ends the waiting', (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    backend.account = company();
    await showSettled(tester, const ServerLoginScreen());
    await login(tester, 'right');
    await tester.scrollUntilVisible(find.text('Plan & Billing'), 200,
        scrollable: find.byType(Scrollable).first);
    await tapAndSettle(tester, find.text('Plan & Billing'));
    await press(tester, 'Pay ₹2 for Alpha');
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tapAndSettle(tester, find.text('Log out'));
    expect(find.byType(ServerLoginScreen), findsOneWidget);
    backend.paymentStatus = 'PAID';
    await tester.pump(const Duration(seconds: 10));
    expect(find.byType(PaymentSuccessDialog), findsNothing);
  });

  testWidgets('says so while payments are not set up', (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    backend
      ..paymentsEnabled = false
      ..account = company();
    await showSettled(tester, const BillingScreen());
    expect(find.textContaining('Payments are not set up yet'), findsOneWidget);
    expect(find.textContaining('Pay ₹'), findsNothing);
  });

  testWidgets('an ended trial opens the plans once after the login',
      (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    backend
      ..planActive = false
      ..account = {
        'plan': 'TRIAL',
        'expiresAt': endIn(const Duration(days: -1)),
      };
    await showSettled(tester, const DashboardScreen());
    expect(find.byType(BillingScreen), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.textContaining('Your free trial has ended'), findsOneWidget);
    await tapAndSettle(tester, find.text('Choose a plan'));
    expect(find.byType(BillingScreen), findsOneWidget);
  });

  testWidgets('the last week shows a reminder, also in the extra days',
      (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    Future<void> showEnding(Duration left) async {
      await tester.pumpWidget(const SizedBox());
      backend.account = {...company(), 'paid': true, 'expiresAt': endIn(left)};
      await showSettled(tester, const DashboardScreen());
    }

    await showEnding(const Duration(days: 9));
    expect(find.text('Renew'), findsNothing);
    await showEnding(const Duration(days: 2, hours: 5));
    expect(find.text('Your plan ends in 3 days.'), findsOneWidget);
    await tapAndSettle(tester, find.text('3 days left'));
    expect(find.byType(BillingScreen), findsOneWidget);
    await showEnding(const Duration(days: -1));
    expect(find.textContaining('Connecting stops in a few days'),
        findsOneWidget);
  });

  testWidgets('other users of a company are sent to their admin',
      (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    backend
      ..planActive = false
      ..account = {
        ...company(role: 'SUB_ADMIN'),
        'paid': true,
        'expiresAt': endIn(const Duration(days: -5)),
      };
    await showSettled(tester, const DashboardScreen());
    expect(find.byType(BillingScreen), findsNothing);
    expect(find.textContaining('ask the admin'), findsOneWidget);
    expect(find.text('Renew'), findsNothing);
    await tester.scrollUntilVisible(find.text('Plan & Billing'), 200,
        scrollable: find.byType(Scrollable).first);
    await tapAndSettle(tester, find.text('Plan & Billing'));
    expect(find.byType(BillingScreen), findsNothing);
    expect(find.textContaining('Only the admin'), findsOneWidget);
  });

  testWidgets('the account without limits is never asked to pay',
      (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    await showSettled(tester, const DashboardScreen());
    expect(find.byType(BillingScreen), findsNothing);
    expect(find.text('Choose a plan'), findsNothing);
    await tester.scrollUntilVisible(find.text('Plan & Billing'), 200,
        scrollable: find.byType(Scrollable).first);
    await tapAndSettle(tester, find.text('Plan & Billing'));
    expect(find.textContaining('nothing to pay'), findsOneWidget);
  });
}
