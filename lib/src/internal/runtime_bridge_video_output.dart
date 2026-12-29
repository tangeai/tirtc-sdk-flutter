part of 'runtime_bridge.dart';

extension TiRtcRuntimeVideoOutputBridge on TiRtcRuntimeBridge {
  TiRtcCreateHandleResult createVideoOutput() {
    if (!hasSharedCoreLease) {
      return (code: kTiRtcHostErrorRuntimeNotInitialized, handle: 0);
    }

    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi != null) {
      final ({int code, Pointer<abi.TiVideoOutput> handle}) result = nativeApi.createVideoOutput();
      if (result.code != 0 || result.handle == nullptr) {
        return (code: result.code, handle: 0);
      }
      final int handle = _videoOutputs.register(result.handle, metadata: _VideoOutputMetadata());
      return (code: 0, handle: handle);
    }

    final Pointer<abi.TiVideoOutput> fallbackHandle = _newFallbackPointer();
    final int handle = _videoOutputs.register(fallbackHandle, metadata: _VideoOutputMetadata());
    return (code: 0, handle: handle);
  }

  int attachVideoOutput({
    required int outputHandle,
    required int connectionHandle,
    required int streamId,
  }) {
    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata>? outputEntry =
        _videoOutputs.entryOf(outputHandle);
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? connectionEntry =
        _connections.entryOf(connectionHandle);
    final int outputCode = _guardVideoOutput(outputEntry);
    if (outputCode != 0) {
      return outputCode;
    }
    final int connectionCode = _guardConnectedConnection(connectionEntry);
    if (connectionCode != 0) {
      return connectionCode;
    }
    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata> safeOutputEntry = outputEntry!;
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata> safeConnectionEntry = connectionEntry!;

    final int code = _nativeApi?.attachVideoOutput(
          outputHandle: safeOutputEntry.pointer,
          connectionHandle: safeConnectionEntry.pointer,
          streamId: streamId,
        ) ??
        0;
    if (code != 0) {
      return code;
    }

    safeOutputEntry.metadata?.binding = (
      connectionHandle: connectionHandle,
      streamId: streamId,
    );
    return kTiRtcErrorOk;
  }

  int detachVideoOutput({required int outputHandle}) {
    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata>? outputEntry =
        _videoOutputs.entryOf(outputHandle);
    final int outputCode = _guardVideoOutput(outputEntry);
    if (outputCode != 0) {
      return outputCode;
    }

    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata> safeOutputEntry = outputEntry!;

    final int code = _nativeApi?.detachVideoOutput(outputHandle: safeOutputEntry.pointer) ?? 0;
    if (code != 0) {
      return code;
    }

    safeOutputEntry.metadata?.binding = null;
    return kTiRtcErrorOk;
  }

  int setVideoOutputOptions({
    required int outputHandle,
    required TiRtcVideoOutputOptionsValue options,
  }) {
    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata>? outputEntry =
        _videoOutputs.entryOf(outputHandle);
    final int outputCode = _guardVideoOutput(outputEntry);
    if (outputCode != 0) {
      return outputCode;
    }
    if (!tiRtcIsValidOutputBufferOptions(options.bufferStrategy, options.maxBufferWatermarkMs)) {
      return kTiRtcErrorInvalidArgument;
    }
    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata> safeOutputEntry = outputEntry!;
    if (safeOutputEntry.metadata?.binding != null) {
      return kTiRtcErrorInUse;
    }

    return _nativeApi?.setVideoOutputOptions(
          handle: safeOutputEntry.pointer,
          options: options,
        ) ??
        0;
  }

  TiRtcVideoOutputMetricsResult getVideoOutputMetricsSnapshot({required int outputHandle}) {
    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata>? outputEntry =
        _videoOutputs.entryOf(outputHandle);
    final int outputCode = _guardVideoOutput(outputEntry);
    if (outputCode != 0) {
      return (code: outputCode, snapshot: null);
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return (code: kTiRtcHostErrorNativeLibraryUnavailable, snapshot: null);
    }
    return nativeApi.getVideoOutputMetricsSnapshot(outputHandle: outputEntry!.pointer);
  }

  int resetVideoOutputMetricsSession({required int outputHandle}) {
    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata>? outputEntry =
        _videoOutputs.entryOf(outputHandle);
    final int outputCode = _guardVideoOutput(outputEntry);
    if (outputCode != 0) {
      return outputCode;
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return kTiRtcHostErrorNativeLibraryUnavailable;
    }
    return nativeApi.resetVideoOutputMetricsSession(outputHandle: outputEntry!.pointer);
  }

  TiRtcVideoOutputDebugSnapshotResult getVideoOutputDebugSnapshot({required int outputHandle}) {
    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata>? outputEntry =
        _videoOutputs.entryOf(outputHandle);
    final int outputCode = _guardVideoOutput(outputEntry);
    if (outputCode != 0) {
      return (code: outputCode, snapshot: null);
    }
    final TiRtcVideoOutputDebugSnapshotProviderForTesting? provider = _videoOutputDebugSnapshotProviderForTesting;
    if (provider != null) {
      return provider(outputHandle);
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return (code: kTiRtcHostErrorNativeLibraryUnavailable, snapshot: null);
    }
    return nativeApi.getVideoOutputDebugSnapshot(outputHandle: outputEntry!.pointer);
  }

  int bindVideoOutputTarget({
    required int outputHandle,
    required TiRtcVideoTextureTarget target,
  }) {
    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata>? entry = _videoOutputs.entryOf(outputHandle);
    final int outputCode = _guardVideoOutput(entry);
    if (outputCode != 0) {
      return outputCode;
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return kTiRtcErrorOk;
    }
    return nativeApi.bindVideoOutputTarget(outputHandle: entry!.pointer, target: target);
  }

  int clearVideoOutputTarget({required int outputHandle}) {
    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata>? entry = _videoOutputs.entryOf(outputHandle);
    if (entry == null) {
      return kTiRtcErrorOk;
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return kTiRtcErrorOk;
    }
    return nativeApi.clearVideoOutputTarget(outputHandle: entry.pointer);
  }

  int destroyVideoOutput({required int outputHandle}) {
    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata>? entry = _videoOutputs.entryOf(outputHandle);
    if (entry == null) {
      return kTiRtcErrorOk;
    }
    final int code = _nativeApi?.destroyVideoOutput(outputHandle: entry.pointer) ?? kTiRtcErrorOk;
    if (code != kTiRtcErrorOk) {
      return code;
    }
    entry.metadata?.callbacks?.close();
    _videoOutputs.remove(outputHandle);
    return kTiRtcErrorOk;
  }

  int setVideoOutputObserver({
    required int handle,
    required void Function(int state) onStateChanged,
    required void Function(int width, int height) onOutputSizeChanged,
    required TiRtcErrorCallback onError,
  }) {
    final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata>? entry = _videoOutputs.entryOf(handle);
    if (!hasSharedCoreLease) {
      return kTiRtcHostErrorRuntimeNotInitialized;
    }
    if (entry == null) {
      return kTiRtcHostErrorObjectReleased;
    }

    final TiRtcVideoOutputCallbacks? previousCallbacks = entry.metadata?.callbacks;
    if (_nativeApi == null) {
      return kTiRtcErrorOk;
    }

    final TiRtcVideoOutputCallbacks callbacks = TiRtcVideoOutputCallbacks(
      handle: handle,
      onStateChanged: onStateChanged,
      onOutputSizeChanged: onOutputSizeChanged,
      onError: onError,
    );
    final int code = _nativeApi!.setVideoOutputObserver(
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

  Pointer<Void>? nativeVideoOutputHandle(int handle) => _videoOutputs.entryOf(handle)?.pointer.cast<Void>();
}

final class _VideoOutputMetadata {
  _RouteBinding? binding;
  TiRtcVideoOutputCallbacks? callbacks;
}
