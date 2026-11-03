final class TiCloudStorageReplayCallbackRouter {
  bool _closed = false;
  int? _currentTimeMs;

  int? get currentTimeMs => _currentTimeMs;

  void resetPosition() {
    if (!_closed) _currentTimeMs = null;
  }

  void deliverTime(int timeMs, void Function(int timeMs)? listener) {
    if (_closed) return;
    _currentTimeMs = timeMs;
    listener?.call(timeMs);
  }

  void deliverCompleted(void Function()? listener) {
    if (!_closed) listener?.call();
  }

  void deliverError(int code, void Function(int code)? listener) {
    if (!_closed) listener?.call(code);
  }

  void close() {
    _closed = true;
    _currentTimeMs = null;
  }
}
