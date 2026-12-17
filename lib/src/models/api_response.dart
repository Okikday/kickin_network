// ignore_for_file: public_member_api_docs, sort_constructors_first
part of '../rest/rest_api_base.dart';

/// A custom response wrapper extending Dio's [Response].
/// Contains both the raw payload and a mechanism to decode it into a strongly typed [Formatted] object.
class KResponse<Raw, Formatted> extends Response<Raw> {
  final Formatted Function(Raw data, Response<Raw> _)? decoder;
  final Object? error;

  /// Whether the request failed (a non-2xx status or no answer at all).
  final bool failed;

  /// Whether [decoder] runs although the request [failed]
  /// (`decodeFailures` on the request).
  final bool decodesFailure;

  KResponse._({
    required super.data,
    this.decoder,
    this.error,
    this.failed = false,
    this.decodesFailure = false,
    required super.headers,
    required super.statusCode,
    required super.statusMessage,
    required super.extra,
    required super.redirects,
    required super.isRedirect,
    required super.requestOptions,
  });

  factory KResponse.fromDioResponse(
    Response<Raw> response, {
    Formatted Function(Raw data, Response<Raw> _)? decoder,
    Object? error,
    bool failed = false,
    bool decodesFailure = false,
  }) {
    return KResponse<Raw, Formatted>._(
      decoder: decoder,
      error: error,
      failed: failed,
      decodesFailure: decodesFailure,
      requestOptions: response.requestOptions,
      data: response.data,
      headers: response.headers,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      extra: response.extra,
      redirects: response.redirects,
      isRedirect: response.isRedirect,
    );
  }

  factory KResponse.error(Object? error, [StackTrace? st]) {
    return KResponse._(
      data: null,
      decoder: null,
      error: error,
      failed: true,
      requestOptions: RequestOptions(path: ''),
      headers: null,
      statusCode: null,
      statusMessage: null,
      extra: null,
      redirects: [],
      isRedirect: false,
    );
  }

  /// True if the request succeeded with a non-null payload.
  bool get isSuccess => !failed && data != null;

  /// The raw payload as received from Dio.
  Raw? get raw => data;

  /// Shorthand to retrieve the decoded value.
  Formatted? get decoded => value;

  /// The decoded payload. Null when there is none, and when the request
  /// [failed] (unless the request set `decodeFailures`): an error body is
  /// never passed off as the value. Throws when the [decoder] does.
  Formatted? get value {
    final data = this.data;
    if (data == null || (failed && !decodesFailure)) return null;
    try {
      if (decoder == null) return (data as Formatted);
      return decoder!(data, this);
    } catch (e, stackTrace) {
      log(
        'Decoding failed for ${requestOptions.method} ${requestOptions.uri}\n'
        '$e',
        name: 'KResponse<$Formatted> <== ${data.runtimeType}',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  ApiResult<Formatted> get result => ApiResult(value: value, error: error);

  /// [result] that never throws: a [decoder] failing on the payload turns
  /// into an error (the request's own error first, if it has one).
  ApiResult<Formatted> get safeResult {
    try {
      return result;
    } catch (e) {
      return ApiResult(error: error ?? e);
    }
  }

  /// [value] that never throws: null when the [decoder] fails.
  Formatted? get safeValue {
    try {
      return value;
    } catch (_) {
      return null;
    }
  }
}

/// A structured result type holding either a successfully decoded [value] or an [error].
class ApiResult<Formatted> {
  /// The decoded value, if the request was successful.
  final Formatted? value;

  /// The error object, if the request failed.
  final Object? error;

  const ApiResult({this.value, this.error});

  /// Could contain value, error, or both. [isSuccess] is used to check it contains a value without an error.
  bool get isSuccess => value != null && error == null;

  /// v for value
  ApiResult<T> transform<T>(T Function(Formatted v) transformer) =>
      value != null
      ? ApiResult<T>(value: transformer(value as Formatted), error: error)
      : ApiResult<T>(error: error);

  ApiResult<Formatted> copyWith({Formatted? value, Object? error}) =>
      ApiResult<Formatted>(
        value: value ?? this.value,
        error: error ?? this.error,
      );
}
