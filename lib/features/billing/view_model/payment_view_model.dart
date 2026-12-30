import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/network/browser.dart';
import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/billing/data/billing_repository.dart';
import 'package:aqvionai/features/billing/model/billing.dart';
import 'package:aqvionai/features/billing/view_model/billing_provider.dart';

part 'payment_view_model.freezed.dart';

@freezed
sealed class PaymentState with _$PaymentState {
  /// Nothing is being paid. [error] says why the last try failed.
  const factory PaymentState.idle({String? error}) = PaymentIdle;

  const factory PaymentState.starting() = PaymentStarting;

  /// The browser shows Razorpay's page.
  const factory PaymentState.waiting(
      {required StartedPayment payment,
      required Tier tier,
      @Default(true) bool browserOpened}) = PaymentWaiting;

  const factory PaymentState.paid(
      {required Tier tier, DateTime? coversUntil}) = PaymentPaid;
}

/// One payment: opens Razorpay's page in the browser, then asks the backend
/// until it has arrived. The backend alone decides whether it has. It goes on
/// when the user opens another screen, so that the app can tell the result
/// anywhere.
class PaymentViewModel extends Notifier<PaymentState> {
  static const interval = Duration(seconds: 3);

  Timer? _timer;

  @override
  PaymentState build() {
    ref.onDispose(() => _timer?.cancel());
    return const PaymentState.idle();
  }

  Future<void> pay(Tier tier) =>
      _start(tier, () => ref.read(billingRepositoryProvider).start(tier));

  /// Pays for the [tier] that was chosen in the registration.
  Future<void> payRegistration(String email, String password, Tier tier) =>
      _start(
          tier,
          () => ref
              .read(billingRepositoryProvider)
              .startForRegistration(email, password));

  Future<void> _start(
      Tier tier, Future<StartedPayment> Function() start) async {
    if (state is PaymentStarting || state is PaymentWaiting) return;
    state = const PaymentState.starting();
    try {
      final payment = await start();
      if (!ref.mounted) return;
      state = PaymentState.waiting(payment: payment, tier: tier);
      _timer = Timer(interval, _look);
      await openPage();
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      state = PaymentState.idle(error: e.message);
      // An earlier payment may have arrived.
      _refreshPlan();
    }
  }

  /// Opens the payment page, also again if the user closed it.
  Future<void> openPage() async {
    if (state case final PaymentWaiting waiting) {
      final opened =
          await ref.read(openInBrowserProvider)(waiting.payment.url);
      if (!ref.mounted) return;
      if (state case final PaymentWaiting now) {
        state = now.copyWith(browserOpened: opened);
      }
    }
  }

  /// Stops waiting. If the user pays after all, the backend still notices it.
  void stop() {
    _timer?.cancel();
    state = const PaymentState.idle();
  }

  /// Forgets how the last payment ended, for a page that is opened anew.
  void clearResult() {
    if (state is PaymentPaid || state is PaymentIdle) {
      state = const PaymentState.idle();
    }
  }

  /// Asks again only after an answer, so slow answers don't pile up.
  Future<void> _look() async {
    final repository = ref.read(billingRepositoryProvider);
    final waiting = state;
    if (waiting is! PaymentWaiting) return;
    PaymentResult? result;
    if (repository.canAskInBackground) {
      try {
        result = await repository.status(waiting.payment.id);
      } on ApiException {
        // Asked again below; a short interruption is no reason to give up.
      }
    }
    if (!ref.mounted) return;
    final now = state;
    if (now is! PaymentWaiting || now.payment != waiting.payment) return;
    switch (result?.status) {
      case PaymentStatus.paid:
        state = PaymentState.paid(
            tier: waiting.tier, coversUntil: result?.coversUntil);
        _refreshPlan();
      case PaymentStatus.closed:
        state = const PaymentState.idle(
            error: 'The payment page has expired. Nothing was paid.');
      case PaymentStatus.open || null:
        _timer = Timer(interval, _look);
    }
  }

  void _refreshPlan() {
    ref.invalidate(accountProvider);
    ref.invalidate(billingProvider);
  }
}

final paymentViewModelProvider =
    NotifierProvider<PaymentViewModel, PaymentState>(
        PaymentViewModel.new);
