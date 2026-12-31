part of '../../tirtc_flutter.dart';

final class TiRtcHostPlatformApi {
  TiRtcHostPlatformApi._() {
    _channel.setMethodCallHandler(_handlePlatformCall);
  }

  static final TiRtcHostPlatformApi instance = TiRtcHostPlatformApi._();

  static const String channelName = 'tirtc/platform';
  static const MethodChannel _channel = MethodChannel(channelName);
  final Map<int, TiRtcOnPcmCaptured> _audioInputPcmCallbacks = <int, TiRtcOnPcmCaptured>{};

  static bool debugForceVideoTextureBinding = false;

  Future<Object?> _handlePlatformCall(MethodCall call) async {
    if (call.method != 'audioInputPcmCaptured' || call.arguments is! Map<Object?, Object?>) {
      return null;
    }
    final Map<Object?, Object?> arguments = call.arguments as Map<Object?, Object?>;
    final Object? inputId = arguments['inputId'];
    final Object? pcm = arguments['pcm'];
    if (inputId is int && pcm is Uint8List) {
      _audioInputPcmCallbacks[inputId]?.call(Uint8List.fromList(pcm));
    }
    return null;
  }

  Future<({int code, String? path})> getCacheRootDir() async {
    return _getRuntimeRoot('getCacheRootDir');
  }

  Future<({int code, String? uri})> publishMediaToGallery({
    required String path,
    required String mediaType,
    required String? fileName,
  }) async {
    try {
      final Object? raw = await _channel.invokeMethod<Object?>(
        'publishMediaToGallery',
        <String, Object?>{
          'path': path,
          'mediaType': mediaType,
          'fileName': fileName,
        },
      );
      if (raw is Map<Object?, Object?>) {
        final Object? uri = raw['uri'];
        return (
          code: raw['code'] is int ? raw['code']! as int : kTiRtcHostErrorPlatformInternal,
          uri: uri is String ? uri : null,
        );
      }
      return (code: kTiRtcHostErrorPlatformInternal, uri: null);
    } on MissingPluginException {
      return (code: kTiRtcHostErrorPlatformInternal, uri: null);
    } on PlatformException catch (error) {
      return (code: _platformExceptionCode(error), uri: null);
    }
  }

  Future<({int code, String? path})> _getRuntimeRoot(String method) async {
    try {
      final Object? result = await _channel.invokeMethod<Object?>(method);
      if (result is String) {
        if (result.isEmpty) {
          return (code: kTiRtcHostErrorCacheRootUnavailable, path: null);
        }
        return (code: kTiRtcErrorOk, path: result);
      }
      if (result is int) {
        return (code: result, path: null);
      }
      return (code: kTiRtcHostErrorCacheRootUnavailable, path: null);
    } on MissingPluginException {
      return (code: kTiRtcHostErrorPlatformInternal, path: null);
    } on PlatformException catch (error) {
      return (code: _platformExceptionCode(error), path: null);
    }
  }

  Future<({int code, TiRtcVideoTextureTarget? target})> createVideoTexture() async {
    try {
      final Object? result = await _channel.invokeMethod<Object?>('createVideoTexture');
      if (result is int) {
        if (result >= 0) {
          await _logOhosVideoTextureFailure(phase: 'create', code: kTiRtcErrorOk);
          return (code: kTiRtcErrorOk, target: TiRtcVideoTextureTarget(textureId: result));
        }
        return (code: -result, target: null);
      }
      if (result is Map<Object?, Object?>) {
        final int? textureId = _parseOptionalInt(result['textureId']);
        if (textureId == null || textureId < 0) {
          return (code: kTiRtcHostErrorPlatformInternal, target: null);
        }
        final int? nativeWindowPtr = _parseOptionalInt(result['nativeWindowPtr']);
        final int? callbackPtr = _parseOptionalInt(result['pixelBufferCallbackPtr']);
        final int? contextPtr = _parseOptionalInt(result['pixelBufferContextPtr']);
        final List<TiRtcAndroidVideoDecoderDescriptorData> descriptors =
            _parseDecoderDescriptors(result['decoderDescriptors']);
        await _logOhosVideoTextureFailure(phase: 'create', code: kTiRtcErrorOk);
        return (
          code: kTiRtcErrorOk,
          target: TiRtcVideoTextureTarget(
            textureId: textureId,
            nativeWindowPtr: nativeWindowPtr,
            pixelBufferCallbackPtr: callbackPtr,
            pixelBufferContextPtr: contextPtr,
            decoderDescriptors: descriptors,
          ),
        );
      }
      return (code: kTiRtcHostErrorPlatformInternal, target: null);
    } on MissingPluginException {
      return (code: kTiRtcHostErrorPlatformInternal, target: null);
    } on PlatformException catch (error) {
      return (code: _platformExceptionCode(error), target: null);
    }
  }

