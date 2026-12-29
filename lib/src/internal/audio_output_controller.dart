part of '../../tirtc_flutter.dart';

final class _TiRtcAudioOutputController {
  _TiRtcAudioOutputController()
      : _bridge = TiRtcRuntimeBridge.instance,
        _createResult = TiRtcRuntimeBridge.instance.createAudioOutput() {
    if (_createResult.code == kTiRtcErrorOk) {
      _bridge.setAudioOutputObserver(
        handle: handle,
        onStateChanged: _onNativeStateChanged,
        onError: _onNativeError,
      );
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_AUDIO', operation: 'output_create', code: _createResult.code);
  }

  final TiRtcRuntimeBridge _bridge;
  final ({int code, int handle}) _createResult;
  bool _disposed = false;
  TiRtcAudioOutputState _state = TiRtcAudioOutputState.idle;

  TiRtcOnAudioOutputStateChanged? onStateChanged;
  TiRtcOnAudioOutputError? onError;

  int get handle => _createResult.handle;

  TiRtcAudioOutputState get state => _state;

  int attach({required TiRtcConn connection, required int streamId}) {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return _emitError(guardCode);
    }
    final int code = _bridge.attachAudioOutput(
      outputHandle: handle,
      connectionHandle: connection._handle,
      streamId: streamId,
    );
    if (code != kTiRtcErrorOk) {
      return _emitError(code);
    }
    _updateState(TiRtcAudioOutputState.playing);
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_AUDIO', operation: 'output_attach', code: kTiRtcErrorOk);
    return kTiRtcErrorOk;
  }

  int detach() {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return _emitError(guardCode);
    }
    final int code = _bridge.detachAudioOutput(outputHandle: handle);
    if (code != kTiRtcErrorOk) {
      return _emitError(code);
    }
    _updateState(TiRtcAudioOutputState.idle);
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_AUDIO', operation: 'output_detach', code: kTiRtcErrorOk);
    return kTiRtcErrorOk;
  }

  int configure(TiRtcAudioOutputOptions options) {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return _emitError(guardCode);
    }
    final int code = _bridge.updateAudioOutputOptions(
      outputHandle: handle,
      options: TiRtcAudioOutputOptionsValue(
        agcLevel: options.agcLevel.nativeValue,
        ansLevel: options.ansLevel.nativeValue,
        bufferStrategy: options.bufferStrategy,
        maxBufferWatermarkMs: options.maxBufferWatermarkMs,
        adaptivePlayoutEnabled: options.adaptivePlayoutEnabled,
      ),
    );
    if (code != kTiRtcErrorOk) {
      return _emitError(code);
    }
    return kTiRtcErrorOk;
  }

  int setVolume(int volumePercent) {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return _emitError(guardCode);
    }
    if (volumePercent < 0 || volumePercent > 100) {
      return _emitError(kTiRtcErrorInvalidArgument);
    }
    final int code = _bridge.setAudioOutputVolume(
      outputHandle: handle,
      volumePercent: volumePercent,
    );
    if (code != kTiRtcErrorOk) {
      return _emitError(code);
    }
    return kTiRtcErrorOk;
  }

  TiRtcAudioOutputMetricsResult getMetricsSnapshot() {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return (code: guardCode, snapshot: null);
    }
    return _bridge.getAudioOutputMetricsSnapshot(outputHandle: handle);
  }

  TiRtcAudioOutputContinuityMetricsResult getContinuityMetricsSnapshot() {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return (code: guardCode, snapshot: null);
    }
    return _bridge.getAudioOutputContinuityMetricsSnapshot(outputHandle: handle);
  }

  int resetMetricsSession() {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return guardCode;
    }
    final int code = _bridge.resetAudioOutputMetricsSession(outputHandle: handle);
    if (code != kTiRtcErrorOk) {
      return code;
    }
    return kTiRtcErrorOk;
  }

  TiRtcAudioOutputDebugSnapshotResult getDebugSnapshot() {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return (code: guardCode, snapshot: null);
    }
    return _bridge.getAudioOutputDebugSnapshot(outputHandle: handle);
  }

  int dispose() {
    if (_disposed) {
      return kTiRtcErrorOk;
    }
    var code = kTiRtcErrorOk;
    if (handle != 0) {
      code = _bridge.destroyAudioOutput(outputHandle: handle);
    }
    if (code == kTiRtcErrorOk) {
      _disposed = true;
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_AUDIO', operation: 'output_dispose', code: code);
    return code;
  }

  int _guardUsable() {
    if (_disposed) {
      return kTiRtcHostErrorObjectReleased;
    }
    if (_createResult.code != kTiRtcErrorOk) {
      return _createResult.code;
    }
    return kTiRtcErrorOk;
  }

  int _emitError(int code) {
    if (code != kTiRtcErrorOk) {
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_AUDIO', operation: 'output_operation', code: code);
      onError?.call(code);
    }
    return code;
  }

  void _updateState(TiRtcAudioOutputState nextState) {
    if (_state == nextState) {
      return;
    }
    _state = nextState;
    _tiRtcSdkLog(
      level: nextState == TiRtcAudioOutputState.failed ? _kTiRtcLogError : _kTiRtcLogInfo,
      tag: 'TIRTC_FLUTTER_AUDIO',
      message: '[output_state] state=${nextState.name} error_code=0',
    );
    onStateChanged?.call(nextState);
  }

  void _onNativeStateChanged(int state) {
    final TiRtcAudioOutputState? nextState = switch (state) {
      abi.TI_OUTPUT_STATE_IDLE => TiRtcAudioOutputState.idle,
      abi.TI_OUTPUT_STATE_BUFFERING => TiRtcAudioOutputState.buffering,
      abi.TI_OUTPUT_STATE_DELIVERING => TiRtcAudioOutputState.playing,
      abi.TI_OUTPUT_STATE_FAILED => TiRtcAudioOutputState.failed,
      abi.TI_OUTPUT_STATE_PAUSED => TiRtcAudioOutputState.paused,
      abi.TI_OUTPUT_STATE_COMPLETED => TiRtcAudioOutputState.completed,
      _ => null,
    };
    if (nextState != null) {
      _updateState(nextState);
    }
  }

  void _onNativeError(int code, String? message) {
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_AUDIO', operation: 'output_native_error', code: code);
    onError?.call(code);
  }
}
