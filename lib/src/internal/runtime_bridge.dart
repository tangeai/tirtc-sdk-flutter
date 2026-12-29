import 'generated/runtime_bindings.g.dart' as abi;
import 'dart:ffi';

import 'native_handle_store.dart';
import 'runtime_callbacks.dart';
import '../public/debug_snapshot.dart';
import '../public/metrics.dart';
import '../public/output_buffer_strategy.dart';
import 'native_api.dart';

part 'runtime_bridge_connection.dart';
part 'runtime_bridge_conn_service.dart';
part 'runtime_bridge_audio_output.dart';
part 'runtime_bridge_video_output.dart';

typedef TiRtcLoggingUploadResult = ({int code, String? logId});

typedef _RouteBinding = ({int connectionHandle, int streamId});
typedef TiRtcCreateHandleResult = ({int code, int handle});
typedef TiRtcAudioOutputDebugSnapshotProviderForTesting = TiRtcAudioOutputDebugSnapshotResult Function(
    int outputHandle);
typedef TiRtcVideoOutputDebugSnapshotProviderForTesting = TiRtcVideoOutputDebugSnapshotResult Function(
    int outputHandle);
typedef TiRtcSetConnectLinkModeProviderForTesting = int Function(int mode);
typedef TiRtcSetAudioOutputVolumeProviderForTesting = int Function(
  int outputHandle,
  int volumePercent,
);

final class TiRtcAndroidVideoDecoderDescriptorData {
  const TiRtcAndroidVideoDecoderDescriptorData({
    required this.name,
    required this.codec,
    required this.isHardwareAccelerated,
    required this.isSoftwareOnly,
    required this.isVendor,
    required this.lowLatencySupport,
    required this.secureRequired,
    required this.tunneledRequired,
    required this.isAlias,
  });

  final String name;
  final int codec;
  final int isHardwareAccelerated;
  final int isSoftwareOnly;
  final int isVendor;
  final int lowLatencySupport;
  final int secureRequired;
  final int tunneledRequired;
  final int isAlias;
}

final class TiRtcVideoTextureTarget {
  const TiRtcVideoTextureTarget({
    required this.textureId,
    this.nativeWindowPtr,
    this.pixelBufferCallbackPtr,
    this.pixelBufferContextPtr,
    this.decoderDescriptors = const <TiRtcAndroidVideoDecoderDescriptorData>[],
  });

  final int textureId;
  final int? nativeWindowPtr;
  final int? pixelBufferCallbackPtr;
  final int? pixelBufferContextPtr;
  final List<TiRtcAndroidVideoDecoderDescriptorData> decoderDescriptors;
}

