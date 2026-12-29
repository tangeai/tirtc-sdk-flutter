part of '../../tirtc_flutter.dart';

extension on TiRtcAudioCodec {
  int get nativeValue => switch (this) {
        TiRtcAudioCodec.g711a => 1,
        TiRtcAudioCodec.aac => 2,
        TiRtcAudioCodec.pcm => 3,
        TiRtcAudioCodec.opus => 4,
        TiRtcAudioCodec.amr => 5,
      };
}

extension on TiRtcAudioSampleRate {
  int get nativeValue => switch (this) {
        TiRtcAudioSampleRate.rate8k => 8000,
        TiRtcAudioSampleRate.rate16k => 16000,
      };
}

extension on TiRtcAudioChannelCount {
  int get nativeValue => switch (this) {
        TiRtcAudioChannelCount.mono => 1,
      };
}

extension on TiRtcAudioAecMode {
  int get nativeValue => switch (this) {
        TiRtcAudioAecMode.disabled => 0,
        TiRtcAudioAecMode.enabled => 1,
      };
}

extension on TiRtcAudioAgcLevel {
  int get nativeValue => switch (this) {
        TiRtcAudioAgcLevel.disabled => 0,
        TiRtcAudioAgcLevel.low => 1,
        TiRtcAudioAgcLevel.medium => 2,
        TiRtcAudioAgcLevel.high => 3,
      };
}

extension on TiRtcAudioAnsLevel {
  int get nativeValue => switch (this) {
        TiRtcAudioAnsLevel.disabled => 0,
        TiRtcAudioAnsLevel.low => 1,
        TiRtcAudioAnsLevel.medium => 2,
        TiRtcAudioAnsLevel.high => 3,
      };
}

extension on TiRtcAudioInputMode {
  int get nativeValue => switch (this) {
        TiRtcAudioInputMode.builtIn => 0,
        TiRtcAudioInputMode.custom => 1,
      };
}

extension on TiRtcAudioInputOptions {
  int? get runtimeCodec => switch (media) {
        -1 => codec.nativeValue,
        1 => TiRtcAudioCodec.pcm.nativeValue,
        2 => TiRtcAudioCodec.g711a.nativeValue,
        3 => TiRtcAudioCodec.aac.nativeValue,
        4 => TiRtcAudioCodec.opus.nativeValue,
        5 => TiRtcAudioCodec.amr.nativeValue,
        _ => null,
      };
}

// Host input seams consume backend encoder IDs on all supported platforms.
const int _h264InputEncoderId = 1;
const int _mjpegInputEncoderId = 2;

extension on TiRtcVideoInputOptions {
  int? get encoderCodec => switch (media) {
        66 => _h264InputEncoderId,
        65 => _mjpegInputEncoderId,
        _ => null,
      };
}

extension on TiRtcVideoFrameRate {
  int get nativeValue => switch (this) {
        TiRtcVideoFrameRate.fps10 => 10,
        TiRtcVideoFrameRate.fps15 => 15,
        TiRtcVideoFrameRate.fps30 => 30,
      };
}

extension on TiRtcCameraFacing {
  int get nativeValue => switch (this) {
        TiRtcCameraFacing.front => 0,
        TiRtcCameraFacing.back => 1,
      };
}

final class _TiRtcAudioInputController {
  static const int _maxPendingSubmitBytes = 1024 * 1024;

  int? _hostId;
  int _hostInitializationError = kTiRtcErrorOk;
  Future<int>? _hostCreation;
  Future<void> _controlTail = Future<void>.value();
  bool _disposed = false;
  bool _optionsConfigured = false;
  TiRtcInputState _state = TiRtcInputState.idle;
  TiRtcAudioInputOptions _options = const TiRtcAudioInputOptions();
  final Map<int, int> _bindings = <int, int>{};
  Timer? _failureMonitor;
  bool _failurePollPending = false;
  int _failureMonitorGeneration = 0;
  int _pendingSubmitBytes = 0;
  Completer<void>? _pendingSubmitDrain;
  int _submitBarrierCount = 0;

  TiRtcOnInputStateChanged? onStateChanged;
  TiRtcOnInputError? onError;
  TiRtcOnPcmCaptured? onPcmCaptured;

  TiRtcInputState get state => _state;

