import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:retrofit/retrofit.dart';

import 'package:aqvionai/core/network/dio_provider.dart';
import 'package:aqvionai/features/billing/model/billing.dart';

part 'billing_api.g.dart';

/// The backend's endpoints for the plan and its payment.
@RestApi()
abstract class BillingApi {
  factory BillingApi(Dio dio) = _BillingApi;

  @GET('/api/v1/billing')
  Future<Billing> billing();

  @POST('/api/v1/billing/payments')
  Future<StartedPayment> start(@Field() String tier);

  @POST('/api/v1/auth/register/payment')
  Future<StartedPayment> startForRegistration(
      @Field() String username, @Field() String password);

  @GET('/api/v1/payments/{id}/status')
  Future<PaymentResult> status(@Path('id') String id);
}

final billingApiProvider =
    Provider<BillingApi>((ref) => BillingApi(ref.watch(dioProvider)));