const String kTiRtcFfiHeaderRevision = 'sha256:7effd4391a0c0835d65f92c45638fb3eaa9a0e455a2a50e6e5366c10f1650057';
const int kTiRtcErrorOk = abi.TI_ERROR_OK;
const int kTiRtcErrorInvalidArgument = abi.TI_ERROR_INVALID_ARGUMENT;
const int kTiRtcErrorInUse = abi.TI_ERROR_IN_USE;
const int kTiRtcErrorNotStarted = abi.TI_ERROR_NOT_STARTED;
const int kTiRtcErrorNotConnected = abi.TI_ERROR_NOT_CONNECTED;
const int kTiRtcErrorNotBound = abi.TI_ERROR_NOT_BOUND;
const int kTiRtcErrorNotConfigured = abi.TI_ERROR_NOT_CONFIGURED;
const int kTiRtcErrorRangeTooLarge = abi.TI_ERROR_RANGE_TOO_LARGE;
const int kTiRtcErrorResourceExhausted = abi.TI_ERROR_RESOURCE_EXHAUSTED;
const int kTiRtcErrorAudioInputBufferFull = 6139;
const int kTiRtcHostErrorNativeLibraryUnavailable = 1000;
const int kTiRtcHostErrorPlatformInternal = 1001;
const int kTiRtcHostErrorCacheRootUnavailable = abi.TI_ERROR_NOT_CONFIGURED;
const int kTiRtcHostErrorFileOpenFailed = abi.TI_ERROR_FILE_OPEN_FAILED;
const int kTiRtcHostErrorRuntimeNotInitialized = abi.TI_ERROR_NOT_INITIALIZED;
const int kTiRtcHostErrorRuntimeObjectsLive = abi.TI_ERROR_IN_USE;
const int kTiRtcHostErrorObjectReleased = abi.TI_ERROR_NOT_INITIALIZED;
const int kTiRtcHostErrorViewAlreadyBound = 1010;
const int kTiRtcOhosHostErrorInvalidArgument = 1100;
const int kTiRtcOhosHostErrorHandleUnavailable = 1101;
const int kTiRtcOhosHostErrorSurfaceUnavailable = 1102;
const int kTiRtcOhosHostErrorRenderBindFailed = 1103;
const int kTiRtcOhosHostErrorAlreadyBound = 1104;
const int kTiRtcOhosHostErrorInUse = 1105;
const int kTiRtcOhosHostErrorNotBound = 1106;
const int kTiRtcOutputBufferStrategyAutomatic = abi.TI_OUTPUT_BUFFER_STRATEGY_AUTOMATIC;
const int kTiRtcOutputBufferStrategyNoBuffer = abi.TI_OUTPUT_BUFFER_STRATEGY_NO_BUFFER;
void tiRtcLog({
  required int level,
  required String tag,
  required String message,
}) {
  if (tag.isEmpty || message.isEmpty || !TiRtcRuntimeBridge.instance.hasSharedCoreLease) {
    return;
  }
  TiRtcRuntimeBridge.instance.writeLog(
    level: level,
    tag: tag,
    message: message,
  );
}

final class TiRtcAudioOutputOptionsValue {
  const TiRtcAudioOutputOptionsValue({
    required this.agcLevel,
    required this.ansLevel,
    required this.bufferStrategy,
    required this.maxBufferWatermarkMs,
    required this.adaptivePlayoutEnabled,
  });

  final int agcLevel;
  final int ansLevel;
  final TiRtcOutputBufferStrategy bufferStrategy;
  final int? maxBufferWatermarkMs;
  final bool adaptivePlayoutEnabled;
}

final class TiRtcVideoOutputOptionsValue {
  const TiRtcVideoOutputOptionsValue({
    required this.decoderPreference,
    required this.bufferStrategy,
    required this.maxBufferWatermarkMs,
  });

  final int decoderPreference;
  final TiRtcOutputBufferStrategy bufferStrategy;
  final int? maxBufferWatermarkMs;
}

bool tiRtcIsValidOutputBufferOptions(
  TiRtcOutputBufferStrategy strategy,
  int? maxBufferWatermarkMs,
) {
  if (strategy == TiRtcOutputBufferStrategy.noBuffer) {
    return maxBufferWatermarkMs == null;
  }
  return maxBufferWatermarkMs == null || maxBufferWatermarkMs > 0;
}

final class TiRtcRuntimeBridge {
  TiRtcRuntimeBridge._();

  static final TiRtcRuntimeBridge instance = TiRtcRuntimeBridge._();

  final TiRtcNativeHandleStore<abi.TiRtcConn, _ConnectionMetadata> _connections =
      TiRtcNativeHandleStore<abi.TiRtcConn, _ConnectionMetadata>();
  final TiRtcNativeHandleStore<abi.TiRtcConnService, _ConnServiceMetadata> _connServices =
      TiRtcNativeHandleStore<abi.TiRtcConnService, _ConnServiceMetadata>();
  final TiRtcNativeHandleStore<abi.TiAudioOutput, _AudioOutputMetadata> _audioOutputs =
      TiRtcNativeHandleStore<abi.TiAudioOutput, _AudioOutputMetadata>();
  final TiRtcNativeHandleStore<abi.TiVideoOutput, _VideoOutputMetadata> _videoOutputs =
      TiRtcNativeHandleStore<abi.TiVideoOutput, _VideoOutputMetadata>();