  Future<int> setOptions(TiRtcAudioInputOptions options) => _serializeControl(() async {
        final int code = await _applyOptions(options);
        final String message =
            '[set_options] nano_media=${options.media} legacy_codec=${options.codec.name} source=${options.media == -1 ? 'legacy' : 'media'} runtime_codec=${options.runtimeCodec} sample_rate=${options.sampleRate.nativeValue} channels=${options.channels.nativeValue} mode=${options.mode.name} capture_enabled=${options.captureEnabled} code=$code';
        if (code == 0) {
          TiRtcLogging.i('TIRTC_FLUTTER_AUDIO_INPUT', message);
        } else {
          TiRtcLogging.w('TIRTC_FLUTTER_AUDIO_INPUT', message);
        }
        return code;
      });

  Future<int> _applyOptions(TiRtcAudioInputOptions options) async {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    if (_state == TiRtcInputState.running) {
      return _emitError(kTiRtcErrorInUse);
    }
    final int? codec = options.runtimeCodec;
    if (codec == null) {
      return _emitError(kTiRtcErrorInvalidArgument);
    }
    if (options.mode == TiRtcAudioInputMode.builtIn && !options.captureEnabled) {
      return _emitError(kTiRtcErrorInvalidArgument);
    }
    final int hostId = await _ensureHostId();
    if (hostId <= 0) {
      return _emitError(-hostId);
    }
    final int code = await TiRtcHostPlatformApi.instance.setAudioInputOptions(
      inputId: hostId,
      codec: codec,
      sampleRate: options.sampleRate.nativeValue,
      channels: options.channels.nativeValue,
      aecMode: options.aecMode.nativeValue,
      agcLevel: options.agcLevel.nativeValue,
      ansLevel: options.ansLevel.nativeValue,
      mode: options.mode.nativeValue,
      captureEnabled: options.captureEnabled,
    );
    if (code == 0) {
      _options = options;
      _optionsConfigured = true;
    }
    return code == 0 ? 0 : _emitError(code);
  }

  Future<int> start() => _serializeControl(_start);

  Future<int> _start() async {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    if (_state == TiRtcInputState.running) {
      return _emitError(kTiRtcErrorInUse);
    }
    if (_bindings.isEmpty) {
      return _emitError(kTiRtcErrorNotBound);
    }
    if (_options.mode == TiRtcAudioInputMode.custom && !_optionsConfigured) {
      return _emitError(kTiRtcErrorNotConfigured);
    }
    final int hostId = await _ensureHostId();
    if (hostId <= 0) {
      return _emitError(-hostId);
    }
    final int code = await TiRtcHostPlatformApi.instance.startAudioInput(inputId: hostId);
    final String message =
        '[start] input_id=$hostId runtime_codec=${_options.runtimeCodec} sample_rate=${_options.sampleRate.nativeValue} channels=${_options.channels.nativeValue} code=$code';
    if (code == 0) {
      TiRtcLogging.i('TIRTC_FLUTTER_AUDIO_INPUT', message);
    } else {
      TiRtcLogging.w('TIRTC_FLUTTER_AUDIO_INPUT', message);
    }
    if (code == 0) {
      _updateState(TiRtcInputState.running);
      _startFailureMonitor(hostId);
      return 0;
    }
    _updateState(TiRtcInputState.failed);
    return _emitError(code);
  }

  Future<int> attach({required TiRtcConn connection, required int streamId}) =>
      _serializeControl(() => _attach(connection: connection, streamId: streamId));

  Future<int> _attach({required TiRtcConn connection, required int streamId}) async {
    final int guardCode = _guardAttach(connection, streamId);
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    if (_bindings[connection._handle] == streamId) {
      return 0;
    }
    if (_bindings.isNotEmpty) {
      return _emitError(kTiRtcErrorInUse);
    }
    final int hostId = await _ensureHostId();
    if (hostId <= 0) {
      return _emitError(-hostId);
    }
    if (!_optionsConfigured) {
      final int optionsCode = await _applyOptions(_options);
      if (optionsCode != 0) {
        return optionsCode;
      }
    }
    final int code = await TiRtcHostPlatformApi.instance.attachAudioInput(
      inputId: hostId,
      nativeConnHandle: connection._handle,
      streamId: streamId,
    );
    if (code == 0) {
      _bindings[connection._handle] = streamId;
      return 0;
    }
    return _emitError(code);
  }

