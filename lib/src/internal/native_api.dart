import 'generated/runtime_bindings.g.dart' as abi;
import 'generated/windows_interop_bindings.g.dart' as win;
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import '../public/debug_snapshot.dart';
import '../public/metrics.dart';
import '../public/output_buffer_strategy.dart';

import 'runtime_bridge.dart';
import 'uplink_metrics_mapper.dart';

part 'native_api_mapping.dart';
part 'native_api_loader.dart';

const String kTiRtcAndroidFfiLibraryName = 'libtirtc_media.so';
const String kTiRtcOhosFfiLibraryName = 'libtirtc_media.so';
const String kTiRtcWindowsRuntimeLibraryName = 'tirtc_media.dll';
const String kTiRtcWindowsPluginLibraryName = 'tirtc_flutter_plugin.dll';
const int kTiRtcLogIdCapacity = abi.TI_LOG_ID_CAPACITY;
const int kTiRtcNativeLogInfo = abi.TI_LOG_LEVEL_INFO;

DynamicLibrary tiRtcOpenDynamicLibrary() => _openDynamicLibrary();

void tiRtcFillOutputBufferOptionsForTesting(
  abi.TiOutputBufferOptions target,
  TiRtcOutputBufferStrategy strategy,
  int? maxBufferWatermarkMs,
) {
  _fillOutputBufferOptions(target, strategy, maxBufferWatermarkMs);
}

({int strategy, int hasMaxBufferWatermarkMs, int maxBufferWatermarkMs}) tiRtcEncodeOutputBufferOptionsForTesting(
  TiRtcOutputBufferStrategy strategy,
  int? maxBufferWatermarkMs,
) {
  final Pointer<abi.TiOutputBufferOptions> pointer = calloc<abi.TiOutputBufferOptions>();
  try {
    _fillOutputBufferOptions(pointer.ref, strategy, maxBufferWatermarkMs);
    return (
      strategy: pointer.ref.strategy,
      hasMaxBufferWatermarkMs: pointer.ref.has_max_buffer_watermark_ms,
      maxBufferWatermarkMs: pointer.ref.max_buffer_watermark_ms,
    );
  } finally {
    calloc.free(pointer);
  }
}

final class TiRtcNativeApi {
  TiRtcNativeApi._(DynamicLibrary library) : _bindings = abi.TiRtcRuntimeBindings(library) {
    _verifyMandatorySymbols();
  }

  static TiRtcNativeApi load() {
    try {
      final DynamicLibrary library = _openDynamicLibrary();
      final TiRtcNativeApi api = TiRtcNativeApi._(library);
      return api;
    } on Object catch (error, stackTrace) {
      final TiRtcNativeLoadException exception = TiRtcNativeLoadException(
        error: error,
        stackTrace: stackTrace,
      );
      Error.throwWithStackTrace(exception, stackTrace);
    }
  }

  final abi.TiRtcRuntimeBindings _bindings;

