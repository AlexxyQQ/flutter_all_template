import 'package:dio/dio.dart';

typedef JsonDecoder<T> = T Function(Object? json);

abstract interface class IApiClient {
  Future<T> get<T>(
    String path, {
    required JsonDecoder<T> decode,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  });

  Future<T> post<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  });

  Future<T> put<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  });

  Future<T> patch<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  });

  Future<T> delete<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  });
}

abstract final class Decoders {
  static void ignore(Object? _) {}

  static Map<String, dynamic> object(Object? json) =>
      json! as Map<String, dynamic>;

  static List<T> Function(Object? json) listOf<T>(
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    return (json) => (json! as List<dynamic>)
        .map((e) => fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