  void setOnPcmCaptured(TiRtcOnPcmCaptured? callback) {
    onPcmCaptured = callback;
    unawaited(_serializeControl(() async {
      final int guardCode = _guardUsable();
      if (guardCode != 0) {
        return guardCode;
      }
      final int? hostId = _hostId;
      if (hostId == null) {
        return kTiRtcErrorOk;
      }
      final int code =
          await TiRtcHostPlatformApi.instance.setAudioInputPcmCallback(inputId: hostId, callback: callback);
      if (code == kTiRtcErrorOk) {
        _hostInitializationError = kTiRtcErrorOk;
      }
      return code == 0 ? 0 : _emitError(code);
    }));
  }

  Future<int> submitPcm(Uint8List pcm) async {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    if (_submitBarrierCount != 0) {
      return _emitError(kTiRtcErrorNotStarted);
    }
    if (pcm.isEmpty || !pcm.lengthInBytes.isEven) {
      return _emitError(kTiRtcErrorInvalidArgument);
    }
    final int? hostId = _hostId;
    if (hostId == null || !_optionsConfigured) {
      return _emitError(kTiRtcErrorNotConfigured);
    }
    if (_bindings.isEmpty) {
      return _emitError(kTiRtcErrorNotBound);
    }
    final int byteCount = pcm.lengthInBytes;
    if (byteCount > _maxPendingSubmitBytes) {
      return _emitError(kTiRtcErrorRangeTooLarge);
    }
    if (_pendingSubmitBytes > _maxPendingSubmitBytes - byteCount) {
      return _emitError(kTiRtcErrorAudioInputBufferFull);
    }
    _pendingSubmitBytes += byteCount;
    _pendingSubmitDrain ??= Completer<void>();
    try {
      late final Uint8List owned;
      try {
        owned = Uint8List.fromList(pcm);
      } on OutOfMemoryError {
        return _emitError(kTiRtcErrorResourceExhausted);
      }
      final int code = await TiRtcHostPlatformApi.instance.submitAudioInputPcm(
        inputId: hostId,
        pcm: owned,
      );
      return code == 0 ? 0 : _emitError(code);
    } finally {
      _pendingSubmitBytes -= byteCount;
      if (_pendingSubmitBytes == 0) {
        _pendingSubmitDrain?.complete();
        _pendingSubmitDrain = null;
      }
    }
  }

  Future<int> detach({required TiRtcConn connection}) => _serializeControl(() => _detach(connection: connection));

  Future<int> _detach({required TiRtcConn connection}) async {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    final int hostId = _hostId ?? 0;
    if (hostId == 0 || !_bindings.containsKey(connection._handle)) {
      return 0;
    }
    if (_state == TiRtcInputState.running) {
      return _emitError(kTiRtcErrorInUse);
    }
    final int code = await TiRtcHostPlatformApi.instance.detachAudioInput(
      inputId: hostId,
      nativeConnHandle: connection._handle,
    );
    if (code == 0 || code == kTiRtcErrorNotBound) {
      _bindings.remove(connection._handle);
      return 0;
    }
    return _emitError(code);
  }

  Future<int> stop() => _serializeWithSubmitBarrier(_stop);

  Future<int> _stop() async {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    final int hostId = _hostId ?? 0;
    if (hostId == 0 || _state != TiRtcInputState.running) {
      _stopFailureMonitor();
      _updateState(TiRtcInputState.stopped);
      return 0;
    }
    await _waitForPendingSubmits();
    final int code = await TiRtcHostPlatformApi.instance.stopAudioInput(inputId: hostId);
    if (code == 0) {
      _stopFailureMonitor();
      _updateState(TiRtcInputState.stopped);
      return 0;
    }
    return _emitError(code);
  }

  Future<int> dispose() => _serializeWithSubmitBarrier(_dispose);