  void _verifyMandatorySymbols() {
    _requireSymbol('tirtc_init', () => _bindings.addresses.tirtc_init.address);
    _requireSymbol('tirtc_uninit', () => _bindings.addresses.tirtc_uninit.address);
    _requireSymbol('tirtc_set_connect_link_mode', () => _bindings.addresses.tirtc_set_connect_link_mode.address);
    _requireSymbol('ti_build_version_string', () => _bindings.addresses.ti_build_version_string.address);
    _requireSymbol('tirtc_conn_create', () => _bindings.addresses.tirtc_conn_create.address);
    _requireSymbol('tirtc_conn_service_start', () => _bindings.addresses.tirtc_conn_service_start.address);
    _requireSymbol('tirtc_conn_service_stop', () => _bindings.addresses.tirtc_conn_service_stop.address);
    _requireSymbol('tirtc_conn_service_destroy', () => _bindings.addresses.tirtc_conn_service_destroy.address);
    _requireSymbol('tirtc_conn_connect', () => _bindings.addresses.tirtc_conn_connect.address);
    _requireSymbol('tirtc_conn_set_callbacks', () => _bindings.addresses.tirtc_conn_set_callbacks.address);
    _requireSymbol('tirtc_conn_disconnect', () => _bindings.addresses.tirtc_conn_disconnect.address);
    _requireSymbol('tirtc_conn_destroy', () => _bindings.addresses.tirtc_conn_destroy.address);
    _requireSymbol('tirtc_conn_send_command', () => _bindings.addresses.tirtc_conn_send_command.address);
    _requireSymbol('tirtc_conn_send_stream_message', () => _bindings.addresses.tirtc_conn_send_stream_message.address);
    _requireSymbol(
        'tirtc_conn_request_video_key_frame', () => _bindings.addresses.tirtc_conn_request_video_key_frame.address);
    _requireSymbol('tirtc_conn_subscribe_video', () => _bindings.addresses.tirtc_conn_subscribe_video.address);
    _requireSymbol('tirtc_conn_unsubscribe_video', () => _bindings.addresses.tirtc_conn_unsubscribe_video.address);
    _requireSymbol('tirtc_conn_subscribe_audio', () => _bindings.addresses.tirtc_conn_subscribe_audio.address);
    _requireSymbol('tirtc_conn_unsubscribe_audio', () => _bindings.addresses.tirtc_conn_unsubscribe_audio.address);
    _requireSymbol(
        'tirtc_conn_get_metrics_snapshot', () => _bindings.addresses.tirtc_conn_get_metrics_snapshot.address);
    _requireSymbol('ti_audio_output_create', () => _bindings.addresses.ti_audio_output_create.address);
    _requireSymbol('ti_audio_output_set_callbacks', () => _bindings.addresses.ti_audio_output_set_callbacks.address);
    _requireSymbol('ti_audio_output_set_options', () => _bindings.addresses.ti_audio_output_set_options.address);
    _requireSymbol('ti_audio_output_set_volume', () => _bindings.addresses.ti_audio_output_set_volume.address);
    _requireSymbol(
        'ti_audio_output_set_buffer_options', () => _bindings.addresses.ti_audio_output_set_buffer_options.address);
    _requireSymbol('ti_audio_output_set_adaptive_playout_enabled',
        () => _bindings.addresses.ti_audio_output_set_adaptive_playout_enabled.address);
    _requireSymbol('tirtc_audio_output_attach', () => _bindings.addresses.tirtc_audio_output_attach.address);
    _requireSymbol('tirtc_audio_output_detach', () => _bindings.addresses.tirtc_audio_output_detach.address);
    _requireSymbol('ti_audio_output_destroy', () => _bindings.addresses.ti_audio_output_destroy.address);
    _requireSymbol('tirtc_audio_output_get_metrics_snapshot',
        () => _bindings.addresses.tirtc_audio_output_get_metrics_snapshot.address);
    _requireSymbol('tirtc_audio_output_get_continuity_metrics_snapshot',
        () => _bindings.addresses.tirtc_audio_output_get_continuity_metrics_snapshot.address);
    _requireSymbol('tirtc_audio_output_reset_metrics_session',
        () => _bindings.addresses.tirtc_audio_output_reset_metrics_session.address);
    _requireSymbol(
        'ti_audio_output_get_debug_snapshot', () => _bindings.addresses.ti_audio_output_get_debug_snapshot.address);
    _requireSymbol('ti_video_output_create', () => _bindings.addresses.ti_video_output_create.address);
    _requireSymbol('ti_video_output_set_callbacks', () => _bindings.addresses.ti_video_output_set_callbacks.address);
    _requireSymbol('ti_video_output_set_options', () => _bindings.addresses.ti_video_output_set_options.address);
    _requireSymbol(
        'ti_video_output_set_buffer_options', () => _bindings.addresses.ti_video_output_set_buffer_options.address);
    _requireSymbol('tirtc_video_output_attach', () => _bindings.addresses.tirtc_video_output_attach.address);
    _requireSymbol('tirtc_video_output_detach', () => _bindings.addresses.tirtc_video_output_detach.address);
    _requireSymbol('ti_video_output_destroy', () => _bindings.addresses.ti_video_output_destroy.address);
    _requireSymbol('tirtc_video_output_get_metrics_snapshot',
        () => _bindings.addresses.tirtc_video_output_get_metrics_snapshot.address);
    _requireSymbol('tirtc_video_output_reset_metrics_session',
        () => _bindings.addresses.tirtc_video_output_reset_metrics_session.address);
    _requireSymbol(
        'ti_video_output_get_debug_snapshot', () => _bindings.addresses.ti_video_output_get_debug_snapshot.address);
    _requireSymbol('ti_logging_write', () => _bindings.addresses.ti_logging_write.address);
    _requireSymbol('ti_logging_upload', () => _bindings.addresses.ti_logging_upload.address);
    _requireSymbol('ti_error_to_string', () => _bindings.addresses.ti_error_to_string.address);
    final String platformSymbol = _platformAudioOutputUseDefaultDeviceSymbolName;
    if (platformSymbol == 'ti_android_audio_output_use_default_device') {
      _requireSymbol(platformSymbol, () => _bindings.addresses.ti_android_audio_output_use_default_device.address);
      _requireSymbol(
        'ti_android_video_output_set_decoder_descriptors',
        () => _bindings.addresses.ti_android_video_output_set_decoder_descriptors.address,
      );
      _requireSymbol(
        'ti_android_video_output_set_native_window',
        () => _bindings.addresses.ti_android_video_output_set_native_window.address,
      );
      _requireSymbol(
        'ti_android_video_output_clear_target',
        () => _bindings.addresses.ti_android_video_output_clear_target.address,
      );
    } else if (platformSymbol == 'ti_apple_audio_output_use_default_device') {
      _requireSymbol(platformSymbol, () => _bindings.addresses.ti_apple_audio_output_use_default_device.address);
      _requireSymbol(
        'ti_apple_video_output_set_pixel_buffer_target',
        () => _bindings.addresses.ti_apple_video_output_set_pixel_buffer_target.address,
      );
      _requireSymbol(
        'ti_apple_video_output_clear_target',
        () => _bindings.addresses.ti_apple_video_output_clear_target.address,
      );
    } else if (platformSymbol == 'ti_ohos_audio_output_use_default_device') {
      _requireSymbol(platformSymbol, () => _bindings.addresses.ti_ohos_audio_output_use_default_device.address);
      _requireSymbol(
        'ti_ohos_video_output_set_native_window',
        () => _bindings.addresses.ti_ohos_video_output_set_native_window.address,
      );
      _requireSymbol(
        'ti_ohos_video_output_clear_target',
        () => _bindings.addresses.ti_ohos_video_output_clear_target.address,
      );
    } else if (platformSymbol == 'ti_windows_audio_output_use_default_device') {
      _requireSymbol(platformSymbol, () => _bindings.addresses.ti_windows_audio_output_use_default_device.address);
    }
  }