  int? _parseOptionalInt(Object? raw) {
    if (raw is int) {
      return raw;
    }
    if (raw is String) {
      return int.tryParse(raw);
    }
    return null;
  }

  List<TiRtcAndroidVideoDecoderDescriptorData> _parseDecoderDescriptors(Object? raw) {
    if (raw is! List<Object?>) {
      return const <TiRtcAndroidVideoDecoderDescriptorData>[];
    }
    final List<TiRtcAndroidVideoDecoderDescriptorData> result = <TiRtcAndroidVideoDecoderDescriptorData>[];
    for (final Object? item in raw) {
      if (item is! Map<Object?, Object?>) {
        continue;
      }
      final Object? name = item['name'];
      final int? codec = _parseOptionalInt(item['codec']);
      if (name is! String || name.isEmpty || codec == null) {
        continue;
      }
      result.add(
        TiRtcAndroidVideoDecoderDescriptorData(
          name: name,
          codec: codec,
          isHardwareAccelerated: _parseOptionalInt(item['isHardwareAccelerated']) ?? -1,
          isSoftwareOnly: _parseOptionalInt(item['isSoftwareOnly']) ?? -1,
          isVendor: _parseOptionalInt(item['isVendor']) ?? -1,
          lowLatencySupport: _parseOptionalInt(item['lowLatencySupport']) ?? -1,
          secureRequired: _parseOptionalInt(item['secureRequired']) ?? -1,
          tunneledRequired: _parseOptionalInt(item['tunneledRequired']) ?? -1,
          isAlias: _parseOptionalInt(item['isAlias']) ?? -1,
        ),
      );
    }
    return result;
  }

  Future<int> disposeVideoTexture({required int textureId}) async {
    if (textureId < 0) {
      return kTiRtcErrorInvalidArgument;
    }
    try {
      final int? code = await _channel.invokeMethod<int>('disposeVideoTexture', <String, Object?>{
        'textureId': textureId,
      });
      final int result = code ?? kTiRtcHostErrorPlatformInternal;
      await _logOhosVideoTextureFailure(
        phase: 'dispose',
        code: result,
      );
      return result;
    } on MissingPluginException {
      return kTiRtcHostErrorPlatformInternal;
    } on PlatformException {
      return kTiRtcHostErrorPlatformInternal;
    }
  }

  Future<({int code, int? inputId})> createAudioInput() => _createInput('createAudioInput');

  Future<({int code, int? inputId})> createVideoInput() => _createInput('createVideoInput');

  Future<int> setAudioInputOptions({
    required int inputId,
    required int codec,
    required int sampleRate,
    required int channels,
    required int aecMode,
    required int agcLevel,
    required int ansLevel,
    required int mode,
    required bool captureEnabled,
  }) {
    return _invokeInputCode(
        'setAudioInputOptions',
        _wireArguments(<String, Object?>{
          'inputId': inputId,
          'codec': codec,
          'sampleRate': sampleRate,
          'channels': channels,
          'aecMode': aecMode,
          'agcLevel': agcLevel,
          'ansLevel': ansLevel,
          'mode': mode,
          'captureEnabled': captureEnabled,
        }));
  }

  Future<int> setAudioInputPcmCallback({
    required int inputId,
    required TiRtcOnPcmCaptured? callback,
  }) async {
    if (callback == null) {
      _audioInputPcmCallbacks.remove(inputId);
    } else {
      _audioInputPcmCallbacks[inputId] = callback;
    }
    final int code = await _invokeInputCode(
      'setAudioInputPcmCallbackEnabled',
      _wireArguments(<String, Object?>{'inputId': inputId, 'enabled': callback != null}),
    );
    TiRtcLogging.i(
      'TIRTC_FLUTTER_AUDIO_INPUT',
      '[set_pcm_callback] input_id=$inputId enabled=${callback != null} code=$code',
    );
    if (code != 0 && callback != null) {
      _audioInputPcmCallbacks.remove(inputId);
    }
    return code;
  }

  Future<int> submitAudioInputPcm({required int inputId, required Uint8List pcm}) => _invokeInputCode(
        'submitAudioInputPcm',
        _wireArguments(<String, Object?>{'inputId': inputId, 'pcm': pcm}),
      );

