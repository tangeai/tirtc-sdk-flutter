part of '../../tirtc_flutter.dart';

const int kTiCloudStorageErrorOk = abi.TI_ERROR_OK;
const int kTiCloudStorageErrorInvalidArgument = abi.TI_ERROR_INVALID_ARGUMENT;
const int kTiCloudStorageErrorNotInitialized = abi.TI_ERROR_NOT_INITIALIZED;
const int kTiCloudStorageErrorTokenExpired = abi.TI_ERROR_TOKEN_EXPIRED;
const int kTiCloudStorageErrorAlreadyInitialized = abi.TI_ERROR_ALREADY_INITIALIZED;
const int kTiCloudStorageErrorPermissionDenied = abi.TI_ERROR_PERMISSION_DENIED;
const int kTiCloudStorageErrorInUse = abi.TI_ERROR_IN_USE;
const int kTiCloudStorageErrorNotStarted = abi.TI_ERROR_NOT_STARTED;
const int kTiCloudStorageErrorNotBound = abi.TI_ERROR_NOT_BOUND;
const int kTiCloudStorageErrorNotConfigured = abi.TI_ERROR_NOT_CONFIGURED;
const int kTiCloudStorageErrorResourceExhausted = abi.TI_ERROR_RESOURCE_EXHAUSTED;
const int kTiCloudStorageErrorFileWriteFailed = abi.TI_ERROR_FILE_WRITE_FAILED;
const int kTiCloudStorageErrorUnsupportedFormat = abi.TI_ERROR_UNSUPPORTED_FORMAT;
const int kTiCloudStorageErrorIoFailed = abi.TI_ERROR_IO_FAILED;
const int kTiCloudStorageErrorCancelled = abi.TI_ERROR_CANCELLED;
const int kTiCloudStorageErrorRangeTooLarge = abi.TI_ERROR_RANGE_TOO_LARGE;
const int kTiCloudStorageErrorNoFrame = abi.TI_ERROR_NO_FRAME;
const int kTiCloudStorageErrorNoRecordableMedia = abi.TI_ERROR_NO_RECORDABLE_MEDIA;
const int kTiCloudStorageErrorRecordingOverrun = abi.TI_ERROR_RECORDING_OVERRUN;
const int kTiCloudStorageErrorRecordingUnreadable = abi.TI_CLOUD_STORAGE_ERROR_RECORDING_UNREADABLE;
const int kTiCloudStorageErrorUnavailable = abi.TI_CLOUD_STORAGE_ERROR_UNAVAILABLE;
const int kTiCloudStorageErrorStopped = abi.TI_CLOUD_STORAGE_ERROR_STOPPED;
const int kTiCloudStorageErrorRecordingNotFound = abi.TI_CLOUD_STORAGE_ERROR_RECORDING_NOT_FOUND;
const int kTiCloudStorageErrorRecordingDownloadFailed = abi.TI_CLOUD_STORAGE_ERROR_RECORDING_DOWNLOAD_FAILED;
const int kTiCloudStorageErrorNetworkUnavailable = abi.TI_ERROR_NETWORK_UNAVAILABLE;
const int kTiCloudStorageErrorEndpointDnsResolutionFailed = abi.TI_ERROR_ENDPOINT_DNS_RESOLUTION_FAILED;

final class TiCloudStorageRecordingRange {
  const TiCloudStorageRecordingRange(this.startTimeMs, this.endTimeMs);
  final int startTimeMs;
  final int endTimeMs;
}

enum TiCloudStorageRecordingTrackKind { video, audio }

final class TiCloudStorageRecordingTrack {
  const TiCloudStorageRecordingTrack({required this.kind, required this.channelId});
  final TiCloudStorageRecordingTrackKind kind;
  final int channelId;
}

enum TiCloudStorageRecordingGapReason {
  unknown,
  notFound,
  downloadFailed,
  integrityFailed,
  mediaUnreadable,
  noKeyFrame,
  noRecording,
  decryptionFailed,
  unsupportedMedia,
  trackUnavailable,
}

