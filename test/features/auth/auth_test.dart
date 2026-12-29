import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/auth/view/server_login_screen.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
import 'package:aqvionai/features/splash/view/splash_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUp(resetFakes);

  testWidgets('login rejects a wrong password, then stores the token securely',
      (tester) async {
    await showSettled(tester, const ServerLoginScreen());
    await login(tester, 'wrong');
    expect(find.text('Wrong username or password'), findsOneWidget);
    expect(find.byType(DashboardScreen), findsNothing);

    await login(tester, 'right');
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(await storage.read(key: 'access_token'), 'token-1');
  });

  testWidgets('macOS development builds log in without using the keychain',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'old'});
    await showSettled(tester, const ServerLoginScreen());
    await login(tester, 'right');
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(await storage.readAll(), {'access_token': 'old'});
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a valid saved login skips the login screen', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': 'saved',
      'access_token_expires_at':
          DateTime.now().add(const Duration(minutes: 5)).toIso8601String(),
    });
    await show(tester, const SplashScreen());
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('an expired saved login is deleted and asks for login',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': 'saved',
      'access_token_expires_at':
          DateTime.now().subtract(const Duration(minutes: 5)).toIso8601String(),
    });
    await show(tester, const SplashScreen());
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byType(ServerLoginScreen), findsOneWidget);
    expect(await storage.readAll(), isEmpty);
  });

  testWidgets('mobile: servers open with the token, and logout clears it',
      (tester) async {
    useScreenSize(tester, const Size(400, 1000));
    backend.servers.add(savedServer());
    await showSettled(tester, const ServerLoginScreen());
    await login(tester, 'right');
    await tapAndSettle(
        tester,
        find.descendant(
            of: find.byType(BottomNavigationBar),
            matching: find.text('Servers')));
    expect(find.text('Café'), findsOneWidget);
    // The account for the dashboard's header, then the servers.
    expect(backend.authorization, ['Bearer token-1', 'Bearer token-1']);

    await tapAndSettle(tester, find.byTooltip('Back'));
    await tapAndSettle(tester, find.byTooltip('Open navigation menu'));
    await tapAndSettle(tester, find.text('Log out'));
    expect(find.byType(ServerLoginScreen), findsOneWidget);
    expect(await storage.readAll(), isEmpty);
  });

  testWidgets('expired session returns to login', (tester) async {
    await showSettled(tester, const ServerLoginScreen());
    await login(tester, 'right');
    backend.sessionExpired = true;
    Navigator.push(tester.element(find.byType(DashboardScreen)),
        MaterialPageRoute(builder: (_) => const ServerListScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(ServerLoginScreen), findsOneWidget);
    expect(find.textContaining('session has expired'), findsOneWidget);
    expect(await storage.readAll(), isEmpty);
  });

  for (final size in const [
    Size(1248, 746),
    Size(900, 420),
    Size(400, 850),
    Size(320, 480),
  ]) {
    testWidgets('login screen fits ${size.width} x ${size.height}',
        (tester) async {
      useScreenSize(tester, size);
      await showSettled(tester, const ServerLoginScreen());
      expect(find.text('Server Login'), findsOneWidget);
      expect(find.text('Kubernetes'),
          size.width >= 900 ? findsOneWidget : findsNothing);
      await login(tester, 'wrong');
      expect(find.text('Wrong username or password'), findsOneWidget);
    });
  }

  testWidgets('the eye button shows and hides the password', (tester) async {
    await showSettled(tester, const ServerLoginScreen());
    bool hidden() => tester
        .widget<TextField>(find.widgetWithText(TextField, 'Enter password'))
        .obscureText;
    expect(hidden(), isTrue);
    await tapAndSettle(tester, find.byTooltip('Show password'));
    expect(hidden(), isFalse);
    await tapAndSettle(tester, find.byTooltip('Hide password'));
    expect(hidden(), isTrue);
  });
}