  TiRtcNativeApi? _nativeApi;
  bool _nativeApiResolved = false;
  bool _allowNativeLoadFailureForTesting = false;
  bool _forceNativeDisabledForTesting = false;
  bool _initialized = false;
  bool _cloudStorageInitialized = false;
  bool _consoleLogEnabled = false;
  int _nextFallbackHandle = 1;
  TiRtcAudioOutputDebugSnapshotProviderForTesting? _audioOutputDebugSnapshotProviderForTesting;
  TiRtcVideoOutputDebugSnapshotProviderForTesting? _videoOutputDebugSnapshotProviderForTesting;
  TiRtcSetConnectLinkModeProviderForTesting? _setConnectLinkModeProviderForTesting;
  TiRtcSetAudioOutputVolumeProviderForTesting? _setAudioOutputVolumeProviderForTesting;

  void allowNativeLoadFailureForTesting({required bool enabled}) {
    _allowNativeLoadFailureForTesting = enabled;
    if (!enabled && !_initialized && _nativeApi == null) {
      _nativeApiResolved = false;
    }
  }

  void forceNativeDisabledForTesting({required bool enabled}) {
    _forceNativeDisabledForTesting = enabled;
    if (enabled) {
      _nativeApi = null;
      _nativeApiResolved = true;
    } else if (!_initialized && _nativeApi == null) {
      _nativeApiResolved = false;
    }
  }

  void setDebugSnapshotProvidersForTesting({
    TiRtcAudioOutputDebugSnapshotProviderForTesting? audioProvider,
    TiRtcVideoOutputDebugSnapshotProviderForTesting? videoProvider,
  }) {
    _audioOutputDebugSnapshotProviderForTesting = audioProvider;
    _videoOutputDebugSnapshotProviderForTesting = videoProvider;
  }

  void setConnectLinkModeProviderForTesting(
    TiRtcSetConnectLinkModeProviderForTesting? provider,
  ) {
    _setConnectLinkModeProviderForTesting = provider;
  }

  void setAudioOutputVolumeProviderForTesting(
    TiRtcSetAudioOutputVolumeProviderForTesting? provider,
  ) {
    _setAudioOutputVolumeProviderForTesting = provider;
  }

  int initialize({
    required String appId,
    required String endpoint,
    required bool consoleLogEnabled,
    required String cacheRootDir,
  }) {
    final bool hadSharedCoreLease = hasSharedCoreLease;
    if (cacheRootDir.isEmpty) {
      return kTiRtcHostErrorCacheRootUnavailable;
    }
    final TiRtcNativeApi? nativeApi = _resolveNativeApi();
    if (nativeApi == null && !_allowNativeLoadFailureForTesting) {
      return kTiRtcHostErrorNativeLibraryUnavailable;
    }
    if (nativeApi != null) {
      final int code = nativeApi.initialize(
        appId: appId,
        endpoint: endpoint,
        consoleLogEnabled: consoleLogEnabled,
        cacheRootDir: cacheRootDir,
      );
      if (code != 0) {
        return code;
      }
    }

    _initialized = true;
    if (!hadSharedCoreLease) {
      _consoleLogEnabled = consoleLogEnabled;
    }
    return kTiRtcErrorOk;
  }

  bool get isInitialized => _initialized;

  bool get hasSharedCoreLease => _initialized || _cloudStorageInitialized;

  bool get consoleLogEnabled => _consoleLogEnabled;

  void setCloudStorageInitialized(bool initialized, {bool consoleLogEnabled = false}) {
    final bool hadSharedCoreLease = hasSharedCoreLease;
    _cloudStorageInitialized = initialized;
    if (initialized) {
      if (!hadSharedCoreLease) {
        _consoleLogEnabled = consoleLogEnabled;
      }
      _resolveNativeApi();
    } else if (!_initialized) {
      _consoleLogEnabled = false;
    }
  }

