part of 'runtime_bridge.dart';

typedef TiRtcConnServiceConnectedHandleCallback = void Function(int connectionHandle);

extension TiRtcRuntimeConnServiceBridge on TiRtcRuntimeBridge {
  TiRtcCreateHandleResult startConnService({
    required String deviceId,
    required String deviceSecretKey,
    required String clientId,
    required int maxConnections,
    required void Function() onStarted,
    required void Function() onStopped,
    required TiRtcConnServiceConnectedHandleCallback onConnected,
    required TiRtcErrorCallback onError,
  }) {
    if (!_initialized) {
      return (code: kTiRtcHostErrorRuntimeNotInitialized, handle: 0);
    }
    if (deviceId.isEmpty || deviceSecretKey.isEmpty || clientId.isEmpty || maxConnections < 0) {
      return (code: kTiRtcErrorInvalidArgument, handle: 0);
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return (code: kTiRtcHostErrorNativeLibraryUnavailable, handle: 0);
    }

    int serviceHandle = 0;
    final TiRtcConnServiceCallbacks callbacks = TiRtcConnServiceCallbacks(
      onStarted: onStarted,
      onStopped: onStopped,
      onConnected: (Pointer<abi.TiRtcConn> connection) {
        if (connection == nullptr) {
          onError(kTiRtcHostErrorPlatformInternal, 'accepted connection handle unavailable');
          return;
        }
        final int connectionHandle = _registerAcceptedServiceConnection(
          serviceHandle: serviceHandle,
          connection: connection,
        );
        onConnected(connectionHandle);
      },
      onError: onError,
    );

    final ({int code, Pointer<abi.TiRtcConnService> handle}) result = nativeApi.startConnService(
      deviceId: deviceId,
      deviceSecretKey: deviceSecretKey,
      clientId: clientId,
      maxConnections: maxConnections,
      callbacks: callbacks.callbacks,
      userData: callbacks.userData,
    );
    if (result.code != 0 || result.handle == nullptr) {
      callbacks.close();
      return (
        code: result.code == 0 ? kTiRtcHostErrorPlatformInternal : result.code,
        handle: 0,
      );
    }

    serviceHandle = _connServices.register(
      result.handle,
      metadata: _ConnServiceMetadata(callbacks: callbacks),
    );
    return (code: kTiRtcErrorOk, handle: serviceHandle);
  }

  int stopConnService({required int handle}) {
    if (!_initialized) {
      return kTiRtcHostErrorRuntimeNotInitialized;
    }
    final TiRtcNativeHandleEntry<abi.TiRtcConnService, _ConnServiceMetadata>? entry = _connServices.entryOf(handle);
    if (entry == null) {
      return kTiRtcHostErrorObjectReleased;
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return kTiRtcHostErrorNativeLibraryUnavailable;
    }

    final int code = nativeApi.stopConnService(handle: entry.pointer);
    if (code != kTiRtcErrorOk) {
      return code;
    }

    final TiRtcNativeHandleEntry<abi.TiRtcConnService, _ConnServiceMetadata>? removed = _connServices.remove(handle);
    final _ConnServiceMetadata? metadata = removed?.metadata;
    metadata?.callbacks.close();
    metadata?.acceptedConnectionHandles.clear();
    return kTiRtcErrorOk;
  }

  int _registerAcceptedServiceConnection({
    required int serviceHandle,
    required Pointer<abi.TiRtcConn> connection,
  }) {
    final int connectionHandle = _connections.register(
      connection,
      metadata: _ConnectionMetadata()..connected = true,
    );
    final TiRtcNativeHandleEntry<abi.TiRtcConnService, _ConnServiceMetadata>? serviceEntry =
        _connServices.entryOf(serviceHandle);
    serviceEntry?.metadata?.acceptedConnectionHandles.add(connectionHandle);
    return connectionHandle;
  }
}

final class _ConnServiceMetadata {
  _ConnServiceMetadata({required this.callbacks});

  final TiRtcConnServiceCallbacks callbacks;
  final Set<int> acceptedConnectionHandles = <int>{};
}