  Future<int> _dispose() async {
    if (_disposed) {
      return kTiRtcErrorOk;
    }
    if (_state == TiRtcInputState.running || _bindings.isNotEmpty) {
      return kTiRtcErrorInUse;
    }
    final int? hostId = _hostId;
    var code = kTiRtcErrorOk;
    if (hostId != null) {
      await _waitForPendingSubmits();
      code = await TiRtcHostPlatformApi.instance.setAudioInputPcmCallback(
        inputId: hostId,
        callback: null,
      );
      if (code != kTiRtcErrorOk) {
        return code;
      }
      code = await TiRtcHostPlatformApi.instance.disposeAudioInput(inputId: hostId);
    }
    if (code != kTiRtcErrorOk) {
      return code;
    }
    _disposed = true;
    _stopFailureMonitor();
    _hostId = null;
    _hostInitializationError = kTiRtcErrorOk;
    _bindings.clear();
    onPcmCaptured = null;
    return kTiRtcErrorOk;
  }

  Future<int> _ensureHostId() {
    if (_hostId != null) {
      return Future<int>.value(
        _hostInitializationError == kTiRtcErrorOk ? _hostId! : -_hostInitializationError,
      );
    }
    final Future<int>? pending = _hostCreation;
    if (pending != null) {
      return pending;
    }
    late final Future<int> creation;
    creation = _createHost().whenComplete(() {
      if (identical(_hostCreation, creation)) {
        _hostCreation = null;
      }
    });
    _hostCreation = creation;
    return creation;
  }

  Future<int> _createHost() async {
    final ({int code, int? inputId}) result = await TiRtcHostPlatformApi.instance.createAudioInput();
    if (result.code != 0 || result.inputId == null) {
      return result.code == 0 ? -kTiRtcErrorResourceExhausted : -result.code;
    }
    final int callbackCode = await TiRtcHostPlatformApi.instance.setAudioInputPcmCallback(
      inputId: result.inputId!,
      callback: onPcmCaptured,
    );
    if (callbackCode != 0) {
      final int disposeCode = await TiRtcHostPlatformApi.instance.disposeAudioInput(inputId: result.inputId!);
      if (disposeCode != kTiRtcErrorOk) {
        _hostId = result.inputId;
        _hostInitializationError = callbackCode;
      }
      return -callbackCode;
    }
    _hostId = result.inputId;
    _hostInitializationError = kTiRtcErrorOk;
    return result.inputId!;
  }

  Future<int> _serializeControl(Future<int> Function() operation) {
    final Future<int> result = _controlTail.then<int>((_) => operation());
    _controlTail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<int> _serializeWithSubmitBarrier(Future<int> Function() operation) {
    _submitBarrierCount += 1;
    return _serializeControl(operation).whenComplete(() {
      _submitBarrierCount -= 1;
    });
  }

  Future<void> _waitForPendingSubmits() =>
      _pendingSubmitBytes == 0 ? Future<void>.value() : _pendingSubmitDrain!.future;

  int _guardAttach(TiRtcConn connection, int streamId) {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return guardCode;
    }
    return 0;
  }

  int _guardUsable() => _disposed ? kTiRtcHostErrorObjectReleased : 0;

  void _startFailureMonitor(int inputId) {
    if (Platform.operatingSystem != 'windows') {
      return;
    }
    _stopFailureMonitor();
    final int generation = _failureMonitorGeneration;
    _failureMonitor = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (_failurePollPending) {
        return;
      }
      _failurePollPending = true;
      unawaited(TiRtcHostPlatformApi.instance.takeInputFailure(inputId: inputId, video: false).then((int code) {
        if (generation == _failureMonitorGeneration &&
            code != 0 &&
            !_disposed &&
            _hostId == inputId &&
            _state == TiRtcInputState.running) {
          _stopFailureMonitor();
          _updateState(TiRtcInputState.failed);
          _emitError(code);
        }
      }).whenComplete(() {
        if (generation == _failureMonitorGeneration) {
          _failurePollPending = false;
        }
      }));
    });
  }

  void _stopFailureMonitor() {
    _failureMonitor?.cancel();
    _failureMonitor = null;
    _failurePollPending = false;
    _failureMonitorGeneration += 1;
  }

  int _emitError(int code) {
    if (code != 0) {
      onError?.call(code, null);
    }
    return code;
  }

  void _updateState(TiRtcInputState nextState) {
    if (_state == nextState) {
      return;
    }
    _state = nextState;
    onStateChanged?.call(nextState);
  }
}

final class _TiRtcVideoInputController {
  _TiRtcVideoInputController() {
    _previewOutput._controller.onViewMounted = _handlePreviewViewMounted;
    _previewOutput._controller.onViewUnmounted = _handlePreviewViewUnmounted;
  }