  Future<int> setVideoInputOptions({
    required int inputId,
    required int codec,
    required int width,
    required int height,
    required int frameRate,
    required int bitrateKbps,
    required int cameraFacing,
  }) {
    return _invokeInputCode(
        'setVideoInputOptions',
        _wireArguments(<String, Object?>{
          'inputId': inputId,
          'codec': codec,
          'width': width,
          'height': height,
          'frameRate': frameRate,
          'bitrateKbps': bitrateKbps,
          'cameraFacing': cameraFacing,
        }));
  }

  Future<int> startAudioInput({required int inputId}) =>
      _invokeInputCode('startAudioInput', _wireArguments(<String, Object?>{'inputId': inputId}));

  Future<int> startVideoInput({required int inputId}) =>
      _invokeInputCode('startVideoInput', _wireArguments(<String, Object?>{'inputId': inputId}));

  Future<int> attachAudioInput({
    required int inputId,
    required int nativeConnHandle,
    required int streamId,
  }) {
    return _invokeInputCode(
        'attachAudioInput',
        _wireArguments(<String, Object?>{
          'inputId': inputId,
          'nativeConnHandle': nativeConnHandle,
          'streamId': streamId,
        }));
  }

  Future<int> attachVideoInput({
    required int inputId,
    required int nativeConnHandle,
    required int streamId,
  }) {
    return _invokeInputCode(
        'attachVideoInput',
        _wireArguments(<String, Object?>{
          'inputId': inputId,
          'nativeConnHandle': nativeConnHandle,
          'streamId': streamId,
        }));
  }

  Future<int> detachAudioInput({
    required int inputId,
    required int nativeConnHandle,
  }) {
    return _invokeInputCode(
        'detachAudioInput',
        _wireArguments(<String, Object?>{
          'inputId': inputId,
          'nativeConnHandle': nativeConnHandle,
        }));
  }

  Future<int> detachVideoInput({
    required int inputId,
    required int nativeConnHandle,
  }) {
    return _invokeInputCode(
        'detachVideoInput',
        _wireArguments(<String, Object?>{
          'inputId': inputId,
          'nativeConnHandle': nativeConnHandle,
        }));
  }

  Future<int> stopAudioInput({required int inputId}) =>
      _invokeInputCode('stopAudioInput', _wireArguments(<String, Object?>{'inputId': inputId}));

  Future<int> stopVideoInput({required int inputId}) =>
      _invokeInputCode('stopVideoInput', _wireArguments(<String, Object?>{'inputId': inputId}));

  Future<int> takeInputFailure({required int inputId, required bool video}) => _invokeInputCode(
        video ? 'takeVideoInputFailure' : 'takeAudioInputFailure',
        _wireArguments(<String, Object?>{'inputId': inputId}),
      );

  Future<int> bindVideoInputPreview({
    required int inputId,
    required int nativeVideoOutputHandle,
  }) {
    return _invokeInputCode(
        'bindVideoInputPreview',
        _wireArguments(<String, Object?>{
          'inputId': inputId,
          'nativeVideoOutputHandle': nativeVideoOutputHandle,
        }));
  }

  Future<int> bindVideoInputPreviewTexture({
    required int inputId,
    required int textureId,
  }) {
    return _invokeInputCode(
        'bindVideoInputPreviewTexture',
        _wireArguments(<String, Object?>{
          'inputId': inputId,
          'textureId': textureId,
        }));
  }

  Future<int> unbindVideoInputPreview({required int inputId}) =>
      _invokeInputCode('unbindVideoInputPreview', _wireArguments(<String, Object?>{'inputId': inputId}));

