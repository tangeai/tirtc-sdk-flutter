part of 'runtime_bridge.dart';

extension TiRtcRuntimeAudioOutputBridge on TiRtcRuntimeBridge {
  TiRtcCreateHandleResult createAudioOutput() {
    if (!hasSharedCoreLease) {
      return (code: kTiRtcHostErrorRuntimeNotInitialized, handle: 0);
    }

    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi != null) {
      final ({int code, Pointer<abi.TiAudioOutput> handle}) result = nativeApi.createAudioOutput();
      if (result.code != 0 || result.handle == nullptr) {
        return (code: result.code, handle: 0);
      }
      final int handle = _audioOutputs.register(result.handle, metadata: _AudioOutputMetadata());
      return (code: 0, handle: handle);
    }

    final Pointer<abi.TiAudioOutput> fallbackHandle = _newFallbackPointer();
    final int handle = _audioOutputs.register(fallbackHandle, metadata: _AudioOutputMetadata());
    return (code: 0, handle: handle);
  }

  int attachAudioOutput({
    required int outputHandle,
    required int connectionHandle,
    required int streamId,
  }) {
    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata>? outputEntry =
        _audioOutputs.entryOf(outputHandle);
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? connectionEntry =
        _connections.entryOf(connectionHandle);
    final int outputCode = _guardAudioOutput(outputEntry);
    if (outputCode != 0) {
      return outputCode;
    }
    final int connectionCode = _guardConnectedConnection(connectionEntry);
    if (connectionCode != 0) {
      return connectionCode;
    }
    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata> safeOutputEntry = outputEntry!;
    final TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata> safeConnectionEntry = connectionEntry!;

    final int code = _nativeApi?.attachAudioOutput(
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

  int detachAudioOutput({required int outputHandle}) {
    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata>? outputEntry =
        _audioOutputs.entryOf(outputHandle);
    final int outputCode = _guardAudioOutput(outputEntry);
    if (outputCode != 0) {
      return outputCode;
    }

    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata> safeOutputEntry = outputEntry!;

    final int code = _nativeApi?.detachAudioOutput(outputHandle: safeOutputEntry.pointer) ?? 0;
    if (code != 0) {
      return code;
    }

    safeOutputEntry.metadata?.binding = null;
    return kTiRtcErrorOk;
  }

  int updateAudioOutputOptions({
    required int outputHandle,
    required TiRtcAudioOutputOptionsValue options,
  }) {
    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata>? outputEntry =
        _audioOutputs.entryOf(outputHandle);
    final int outputCode = _guardAudioOutput(outputEntry);
    if (outputCode != 0) {
      return outputCode;
    }
    if (!tiRtcIsValidOutputBufferOptions(options.bufferStrategy, options.maxBufferWatermarkMs)) {
      return kTiRtcErrorInvalidArgument;
    }
    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata> safeOutputEntry = outputEntry!;
    if (safeOutputEntry.metadata?.binding != null) {
      return kTiRtcErrorInUse;
    }

    return _nativeApi?.setAudioOutputOptions(
          handle: safeOutputEntry.pointer,
          options: options,
        ) ??
        0;
  }

  int setAudioOutputVolume({
    required int outputHandle,
    required int volumePercent,
  }) {
    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata>? outputEntry =
        _audioOutputs.entryOf(outputHandle);
    final int outputCode = _guardAudioOutput(outputEntry);
    if (outputCode != kTiRtcErrorOk) {
      return outputCode;
    }
    if (volumePercent < 0 || volumePercent > 100) {
      return kTiRtcErrorInvalidArgument;
    }
    final TiRtcSetAudioOutputVolumeProviderForTesting? provider = _setAudioOutputVolumeProviderForTesting;
    if (provider != null) {
      return provider(outputHandle, volumePercent);
    }
    return _nativeApi?.setAudioOutputVolume(
          outputHandle: outputEntry!.pointer,
          volumePercent: volumePercent,
        ) ??
        kTiRtcErrorOk;
  }

  TiRtcAudioOutputMetricsResult getAudioOutputMetricsSnapshot({required int outputHandle}) {
    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata>? outputEntry =
        _audioOutputs.entryOf(outputHandle);
    final int outputCode = _guardAudioOutput(outputEntry);
    if (outputCode != 0) {
      return (code: outputCode, snapshot: null);
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return (code: kTiRtcHostErrorNativeLibraryUnavailable, snapshot: null);
    }
    return nativeApi.getAudioOutputMetricsSnapshot(outputHandle: outputEntry!.pointer);
  }

  TiRtcAudioOutputContinuityMetricsResult getAudioOutputContinuityMetricsSnapshot({required int outputHandle}) {
    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata>? outputEntry =
        _audioOutputs.entryOf(outputHandle);
    final int outputCode = _guardAudioOutput(outputEntry);
    if (outputCode != 0) {
      return (code: outputCode, snapshot: null);
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return (code: kTiRtcHostErrorNativeLibraryUnavailable, snapshot: null);
    }
    return nativeApi.getAudioOutputContinuityMetricsSnapshot(outputHandle: outputEntry!.pointer);
  }

  int resetAudioOutputMetricsSession({required int outputHandle}) {
    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata>? outputEntry =
        _audioOutputs.entryOf(outputHandle);
    final int outputCode = _guardAudioOutput(outputEntry);
    if (outputCode != 0) {
      return outputCode;
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return kTiRtcHostErrorNativeLibraryUnavailable;
    }
    return nativeApi.resetAudioOutputMetricsSession(outputHandle: outputEntry!.pointer);
  }

  TiRtcAudioOutputDebugSnapshotResult getAudioOutputDebugSnapshot({required int outputHandle}) {
    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata>? outputEntry =
        _audioOutputs.entryOf(outputHandle);
    final int outputCode = _guardAudioOutput(outputEntry);
    if (outputCode != 0) {
      return (code: outputCode, snapshot: null);
    }
    final TiRtcAudioOutputDebugSnapshotProviderForTesting? provider = _audioOutputDebugSnapshotProviderForTesting;
    if (provider != null) {
      return provider(outputHandle);
    }
    final TiRtcNativeApi? nativeApi = _nativeApi;
    if (nativeApi == null) {
      return (code: kTiRtcHostErrorNativeLibraryUnavailable, snapshot: null);
    }
    return nativeApi.getAudioOutputDebugSnapshot(outputHandle: outputEntry!.pointer);
  }

  int destroyAudioOutput({required int outputHandle}) {
    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata>? entry = _audioOutputs.entryOf(outputHandle);
    if (entry == null) {
      return kTiRtcErrorOk;
    }
    final int code = _nativeApi?.destroyAudioOutput(outputHandle: entry.pointer) ?? kTiRtcErrorOk;
    if (code != kTiRtcErrorOk) {
      return code;
    }
    entry.metadata?.callbacks?.close();
    _audioOutputs.remove(outputHandle);
    return kTiRtcErrorOk;
  }

  int setAudioOutputObserver({
    required int handle,
    required void Function(int state) onStateChanged,
    required TiRtcErrorCallback onError,
  }) {
    final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata>? entry = _audioOutputs.entryOf(handle);
    if (!hasSharedCoreLease) {
      return kTiRtcHostErrorRuntimeNotInitialized;
    }
    if (entry == null) {
      return kTiRtcHostErrorObjectReleased;
    }

    final TiRtcAudioOutputCallbacks? previousCallbacks = entry.metadata?.callbacks;
    if (_nativeApi == null) {
      return kTiRtcErrorOk;
    }

    final TiRtcAudioOutputCallbacks callbacks = TiRtcAudioOutputCallbacks(
      handle: handle,
      onStateChanged: onStateChanged,
      onError: onError,
    );
    final int code = _nativeApi!.setAudioOutputObserver(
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

  Pointer<Void>? nativeAudioOutputHandle(int handle) => _audioOutputs.entryOf(handle)?.pointer.cast<Void>();
}

final class _AudioOutputMetadata {
  _RouteBinding? binding;
  TiRtcAudioOutputCallbacks? callbacks;
}