  int? _hostId;
  bool _disposed = false;
  bool _optionsConfigured = false;
  bool _starting = false;
  bool _previewBound = false;
  bool _previewBoundUsingTexture = false;
  bool _previewPrepared = false;
  Future<int>? _previewBindFuture;
  TiRtcInputState _state = TiRtcInputState.idle;
  TiRtcVideoInputOptions _options = const TiRtcVideoInputOptions();
  final Set<int> _bindings = <int>{};
  final TiRtcVideoOutput _previewOutput = TiRtcVideoOutput();
  Size? _outputSize;
  int? _outputFps;
  Timer? _failureMonitor;
  bool _failurePollPending = false;
  int _failureMonitorGeneration = 0;

  TiRtcOnInputStateChanged? onStateChanged;
  TiRtcOnVideoInputActualConfigChanged? onActualConfigChanged;
  TiRtcOnInputError? onError;

  TiRtcInputState get state => _state;
  Size? get outputSize => _outputSize;
  int? get outputFps => _outputFps;

  Future<int> setOptions(TiRtcVideoInputOptions options) async {
    final int code = await _applyOptions(options);
    final String message =
        '[set_options] nano_media=${options.media} encoder_id=${options.encoderCodec} width=${options.width} height=${options.height} fps=${options.frameRate.nativeValue} code=$code';
    if (code == 0) {
      TiRtcLogging.i('TIRTC_FLUTTER_VIDEO_INPUT', message);
    } else {
      TiRtcLogging.w('TIRTC_FLUTTER_VIDEO_INPUT', message);
    }
    return code;
  }

  Future<int> _applyOptions(TiRtcVideoInputOptions options) async {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    if (_state == TiRtcInputState.running || _bindings.isNotEmpty) {
      return _emitError(kTiRtcErrorInUse);
    }
    final int? codec = options.encoderCodec;
    if (codec == null) {
      return _emitError(kTiRtcErrorInvalidArgument);
    }
    final int hostId = await _ensureHostId();
    if (hostId <= 0) {
      return _emitError(-hostId);
    }
    final int code = await TiRtcHostPlatformApi.instance.setVideoInputOptions(
      inputId: hostId,
      codec: codec,
      width: options.width,
      height: options.height,
      frameRate: options.frameRate.nativeValue,
      bitrateKbps: options.bitrateKbps,
      cameraFacing: options.cameraFacing.nativeValue,
    );
    if (code == 0) {
      if (_previewBound && _usesPlatformPreviewTextureFor(_options) != _usesPlatformPreviewTextureFor(options)) {
        await _unbindPreviewIfNeeded();
      }
      _options = options;
      _optionsConfigured = true;
      _previewOutput._controller.setPreviewRenderSize(
        Size(options.width.toDouble(), options.height.toDouble()),
      );
      _previewPrepared = true;
      final int previewCode = await _bindPreviewIfPossible();
      if (previewCode != 0) {
        return _emitError(previewCode);
      }
    }
    return code == 0 ? 0 : _emitError(code);
  }

  Future<int> start() async {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    final int hostId = await _ensureHostId();
    if (hostId <= 0) {
      return _emitError(-hostId);
    }
    _starting = true;
    final int previewCode = await _bindPreviewIfPossible();
    _starting = false;
    if (previewCode != 0) {
      return _emitError(previewCode);
    }
    final int code = await TiRtcHostPlatformApi.instance.startVideoInput(inputId: hostId);
    final String message =
        '[start] input_id=$hostId nano_media=${_options.media} width=${_options.width} height=${_options.height} fps=${_options.frameRate.nativeValue} code=$code';
    if (code == 0) {
      TiRtcLogging.i('TIRTC_FLUTTER_VIDEO_INPUT', message);
    } else {
      TiRtcLogging.w('TIRTC_FLUTTER_VIDEO_INPUT', message);
    }
    if (code == 0) {
      final ({int code, int? fps, Size? size}) actualConfig =
          await TiRtcHostPlatformApi.instance.getVideoInputActualConfig(inputId: hostId);
      if (actualConfig.code != 0 || actualConfig.size == null || actualConfig.fps == null) {
        await TiRtcHostPlatformApi.instance.stopVideoInput(inputId: hostId);
        _previewPrepared = false;
        await _unbindPreviewIfNeeded();
        _updateState(TiRtcInputState.failed);
        return _emitError(
          actualConfig.code == 0 ? kTiRtcHostErrorPlatformInternal : actualConfig.code,
        );
      }
      _updateActualConfig(actualConfig.size!, actualConfig.fps!);
      _previewOutput._controller.setPreviewRenderSize(actualConfig.size);
      _updateState(TiRtcInputState.running);
      _startFailureMonitor(hostId);
      final int previewCode = await _bindPreviewIfPossible();
      if (previewCode != 0) {
        await TiRtcHostPlatformApi.instance.stopVideoInput(inputId: hostId);
        _previewPrepared = false;
        await _unbindPreviewIfNeeded();
        _updateState(TiRtcInputState.failed);
        return _emitError(previewCode);
      }
      return 0;
    }
    _updateState(TiRtcInputState.failed);
    _previewPrepared = false;
    await _unbindPreviewIfNeeded();
    return _emitError(code);
  }

