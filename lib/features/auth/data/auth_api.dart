import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:retrofit/retrofit.dart';

import 'package:aqvionai/core/network/dio_provider.dart';
import 'package:aqvionai/features/auth/model/auth.dart';
import 'package:aqvionai/features/auth/model/registration.dart';

part 'auth_api.g.dart';

/// The backend's login, registration and account endpoints.
@RestApi()
abstract class AuthApi {
  factory AuthApi(Dio dio) = _AuthApi;

  @POST('/api/v1/auth/login')
  Future<LoginResponse> login(@Body() LoginRequest request);

  @POST('/api/v1/auth/register')
  Future<RegistrationResponse> register(@Body() RegistrationRequest request);

  @POST('/api/v1/auth/resend-confirmation')
  Future<void> resendConfirmation(@Field() String email);

  @GET('/api/v1/account')
  Future<Account> account();
}

final authApiProvider =
    Provider<AuthApi>((ref) => AuthApi(ref.watch(dioProvider)));
