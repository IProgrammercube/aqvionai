import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/auth/view/server_login_screen.dart';
import 'package:aqvionai/features/auth/view_model/session_view_model.dart';
import 'package:aqvionai/features/splash/view/splash_screen.dart';

void main() {
  runApp(const AqvionApp());
}

/// The app with its Riverpod scope.
class AqvionApp extends StatelessWidget {
  const AqvionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      // Screens show errors and offer a retry instead of repeating calls silently.
      retry: (_, _) => null,
      child: const DevOpsManager(),
    );
  }
}

class DevOpsManager extends ConsumerStatefulWidget {
  const DevOpsManager({super.key, this.home = const SplashScreen()});

  final Widget home;

  @override
  ConsumerState<DevOpsManager> createState() => _DevOpsManagerState();
}

class _DevOpsManagerState extends ConsumerState<DevOpsManager> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  /// Returns to login from any screen when the session ends.
  void _onSessionChanged(
      AsyncValue<SessionStatus>? previous, AsyncValue<SessionStatus> next) {
    if (previous?.value != SessionStatus.signedIn ||
        next.value == SessionStatus.signedIn) {
      return;
    }
    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ServerLoginScreen()),
      (_) => false,
    );
    if (next.value == SessionStatus.expired) {
      _messengerKey.currentState?.showSnackBar(
          errorSnackBar("Your session has expired. Please log in again."));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionProvider, _onSessionChanged);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      title: "DevOps Manager",
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: "Poppins",
      ),
      home: widget.home,
    );
  }
}