final class TiCloudStorageRecordingGap {
  const TiCloudStorageRecordingGap({required this.range, required this.tracks, required this.reasons});
  final TiCloudStorageRecordingRange range;
  final List<TiCloudStorageRecordingTrack> tracks;
  final List<TiCloudStorageRecordingGapReason> reasons;
}

final class TiCloudStorageExportProgress {
  const TiCloudStorageExportProgress({required this.fraction, required this.coveredDuration});
  final double fraction;
  final Duration coveredDuration;
}

final class TiCloudStorageExportSegment {
  const TiCloudStorageExportSegment({required this.sourceRange, required this.outputStart, required this.outputEnd});
  final TiCloudStorageRecordingRange sourceRange;
  final Duration outputStart;
  final Duration outputEnd;
}

enum TiCloudStorageExportTermination { exhausted, interrupted, cancelled, failed }

final class TiCloudStorageExportReport {
  const TiCloudStorageExportReport({
    required this.requestedRange,
    required this.coveredDuration,
    required this.segments,
    required this.gaps,
    required this.unprocessedRanges,
    required this.complete,
    required this.termination,
    required this.cause,
  });
  final TiCloudStorageRecordingRange requestedRange;
  final Duration coveredDuration;
  final List<TiCloudStorageExportSegment> segments;
  final List<TiCloudStorageRecordingGap> gaps;
  final List<TiCloudStorageRecordingRange> unprocessedRanges;
  final bool complete;
  final TiCloudStorageExportTermination termination;
  final int cause;
}

final class TiCloudStorageExportOutcome {
  const TiCloudStorageExportOutcome({required this.code, this.file, this.report});
  final int code;
  final TiCloudStorageRecordingFile? file;
  final TiCloudStorageExportReport? report;
}

final class TiCloudStorageRecordingDay {
  const TiCloudStorageRecordingDay({required this.date, required this.hasRecording});
  final String date;
  final bool hasRecording;
}

enum TiCloudStorageReplaySpeed { x0_125, x0_25, x0_5, x1, x2, x4, x8 }

enum TiCloudStorageAudioOutputState { idle, buffering, playing, failed, paused, completed }

enum TiCloudStorageVideoOutputState { idle, buffering, rendering, failed, paused, completed }

int _cloudStorageReplaySpeedToNative(TiCloudStorageReplaySpeed speed) => switch (speed) {
      TiCloudStorageReplaySpeed.x1 => abi.TI_CLOUD_STORAGE_REPLAY_SPEED_1X,
      TiCloudStorageReplaySpeed.x2 => abi.TI_CLOUD_STORAGE_REPLAY_SPEED_2X,
      TiCloudStorageReplaySpeed.x4 => abi.TI_CLOUD_STORAGE_REPLAY_SPEED_4X,
      TiCloudStorageReplaySpeed.x8 => abi.TI_CLOUD_STORAGE_REPLAY_SPEED_8X,
      TiCloudStorageReplaySpeed.x0_5 => abi.TI_CLOUD_STORAGE_REPLAY_SPEED_0_5X,
      TiCloudStorageReplaySpeed.x0_25 => abi.TI_CLOUD_STORAGE_REPLAY_SPEED_0_25X,
      TiCloudStorageReplaySpeed.x0_125 => abi.TI_CLOUD_STORAGE_REPLAY_SPEED_0_125X,
    };

TiCloudStorageAudioOutputState _cloudStorageAudioOutputStateFromRtc(TiRtcAudioOutputState state) => switch (state) {
      TiRtcAudioOutputState.idle => TiCloudStorageAudioOutputState.idle,
      TiRtcAudioOutputState.buffering => TiCloudStorageAudioOutputState.buffering,
      TiRtcAudioOutputState.playing => TiCloudStorageAudioOutputState.playing,
      TiRtcAudioOutputState.failed => TiCloudStorageAudioOutputState.failed,
      TiRtcAudioOutputState.paused => TiCloudStorageAudioOutputState.paused,
      TiRtcAudioOutputState.completed => TiCloudStorageAudioOutputState.completed,
    };