  int shutdown() {
    if (_connections.isNotEmpty || _connServices.isNotEmpty || _audioOutputs.isNotEmpty || _videoOutputs.isNotEmpty) {
      return kTiRtcHostErrorRuntimeObjectsLive;
    }
    if (!_initialized) {
      return kTiRtcHostErrorRuntimeNotInitialized;
    }
    final int code = _nativeApi?.uninitialize() ?? kTiRtcErrorOk;
    if (code != kTiRtcErrorOk) {
      return code;
    }
    _initialized = false;
    if (!_cloudStorageInitialized) {
      _consoleLogEnabled = false;
    }
    return kTiRtcErrorOk;
  }

  int setConnectLinkMode(int mode) {
    final TiRtcSetConnectLinkModeProviderForTesting? testProvider = _setConnectLinkModeProviderForTesting;
    if (testProvider != null) {
      return testProvider(mode);
    }
    final TiRtcNativeApi? nativeApi = _resolveNativeApi();
    if (nativeApi == null) {
      return kTiRtcHostErrorNativeLibraryUnavailable;
    }
    return nativeApi.setConnectLinkMode(mode);
  }

  bool get hasNativeBindings => _nativeApi != null;

  String errorToString(int code) {
    final TiRtcNativeApi? nativeApi = _resolveNativeApi();
    if (nativeApi != null) {
      return nativeApi.errorToString(code);
    }
    return _hostErrorToString(code);
  }

  int writeLog({
    required int level,
    required String tag,
    required String message,
  }) {
    if (!hasSharedCoreLease) {
      return kTiRtcHostErrorRuntimeNotInitialized;
    }
    if (tag.isEmpty || message.isEmpty) {
      return kTiRtcHostErrorPlatformInternal;
    }
    return _nativeApi?.writeLog(level: level, tag: tag, message: message) ?? 0;
  }

  TiRtcLoggingUploadResult uploadLogs() {
    if (!hasSharedCoreLease) {
      return (code: kTiRtcHostErrorRuntimeNotInitialized, logId: null);
    }
    return _nativeApi?.uploadLogs() ?? (code: 0, logId: 'stub-log-$kTiRtcFfiHeaderRevision');
  }

  TiRtcLoggingUploadResult uploadLogsInBackground() {
    final TiRtcNativeApi? nativeApi = _resolveNativeApi();
    if (nativeApi != null) {
      return nativeApi.uploadLogs();
    }
    if (!_initialized) {
      return (code: kTiRtcHostErrorRuntimeNotInitialized, logId: null);
    }
    return (
      code: 0,
      logId: 'stub-log-$kTiRtcFfiHeaderRevision',
    );
  }

  TiRtcNativeApi? _resolveNativeApi() {
    if (_forceNativeDisabledForTesting) {
      _nativeApi = null;
      _nativeApiResolved = true;
      return null;
    }
    if (_nativeApiResolved) {
      return _nativeApi;
    }
    try {
      _nativeApi = TiRtcNativeApi.load();
    } on Object {
      if (!_allowNativeLoadFailureForTesting) {
        _nativeApi = null;
        _nativeApiResolved = true;
        return null;
      }
      _nativeApi = null;
    }
    _nativeApiResolved = true;
    return _nativeApi;
  }

