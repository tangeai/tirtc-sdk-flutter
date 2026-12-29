part of '../../tirtc_flutter.dart';

final class _TiRtcConnController {
  _TiRtcConnController()
      : _bridge = TiRtcRuntimeBridge.instance,
        _createResult = TiRtcRuntimeBridge.instance.createConnection() {
    _installCallbacks();
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_RTC', operation: 'connection_create', code: _createResult.code);
  }

  _TiRtcConnController.accepted(int handle)
      : _bridge = TiRtcRuntimeBridge.instance,
        _createResult = (code: kTiRtcErrorOk, handle: handle),
        _state = TiRtcConnState.connected {
    _installCallbacks();
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_RTC', operation: 'connection_accept', code: _createResult.code);
  }

  void _installCallbacks() {
    if (_createResult.code == kTiRtcErrorOk) {
      _bridge.setConnectionCallbacks(
        handle: handle,
        onStateChanged: _onNativeStateChanged,
        onCommand: _onNativeCommand,
        onStreamMessage: _onNativeStreamMessage,
      );
    }
  }

  final TiRtcRuntimeBridge _bridge;
  final ({int code, int handle}) _createResult;
  bool _disposed = false;
  TiRtcConnState _state = TiRtcConnState.idle;
  int _stateErrorCode = kTiRtcErrorOk;

  TiRtcOnConnStateChanged? onStateChanged;
  TiRtcOnConnCommand? onCommand;
  TiRtcOnConnStreamMessage? onStreamMessage;

  int get handle => _createResult.handle;

  TiRtcConnState get state => _state;

  int connect({required String remoteId, required String token}) {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return guardCode;
    }
    if (remoteId.isEmpty || token.isEmpty) {
      return kTiRtcHostErrorPlatformInternal;
    }
    if (_state == TiRtcConnState.connected) {
      return kTiRtcErrorOk;
    }

    final bool useFallbackStateTransitions = !_bridge.hasNativeBindings;
    if (useFallbackStateTransitions) {
      _updateState(TiRtcConnState.connecting, kTiRtcErrorOk);
    }

    final int code = _bridge.connect(
      handle: handle,
      remoteId: remoteId,
      token: token,
    );
    if (code != kTiRtcErrorOk) {
      if (useFallbackStateTransitions) {
        _updateState(TiRtcConnState.idle, kTiRtcErrorOk);
      }
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_RTC', operation: 'connection_connect', code: code);
      return code;
    }

    if (useFallbackStateTransitions) {
      _updateState(TiRtcConnState.connected, kTiRtcErrorOk);
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_RTC', operation: 'connection_connect', code: kTiRtcErrorOk);
    return kTiRtcErrorOk;
  }

  int disconnect() {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return guardCode;
    }
    final int code = _bridge.disconnect(handle: handle);
    if (code != kTiRtcErrorOk) {
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_RTC', operation: 'connection_disconnect', code: code);
      return code;
    }
    if (!_bridge.hasNativeBindings && _state != TiRtcConnState.idle && _state != TiRtcConnState.disconnected) {
      _updateState(TiRtcConnState.disconnected, kTiRtcErrorOk);
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_RTC', operation: 'connection_disconnect', code: kTiRtcErrorOk);
    return kTiRtcErrorOk;
  }

  int dispose() {
    if (_disposed) {
      return kTiRtcErrorOk;
    }
    var code = kTiRtcErrorOk;
    if (handle != 0) {
      code = _bridge.destroyConnection(handle: handle);
    }
    if (code == kTiRtcErrorOk) {
      _disposed = true;
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_RTC', operation: 'connection_dispose', code: code);
    return code;
  }

  int sendCommand({required int commandId, required Uint8List data}) {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return guardCode;
    }
    return _bridge.sendCommand(
      handle: handle,
      commandId: commandId,
      data: data,
    );
  }

  int sendStreamMessage({
    required int streamId,
    required int timestampMs,
    required Uint8List data,
  }) {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return guardCode;
    }
    return _bridge.sendStreamMessage(
      handle: handle,
      streamId: streamId,
      timestampMs: timestampMs,
      data: data,
    );
  }

  int subscribeVideo({required int streamId}) {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return guardCode;
    }
    return _bridge.subscribeVideo(handle: handle, streamId: streamId);
  }

  int unsubscribeVideo({required int streamId}) {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return guardCode;
    }
    return _bridge.unsubscribeVideo(handle: handle, streamId: streamId);
  }

  int subscribeAudio({required int streamId}) {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return guardCode;
    }
    return _bridge.subscribeAudio(handle: handle, streamId: streamId);
  }

  int unsubscribeAudio({required int streamId}) {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return guardCode;
    }
    return _bridge.unsubscribeAudio(handle: handle, streamId: streamId);
  }

  int requestKeyFrame({required int streamId}) {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return guardCode;
    }
    return _bridge.requestKeyFrame(handle: handle, streamId: streamId);
  }

  TiRtcConnMetricsResult getMetricsSnapshot() {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return (code: guardCode, snapshot: null);
    }
    return _bridge.getConnectionMetricsSnapshot(handle: handle);
  }

  TiRtcUplinkMetricsResult getUplinkMetricsSnapshot({
    required int streamId,
    required TiRtcUplinkMediaKind mediaKind,
  }) {
    final int guardCode = _guardUsable();
    if (guardCode != kTiRtcErrorOk) {
      return (code: guardCode, snapshot: null);
    }
    return _bridge.getUplinkMetricsSnapshot(
      handle: handle,
      streamId: streamId,
      mediaKind: mediaKind,
    );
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

  void _updateState(TiRtcConnState nextState, int errorCode) {
    if (_state == nextState && _stateErrorCode == errorCode) {
      return;
    }
    _state = nextState;
    _stateErrorCode = errorCode;
    _tiRtcSdkLog(
      level: errorCode == kTiRtcErrorOk ? _kTiRtcLogInfo : _kTiRtcLogError,
      tag: 'TIRTC_FLUTTER_RTC',
      message: '[connection_state] state=${nextState.name} error_code=$errorCode',
    );
    onStateChanged?.call(nextState, errorCode);
  }

  void _onNativeStateChanged(int state, int errorCode) {
    final TiRtcConnState? nextState = switch (state) {
      abi.TI_RTC_CONN_STATE_IDLE => TiRtcConnState.idle,
      abi.TI_RTC_CONN_STATE_CONNECTING => TiRtcConnState.connecting,
      abi.TI_RTC_CONN_STATE_CONNECTED => TiRtcConnState.connected,
      abi.TI_RTC_CONN_STATE_DISCONNECTED => TiRtcConnState.disconnected,
      _ => null,
    };
    if (nextState != null) {
      _updateState(nextState, errorCode);
    }
  }

  void _onNativeCommand(int commandId, Uint8List data) {
    onCommand?.call(commandId, data);
  }

  void _onNativeStreamMessage(int streamId, int timestampMs, Uint8List data) {
    onStreamMessage?.call(streamId, timestampMs, data);
  }
}