TiCloudStorageVideoOutputState _cloudStorageVideoOutputStateFromRtc(TiRtcVideoOutputState state) => switch (state) {
      TiRtcVideoOutputState.idle => TiCloudStorageVideoOutputState.idle,
      TiRtcVideoOutputState.buffering => TiCloudStorageVideoOutputState.buffering,
      TiRtcVideoOutputState.rendering => TiCloudStorageVideoOutputState.rendering,
      TiRtcVideoOutputState.failed => TiCloudStorageVideoOutputState.failed,
      TiRtcVideoOutputState.paused => TiCloudStorageVideoOutputState.paused,
      TiRtcVideoOutputState.completed => TiCloudStorageVideoOutputState.completed,
    };

final class TiCloudStorageGalleryAsset {
  const TiCloudStorageGalleryAsset._(this.uri);
  final Uri uri;
}

abstract base class _TiCloudStorageMediaFile {
  _TiCloudStorageMediaFile(this.path, TiRtcMediaKind mediaKind)
      : _operations = _createTiRtcMediaFileOperations(path: path, mediaKind: mediaKind);
  final String path;
  final TiRtcMediaFileOperations _operations;
  Future<Resp<TiCloudStorageGalleryAsset>> moveToGallery({String? fileName}) async {
    final Resp<TiRtcGalleryAsset> result = await _moveTiRtcMediaFileToGallery(_operations, fileName: fileName);
    return result.success && result.data != null
        ? Resp<TiCloudStorageGalleryAsset>.success(TiCloudStorageGalleryAsset._(result.data!.uri))
        : Resp<TiCloudStorageGalleryAsset>.failure(result.code ?? kTiCloudStorageErrorIoFailed, result.message);
  }

  Future<int> delete() => _operations.delete();
}

final class TiCloudStorageRecordingFile extends _TiCloudStorageMediaFile {
  TiCloudStorageRecordingFile._(String path, this.duration) : super(path, TiRtcMediaKind.video);
  final Duration duration;
}

final class TiCloudStorageSnapshotFile extends _TiCloudStorageMediaFile {
  TiCloudStorageSnapshotFile._(String path) : super(path, TiRtcMediaKind.image);
}

final class TiCloudStorage {
  TiCloudStorage({required String token}) : _token = token;
  String _token;
  _TiCloudStorageNativeHandle? _handle;
  bool _disposed = false;

  static Future<int> init({required String appId, String endpoint = '', bool consoleLogEnabled = false}) {
    if (appId.isEmpty) return Future<int>.value(kTiCloudStorageErrorInvalidArgument);
    return _TiCloudStorageBridge.instance.initialize(appId, endpoint, consoleLogEnabled);
  }

  static int shutdown() => _TiCloudStorageBridge.instance.shutdown();
  static String errorToString(int code) => TiRtc.errorToString(code);

  int updateToken(String token) {
    if (token.isEmpty) return kTiCloudStorageErrorInvalidArgument;
    final ({int code, _TiCloudStorageNativeHandle? handle}) result = _ensureHandle();
    if (result.handle == null) return result.code;
    final int code = result.handle!.updateToken(token);
    if (code == 0) _token = token;
    return code;
  }

  Future<Resp<List<TiCloudStorageRecordingRange>>> listRecordings({required int startTimeMs, required int endTimeMs}) {
    final ({int code, _TiCloudStorageNativeHandle? handle}) result = _ensureHandle();
    return result.handle == null
        ? Future.value(Resp<List<TiCloudStorageRecordingRange>>.failure(result.code))
        : result.handle!.list(startTimeMs, endTimeMs);
  }

  Future<Resp<List<TiCloudStorageRecordingDay>>> listRecordingDays({
    required String startDate,
    required String endDate,
    String timeZoneId = 'Asia/Shanghai',
  }) {
    final ({int code, _TiCloudStorageNativeHandle? handle}) result = _ensureHandle();
    return result.handle == null
        ? Future.value(Resp<List<TiCloudStorageRecordingDay>>.failure(result.code))
        : result.handle!.listRecordingDays(startDate, endDate, timeZoneId);
  }

