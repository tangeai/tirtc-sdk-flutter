part of '../../tirtc_flutter.dart';

final class _TiRtcVideoOutputController {
  _TiRtcVideoOutputController()
      : _bridge = TiRtcRuntimeBridge.instance,
        _createResult = TiRtcRuntimeBridge.instance.createVideoOutput() {
    if (_createResult.code == 0) {
      _bridge.setVideoOutputObserver(
        handle: handle,
        onStateChanged: _onNativeStateChanged,
        onOutputSizeChanged: _onNativeOutputSizeChanged,
        onError: _onNativeError,
      );
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_VIDEO', operation: 'output_create', code: _createResult.code);
  }

  final TiRtcRuntimeBridge _bridge;
  final ({int code, int handle}) _createResult;
  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  bool _disposed = false;
  bool _attached = false;
  bool _previewSink = false;
  bool _viewMounted = false;
  bool _bindingTextureHost = false;
  bool _textureBound = false;
  bool _externalTextureSink = false;
  bool _snapshotInFlight = false;
  Future<void>? _textureHostCreation;
  Future<int>? _textureHostUnbinding;
  Future<int>? _textureHostRelease;
  int? _textureId;
  TiRtcVideoOutputState _state = TiRtcVideoOutputState.idle;
  Size? _renderSize;

  TiRtcOnVideoOutputStateChanged? onStateChanged;
  TiRtcOnVideoOutputRenderSizeChanged? onRenderSizeChanged;
  TiRtcOnVideoOutputError? onError;
  Future<void> Function()? onViewMounted;
  Future<void> Function()? onViewUnmounted;

  int get handle => _createResult.handle;

  TiRtcVideoOutputState get state => _state;

  Size? get renderSize => _renderSize;

  int? get textureId => _textureId;

  bool get isViewMounted => _viewMounted;

  int setOptions(TiRtcVideoOutputOptions options) {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    return _bridge.setVideoOutputOptions(
      outputHandle: handle,
      options: TiRtcVideoOutputOptionsValue(
        decoderPreference: options.decoderPreference.nativeValue,
        bufferStrategy: options.bufferStrategy,
        maxBufferWatermarkMs: options.maxBufferWatermarkMs,
      ),
    );
  }

  int attach({required TiRtcConn connection, required int streamId}) {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    final int code = _bridge.attachVideoOutput(
      outputHandle: handle,
      connectionHandle: connection._handle,
      streamId: streamId,
    );
    if (code != 0) {
      return _emitError(code);
    }
    didAttachMediaSource();
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_VIDEO', operation: 'output_attach', code: kTiRtcErrorOk);
    return 0;
  }

  void didAttachMediaSource() {
    if (_attached) return;
    _attached = true;
    _updateRenderSize(null);
    _updateState(TiRtcVideoOutputState.buffering);
    unawaited(_bindTextureHostIfNeeded());
  }

  int detach() {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    final int code = _bridge.detachVideoOutput(outputHandle: handle);
    if (code != 0) {
      return _emitError(code);
    }
    didDetachMediaSource();
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_VIDEO', operation: 'output_detach', code: kTiRtcErrorOk);
    return 0;
  }

  void didDetachMediaSource() {
    if (!_attached) return;
    _attached = false;
    unawaited(_unbindTextureHostAsync());
    _updateRenderSize(null);
    _updateState(TiRtcVideoOutputState.idle);
  }

  Widget buildView() {
    return _TiRtcVideoTextureView(controller: this);
  }

  TiRtcVideoOutputMetricsResult getMetricsSnapshot() {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return (code: guardCode, snapshot: null);
    }
    return _bridge.getVideoOutputMetricsSnapshot(outputHandle: handle);
  }