  Future<int> attach({required TiRtcConn connection, required int streamId}) async {
    final int guardCode = _guardAttach(connection, streamId);
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    final int hostId = await _ensureHostId();
    if (hostId <= 0) {
      return _emitError(-hostId);
    }
    if (!_optionsConfigured) {
      final int optionsCode = await setOptions(_options);
      if (optionsCode != 0) {
        return optionsCode;
      }
    }
    final int code = await TiRtcHostPlatformApi.instance.attachVideoInput(
      inputId: hostId,
      nativeConnHandle: connection._handle,
      streamId: streamId,
    );
    if (code == 0) {
      _bindings.add(connection._handle);
      return 0;
    }
    return _emitError(code);
  }

  Future<int> detach({required TiRtcConn connection}) async {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    final int hostId = _hostId ?? 0;
    if (hostId == 0 || !_bindings.contains(connection._handle)) {
      return _emitError(kTiRtcErrorNotBound);
    }
    final int code = await TiRtcHostPlatformApi.instance.detachVideoInput(
      inputId: hostId,
      nativeConnHandle: connection._handle,
    );
    if (code == 0 || code == kTiRtcErrorNotBound) {
      _bindings.remove(connection._handle);
      return 0;
    }
    return _emitError(code);
  }

  Future<int> stop() async {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return _emitError(guardCode);
    }
    final int hostId = _hostId ?? 0;
    if (hostId == 0) {
      _stopFailureMonitor();
      _updateState(TiRtcInputState.stopped);
      return 0;
    }
    _starting = false;
    _previewPrepared = false;
    if (Platform.operatingSystem == 'ohos' && _previewBoundUsingTexture) {
      final int code = await TiRtcHostPlatformApi.instance.stopVideoInput(inputId: hostId);
      await _unbindPreviewIfNeeded();
      if (code == 0) {
        _stopFailureMonitor();
        _updateState(TiRtcInputState.stopped);
        return 0;
      }
      return _emitError(code);
    }
    await _unbindPreviewIfNeeded();
    final int code = await TiRtcHostPlatformApi.instance.stopVideoInput(inputId: hostId);
    if (code == 0) {
      _stopFailureMonitor();
      _updateState(TiRtcInputState.stopped);
      return 0;
    }
    return _emitError(code);
  }

  Widget preview() => _previewOutput.view();

  Future<int> dispose() async {
    if (_disposed) {
      return kTiRtcErrorOk;
    }
    if (_state == TiRtcInputState.running || _starting || _bindings.isNotEmpty || _previewBoundUsingTexture) {
      return kTiRtcErrorInUse;
    }
    // Clear non-texture preview pre-binding residue (created by setOptions) and wait for
    // any in-flight preview bind before synchronously destroying _previewOutput.
    _previewPrepared = false;
    final Future<int>? pendingBind = _previewBindFuture;
    if (pendingBind != null) {
      await pendingBind;
    }
    if (_previewBound) {
      await _unbindPreviewIfNeeded();
    }
    final int previewCode = _previewOutput.dispose();
    if (previewCode != kTiRtcErrorOk) {
      return previewCode;
    }
    final int? hostId = _hostId;
    var code = kTiRtcErrorOk;
    if (hostId != null) {
      code = await TiRtcHostPlatformApi.instance.disposeVideoInput(inputId: hostId);
    }
    if (code != kTiRtcErrorOk) {
      return code;
    }
    _disposed = true;
    _stopFailureMonitor();
    _hostId = null;
    _bindings.clear();
    _starting = false;
    _previewPrepared = false;
    return kTiRtcErrorOk;
  }

  Future<int> _ensureHostId() async {
    if (_hostId != null) {
      return _hostId!;
    }
    final ({int code, int? inputId}) result = await TiRtcHostPlatformApi.instance.createVideoInput();
    if (result.code != 0 || result.inputId == null) {
      return -result.code;
    }
    _hostId = result.inputId;
    return result.inputId!;
  }

  int _guardAttach(TiRtcConn connection, int streamId) {
    final int guardCode = _guardUsable();
    if (guardCode != 0) {
      return guardCode;
    }
    if (_state == TiRtcInputState.running) {
      return kTiRtcErrorInUse;
    }
    if (streamId < 0 || streamId > 15) {
      return kTiRtcErrorInvalidArgument;
    }
    return 0;
  }

  int _guardUsable() => _disposed ? kTiRtcHostErrorObjectReleased : 0;

  void _startFailureMonitor(int inputId) {
    if (Platform.operatingSystem != 'windows') {
      return;
    }
    _stopFailureMonitor();
    final int generation = _failureMonitorGeneration;
    _failureMonitor = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (_failurePollPending) {
        return;
      }
      _failurePollPending = true;
      unawaited(TiRtcHostPlatformApi.instance.takeInputFailure(inputId: inputId, video: true).then((int code) async {
        if (generation == _failureMonitorGeneration &&
            code != 0 &&
            !_disposed &&
            _hostId == inputId &&
            _state == TiRtcInputState.running) {
          _stopFailureMonitor();
          _previewPrepared = false;
          await _unbindPreviewIfNeeded(inputId: inputId);
          _updateState(TiRtcInputState.failed);
          _emitError(code);
        }
      }).whenComplete(() {
        if (generation == _failureMonitorGeneration) {
          _failurePollPending = false;
        }
      }));
    });
  }

  void _stopFailureMonitor() {
    _failureMonitor?.cancel();
    _failureMonitor = null;
    _failurePollPending = false;
    _failureMonitorGeneration += 1;
  }

  Future<void> _handlePreviewViewMounted() async {
    final int code = await _bindPreviewIfPossible();
    if (code != 0) {
      _emitError(code);
    }
  }

  Future<void> _handlePreviewViewUnmounted() => _unbindPreviewIfNeeded();

  Future<int> _bindPreviewIfPossible() async {
    final Future<int>? pending = _previewBindFuture;
    if (pending != null) {
      return pending;
    }
    final Future<int> bindFuture = _bindPreviewIfPossibleInner();
    _previewBindFuture = bindFuture;
    try {
      return await bindFuture;
    } finally {
      if (identical(_previewBindFuture, bindFuture)) {
        _previewBindFuture = null;
      }
    }
  }

  Future<int> _bindPreviewIfPossibleInner() async {
    final int? hostId = _hostId;
    if (_disposed ||
        hostId == null ||
        _previewBound ||
        !_previewOutput._controller.isViewMounted ||
        (!_starting && _state != TiRtcInputState.running && !_previewPrepared)) {
      return 0;
    }

    final bool bindWithTexture = _usesPlatformPreviewTextureFor(_options);
    if (bindWithTexture && _state != TiRtcInputState.running && !_starting) {
      TiRtcLogging.i(
        'flutter_sdk',
        'video_input_preview_bind_deferred reason=platform_texture_not_running '
            'inputId=$hostId state=${_state.name} starting=$_starting prepared=$_previewPrepared',
      );
      return 0;
    }

    final Size renderSize = _outputSize ?? Size(_options.width.toDouble(), _options.height.toDouble());
    _previewOutput._controller.setPreviewRenderSize(renderSize);
    final int renderWidth = renderSize.width.round();
    final int renderHeight = renderSize.height.round();
    final int activateCode = bindWithTexture
        ? await _previewOutput._controller.activateExternalTextureSink()
        : await _previewOutput._controller.activatePreviewSink();
    if (activateCode != 0) {
      return activateCode;
    }
    if (!_shouldKeepPreviewBinding(hostId)) {
      await _deactivatePreviewSink(bindWithTexture);
      return 0;
    }
    if (bindWithTexture && _starting && Platform.operatingSystem != 'ohos') {
      return 0;
    }

    final int previewCode;
    final int? textureId = _previewOutput._controller.textureId;
    if (bindWithTexture) {
      if (textureId == null) {
        await _previewOutput._controller.deactivateExternalTextureSink();
        return kTiRtcHostErrorPlatformInternal;
      }
      previewCode = await TiRtcHostPlatformApi.instance.bindVideoInputPreviewTexture(
        inputId: hostId,
        textureId: textureId,
      );
    } else {
      previewCode = await TiRtcHostPlatformApi.instance.bindVideoInputPreview(
        inputId: hostId,
        nativeVideoOutputHandle: _previewOutput._controller.handle,
      );
    }
    if (previewCode != 0) {
      TiRtcLogging.w(
        'flutter_sdk',
        'video_input_preview_bind_failed inputId=$hostId mode=${bindWithTexture ? 'platform_texture' : 'runtime_vout'} '
            'code=$previewCode textureId=$textureId render=${renderWidth}x$renderHeight',
      );
      await _deactivatePreviewSink(bindWithTexture);
      return previewCode;
    }
    if (!_shouldKeepPreviewBinding(hostId)) {
      if (bindWithTexture) {
        await TiRtcHostPlatformApi.instance.unbindVideoInputPreviewTexture(
          inputId: hostId,
          textureId: textureId,
        );
      } else {
        await TiRtcHostPlatformApi.instance.unbindVideoInputPreview(inputId: hostId);
      }
      await _deactivatePreviewSink(bindWithTexture);
      return 0;
    }

    _previewBound = true;
    _previewBoundUsingTexture = bindWithTexture;
    TiRtcLogging.i(
      'flutter_sdk',
      'video_input_preview_bind_done inputId=$hostId mode=${bindWithTexture ? 'platform_texture' : 'runtime_vout'} '
          'textureId=$textureId render=${renderWidth}x$renderHeight',
    );
    return 0;
  }

  bool _shouldKeepPreviewBinding(int hostId) {
    return !_disposed &&
        _hostId == hostId &&
        _previewOutput._controller.isViewMounted &&
        (_starting || _state == TiRtcInputState.running || _previewPrepared);
  }

  void _updateActualConfig(Size size, int fps) {
    if (_outputSize == size && _outputFps == fps) {
      return;
    }
    _outputSize = size;
    _outputFps = fps;
    onActualConfigChanged?.call(size, fps);
  }

  Future<void> _unbindPreviewIfNeeded({int? inputId}) async {
    final int? hostId = inputId ?? _hostId;
    final bool wasBound = _previewBound;
    final bool wasBoundUsingTexture = _previewBoundUsingTexture;
    final int? textureId = _previewOutput._controller.textureId;
    _previewBound = false;
    _previewBoundUsingTexture = false;
    if (wasBound && hostId != null) {
      if (wasBoundUsingTexture) {
        await TiRtcHostPlatformApi.instance.unbindVideoInputPreviewTexture(
          inputId: hostId,
          textureId: textureId,
        );
      } else {
        await TiRtcHostPlatformApi.instance.unbindVideoInputPreview(inputId: hostId);
      }
    }
    await _deactivatePreviewSink(wasBoundUsingTexture);
  }

  Future<void> _deactivatePreviewSink(bool textureBound) {
    return textureBound
        ? _previewOutput._controller.deactivateExternalTextureSink()
        : _previewOutput._controller.deactivatePreviewSink();
  }

  bool _usesPlatformPreviewTextureFor(TiRtcVideoInputOptions options) {
    if (Platform.operatingSystem == 'ohos') {
      return true;
    }
    if (defaultTargetPlatform == TargetPlatform.android && options.media == 66) {
      return true;
    }
    return false;
  }

  int _emitError(int code) {
    if (code != 0) {
      onError?.call(code, null);
    }
    return code;
  }

  void _updateState(TiRtcInputState nextState) {
    if (_state == nextState) {
      return;
    }
    _state = nextState;
    onStateChanged?.call(nextState);
  }
}
