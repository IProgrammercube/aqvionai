import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/billing/view/billing_screen.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/profile/view/profile_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUp(resetFakes);

  Map<String, dynamic> company(String role) => {
    'name': 'Priya Sharma',
    'username': 'priya@company.example',
    'plan': 'ENTERPRISE',
    'company': 'My Company',
    'role': role,
    'tier': 'BETA',
    'paid': true,
    'maxServers': 25,
    'expiresAt': DateTime.now()
        .add(const Duration(days: 20))
        .toUtc()
        .toIso8601String(),
  };

  for (final size in const [Size(1248, 1000), Size(320, 640)]) {
    testWidgets(
      'a click on the name shows profile, plan and payments at $size',
      (tester) async {
        useScreenSize(tester, size);
        backend
          ..servers.addAll([
            for (final id in [1, 2])
              {
                'id': id,
                'name': 'web-$id',
                'host': '10.0.0.$id',
                'port': 22,
                'username': 'ubuntu',
              },
          ])
          ..account = company('ADMIN')
          ..paymentStatus = 'PAID';
        await showSettled(tester, const DashboardScreen());
        await tapAndSettle(tester, find.text('Priya Sharma'));
        for (final text in [
          'priya@company.example',
          'My Company',
          'Admin',
          'Up to 25',
          'Subscription',
          '20 days',
          '2 of 25',
          'Manage users and requests',
        ]) {
          await tester.scrollUntilVisible(
            find.text(text),
            100,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await tester.scrollUntilVisible(
          find.text('Beta, paid 16 January 2027'),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Renew or change plan'));
        await tester.pumpAndSettle();
        await tapAndSettle(tester, find.text('Renew or change plan'));
        expect(find.byType(BillingScreen), findsOneWidget);
      },
    );
  }

  testWidgets('other users see the plan, but no payments', (tester) async {
    useScreenSize(tester, const Size(1248, 1000));
    backend.account = company('READ_WRITE_USER');
    await showSettled(tester, const ProfileScreen());
    expect(find.text('Read-write User'), findsOneWidget);
    expect(find.textContaining('Active until'), findsOneWidget);
    expect(find.text('Payment history'), findsNothing);
    expect(find.text('Renew or change plan'), findsNothing);
    expect(find.textContaining('Only the admin'), findsOneWidget);
    expect(find.text('Those that were approved for you'), findsOneWidget);
    expect(find.text('Admin and sub-admins only'), findsNWidgets(2));
  });

  testWidgets('says so when the plan has ended', (tester) async {
    useScreenSize(tester, const Size(1248, 1000));
    backend.account = {...company('ADMIN'), 'active': false};
    await showSettled(tester, const ProfileScreen());
    expect(find.text('Plan ended'), findsOneWidget);
    expect(find.text('Paused until the plan is paid'), findsOneWidget);
  });

  testWidgets('the account without limits has nothing to pay', (tester) async {
    useScreenSize(tester, const Size(1248, 1000));
    await showSettled(tester, const ProfileScreen());
    expect(find.text('Unlimited'), findsOneWidget);
    expect(find.textContaining('nothing to pay'), findsOneWidget);
    expect(find.text('Payment history'), findsNothing);
  });
}
