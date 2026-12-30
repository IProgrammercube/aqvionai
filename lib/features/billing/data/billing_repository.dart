import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/storage/session_store.dart';
import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/billing/data/billing_api.dart';
import 'package:aqvionai/features/billing/model/billing.dart';

class BillingRepository {
  BillingRepository(this._api, this._session);

  final BillingApi _api;
  final SessionStore _session;

  /// False once the login has run out. Asking the backend then would end the
  /// session, and with it every open terminal.
  bool get canAskInBackground => !_session.hasRunOut;

  Future<Billing> billing() => guardApiCall(_api.billing);

  Future<StartedPayment> start(Tier tier) =>
      guardApiCall(() => _api.start(tier.name.toUpperCase()));

  /// For a new company, which can't log in before it is approved. Paying
  /// approves it.
  Future<StartedPayment> startForRegistration(String email, String password) =>
      guardApiCall(() => _api.startForRegistration(email, password));

  Future<PaymentResult> status(String paymentId) =>
      guardApiCall(() => _api.status(paymentId));
}

final billingRepositoryProvider = Provider<BillingRepository>((ref) =>
    BillingRepository(
        ref.watch(billingApiProvider), ref.watch(sessionStoreProvider)));
