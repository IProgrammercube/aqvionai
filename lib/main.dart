import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/auth/view/server_login_screen.dart';
import 'package:aqvionai/features/auth/view_model/session_view_model.dart';
import 'package:aqvionai/features/billing/view/payment_success_dialog.dart';
import 'package:aqvionai/features/billing/view_model/payment_view_model.dart';
import 'package:aqvionai/features/profile/view/profile_screen.dart';
import 'package:aqvionai/features/splash/view/splash_screen.dart';
import 'package:aqvionai/features/workspace/view/workspace_host.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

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

class _DevOpsManagerState extends ConsumerState<DevOpsManager>
    with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _workspaceKey = GlobalKey<WorkspaceHostState>();

  @override
  void initState() {
    super.initState();
    // Before MaterialApp does the same, so that this is asked first.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async =>
      await _workspaceKey.currentState?.handleBack() ?? false;

  /// Returns to login from any screen when the session ends.
  void _onSessionChanged(
      AsyncValue<SessionStatus>? previous, AsyncValue<SessionStatus> next) {
    if (previous?.value != SessionStatus.signedIn ||
        next.value == SessionStatus.signedIn) {
      return;
    }
    ref.read(workspaceProvider.notifier).closeAll();
    ref.read(paymentViewModelProvider.notifier).stop();
    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ServerLoginScreen()),
      (_) => false,
    );
    if (next.value == SessionStatus.expired) {
      _messengerKey.currentState?.showSnackBar(
          errorSnackBar("Your session has expired. Please log in again."));
    }
  }

  /// Tells about a payment on whatever screen the user is by then.
  Future<void> _onPaymentChanged(PaymentState? _, PaymentState next) async {
    final navigator = _navigatorKey.currentState;
    if (next is! PaymentPaid || navigator == null) return;
    // The message belongs to the app, which a server screen would cover.
    ref.read(workspaceProvider.notifier).minimize();
    final showHistory = await showDialog<bool>(
      context: navigator.context,
      builder: (_) => PaymentSuccessDialog(
        next,
        canShowHistory:
            ref.read(sessionProvider).value == SessionStatus.signedIn,
      ),
    );
    if (showHistory == true && mounted) openProfile(navigator);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionProvider, _onSessionChanged);
    ref.listen(paymentViewModelProvider, _onPaymentChanged);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      title: "DevOps Manager",
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: "Poppins",
      ),
      builder: (_, app) => WorkspaceHost(key: _workspaceKey, app: app!),
      home: widget.home,
    );
  }
}
