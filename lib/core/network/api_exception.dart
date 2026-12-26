import 'package:dio/dio.dart';

/// A backend error with a message that can be shown to the user.
class ApiException implements Exception {
  const ApiException(this.message, {this.fieldErrors = const {}});

  factory ApiException.fromDio(DioException error) {
    final baseUrl = error.requestOptions.baseUrl;
    final response = error.response;
    if (response == null) {
      return switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          ApiException('The backend at $baseUrl did not respond in time.'),
        _ => ApiException(
            "Can't reach the backend at $baseUrl. Check that it is running."),
      };
    }
    final body = response.data;
    final problem = body is Map ? body : const {};
    final detail = problem['detail'];
    final errors = problem['errors'];
    return ApiException(
      detail is String
          ? detail
          : 'The backend reported an error (${response.statusCode}).',
      fieldErrors: errors is Map
          ? errors.map((key, value) => MapEntry('$key', '$value'))
          : const {},
    );
  }

  final String message;

  /// Problems with individual fields, keyed by the backend's field name.
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

/// Runs an API call and turns its failures into [ApiException].
Future<T> guardApiCall<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    throw ApiException.fromDio(e);
  } on TypeError {
    throw const ApiException('The backend sent an unexpected response.');
  }
}