  Future<void> unbindVideoInputPreviewTexture({
    required int inputId,
    int? textureId,
  }) async {
    try {
      final int? code = await _channel.invokeMethod<int>(
          'unbindVideoInputPreviewTexture',
          _wireArguments(<String, Object?>{
            'inputId': inputId,
            'textureId': textureId,
          }));
      if (textureId != null) {
        await _logOhosVideoTextureFailure(
          phase: 'unbindVideoInputPreviewTexture',
          code: code ?? kTiRtcHostErrorPlatformInternal,
        );
      }
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  Future<({int code, Size? size, int? fps})> getVideoInputActualConfig({required int inputId}) async {
    try {
      final Object? result = await _channel.invokeMethod<Object?>(
        'getVideoInputActualConfig',
        _wireArguments(<String, Object?>{'inputId': inputId}),
      );
      if (result is Map<Object?, Object?>) {
        final int code = result['code'] is int ? result['code'] as int : kTiRtcHostErrorPlatformInternal;
        final Object? width = result['width'];
        final Object? height = result['height'];
        final Object? fps = result['fps'];
        if (code == kTiRtcErrorOk &&
            width is int &&
            height is int &&
            fps is int &&
            width > 0 &&
            height > 0 &&
            fps > 0) {
          return (code: kTiRtcErrorOk, size: Size(width.toDouble(), height.toDouble()), fps: fps);
        }
        return (code: code == kTiRtcErrorOk ? kTiRtcHostErrorPlatformInternal : code, size: null, fps: null);
      }
      return (code: kTiRtcHostErrorPlatformInternal, size: null, fps: null);
    } on MissingPluginException {
      return (code: kTiRtcHostErrorPlatformInternal, size: null, fps: null);
    } on PlatformException catch (error) {
      return (code: _platformExceptionCode(error), size: null, fps: null);
    }
  }

  Future<int> disposeAudioInput({required int inputId}) =>
      _invokeInputCode('disposeAudioInput', _wireArguments(<String, Object?>{'inputId': inputId}));

  Future<int> disposeVideoInput({required int inputId}) =>
      _invokeInputCode('disposeVideoInput', _wireArguments(<String, Object?>{'inputId': inputId}));

  Future<int> retainOutputAudioSession() async {
    try {
      final int? code = await _channel.invokeMethod<int>('retainOutputAudioSession');
      return code ?? kTiRtcErrorOk;
    } on MissingPluginException {
      return kTiRtcHostErrorPlatformInternal;
    } on PlatformException catch (error) {
      return _platformExceptionCode(error);
    }
  }

  Future<int> releaseOutputAudioSession() async {
    try {
      final int? code = await _channel.invokeMethod<int>('releaseOutputAudioSession');
      return code ?? kTiRtcErrorOk;
    } on MissingPluginException {
      return kTiRtcHostErrorPlatformInternal;
    } on PlatformException catch (error) {
      return _platformExceptionCode(error);
    }
  }

  int _platformExceptionCode(PlatformException error) {
    final Object? details = error.details;
    if (details is int) {
      return details;
    }
    return kTiRtcHostErrorPlatformInternal;
  }

  Future<({int code, int? inputId})> _createInput(String method) async {
    try {
      final Object? result = await _channel.invokeMethod<Object?>(method);
      if (result is int) {
        if (result > 0) {
          return (code: kTiRtcErrorOk, inputId: result);
        }
        return (code: result < 0 ? -result : kTiRtcHostErrorPlatformInternal, inputId: null);
      }
      if (result is String) {
        final int? inputId = int.tryParse(result);
        if (inputId != null && inputId > 0) {
          return (code: kTiRtcErrorOk, inputId: inputId);
        }
        return (code: kTiRtcOhosHostErrorInvalidArgument, inputId: null);
      }
      return (code: kTiRtcHostErrorPlatformInternal, inputId: null);
    } on MissingPluginException {
      return (code: kTiRtcHostErrorPlatformInternal, inputId: null);
    } on PlatformException catch (error) {
      return (code: _platformExceptionCode(error), inputId: null);
    }
  }

  Future<int> _invokeInputCode(String method, Map<String, Object?> arguments) async {
    try {
      final int? code = await _channel.invokeMethod<int>(method, arguments);
      final int result = code ?? kTiRtcHostErrorPlatformInternal;
      if (_isOhos && (method == 'bindVideoInputPreviewTexture' || method == 'unbindVideoInputPreviewTexture')) {
        await _logOhosVideoTextureFailure(phase: method, code: result);
      }
      return result;
    } on MissingPluginException {
      return kTiRtcHostErrorPlatformInternal;
    } on PlatformException catch (error) {
      return _platformExceptionCode(error);
    }
  }

  bool get _isOhos => Platform.operatingSystem == 'ohos';

  Future<void> _logOhosVideoTextureFailure({
    required String phase,
    required int code,
  }) {
    if (!_isOhos || code == kTiRtcErrorOk) {
      return Future<void>.value();
    }
    tiRtcLog(
      level: _kTiRtcLogWarning,
      tag: 'flutter_sdk',
      message: '[video_texture] failed: host operation failed; stage=${jsonEncode(phase)} code=$code',
    );
    return Future<void>.value();
  }

  Map<String, Object?> _wireArguments(Map<String, Object?> arguments) {
    if (!_isOhos) {
      return arguments;
    }
    return arguments.map((String key, Object? value) {
      if (value is int &&
          (key == 'inputId' ||
              key == 'outputHandle' ||
              key == 'nativeConnHandle' ||
              key == 'nativeVideoOutputHandle')) {
        return MapEntry<String, Object?>(key, value.toString());
      }
      return MapEntry<String, Object?>(key, value);
    });
  }
}