  int resetMetricsSession() {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return guardCode;
    }
    final int code = _bridge.resetVideoOutputMetricsSession(outputHandle: handle);
    if (code != 0) {
      return code;
    }
    return 0;
  }

  TiRtcVideoOutputDebugSnapshotResult getDebugSnapshot() {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return (code: guardCode, snapshot: null);
    }
    return _bridge.getVideoOutputDebugSnapshot(outputHandle: handle);
  }

  Future<Resp<TiRtcSnapshotFile>> takeSnapshot() {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return Future<Resp<TiRtcSnapshotFile>>.value(Resp<TiRtcSnapshotFile>.failure(guardCode));
    }
    if (_snapshotInFlight) {
      return Future<Resp<TiRtcSnapshotFile>>.value(Resp<TiRtcSnapshotFile>.failure(kTiRtcErrorInUse));
    }
    _snapshotInFlight = true;
    final ({int code, Future<({int code, String? path})> future}) operation =
        _TiRtcMediaFileBridge.instance.takeSnapshot(handle);
    if (operation.code != kTiRtcErrorOk) {
      _snapshotInFlight = false;
      return Future<Resp<TiRtcSnapshotFile>>.value(Resp<TiRtcSnapshotFile>.failure(operation.code));
    }
    return operation.future.then((result) {
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_VIDEO', operation: 'snapshot', code: result.code);
      return result.code == kTiRtcErrorOk && result.path != null
          ? Resp<TiRtcSnapshotFile>.success(TiRtcSnapshotFile._(result.path!))
          : Resp<TiRtcSnapshotFile>.failure(result.code);
    }).whenComplete(() {
      _snapshotInFlight = false;
    });
  }

  int dispose() {
    if (_disposed) {
      return kTiRtcErrorOk;
    }
    if (_snapshotInFlight) {
      return kTiRtcErrorInUse;
    }
    if (_viewMounted ||
        _textureId != null ||
        _textureBound ||
        _bindingTextureHost ||
        _textureHostCreation != null ||
        _textureHostUnbinding != null ||
        _textureHostRelease != null) {
      unawaited(_releaseTextureHostAsync());
      return kTiRtcErrorInUse;
    }
    final int code = handle == 0 ? kTiRtcErrorOk : _bridge.destroyVideoOutput(outputHandle: handle);
    if (code != kTiRtcErrorOk) {
      return code;
    }
    _disposed = true;
    _attached = false;
    _previewSink = false;
    _externalTextureSink = false;
    _viewMounted = false;
    _bindingTextureHost = false;
    _updateRenderSize(null);
    _bumpRevision();
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_VIDEO', operation: 'output_dispose', code: kTiRtcErrorOk);
    return kTiRtcErrorOk;
  }

  Future<int> activatePreviewSink() async {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    _externalTextureSink = false;
    _previewSink = true;
    _updateState(TiRtcVideoOutputState.buffering);
    await _ensureTextureHost();
    await _bindTextureHostIfNeeded();
    return 0;
  }

  Future<int> activateExternalTextureSink() async {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    _previewSink = true;
    _externalTextureSink = true;
    _updateState(TiRtcVideoOutputState.buffering);
    await _ensureTextureHost();
    if (_disposed || !_viewMounted) {
      return kTiRtcHostErrorObjectReleased;
    }
    if (_textureId == null) {
      return _emitError(kTiRtcHostErrorPlatformInternal);
    }
    _updateState(TiRtcVideoOutputState.rendering);
    return 0;
  }

  Future<void> deactivatePreviewSink() async {
    _externalTextureSink = false;
    _previewSink = false;
    await _unbindTextureHostAsync();
    if (!_attached) {
      _updateRenderSize(null);
      _updateState(TiRtcVideoOutputState.idle);
    }
  }

  Future<void> deactivateExternalTextureSink() async {
    _externalTextureSink = false;
    _previewSink = false;
    if (!_attached) {
      _updateRenderSize(null);
      _updateState(TiRtcVideoOutputState.idle);
    }
  }

  void setPreviewRenderSize(Size? size) {
    if (_attached) {
      return;
    }
    _updateRenderSize(size);
  }

  Future<bool> activateView() async {
    if (_disposed) {
      _emitError(kTiRtcHostErrorObjectReleased);
      return false;
    }
    if (_viewMounted) {
      _emitError(kTiRtcHostErrorViewAlreadyBound);
      return false;
    }
    _viewMounted = true;
    if (_attached) {
      _updateState(TiRtcVideoOutputState.buffering);
    } else {
      _bumpRevision();
    }
    unawaited(_ensureTextureHost());
    final Future<void> Function()? mounted = onViewMounted;
    if (mounted != null) {
      unawaited(mounted());
    }
    return true;
  }

  void deactivateView() {
    if (!_viewMounted) {
      return;
    }
    _viewMounted = false;
    _bindingTextureHost = false;
    final Future<void> unmounted = onViewUnmounted?.call() ?? Future<void>.value();
    unawaited(unmounted.whenComplete(_releaseTextureHostAsync));
    if (_attached) {
      unawaited(_markViewUnavailableAfterCurrentLifecycle());
    } else {
      _bumpRevision();
    }
  }

  Future<void> _markViewUnavailableAfterCurrentLifecycle() async {
    await Future<void>.delayed(Duration.zero);
    if (_disposed || _viewMounted || !_attached) {
      return;
    }
    _updateState(TiRtcVideoOutputState.buffering);
  }

  Future<void> _ensureTextureHost() async {
    final Future<void>? currentCreation = _textureHostCreation;
    if (currentCreation != null) {
      await currentCreation;
      return;
    }
    if (_disposed || !_viewMounted || _textureId != null) {
      return;
    }
    final Future<void> creation = _createTextureHost();
    _textureHostCreation = creation;
    await creation.whenComplete(() {
      if (identical(_textureHostCreation, creation)) {
        _textureHostCreation = null;
      }
    });
  }

  Future<void> _createTextureHost() async {
    _bumpRevision();

    final ({int code, int? textureId}) textureResult = await TiRtcHostPlatformApi.instance.createVideoTexture();
    final int? textureId = textureResult.textureId;

    if (_disposed || !_viewMounted) {
      if (textureId != null) {
        unawaited(
          TiRtcHostPlatformApi.instance.disposeVideoTexture(textureId: textureId),
        );
      }
      _bumpRevision();
      return;
    }

    if (textureResult.code != 0) {
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_VIDEO', operation: 'texture_create', code: textureResult.code);
      _emitError(textureResult.code);
      _bumpRevision();
      return;
    }

    if (textureId == null) {
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_VIDEO', operation: 'texture_create', code: kTiRtcHostErrorPlatformInternal);
      _emitError(kTiRtcHostErrorPlatformInternal);
      _bumpRevision();
      return;
    }

    _textureId = textureId;
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_VIDEO', operation: 'texture_create', code: kTiRtcErrorOk);
    if (_attached) {
      _updateState(TiRtcVideoOutputState.buffering);
      unawaited(_bindTextureHostIfNeeded());
    } else {
      _bumpRevision();
    }
  }

  Future<void> _bindTextureHostIfNeeded() async {
    final int? textureId = _textureId;
    if (_disposed ||
        !_viewMounted ||
        (!_attached && !_previewSink) ||
        _externalTextureSink ||
        textureId == null ||
        _bindingTextureHost ||
        _textureBound) {
      return;
    }
    if (!_bridge.hasNativeBindings && !TiRtcHostPlatformApi.debugForceVideoTextureBinding) {
      return;
    }

    _bindingTextureHost = true;
    final int code = await TiRtcHostPlatformApi.instance.bindVideoTexture(
      textureId: textureId,
      outputHandle: handle,
    );
    _bindingTextureHost = false;

    if (_disposed || !_viewMounted || (!_attached && !_previewSink) || _textureId != textureId) {
      if (code == 0) {
        unawaited(
          TiRtcHostPlatformApi.instance.unbindVideoTexture(textureId: textureId),
        );
      }
      return;
    }

    if (code != 0) {
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_VIDEO', operation: 'texture_bind', code: code);
      _emitError(code);
      _bumpRevision();
      return;
    }

    _textureBound = true;
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_VIDEO', operation: 'texture_bind', code: kTiRtcErrorOk);
    _updateState(TiRtcVideoOutputState.rendering);
  }

  Future<int> _unbindTextureHostAsync() {
    final Future<int>? active = _textureHostUnbinding;
    if (active != null) {
      return active;
    }
    late final Future<int> operation;
    operation = _performTextureHostUnbind().whenComplete(() {
      if (identical(_textureHostUnbinding, operation)) {
        _textureHostUnbinding = null;
      }
    });
    _textureHostUnbinding = operation;
    return operation;
  }

  Future<int> _performTextureHostUnbind() async {
    final int? textureId = _textureId;
    final bool shouldUnbind = _textureBound;
    _bindingTextureHost = false;
    if (shouldUnbind && textureId != null) {
      final int code = await TiRtcHostPlatformApi.instance.unbindVideoTexture(textureId: textureId);
      if (code != kTiRtcErrorOk) {
        return code;
      }
    }
    _textureBound = false;
    return kTiRtcErrorOk;
  }

  Future<int> _releaseTextureHostAsync() {
    final Future<int>? active = _textureHostRelease;
    if (active != null) {
      return active;
    }
    late final Future<int> operation;
    operation = _performTextureHostRelease().whenComplete(() {
      if (identical(_textureHostRelease, operation)) {
        _textureHostRelease = null;
      }
    });
    _textureHostRelease = operation;
    return operation;
  }

  Future<int> _performTextureHostRelease() async {
    final int unbindCode = await _unbindTextureHostAsync();
    if (unbindCode != kTiRtcErrorOk) {
      return unbindCode;
    }
    final int? textureId = _textureId;
    if (textureId != null) {
      final int disposeCode = await TiRtcHostPlatformApi.instance.disposeVideoTexture(textureId: textureId);
      if (disposeCode != kTiRtcErrorOk) {
        return disposeCode;
      }
    }
    _textureId = null;
    return kTiRtcErrorOk;
  }

  int _guardUsable() {
    if (_disposed) {
      return kTiRtcHostErrorObjectReleased;
    }
    if (_createResult.code != 0) {
      return _createResult.code;
    }
    return 0;
  }

  int _emitError(int code) {
    if (code != 0) {
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_VIDEO', operation: 'output_operation', code: code);
      onError?.call(code);
    }
    return code;
  }

  void _updateState(TiRtcVideoOutputState nextState) {
    if (_state == nextState) {
      return;
    }
    _state = nextState;
    _tiRtcSdkLog(
      level: nextState == TiRtcVideoOutputState.failed ? _kTiRtcLogError : _kTiRtcLogInfo,
      tag: 'TIRTC_FLUTTER_VIDEO',
      message: '[output_state] state=${nextState.name} error_code=0',
    );
    onStateChanged?.call(nextState);
    _bumpRevision();
  }

  void _updateRenderSize(Size? nextSize) {
    if (_renderSize == nextSize) {
      return;
    }
    _renderSize = nextSize;
    if (nextSize != null) {
      onRenderSizeChanged?.call(nextSize);
    }
    _bumpRevision();
  }

  void _bumpRevision() {
    revision.value = revision.value + 1;
  }

  void _onNativeStateChanged(int state) {
    final TiRtcVideoOutputState? nextState = switch (state) {
      abi.TI_OUTPUT_STATE_IDLE => TiRtcVideoOutputState.idle,
      abi.TI_OUTPUT_STATE_BUFFERING => TiRtcVideoOutputState.buffering,
      abi.TI_OUTPUT_STATE_DELIVERING => TiRtcVideoOutputState.rendering,
      abi.TI_OUTPUT_STATE_FAILED => TiRtcVideoOutputState.failed,
      abi.TI_OUTPUT_STATE_PAUSED => TiRtcVideoOutputState.paused,
      abi.TI_OUTPUT_STATE_COMPLETED => TiRtcVideoOutputState.completed,
      _ => null,
    };
    if (nextState != null) {
      _updateState(nextState);
    }
  }

  void _onNativeOutputSizeChanged(int width, int height) {
    _updateRenderSize(Size(width.toDouble(), height.toDouble()));
  }

  void _onNativeError(int code, String? message) {
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_VIDEO', operation: 'output_native_error', code: code);
    onError?.call(code);
  }
}

extension on TiRtcVideoDecoderPreference {
  int get nativeValue => switch (this) {
        TiRtcVideoDecoderPreference.auto => abi.TI_VIDEO_DECODER_PREFERENCE_AUTO,
        TiRtcVideoDecoderPreference.software => abi.TI_VIDEO_DECODER_PREFERENCE_SOFTWARE,
        TiRtcVideoDecoderPreference.hardware => abi.TI_VIDEO_DECODER_PREFERENCE_HARDWARE,
      };
}
