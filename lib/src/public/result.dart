part of '../../tirtc_flutter.dart';

/// A value-or-error result shared by TiRTC synchronous and asynchronous APIs.
final class Resp<T> {
  const Resp._({required this.success, this.code, this.message, this.data});

  const Resp.success(T value) : this._(success: true, data: value);

  const Resp.failure(int errorCode, [String? errorMessage])
      : this._(success: false, code: errorCode, message: errorMessage);

  final bool success;
  final int? code;
  final String? message;
  final T? data;
}
