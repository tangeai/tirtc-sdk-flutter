part of '../../tirtc_flutter.dart';

typedef TiRtcOnConnServiceStarted = void Function();
typedef TiRtcOnConnServiceStopped = void Function();
typedef TiRtcOnConnServiceConnected = void Function(TiRtcConn connection);
typedef TiRtcOnConnServiceError = void Function(int code, String? message);

const int _tiRtcConnServiceBackendDefaultMaxConnections = 1;

final class TiRtcConnServiceConfig {
  const TiRtcConnServiceConfig({
    required this.deviceId,
    required this.deviceSecretKey,
    required this.clientId,
  });

  final String deviceId;
  final String deviceSecretKey;
  final String clientId;
}

final class TiRtcConnService {
  TiRtcConnService(this.config);

  final TiRtcConnServiceConfig config;
  final TiRtcRuntimeBridge _bridge = TiRtcRuntimeBridge.instance;
  int _serviceHandle = 0;
  bool _disposed = false;

  TiRtcOnConnServiceStarted? onStarted;
  TiRtcOnConnServiceStopped? onStopped;
  TiRtcOnConnServiceConnected? onConnected;
  TiRtcOnConnServiceError? onError;

  int start() {
    if (_disposed) {
      return kTiRtcHostErrorObjectReleased;
    }
    if (_serviceHandle != 0) {
      return kTiRtcErrorOk;
    }
    if (config.deviceId.isEmpty || config.deviceSecretKey.isEmpty || config.clientId.isEmpty) {
      onError?.call(kTiRtcErrorInvalidArgument, null);
      return kTiRtcErrorInvalidArgument;
    }
    final TiRtcCreateHandleResult result = _bridge.startConnService(
      deviceId: config.deviceId,
      deviceSecretKey: config.deviceSecretKey,
      clientId: config.clientId,
      maxConnections: _tiRtcConnServiceBackendDefaultMaxConnections,
      onStarted: () {
        onStarted?.call();
      },
      onStopped: () {
        onStopped?.call();
      },
      onConnected: (int connectionHandle) {
        final TiRtcConn connection = TiRtcConn._accepted(connectionHandle);
        onConnected?.call(connection);
      },
      onError: (int code, String? message) {
        onError?.call(code, message);
      },
    );
    if (result.code != kTiRtcErrorOk) {
      onError?.call(result.code, null);
      return result.code;
    }
    _serviceHandle = result.handle;
    return kTiRtcErrorOk;
  }

  int stop() {
    if (_disposed) {
      return kTiRtcHostErrorObjectReleased;
    }
    if (_serviceHandle == 0) {
      return kTiRtcErrorOk;
    }
    final int handle = _serviceHandle;
    final int code = _bridge.stopConnService(handle: handle);
    if (code != kTiRtcErrorOk) {
      return code;
    }
    _serviceHandle = 0;
    return kTiRtcErrorOk;
  }

  /// Stops and releases the service, preserving ownership when Runtime rejects teardown.
  int dispose() {
    if (_disposed) {
      return kTiRtcErrorOk;
    }
    var code = kTiRtcErrorOk;
    if (_serviceHandle != 0) {
      code = stop();
    }
    if (code == kTiRtcErrorOk) {
      _disposed = true;
    }
    return code;
  }
}