  TiCloudStorageReplay createReplay() => TiCloudStorageReplay._(this);

  Resp<TiCloudStorageExportTask> exportRecording({
    required int startTimeMs,
    required int endTimeMs,
    required int videoChannelId,
    int? audioChannelId,
    void Function(double progress)? onProgress,
    void Function(TiCloudStorageExportProgress progress)? onProgressDetail,
    void Function(TiCloudStorageRecordingGap gap)? onRecordingGap,
  }) {
    final ({int code, _TiCloudStorageNativeHandle? handle}) cloudStorage = _ensureHandle();
    if (cloudStorage.handle == null) return Resp<TiCloudStorageExportTask>.failure(cloudStorage.code);
    return TiCloudStorageExportTask._start(cloudStorage.handle!, startTimeMs, endTimeMs, videoChannelId, audioChannelId,
        onProgress, onProgressDetail, onRecordingGap);
  }

  int dispose() {
    if (_disposed) return 0;
    if (_handle == null) {
      _disposed = true;
      _token = '';
      return 0;
    }
    final int code = _handle!.destroy();
    if (code == 0) {
      _disposed = true;
      _handle = null;
      _token = '';
    }
    return code;
  }

  ({int code, _TiCloudStorageNativeHandle? handle}) _ensureHandle() {
    if (_disposed) return (code: kTiCloudStorageErrorNotInitialized, handle: null);
    if (_handle != null) return (code: 0, handle: _handle);
    if (_token.isEmpty) return (code: kTiCloudStorageErrorInvalidArgument, handle: null);
    try {
      final result = _TiCloudStorageNativeHandle.create(_token);
      _handle = result.handle;
      return result;
    } on Object {
      return (code: kTiCloudStorageErrorIoFailed, handle: null);
    }
  }
}

final class TiCloudStorageReplay {
  TiCloudStorageReplay._(this._cloudStorage);
  final TiCloudStorage _cloudStorage;
  _TiCloudStorageReplayNativeHandle? _handle;
  final TiCloudStorageReplayCallbackRouter _callbackRouter = TiCloudStorageReplayCallbackRouter();
  bool _disposed = false;
  TiRawDump? _rawDump;
  final TiRawDumpStartReservation _rawDumpStartReservation = TiRawDumpStartReservation();
  TiCloudStorageReplaySpeed _speed = TiCloudStorageReplaySpeed.x1;
  TiCloudStorageReplaySpeed get speed => _speed;
  int? get currentTimeMs => _callbackRouter.currentTimeMs;
  void Function(int timeMs)? onTimeChanged;
  void Function()? onCompleted;
  void Function(int code)? onError;
  void Function(TiCloudStorageRecordingGap gap)? onRecordingGap;

  int play({required int startTimeMs, required int endTimeMs, int? initialTimeMs}) {
    final result = _ensureHandle();
    final int code = result.handle?.play(startTimeMs, endTimeMs, initialTimeMs) ?? result.code;
    if (code == kTiCloudStorageErrorOk) {
      _callbackRouter.resetPosition();
    }
    _tiRtcSdkOutcome(
      tag: 'TIRTC_FLUTTER_STORE',
      operation: 'replay_play',
      code: code,
      details:
          'range_duration_ms=${endTimeMs - startTimeMs} initial_offset_ms=${(initialTimeMs ?? startTimeMs) - startTimeMs}',
    );
    return code;
  }

  int pause() => _loggedCommand('ti_cloud_storage_replay_pause', 'replay_pause');
  int resume() => _loggedCommand('ti_cloud_storage_replay_resume', 'replay_resume');
  int seek(int timeMs) {
    final result = _ensureHandle();
    final int code = result.handle?.seek(timeMs) ?? result.code;
    if (code == kTiCloudStorageErrorOk) {
      _callbackRouter.resetPosition();
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: 'replay_seek', code: code);
    return code;
  }