  void _requireSymbol(String symbol, int Function() address) {
    try {
      if (address() == 0) {
        throw StateError('resolved null symbol address');
      }
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        TiRtcNativeSymbolLookupException(
          symbol: symbol,
          context: _nativeLoadContext(),
          error: error,
          stackTrace: stackTrace,
        ),
        stackTrace,
      );
    }
  }

  int _useDefaultAudioOutputDevice(Pointer<abi.TiAudioOutput> output) {
    if (Platform.isAndroid) return _bindings.ti_android_audio_output_use_default_device(output);
    if (_tiRtcIsOhos) return _bindings.ti_ohos_audio_output_use_default_device(output);
    if (Platform.isWindows) return _bindings.ti_windows_audio_output_use_default_device(output);
    if (Platform.isIOS || Platform.isMacOS) return _bindings.ti_apple_audio_output_use_default_device(output);
    throw UnsupportedError('Unsupported Flutter TiRTC audio output platform');
  }

  int initialize({
    required String appId,
    required String endpoint,
    required bool consoleLogEnabled,
    required String cacheRootDir,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiRtcInitOptions> options = arena<abi.TiRtcInitOptions>();
      options.ref
        ..app_id = appId.toNativeUtf8(allocator: arena).cast()
        ..endpoint = endpoint.toNativeUtf8(allocator: arena).cast()
        ..cache_root_dir = cacheRootDir.toNativeUtf8(allocator: arena).cast()
        ..console_log_enabled = consoleLogEnabled ? 1 : 0;
      return _bindings.tirtc_init(options);
    });
  }

  int uninitialize() => _bindings.tirtc_uninit();

  int setConnectLinkMode(int mode) {
    return _bindings.tirtc_set_connect_link_mode(mode);
  }

  String nativeVersion() {
    final Pointer<Utf8> value = _bindings.ti_build_version_string().cast();
    if (value == nullptr) {
      return 'unknown';
    }
    final String version = value.toDartString();
    return version.isEmpty ? 'unknown' : version;
  }

  ({int code, Pointer<abi.TiRtcConn> handle}) createConnection() {
    return using((Arena arena) {
      final Pointer<abi.TiRtcConnCreateOptions> options = arena<abi.TiRtcConnCreateOptions>();
      final Pointer<Pointer<abi.TiRtcConn>> outConnection = arena<Pointer<abi.TiRtcConn>>();
      options.ref
        ..callbacks = nullptr
        ..user_data = nullptr;
      final int code = _bindings.tirtc_conn_create(options, outConnection);
      return (code: code, handle: outConnection.value);
    });
  }

  ({int code, Pointer<abi.TiRtcConnService> handle}) startConnService({
    required String deviceId,
    required String deviceSecretKey,
    required String clientId,
    required int maxConnections,
    required Pointer<abi.TiRtcConnServiceCallbacks> callbacks,
    required Pointer<Void> userData,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiRtcConnServiceStartOptions> options = arena<abi.TiRtcConnServiceStartOptions>();
      final Pointer<Pointer<abi.TiRtcConnService>> outService = arena<Pointer<abi.TiRtcConnService>>();
      options.ref
        ..device_id = deviceId.toNativeUtf8(allocator: arena).cast()
        ..device_secret_key = deviceSecretKey.toNativeUtf8(allocator: arena).cast()
        ..max_connections = maxConnections
        ..client_id = clientId.toNativeUtf8(allocator: arena).cast();
      writeLog(
        level: kTiRtcNativeLogInfo,
        tag: 'native_api',
        message: 'conn_service_start route=facade device_id_len=${deviceId.length} '
            'secret_len=${deviceSecretKey.length} client_id_len=${clientId.length} max_connections=$maxConnections',
      );
      final int code = _bindings.tirtc_conn_service_start(
        options,
        callbacks,
        userData,
        outService,
      );
      return (code: code, handle: outService.value);
    });
  }

  int stopConnService({required Pointer<abi.TiRtcConnService> handle}) {
    final int stopCode = _bindings.tirtc_conn_service_stop(handle);
    if (stopCode != 0) {
      return stopCode;
    }
    return _bindings.tirtc_conn_service_destroy(handle);
  }

  int setConnectionCallbacks({
    required Pointer<abi.TiRtcConn> handle,
    required Pointer<abi.TiRtcConnCallbacks> callbacks,
    required Pointer<Void> userData,
  }) {
    return _bindings.tirtc_conn_set_callbacks(handle, callbacks, userData);
  }

  int connect({
    required Pointer<abi.TiRtcConn> handle,
    required String remoteId,
    required String token,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiRtcConnConnectOptions> options = arena<abi.TiRtcConnConnectOptions>();
      options.ref
        ..remote_id = remoteId.toNativeUtf8(allocator: arena).cast()
        ..token = token.toNativeUtf8(allocator: arena).cast();
      return _bindings.tirtc_conn_connect(handle, options);
    });
  }

  int disconnect({required Pointer<abi.TiRtcConn> handle}) {
    return _bindings.tirtc_conn_disconnect(handle);
  }

  int destroyConnection({required Pointer<abi.TiRtcConn> handle}) => _bindings.tirtc_conn_destroy(handle);

  int sendCommand({
    required Pointer<abi.TiRtcConn> handle,
    required int commandId,
    required List<int> data,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiRtcConnCommand> command = arena<abi.TiRtcConnCommand>();
      final Pointer<Uint8> payload = _copyBytes(data, arena);
      command.ref
        ..command = commandId
        ..data = payload
        ..data_size = data.length;
      return _bindings.tirtc_conn_send_command(handle, command);
    });
  }

  int sendStreamMessage({
    required Pointer<abi.TiRtcConn> handle,
    required int streamId,
    required int timestampMs,
    required List<int> data,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiRtcStreamMessage> message = arena<abi.TiRtcStreamMessage>();
      final Pointer<Uint8> payload = _copyBytes(data, arena);
      message.ref
        ..timestamp_ms = timestampMs
        ..data = payload
        ..data_size = data.length;
      return _bindings.tirtc_conn_send_stream_message(handle, streamId, message);
    });
  }

  int requestKeyFrame({
    required Pointer<abi.TiRtcConn> handle,
    required int streamId,
  }) {
    return _bindings.tirtc_conn_request_video_key_frame(handle, streamId);
  }

  int subscribeVideo({
    required Pointer<abi.TiRtcConn> handle,
    required int streamId,
  }) {
    return _bindings.tirtc_conn_subscribe_video(handle, streamId);
  }

  int unsubscribeVideo({
    required Pointer<abi.TiRtcConn> handle,
    required int streamId,
  }) {
    return _bindings.tirtc_conn_unsubscribe_video(handle, streamId);
  }

  int subscribeAudio({
    required Pointer<abi.TiRtcConn> handle,
    required int streamId,
  }) {
    return _bindings.tirtc_conn_subscribe_audio(handle, streamId);
  }

  int unsubscribeAudio({
    required Pointer<abi.TiRtcConn> handle,
    required int streamId,
  }) {
    return _bindings.tirtc_conn_unsubscribe_audio(handle, streamId);
  }

  TiRtcConnMetricsResult getConnectionMetricsSnapshot({
    required Pointer<abi.TiRtcConn> handle,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiRtcConnMetricsSnapshot> nativeSnapshot = arena<abi.TiRtcConnMetricsSnapshot>();
      final int code = _bindings.tirtc_conn_get_metrics_snapshot(handle, nativeSnapshot);
      if (code != 0) {
        return (code: code, snapshot: null);
      }
      return (code: 0, snapshot: _mapConnMetricsSnapshot(nativeSnapshot.ref));
    });
  }

  TiRtcUplinkMetricsResult getUplinkMetricsSnapshot({
    required Pointer<abi.TiRtcConn> handle,
    required int streamId,
    required TiRtcUplinkMediaKind mediaKind,
  }) {
    if (streamId < 0 || streamId > 15) {
      return (code: kTiRtcErrorInvalidArgument, snapshot: null);
    }
    final int nativeMediaKind = switch (mediaKind) {
      TiRtcUplinkMediaKind.audio => abi.TI_RTC_UPLINK_MEDIA_AUDIO,
      TiRtcUplinkMediaKind.encodedAudio => abi.TI_RTC_UPLINK_MEDIA_ENCODED_AUDIO,
      TiRtcUplinkMediaKind.video => abi.TI_RTC_UPLINK_MEDIA_VIDEO,
      TiRtcUplinkMediaKind.encodedVideo => abi.TI_RTC_UPLINK_MEDIA_ENCODED_VIDEO,
    };
    return using((Arena arena) {
      final Pointer<abi.TiRtcUplinkMetricsSnapshot> nativeSnapshot = arena<abi.TiRtcUplinkMetricsSnapshot>();
      final int code = _bindings.tirtc_conn_get_uplink_metrics_snapshot(
        handle,
        streamId,
        nativeMediaKind,
        nativeSnapshot,
      );
      if (code != 0) {
        return (code: code, snapshot: null);
      }
      final TiRtcUplinkMetricsSnapshot? snapshot = mapUplinkMetricsSnapshot(
        routeState: nativeSnapshot.ref.route_state,
        sentToTransportFrames: nativeSnapshot.ref.sent_to_transport_frames,
        droppedNoTransportFrames: nativeSnapshot.ref.dropped_no_transport_frames,
        droppedNoSubscriberFrames: nativeSnapshot.ref.dropped_no_subscriber_frames,
        droppedTransportRejectedFrames: nativeSnapshot.ref.dropped_transport_rejected_frames,
      );
      return snapshot == null ? (code: kTiRtcHostErrorPlatformInternal, snapshot: null) : (code: 0, snapshot: snapshot);
    });
  }

  ({int code, Pointer<abi.TiAudioOutput> handle}) createAudioOutput() {
    return using((Arena arena) {
      final Pointer<Pointer<abi.TiAudioOutput>> outOutput = arena<Pointer<abi.TiAudioOutput>>();
      final int code = _bindings.ti_audio_output_create(outOutput);
      final Pointer<abi.TiAudioOutput> outputHandle = outOutput.value;
      if (code != 0 || outputHandle == nullptr) {
        return (code: code, handle: outputHandle);
      }

      final int deviceCode = _useDefaultAudioOutputDevice(outputHandle);
      if (deviceCode != 0) {
        final int destroyCode = _bindings.ti_audio_output_destroy(outputHandle);
        return (code: destroyCode == 0 ? deviceCode : destroyCode, handle: nullptr);
      }
      return (code: 0, handle: outputHandle);
    });
  }

  int setAudioOutputObserver({
    required Pointer<abi.TiAudioOutput> handle,
    required Pointer<abi.TiAudioOutputCallbacks> callbacks,
    required Pointer<Void> userData,
  }) {
    return _bindings.ti_audio_output_set_callbacks(handle, callbacks, userData);
  }

  int setAudioOutputOptions({
    required Pointer<abi.TiAudioOutput> handle,
    required TiRtcAudioOutputOptionsValue options,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiAudioOutputOptions> nativeOptions = arena<abi.TiAudioOutputOptions>();
      nativeOptions.ref
        ..agc_level = options.agcLevel
        ..ans_level = options.ansLevel;
      final int optionsCode = _bindings.ti_audio_output_set_options(
        handle,
        nativeOptions,
      );
      if (optionsCode != 0) {
        return optionsCode;
      }
      final Pointer<abi.TiOutputBufferOptions> nativeBufferOptions = arena<abi.TiOutputBufferOptions>();
      _fillOutputBufferOptions(
        nativeBufferOptions.ref,
        options.bufferStrategy,
        options.maxBufferWatermarkMs,
      );
      final int bufferCode = _bindings.ti_audio_output_set_buffer_options(handle, nativeBufferOptions);
      if (bufferCode != 0) {
        return bufferCode;
      }
      return _bindings.ti_audio_output_set_adaptive_playout_enabled(
        handle,
        options.adaptivePlayoutEnabled ? 1 : 0,
      );
    });
  }

  int setAudioOutputVolume({
    required Pointer<abi.TiAudioOutput> outputHandle,
    required int volumePercent,
  }) {
    return _bindings.ti_audio_output_set_volume(outputHandle, volumePercent);
  }

  int attachAudioOutput({
    required Pointer<abi.TiAudioOutput> outputHandle,
    required Pointer<abi.TiRtcConn> connectionHandle,
    required int streamId,
  }) {
    return _bindings.tirtc_audio_output_attach(outputHandle, connectionHandle, streamId);
  }

  int detachAudioOutput({
    required Pointer<abi.TiAudioOutput> outputHandle,
  }) {
    return _bindings.tirtc_audio_output_detach(outputHandle);
  }

  TiRtcAudioOutputMetricsResult getAudioOutputMetricsSnapshot({
    required Pointer<abi.TiAudioOutput> outputHandle,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiRtcAudioOutputMetricsSnapshot> nativeSnapshot = arena<abi.TiRtcAudioOutputMetricsSnapshot>();
      final int code = _bindings.tirtc_audio_output_get_metrics_snapshot(
        outputHandle,
        nativeSnapshot,
      );
      if (code != 0) {
        return (code: code, snapshot: null);
      }
      return (
        code: 0,
        snapshot: _mapAudioOutputMetricsSnapshot(nativeSnapshot.ref),
      );
    });
  }

  TiRtcAudioOutputContinuityMetricsResult getAudioOutputContinuityMetricsSnapshot({
    required Pointer<abi.TiAudioOutput> outputHandle,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiRtcAudioOutputContinuityMetricsSnapshot> nativeSnapshot =
          arena<abi.TiRtcAudioOutputContinuityMetricsSnapshot>();
      final int code = _bindings.tirtc_audio_output_get_continuity_metrics_snapshot(
        outputHandle,
        nativeSnapshot,
      );
      if (code != 0) {
        return (code: code, snapshot: null);
      }
      return (
        code: 0,
        snapshot: _mapAudioOutputContinuityMetricsSnapshot(nativeSnapshot.ref),
      );
    });
  }

  int resetAudioOutputMetricsSession({
    required Pointer<abi.TiAudioOutput> outputHandle,
  }) {
    return _bindings.tirtc_audio_output_reset_metrics_session(outputHandle);
  }

  TiRtcAudioOutputDebugSnapshotResult getAudioOutputDebugSnapshot({
    required Pointer<abi.TiAudioOutput> outputHandle,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiAudioOutputDebugSnapshot> nativeSnapshot = arena<abi.TiAudioOutputDebugSnapshot>();
      final int code = _bindings.ti_audio_output_get_debug_snapshot(
        outputHandle,
        nativeSnapshot,
      );
      if (code != 0) {
        return (code: code, snapshot: null);
      }
      return (
        code: 0,
        snapshot: _mapAudioOutputDebugSnapshot(nativeSnapshot.ref),
      );
    });
  }

  int destroyAudioOutput({
    required Pointer<abi.TiAudioOutput> outputHandle,
  }) {
    return _bindings.ti_audio_output_destroy(outputHandle);
  }

  ({int code, Pointer<abi.TiVideoOutput> handle}) createVideoOutput() {
    return using((Arena arena) {
      final Pointer<Pointer<abi.TiVideoOutput>> outOutput = arena<Pointer<abi.TiVideoOutput>>();
      final int code = _bindings.ti_video_output_create(outOutput);
      return (code: code, handle: outOutput.value);
    });
  }

  int setVideoOutputObserver({
    required Pointer<abi.TiVideoOutput> handle,
    required Pointer<abi.TiVideoOutputCallbacks> callbacks,
    required Pointer<Void> userData,
  }) {
    return _bindings.ti_video_output_set_callbacks(handle, callbacks, userData);
  }

  int setVideoOutputOptions({
    required Pointer<abi.TiVideoOutput> handle,
    required TiRtcVideoOutputOptionsValue options,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiVideoOutputOptions> nativeOptions = arena<abi.TiVideoOutputOptions>();
      nativeOptions.ref.decoder_preference = options.decoderPreference;
      final int optionsCode = _bindings.ti_video_output_set_options(
        handle,
        nativeOptions,
      );
      if (optionsCode != 0) {
        return optionsCode;
      }
      final Pointer<abi.TiOutputBufferOptions> nativeBufferOptions = arena<abi.TiOutputBufferOptions>();
      _fillOutputBufferOptions(
        nativeBufferOptions.ref,
        options.bufferStrategy,
        options.maxBufferWatermarkMs,
      );
      return _bindings.ti_video_output_set_buffer_options(handle, nativeBufferOptions);
    });
  }

  int attachVideoOutput({
    required Pointer<abi.TiVideoOutput> outputHandle,
    required Pointer<abi.TiRtcConn> connectionHandle,
    required int streamId,
  }) {
    return _bindings.tirtc_video_output_attach(outputHandle, connectionHandle, streamId);
  }

  int detachVideoOutput({
    required Pointer<abi.TiVideoOutput> outputHandle,
  }) {
    return _bindings.tirtc_video_output_detach(outputHandle);
  }

  TiRtcVideoOutputMetricsResult getVideoOutputMetricsSnapshot({
    required Pointer<abi.TiVideoOutput> outputHandle,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiRtcVideoOutputMetricsSnapshot> nativeSnapshot = arena<abi.TiRtcVideoOutputMetricsSnapshot>();
      final int code = _bindings.tirtc_video_output_get_metrics_snapshot(
        outputHandle,
        nativeSnapshot,
      );
      if (code != 0) {
        return (code: code, snapshot: null);
      }
      return (
        code: 0,
        snapshot: _mapVideoOutputMetricsSnapshot(nativeSnapshot.ref),
      );
    });
  }

  int resetVideoOutputMetricsSession({
    required Pointer<abi.TiVideoOutput> outputHandle,
  }) {
    return _bindings.tirtc_video_output_reset_metrics_session(outputHandle);
  }

  TiRtcVideoOutputDebugSnapshotResult getVideoOutputDebugSnapshot({
    required Pointer<abi.TiVideoOutput> outputHandle,
  }) {
    return using((Arena arena) {
      final Pointer<abi.TiVideoOutputDebugSnapshot> nativeSnapshot = arena<abi.TiVideoOutputDebugSnapshot>();
      final int code = _bindings.ti_video_output_get_debug_snapshot(
        outputHandle,
        nativeSnapshot,
      );
      if (code != 0) {
        return (code: code, snapshot: null);
      }
      return (
        code: 0,
        snapshot: _mapVideoOutputDebugSnapshot(nativeSnapshot.ref),
      );
    });
  }

  int bindVideoOutputTarget({
    required Pointer<abi.TiVideoOutput> outputHandle,
    required TiRtcVideoTextureTarget target,
  }) {
    if (Platform.isAndroid) {
      final int? windowPtr = target.nativeWindowPtr;
      if (windowPtr == null || windowPtr == 0) {
        return kTiRtcHostErrorPlatformInternal;
      }
      final List<TiRtcAndroidVideoDecoderDescriptorData> descriptors = target.decoderDescriptors;
      if (descriptors.isNotEmpty) {
        final int descriptorCode = using((Arena arena) {
          final Pointer<abi.TiAndroidVideoDecoderDescriptor> nativeList =
              arena<abi.TiAndroidVideoDecoderDescriptor>(descriptors.length);
          for (int index = 0; index < descriptors.length; index += 1) {
            final TiRtcAndroidVideoDecoderDescriptorData item = descriptors[index];
            nativeList[index]
              ..name = item.name.toNativeUtf8(allocator: arena).cast()
              ..codec = item.codec
              ..is_hardware_accelerated = item.isHardwareAccelerated
              ..is_software_only = item.isSoftwareOnly
              ..is_vendor = item.isVendor
              ..low_latency_support = item.lowLatencySupport
              ..secure_required = item.secureRequired
              ..tunneled_required = item.tunneledRequired
              ..is_alias = item.isAlias;
          }
          return _bindings.ti_android_video_output_set_decoder_descriptors(
            outputHandle,
            nativeList,
            descriptors.length,
          );
        });
        if (descriptorCode != kTiRtcErrorOk) {
          return descriptorCode;
        }
      }
      return _bindings.ti_android_video_output_set_native_window(
        outputHandle,
        Pointer<abi.ANativeWindow>.fromAddress(windowPtr),
      );
    }
    if (Platform.isIOS || Platform.isMacOS) {
      final int? callbackPtr = target.pixelBufferCallbackPtr;
      final int? contextPtr = target.pixelBufferContextPtr;
      if (callbackPtr == null || callbackPtr == 0 || contextPtr == null || contextPtr == 0) {
        return kTiRtcHostErrorPlatformInternal;
      }
      return _bindings.ti_apple_video_output_set_pixel_buffer_target(
        outputHandle,
        Pointer<Void>.fromAddress(callbackPtr).cast(),
        Pointer<Void>.fromAddress(contextPtr),
        nullptr,
      );
    }
    if (_tiRtcIsOhos) {
      final int? windowPtr = target.nativeWindowPtr;
      if (windowPtr == null || windowPtr == 0) {
        return kTiRtcOhosHostErrorSurfaceUnavailable;
      }
      return _bindings.ti_ohos_video_output_set_native_window(
        outputHandle,
        Pointer<abi.NativeWindow>.fromAddress(windowPtr),
      );
    }
    if (Platform.isWindows) {
      return tiRtcWindowsBindVideoOutputBgraTexture(outputHandle.address, target.textureId);
    }
    return kTiRtcHostErrorPlatformInternal;
  }

  int clearVideoOutputTarget({
    required Pointer<abi.TiVideoOutput> outputHandle,
  }) {
    if (Platform.isAndroid) {
      return _bindings.ti_android_video_output_clear_target(outputHandle);
    }
    if (Platform.isIOS || Platform.isMacOS) {
      return _bindings.ti_apple_video_output_clear_target(outputHandle);
    }
    if (_tiRtcIsOhos) {
      return _bindings.ti_ohos_video_output_clear_target(outputHandle);
    }
    if (Platform.isWindows) {
      return tiRtcWindowsClearVideoOutputBgraTexture(outputHandle.address);
    }
    return kTiRtcErrorOk;
  }

  int destroyVideoOutput({
    required Pointer<abi.TiVideoOutput> outputHandle,
  }) {
    return _bindings.ti_video_output_destroy(outputHandle);
  }

  int writeLog({
    required int level,
    required String tag,
    required String message,
  }) {
    return using((Arena arena) {
      return _bindings.ti_logging_write(
        level,
        tag.toNativeUtf8(allocator: arena).cast(),
        message.toNativeUtf8(allocator: arena).cast(),
      );
    });
  }

  TiRtcLoggingUploadResult uploadLogs() {
    return using((Arena arena) {
      final Pointer<Char> logId = arena<Char>(kTiRtcLogIdCapacity);
      final int code = _bindings.ti_logging_upload(logId, kTiRtcLogIdCapacity);
      if (code != 0) {
        return (code: code, logId: null);
      }
      return (code: code, logId: logId.cast<Utf8>().toDartString());
    });
  }

  String errorToString(int code) {
    final Pointer<Utf8> value = _bindings.ti_error_to_string(code).cast();
    if (value == nullptr) {
      return 'unknown';
    }
    return value.toDartString();
  }
}
