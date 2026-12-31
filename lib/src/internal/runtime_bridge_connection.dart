part of 'runtime_bridge.dart';

extension TiRtcRuntimeConnectionBridge on TiRtcRuntimeBridge {
  Pointer<Void>? nativeConnectionHandle(int handle) => _connections.entryOf(handle)?.pointer.cast<Void>();

  TiRtcCreateHandleResult createConnection() {
    if (!_initialized) {
      return (code: kTiRtcHostErrorRuntimeNotInitialized, handle: 0);
    }

    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi != null) {
      final ({int code, Pointer<abi.TiRtcConn> handle}) result = nativeApi.createConnection();
      if (result.code != 0 || result.handle == nullptr) {
        return (code: result.code, handle: 0);
      }
      final int handle = _connections.register(result.handle, metadata: _ConnectionMetadata());
      return (code: 0, handle: handle);
    }

    final Pointer<abi.TiRtcConn> fallbackHandle = _newFallbackPointer();
    final int handle = _connections.register(fallbackHandle, metadata: _ConnectionMetadata());
    return (code: 0, handle: handle);
  }

  int connect({
    required int handle,
    required String remoteId,
    required String token,
  }) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    if (!_initialized) {
      return kTiRtcHostErrorRuntimeNotInitialized;
    }
    if (entry == null) {
      return kTiRtcHostErrorObjectReleased;
    }

    final int code = _nativeApi?.connect(handle: entry.pointer, remoteId: remoteId, token: token) ?? 0;
    if (code != 0) {
      entry.metadata?.connected = false;
      return code;
    }

    entry.metadata?.connected = true;
    return kTiRtcErrorOk;
  }

  int disconnect({required int handle}) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    if (!_initialized) {
      return kTiRtcHostErrorRuntimeNotInitialized;
    }
    if (entry == null) {
      return kTiRtcHostErrorObjectReleased;
    }

    final int code = _nativeApi?.disconnect(handle: entry.pointer) ?? 0;
    if (code != 0) {
      return code;
    }

    entry.metadata?.connected = false;
    _clearConnectionBindings(handle);
    return kTiRtcErrorOk;
  }

  int destroyConnection({required int handle}) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    if (entry == null) {
      return kTiRtcErrorOk;
    }
    final int code = _nativeApi?.destroyConnection(handle: entry.pointer) ?? kTiRtcErrorOk;
    if (code != kTiRtcErrorOk) {
      return code;
    }
    entry.metadata?.callbacks?.close();
    _connections.remove(handle);
    _clearConnectionBindings(handle);
    return kTiRtcErrorOk;
  }

  int setConnectionCallbacks({
    required int handle,
    required void Function(int state, int errorCode) onStateChanged,
    required TiRtcConnCommandCallback onCommand,
    required TiRtcConnStreamMessageCallback onStreamMessage,
  }) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    if (!_initialized) {
      return kTiRtcHostErrorRuntimeNotInitialized;
    }
    if (entry == null) {
      return kTiRtcHostErrorObjectReleased;
    }

    final TiRtcConnCallbacks? previousCallbacks = entry.metadata?.callbacks;
    if (_nativeApi == null) {
      return kTiRtcErrorOk;
    }

    final TiRtcConnCallbacks callbacks = TiRtcConnCallbacks(
      handle: handle,
      onStateChanged: onStateChanged,
      onCommand: onCommand,
      onStreamMessage: onStreamMessage,
    );
    final int code = _nativeApi!.setConnectionCallbacks(
      handle: entry.pointer,
      callbacks: callbacks.callbacks,
      userData: callbacks.userData,
    );
    if (code != 0) {
      callbacks.close();
      return code;
    }

    previousCallbacks?.close();
    entry.metadata?.callbacks = callbacks;
    return kTiRtcErrorOk;
  }

  int sendCommand({
    required int handle,
    required List<int> data,
    required int commandId,
  }) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    final int guardCode = _guardConnectedConnection(entry);
    if (guardCode != 0) {
      return guardCode;
    }
    return _nativeApi?.sendCommand(
          handle: entry!.pointer,
          commandId: commandId,
          data: data,
        ) ??
        0;
  }

  int sendStreamMessage({
    required int handle,
    required int streamId,
    required int timestampMs,
    required List<int> data,
  }) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    final int guardCode = _guardConnectedConnection(entry);
    if (guardCode != 0) {
      return guardCode;
    }
    return _nativeApi?.sendStreamMessage(
          handle: entry!.pointer,
          streamId: streamId,
          timestampMs: timestampMs,
          data: data,
        ) ??
        0;
  }

  int requestKeyFrame({required int handle, required int streamId}) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    final int guardCode = _guardConnectedConnection(entry);
    if (guardCode != 0) {
      return guardCode;
    }
    return _nativeApi?.requestKeyFrame(handle: entry!.pointer, streamId: streamId) ?? 0;
  }

  int subscribeVideo({required int handle, required int streamId}) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    final int guardCode = _guardConnectedConnection(entry);
    if (guardCode != 0) {
      return guardCode;
    }
    return _nativeApi?.subscribeVideo(handle: entry!.pointer, streamId: streamId) ?? 0;
  }

  int unsubscribeVideo({required int handle, required int streamId}) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    final int guardCode = _guardConnectedConnection(entry);
    if (guardCode != 0) {
      return guardCode;
    }
    return _nativeApi?.unsubscribeVideo(handle: entry!.pointer, streamId: streamId) ?? 0;
  }

  int subscribeAudio({required int handle, required int streamId}) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    final int guardCode = _guardConnectedConnection(entry);
    if (guardCode != 0) {
      return guardCode;
    }
    return _nativeApi?.subscribeAudio(handle: entry!.pointer, streamId: streamId) ?? 0;
  }

  int unsubscribeAudio({required int handle, required int streamId}) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    final int guardCode = _guardConnectedConnection(entry);
    if (guardCode != 0) {
      return guardCode;
    }
    return _nativeApi?.unsubscribeAudio(handle: entry!.pointer, streamId: streamId) ?? 0;
  }

  TiRtcConnMetricsResult getConnectionMetricsSnapshot({required int handle}) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    if (!_initialized) {
      return (code: kTiRtcHostErrorRuntimeNotInitialized, snapshot: null);
    }
    if (entry == null) {
      return (code: kTiRtcHostErrorObjectReleased, snapshot: null);
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return (code: kTiRtcHostErrorNativeLibraryUnavailable, snapshot: null);
    }
    return nativeApi.getConnectionMetricsSnapshot(handle: entry.pointer);
  }

  TiRtcUplinkMetricsResult getUplinkMetricsSnapshot({
    required int handle,
    required int streamId,
    required TiRtcUplinkMediaKind mediaKind,
  }) {
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry = _connections.entryOf(handle);
    if (!_initialized) {
      return (code: kTiRtcHostErrorRuntimeNotInitialized, snapshot: null);
    }
    if (entry == null) {
      return (code: kTiRtcHostErrorObjectReleased, snapshot: null);
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return (code: kTiRtcHostErrorNativeLibraryUnavailable, snapshot: null);
    }
    return nativeApi.getUplinkMetricsSnapshot(
      handle: entry.pointer,
      streamId: streamId,
      mediaKind: mediaKind,
    );
  }
}

final class _ConnectionMetadata {
  bool connected = false;
  TiRtcConnCallbacks? callbacks;
}