  int setSpeed(TiCloudStorageReplaySpeed speed) {
    final result = _ensureHandle();
    if (result.handle == null) return result.code;
    final int code = result.handle!.setSpeed(_cloudStorageReplaySpeedToNative(speed));
    if (code == 0) _speed = speed;
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: 'replay_speed', code: code, details: 'speed=${speed.name}');
    return code;
  }

  Resp<TiCloudStorageRecordingTask> startRecording({required int videoChannelId, int? audioChannelId}) {
    final result = _ensureHandle();
    if (result.handle == null) return Resp<TiCloudStorageRecordingTask>.failure(result.code);
    final ({int code, int address}) native = result.handle!.startRecording(videoChannelId, audioChannelId);
    final int resultCode = native.code == 0 && native.address == 0 ? kTiCloudStorageErrorIoFailed : native.code;
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: 'replay_recording_start', code: resultCode);
    return resultCode == 0
        ? Resp<TiCloudStorageRecordingTask>.success(TiCloudStorageRecordingTask._(native.address, this))
        : Resp<TiCloudStorageRecordingTask>.failure(resultCode);
  }

  int stop() {
    final int code = _command('ti_cloud_storage_replay_stop');
    if (code == 0) {
      _callbackRouter.resetPosition();
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: 'replay_stop', code: code);
    return code;
  }

  int dispose() {
    if (_disposed) return 0;
    final bool hasActiveDump = _rawDump?._released == false;
    if (_rawDumpStartReservation.blocksDispose(hasActiveDump: hasActiveDump)) {
      return kTiCloudStorageErrorInUse;
    }
    if (_handle == null) {
      _disposed = true;
      return 0;
    }
    final int code = _handle!.destroy();
    if (code == 0) {
      _disposed = true;
      _handle = null;
      _callbackRouter.close();
      onTimeChanged = null;
      onCompleted = null;
      onError = null;
      onRecordingGap = null;
    }
    return code;
  }

  int _command(String symbol) {
    final result = _ensureHandle();
    return result.handle?.command(symbol) ?? result.code;
  }

  int _loggedCommand(String symbol, String operation) {
    final int code = _command(symbol);
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: operation, code: code);
    return code;
  }

  ({int code, _TiCloudStorageReplayNativeHandle? handle}) _ensureHandle() {
    if (_disposed) return (code: kTiCloudStorageErrorNotInitialized, handle: null);
    if (_handle != null) return (code: 0, handle: _handle);
    final cloudStorage = _cloudStorage._ensureHandle();
    if (cloudStorage.handle == null) return (code: cloudStorage.code, handle: null);
    final result = _TiCloudStorageReplayNativeHandle.create(cloudStorage.handle!,
        onTime: (int time) {
          _callbackRouter.deliverTime(time, onTimeChanged);
        },
        onCompleted: () {
          _callbackRouter.deliverCompleted(onCompleted);
        },
        onError: (int code) => _callbackRouter.deliverError(code, onError),
        onGap: (TiCloudStorageRecordingGap gap) {
          if (!_disposed) onRecordingGap?.call(gap);
        });
    _handle = result.handle;
    return result;
  }
}

final class TiCloudStorageAudioOutput {
  TiCloudStorageAudioOutput() : _output = TiRtcAudioOutput() {
    _output.onStateChanged = (state) {
      _state = _cloudStorageAudioOutputStateFromRtc(state);
      onStateChanged?.call(_state);
    };
    _output.onError = (code) => onError?.call(code);
  }
  final TiRtcAudioOutput _output;
  bool _bound = false;
  TiCloudStorageAudioOutputState _state = TiCloudStorageAudioOutputState.idle;
  TiCloudStorageAudioOutputState get state => _state;
  void Function(TiCloudStorageAudioOutputState state)? onStateChanged;
  void Function(int code)? onError;
  int attach({required TiCloudStorageReplay replay, required int channelId}) {
    final result = replay._ensureHandle();
    if (result.handle == null) return result.code;
    final int code = _TiCloudStorageBridge.instance.audioAttach(_output._controller.handle, result.handle!, channelId);
    if (code == 0) _bound = true;
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: 'audio_output_attach', code: code);
    return code;
  }

  int setVolume(int volumePercent) => _output.setVolume(volumePercent);
  int detach() {
    final int code = _TiCloudStorageBridge.instance.audioDetach(_output._controller.handle);
    if (code == 0) {
      _bound = false;
      _state = TiCloudStorageAudioOutputState.idle;
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: 'audio_output_detach', code: code);
    return code;
  }

  int dispose() {
    final int code = _bound ? kTiCloudStorageErrorInUse : _output.dispose();
    if (code == 0) {
      _state = TiCloudStorageAudioOutputState.idle;
      onStateChanged = null;
      onError = null;
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: 'audio_output_dispose', code: code);
    return code;
  }
}