  String _hostErrorToString(int code) {
    switch (code) {
      case kTiRtcErrorOk:
        return 'OK';
      case kTiRtcHostErrorNativeLibraryUnavailable:
        return 'TIRTC_HOST_ERROR_NATIVE_LIBRARY_UNAVAILABLE';
      case kTiRtcHostErrorPlatformInternal:
        return 'TIRTC_HOST_ERROR_PLATFORM_INTERNAL';
      case kTiRtcHostErrorCacheRootUnavailable:
        return 'TI_ERROR_NOT_CONFIGURED';
      case kTiRtcHostErrorFileOpenFailed:
        return 'TI_ERROR_FILE_OPEN_FAILED';
      case kTiRtcHostErrorRuntimeNotInitialized:
        return 'TI_ERROR_NOT_INITIALIZED';
      case kTiRtcHostErrorRuntimeObjectsLive:
        return 'TI_ERROR_IN_USE';
      case kTiRtcHostErrorViewAlreadyBound:
        return 'TIRTC_HOST_ERROR_VIEW_ALREADY_BOUND';
      case kTiRtcOhosHostErrorInvalidArgument:
        return 'TIRTC_OHOS_HOST_ERROR_INVALID_ARGUMENT';
      case kTiRtcOhosHostErrorHandleUnavailable:
        return 'TIRTC_OHOS_HOST_ERROR_HANDLE_UNAVAILABLE';
      case kTiRtcOhosHostErrorSurfaceUnavailable:
        return 'TIRTC_OHOS_HOST_ERROR_SURFACE_UNAVAILABLE';
      case kTiRtcOhosHostErrorRenderBindFailed:
        return 'TIRTC_OHOS_HOST_ERROR_RENDER_BIND_FAILED';
      case kTiRtcOhosHostErrorAlreadyBound:
        return 'TIRTC_OHOS_HOST_ERROR_ALREADY_BOUND';
      case kTiRtcOhosHostErrorInUse:
        return 'TIRTC_OHOS_HOST_ERROR_IN_USE';
      case kTiRtcOhosHostErrorNotBound:
        return 'TIRTC_OHOS_HOST_ERROR_NOT_BOUND';
      default:
        return 'unknown';
    }
  }

  int _guardConnectedConnection(
    TiRtcNativeHandleEntry<abi.TiRtcConn, _ConnectionMetadata>? entry,
  ) {
    if (!_initialized) {
      return kTiRtcHostErrorRuntimeNotInitialized;
    }
    if (entry == null) {
      return kTiRtcHostErrorObjectReleased;
    }
    return kTiRtcErrorOk;
  }

  int _guardAudioOutput(
    TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata>? entry,
  ) {
    if (!hasSharedCoreLease) {
      return kTiRtcHostErrorRuntimeNotInitialized;
    }
    if (entry == null) {
      return kTiRtcHostErrorObjectReleased;
    }
    return kTiRtcErrorOk;
  }

  int _guardVideoOutput(
    TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata>? entry,
  ) {
    if (!hasSharedCoreLease) {
      return kTiRtcHostErrorRuntimeNotInitialized;
    }
    if (entry == null) {
      return kTiRtcHostErrorObjectReleased;
    }
    return kTiRtcErrorOk;
  }

  void _clearConnectionBindings(int handle) {
    for (final TiRtcNativeHandleEntry<abi.TiRtcConnService, _ConnServiceMetadata> serviceEntry
        in _connServices.entries) {
      serviceEntry.metadata?.acceptedConnectionHandles.remove(handle);
    }
    for (final TiRtcNativeHandleEntry<abi.TiAudioOutput, _AudioOutputMetadata> audioEntry in _audioOutputs.entries) {
      if (audioEntry.metadata?.binding?.connectionHandle == handle) {
        audioEntry.metadata?.binding = null;
      }
    }
    for (final TiRtcNativeHandleEntry<abi.TiVideoOutput, _VideoOutputMetadata> videoEntry in _videoOutputs.entries) {
      if (videoEntry.metadata?.binding?.connectionHandle == handle) {
        videoEntry.metadata?.binding = null;
      }
    }
  }

  Pointer<T> _newFallbackPointer<T extends NativeType>() {
    final int address = _nextFallbackHandle++;
    return Pointer<T>.fromAddress(address);
  }
}