final class TiCloudStorageVideoOutput {
  TiCloudStorageVideoOutput() : _output = TiRtcVideoOutput() {
    _output.onStateChanged = (state) {
      _state = _cloudStorageVideoOutputStateFromRtc(state);
      onStateChanged?.call(_state);
    };
    _output.onRenderSizeChanged = (size) => onRenderSizeChanged?.call(size);
    _output.onError = (code) => onError?.call(code);
  }
  final TiRtcVideoOutput _output;
  bool _bound = false;
  TiCloudStorageVideoOutputState _state = TiCloudStorageVideoOutputState.idle;
  TiCloudStorageVideoOutputState get state => _state;
  Size? get renderSize => _output.renderSize;
  void Function(TiCloudStorageVideoOutputState state)? onStateChanged;
  void Function(Size size)? onRenderSizeChanged;
  void Function(int code)? onError;
  int attach({required TiCloudStorageReplay replay, required int channelId}) {
    final result = replay._ensureHandle();
    if (result.handle == null) return result.code;
    final int code = _TiCloudStorageBridge.instance.videoAttach(_output._controller.handle, result.handle!, channelId);
    if (code == 0) {
      _bound = true;
      _output._controller.didAttachMediaSource();
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: 'video_output_attach', code: code);
    return code;
  }

  Future<Resp<TiCloudStorageSnapshotFile>> takeSnapshot() async {
    final Resp<TiRtcSnapshotFile> result = await _output.takeSnapshot();
    return result.success && result.data != null
        ? Resp<TiCloudStorageSnapshotFile>.success(TiCloudStorageSnapshotFile._(result.data!.path))
        : Resp<TiCloudStorageSnapshotFile>.failure(result.code ?? kTiCloudStorageErrorIoFailed, result.message);
  }

  int detach() {
    final int code = _TiCloudStorageBridge.instance.videoDetach(_output._controller.handle);
    if (code == 0) {
      _bound = false;
      _state = TiCloudStorageVideoOutputState.idle;
      _output._controller.didDetachMediaSource();
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: 'video_output_detach', code: code);
    return code;
  }

  Widget view() => _output.view();
  int dispose() {
    final int code = _bound ? kTiCloudStorageErrorInUse : _output.dispose();
    if (code == 0) {
      _state = TiCloudStorageVideoOutputState.idle;
      onStateChanged = null;
      onRenderSizeChanged = null;
      onError = null;
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: 'video_output_dispose', code: code);
    return code;
  }
}

final class TiCloudStorageRecordingTask {
  TiCloudStorageRecordingTask._(this._address, this._owner);
  final int _address;
  final TiCloudStorageReplay _owner;
  Future<Resp<TiCloudStorageRecordingFile>>? _result;
  Future<Resp<TiCloudStorageRecordingFile>> stop() {
    assert(!_owner._disposed);
    return _result ??= Isolate.run(_TiCloudStorageRecordingStopCommand(_address).call).then((value) {
      _tiRtcSdkOutcome(
        tag: 'TIRTC_FLUTTER_STORE',
        operation: 'replay_recording_stop',
        code: value.code,
        details: 'duration_ms=${value.durationMs}',
      );
      return value.code == 0 && value.path != null
          ? Resp<TiCloudStorageRecordingFile>.success(
              TiCloudStorageRecordingFile._(value.path!, Duration(milliseconds: value.durationMs)))
          : Resp<TiCloudStorageRecordingFile>.failure(value.code);
    });
  }
}
