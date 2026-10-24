part of '../../tirtc_flutter.dart';

final class _TiCloudStorageNativeApi {
  _TiCloudStorageNativeApi() : bindings = abi.TiRtcRuntimeBindings(tiRtcOpenDynamicLibrary());
  final abi.TiRtcRuntimeBindings bindings;
}

final class _TiCloudStorageNativeHandle {
  _TiCloudStorageNativeHandle._(this.pointer);

  final Pointer<abi.TiCloudStorage> pointer;
  bool disposed = false;

  static ({int code, _TiCloudStorageNativeHandle? handle}) create(String token) {
    final _TiCloudStorageNativeApi api = _TiCloudStorageBridge.instance.api;
    final Pointer<Utf8> nativeToken = token.toNativeUtf8();
    final Pointer<Pointer<abi.TiCloudStorage>> out = calloc<Pointer<abi.TiCloudStorage>>();
    try {
      final int code = api.bindings.ti_cloud_storage_create(nativeToken.cast(), out);
      if (code != 0 || out.value == nullptr) {
        final int resultCode = code == 0 ? kTiCloudStorageErrorIoFailed : code;
        _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_CLOUD_STORAGE', operation: 'cloud_storage_create', code: resultCode);
        return (code: resultCode, handle: null);
      }
      _tiRtcSdkOutcome(
          tag: 'TIRTC_FLUTTER_CLOUD_STORAGE', operation: 'cloud_storage_create', code: kTiCloudStorageErrorOk);
      return (code: 0, handle: _TiCloudStorageNativeHandle._(out.value));
    } finally {
      calloc.free(out);
      calloc.free(nativeToken);
    }
  }

  int updateToken(String token) {
    final Pointer<Utf8> value = token.toNativeUtf8();
    try {
      return _TiCloudStorageBridge.instance.api.bindings.ti_cloud_storage_update_token(pointer, value.cast());
    } finally {
      calloc.free(value);
    }
  }

  Future<Resp<List<TiCloudStorageRecordingRange>>> list(int startTimeMs, int endTimeMs) {
    _tiRtcSdkLog(
      level: _kTiRtcLogInfo,
      tag: 'TIRTC_FLUTTER_CLOUD_STORAGE',
      message: '[recording_list] outcome=started range_duration_ms=${endTimeMs - startTimeMs}',
    );
    return _TiCloudStorageListOperation(pointer, startTimeMs, endTimeMs).start();
  }

  Future<Resp<List<TiCloudStorageRecordingDay>>> listRecordingDays(
    String startDate,
    String endDate,
    String timeZoneId,
  ) =>
      _TiCloudStorageRecordingDaysOperation(pointer, startDate, endDate, timeZoneId).start();

  int destroy() {
    if (disposed) return 0;
    final int code = _TiCloudStorageBridge.instance.api.bindings.ti_cloud_storage_destroy(pointer);
    if (code == 0) {
      disposed = true;
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_CLOUD_STORAGE', operation: 'cloud_storage_dispose', code: code);
    return code;
  }
}

final Set<_TiCloudStorageListOperation> _retainedCloudStorageListOperations = <_TiCloudStorageListOperation>{};
final Set<_TiCloudStorageRecordingDaysOperation> _retainedCloudStorageRecordingDaysOperations =
    <_TiCloudStorageRecordingDaysOperation>{};

final class _TiCloudStorageListOperation {
  _TiCloudStorageListOperation(this._cloudStorage, this._startTimeMs, this._endTimeMs) {
    _callback = NativeCallable<Void Function(Pointer<abi.TiCloudStorageRecordingRequest>, Pointer<Void>)>.isolateLocal(
        _onCompleted);
    _callbacks.ref
      ..on_completed = _callback.nativeFunction
      ..dispatcher.dispatch = _dispatcher.nativeFunction
      ..dispatcher.user_data = nullptr;
  }

  final Pointer<abi.TiCloudStorage> _cloudStorage;
  final int _startTimeMs;
  final int _endTimeMs;
  final Completer<Resp<List<TiCloudStorageRecordingRange>>> _result = Completer();
  final Pointer<abi.TiCloudStorageRecordingRequestCallbacks> _callbacks =
      calloc<abi.TiCloudStorageRecordingRequestCallbacks>();
  final TiRtcRuntimeCallbackDispatcher _dispatcher = TiRtcRuntimeCallbackDispatcher();
  late final NativeCallable<Void Function(Pointer<abi.TiCloudStorageRecordingRequest>, Pointer<Void>)> _callback;
  bool _released = false;

  Future<Resp<List<TiCloudStorageRecordingRange>>> start() {
    final Pointer<Pointer<abi.TiCloudStorageRecordingRequest>> out =
        calloc<Pointer<abi.TiCloudStorageRecordingRequest>>();
    int code = kTiCloudStorageErrorIoFailed;
    try {
      code = _TiCloudStorageBridge.instance.api.bindings
          .ti_cloud_storage_list_recordings(_cloudStorage, _startTimeMs, _endTimeMs, _callbacks, nullptr, out);
    } on Object {
      code = kTiCloudStorageErrorIoFailed;
    } finally {
      calloc.free(out);
    }
    if (code != kTiCloudStorageErrorOk) {
      _release();
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_CLOUD_STORAGE', operation: 'recording_list', code: code);
      _result.complete(Resp<List<TiCloudStorageRecordingRange>>.failure(code));
    }
    return _result.future;
  }

  void _onCompleted(Pointer<abi.TiCloudStorageRecordingRequest> request, Pointer<Void> _) {
    int code = kTiCloudStorageErrorIoFailed;
    final List<TiCloudStorageRecordingRange> recordings = <TiCloudStorageRecordingRange>[];
    final Pointer<Int32> error = calloc<Int32>();
    final Pointer<ffi.Size> count = calloc<ffi.Size>();
    final Pointer<abi.TiCloudStorageRecordingRange> range = calloc<abi.TiCloudStorageRecordingRange>();
    try {
      final abi.TiRtcRuntimeBindings bindings = _TiCloudStorageBridge.instance.api.bindings;
      code = bindings.ti_cloud_storage_recording_request_get_error(request, error);
      if (code == kTiCloudStorageErrorOk) code = error.value;
      if (code == kTiCloudStorageErrorOk) {
        code = bindings.ti_cloud_storage_recording_request_get_count(request, count);
      }
      if (code == kTiCloudStorageErrorOk) {
        for (int index = 0; index < count.value; index += 1) {
          code = bindings.ti_cloud_storage_recording_request_get_recording(request, index, range);
          if (code != kTiCloudStorageErrorOk) break;
          recordings.add(TiCloudStorageRecordingRange(range.ref.start_time_ms, range.ref.end_time_ms));
        }
      }
    } on Object {
      code = kTiCloudStorageErrorIoFailed;
    } finally {
      calloc.free(range);
      calloc.free(count);
      calloc.free(error);
    }
    unawaited(_finishAfterCallback(request, code, recordings));
  }

  Future<void> _finishAfterCallback(
    Pointer<abi.TiCloudStorageRecordingRequest> request,
    int code,
    List<TiCloudStorageRecordingRange> recordings,
  ) async {
    // Runtime rejects destroy from inside the request's own callback. Return to the Dart event
    // loop first, then retry the short checked destroy after callback ownership ends.
    await Future<void>.delayed(Duration.zero);
    final Stopwatch deadline = Stopwatch()..start();
    int destroyCode = kTiCloudStorageErrorInUse;
    while (destroyCode == kTiCloudStorageErrorInUse && deadline.elapsed < const Duration(seconds: 5)) {
      destroyCode = _TiCloudStorageBridge.instance.api.bindings.ti_cloud_storage_recording_request_destroy(request);
      if (destroyCode == kTiCloudStorageErrorInUse) await Future<void>.delayed(Duration.zero);
    }
    if (destroyCode == kTiCloudStorageErrorOk) {
      _release();
    } else {
      _retainedCloudStorageListOperations.add(this);
      code = destroyCode;
    }
    _tiRtcSdkOutcome(
      tag: 'TIRTC_FLUTTER_CLOUD_STORAGE',
      operation: 'recording_list',
      code: code,
      details: 'count=${recordings.length}',
    );
    if (!_result.isCompleted) {
      _result.complete(code == kTiCloudStorageErrorOk
          ? Resp<List<TiCloudStorageRecordingRange>>.success(recordings)
          : Resp<List<TiCloudStorageRecordingRange>>.failure(code));
    }
  }

  void _release() {
    if (_released) return;
    _released = true;
    _callback.close();
    _dispatcher.close();
    calloc.free(_callbacks);
    _retainedCloudStorageListOperations.remove(this);
  }
}

final class _TiCloudStorageRecordingDaysOperation {
  _TiCloudStorageRecordingDaysOperation(this._cloudStorage, this._startDate, this._endDate, this._timeZoneId) {
    _callback = NativeCallable<
        Void Function(
          Pointer<abi.TiCloudStorageRecordingDaysRequest>,
          Pointer<Void>,
        )>.isolateLocal(_onCompleted);
    _callbacks.ref
      ..on_completed = _callback.nativeFunction
      ..dispatcher.dispatch = _dispatcher.nativeFunction
      ..dispatcher.user_data = nullptr;
  }

  final Pointer<abi.TiCloudStorage> _cloudStorage;
  final String _startDate;
  final String _endDate;
  final String _timeZoneId;
  final Completer<Resp<List<TiCloudStorageRecordingDay>>> _result = Completer();
  final Pointer<abi.TiCloudStorageRecordingDaysRequestCallbacks> _callbacks =
      calloc<abi.TiCloudStorageRecordingDaysRequestCallbacks>();
  final TiRtcRuntimeCallbackDispatcher _dispatcher = TiRtcRuntimeCallbackDispatcher();
  late final NativeCallable<
      Void Function(
        Pointer<abi.TiCloudStorageRecordingDaysRequest>,
        Pointer<Void>,
      )> _callback;
  bool _released = false;

  Future<Resp<List<TiCloudStorageRecordingDay>>> start() {
    final Pointer<Utf8> start = _startDate.toNativeUtf8();
    final Pointer<Utf8> end = _endDate.toNativeUtf8();
    final Pointer<Utf8> timeZone = _timeZoneId.toNativeUtf8();
    final Pointer<Pointer<abi.TiCloudStorageRecordingDaysRequest>> out =
        calloc<Pointer<abi.TiCloudStorageRecordingDaysRequest>>();
    int code = kTiCloudStorageErrorIoFailed;
    try {
      code = _TiCloudStorageBridge.instance.api.bindings.ti_cloud_storage_list_recording_days(
          _cloudStorage, start.cast(), end.cast(), timeZone.cast(), _callbacks, nullptr, out);
    } on Object {
      code = kTiCloudStorageErrorIoFailed;
    } finally {
      calloc.free(out);
      calloc.free(timeZone);
      calloc.free(end);
      calloc.free(start);
    }
    if (code != kTiCloudStorageErrorOk) {
      _release();
      _result.complete(Resp<List<TiCloudStorageRecordingDay>>.failure(code));
    }
    return _result.future;
  }

  void _onCompleted(Pointer<abi.TiCloudStorageRecordingDaysRequest> request, Pointer<Void> _) {
    int code = kTiCloudStorageErrorIoFailed;
    final List<TiCloudStorageRecordingDay> days = <TiCloudStorageRecordingDay>[];
    final Pointer<Int32> error = calloc<Int32>();
    final Pointer<ffi.Size> count = calloc<ffi.Size>();
    final Pointer<abi.TiCloudStorageRecordingDay> day = calloc<abi.TiCloudStorageRecordingDay>();
    try {
      final abi.TiRtcRuntimeBindings bindings = _TiCloudStorageBridge.instance.api.bindings;
      code = bindings.ti_cloud_storage_recording_days_request_get_error(request, error);
      if (code == kTiCloudStorageErrorOk) code = error.value;
      if (code == kTiCloudStorageErrorOk) {
        code = bindings.ti_cloud_storage_recording_days_request_get_count(request, count);
      }
      if (code == kTiCloudStorageErrorOk) {
        for (int index = 0; index < count.value; index += 1) {
          code = bindings.ti_cloud_storage_recording_days_request_get_day(request, index, day);
          if (code != kTiCloudStorageErrorOk) break;
          final List<int> bytes = <int>[];
          for (int byteIndex = 0; byteIndex < 10; byteIndex += 1) {
            final int value = day.ref.date[byteIndex];
            if (value == 0) break;
            bytes.add(value);
          }
          days.add(
            TiCloudStorageRecordingDay(
              date: String.fromCharCodes(bytes),
              hasRecording: day.ref.has_recording != 0,
            ),
          );
        }
      }
    } on Object {
      code = kTiCloudStorageErrorIoFailed;
    } finally {
      calloc.free(day);
      calloc.free(count);
      calloc.free(error);
    }
    unawaited(_finishAfterCallback(request, code, days));
  }

  Future<void> _finishAfterCallback(
    Pointer<abi.TiCloudStorageRecordingDaysRequest> request,
    int code,
    List<TiCloudStorageRecordingDay> days,
  ) async {
    await Future<void>.delayed(Duration.zero);
    final Stopwatch deadline = Stopwatch()..start();
    int destroyCode = kTiCloudStorageErrorInUse;
    while (destroyCode == kTiCloudStorageErrorInUse && deadline.elapsed < const Duration(seconds: 5)) {
      destroyCode =
          _TiCloudStorageBridge.instance.api.bindings.ti_cloud_storage_recording_days_request_destroy(request);
      if (destroyCode == kTiCloudStorageErrorInUse) await Future<void>.delayed(Duration.zero);
    }
    if (destroyCode == kTiCloudStorageErrorOk) {
      _release();
    } else {
      _retainedCloudStorageRecordingDaysOperations.add(this);
      code = destroyCode;
    }
    if (!_result.isCompleted) {
      _result.complete(
        code == kTiCloudStorageErrorOk
            ? Resp<List<TiCloudStorageRecordingDay>>.success(days)
            : Resp<List<TiCloudStorageRecordingDay>>.failure(code),
      );
    }
  }

  void _release() {
    if (_released) return;
    _released = true;
    _callback.close();
    _dispatcher.close();
    calloc.free(_callbacks);
    _retainedCloudStorageRecordingDaysOperations.remove(this);
  }
}

TiCloudStorageRecordingGapReason? _tiCloudStorageGapReasonFromNative(int value) => switch (value) {
      abi.TI_CLOUD_STORAGE_RECORDING_GAP_UNKNOWN => TiCloudStorageRecordingGapReason.unknown,
      abi.TI_CLOUD_STORAGE_RECORDING_GAP_NOT_FOUND => TiCloudStorageRecordingGapReason.notFound,
      abi.TI_CLOUD_STORAGE_RECORDING_GAP_DOWNLOAD_FAILED => TiCloudStorageRecordingGapReason.downloadFailed,
      abi.TI_CLOUD_STORAGE_RECORDING_GAP_INTEGRITY_FAILED => TiCloudStorageRecordingGapReason.integrityFailed,
      abi.TI_CLOUD_STORAGE_RECORDING_GAP_MEDIA_UNREADABLE => TiCloudStorageRecordingGapReason.mediaUnreadable,
      abi.TI_CLOUD_STORAGE_RECORDING_GAP_NO_KEY_FRAME => TiCloudStorageRecordingGapReason.noKeyFrame,
      abi.TI_CLOUD_STORAGE_RECORDING_GAP_NO_RECORDING => TiCloudStorageRecordingGapReason.noRecording,
      abi.TI_CLOUD_STORAGE_RECORDING_GAP_DECRYPTION_FAILED => TiCloudStorageRecordingGapReason.decryptionFailed,
      abi.TI_CLOUD_STORAGE_RECORDING_GAP_UNSUPPORTED_MEDIA => TiCloudStorageRecordingGapReason.unsupportedMedia,
      abi.TI_CLOUD_STORAGE_RECORDING_GAP_TRACK_UNAVAILABLE => TiCloudStorageRecordingGapReason.trackUnavailable,
      _ => null,
    };

TiCloudStorageExportTermination? _tiCloudStorageExportTerminationFromNative(int value) => switch (value) {
      abi.TI_CLOUD_STORAGE_EXPORT_TERMINATION_EXHAUSTED => TiCloudStorageExportTermination.exhausted,
      abi.TI_CLOUD_STORAGE_EXPORT_TERMINATION_INTERRUPTED => TiCloudStorageExportTermination.interrupted,
      abi.TI_CLOUD_STORAGE_EXPORT_TERMINATION_CANCELLED => TiCloudStorageExportTermination.cancelled,
      abi.TI_CLOUD_STORAGE_EXPORT_TERMINATION_FAILED => TiCloudStorageExportTermination.failed,
      _ => null,
    };

TiCloudStorageRecordingGap _tiCloudStorageCopyRecordingGap(Pointer<abi.TiCloudStorageRecordingGap> pointer) {
  final abi.TiCloudStorageRecordingGap gap = pointer.ref;
  final List<TiCloudStorageRecordingTrack> tracks = <TiCloudStorageRecordingTrack>[];
  for (int index = 0; index < gap.track_count; index += 1) {
    final abi.TiCloudStorageRecordingTrack track = gap.tracks[index];
    final TiCloudStorageRecordingTrackKind kind = switch (track.kind) {
      abi.TI_CLOUD_STORAGE_RECORDING_TRACK_VIDEO => TiCloudStorageRecordingTrackKind.video,
      abi.TI_CLOUD_STORAGE_RECORDING_TRACK_AUDIO => TiCloudStorageRecordingTrackKind.audio,
      _ => throw StateError('invalid recording track kind ${track.kind}'),
    };
    tracks.add(TiCloudStorageRecordingTrack(kind: kind, channelId: track.channel_id));
  }
  final List<TiCloudStorageRecordingGapReason> reasons = <TiCloudStorageRecordingGapReason>[];
  for (int index = 0; index < gap.reason_count; index += 1) {
    final int reason = gap.reasons[index];
    final TiCloudStorageRecordingGapReason? mapped = _tiCloudStorageGapReasonFromNative(reason);
    if (mapped == null) {
      throw StateError('invalid recording gap reason $reason');
    }
    reasons.add(mapped);
  }
  return TiCloudStorageRecordingGap(
    range: TiCloudStorageRecordingRange(gap.range.start_time_ms, gap.range.end_time_ms),
    tracks: List<TiCloudStorageRecordingTrack>.unmodifiable(tracks),
    reasons: List<TiCloudStorageRecordingGapReason>.unmodifiable(reasons),
  );
}

final class _TiCloudStorageReplayNativeHandle {
  _TiCloudStorageReplayNativeHandle._(
    this.pointer,
    this._callbacks,
    this._dispatcher,
    this._time,
    this._completed,
    this._error,
    this._gap,
  );
  final Pointer<abi.TiCloudStorageReplay> pointer;
  final Pointer<abi.TiCloudStorageReplayCallbacks> _callbacks;
  final TiRtcRuntimeCallbackDispatcher _dispatcher;
  final NativeCallable<Void Function(Pointer<abi.TiCloudStorageReplay>, Int64, Pointer<Void>)> _time;
  final NativeCallable<Void Function(Pointer<abi.TiCloudStorageReplay>, Pointer<Void>)> _completed;
  final NativeCallable<Void Function(Pointer<abi.TiCloudStorageReplay>, Int32, Pointer<Void>)> _error;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiCloudStorageReplay>,
        Pointer<abi.TiCloudStorageRecordingGap>,
        Pointer<Void>,
      )> _gap;
  bool disposed = false;

  static ({int code, _TiCloudStorageReplayNativeHandle? handle}) create(
    _TiCloudStorageNativeHandle cloudStorage, {
    required void Function(int) onTime,
    required void Function() onCompleted,
    required void Function(int) onError,
    required void Function(TiCloudStorageRecordingGap) onGap,
  }) {
    final _TiCloudStorageNativeApi api = _TiCloudStorageBridge.instance.api;
    final Pointer<Pointer<abi.TiCloudStorageReplay>> out = calloc<Pointer<abi.TiCloudStorageReplay>>();
    final int code = api.bindings.ti_cloud_storage_replay_create(cloudStorage.pointer, out);
    if (code != 0 || out.value == nullptr) {
      calloc.free(out);
      final int resultCode = code == 0 ? kTiCloudStorageErrorIoFailed : code;
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_CLOUD_STORAGE', operation: 'replay_create', code: resultCode);
      return (code: resultCode, handle: null);
    }
    final TiRtcRuntimeCallbackDispatcher dispatcher = TiRtcRuntimeCallbackDispatcher();
    final NativeCallable<Void Function(Pointer<abi.TiCloudStorageReplay>, Int64, Pointer<Void>)> time =
        NativeCallable<Void Function(Pointer<abi.TiCloudStorageReplay>, Int64, Pointer<Void>)>.isolateLocal((
      Pointer<abi.TiCloudStorageReplay> _,
      int value,
      Pointer<Void> __,
    ) =>
            onTime(value));
    final NativeCallable<Void Function(Pointer<abi.TiCloudStorageReplay>, Pointer<Void>)> completed =
        NativeCallable<Void Function(Pointer<abi.TiCloudStorageReplay>, Pointer<Void>)>.isolateLocal((
      Pointer<abi.TiCloudStorageReplay> _,
      Pointer<Void> __,
    ) {
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_CLOUD_STORAGE', operation: 'replay', code: kTiCloudStorageErrorOk);
      onCompleted();
    });
    final NativeCallable<Void Function(Pointer<abi.TiCloudStorageReplay>, Int32, Pointer<Void>)> error =
        NativeCallable<Void Function(Pointer<abi.TiCloudStorageReplay>, Int32, Pointer<Void>)>.isolateLocal((
      Pointer<abi.TiCloudStorageReplay> _,
      int value,
      Pointer<Void> __,
    ) {
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_CLOUD_STORAGE', operation: 'replay', code: value);
      onError(value);
    });
    final NativeCallable<
        Void Function(
          Pointer<abi.TiCloudStorageReplay>,
          Pointer<abi.TiCloudStorageRecordingGap>,
          Pointer<Void>,
        )> gap = NativeCallable<
        Void Function(
          Pointer<abi.TiCloudStorageReplay>,
          Pointer<abi.TiCloudStorageRecordingGap>,
          Pointer<Void>,
        )>.isolateLocal((
      Pointer<abi.TiCloudStorageReplay> _,
      Pointer<abi.TiCloudStorageRecordingGap> value,
      Pointer<Void> __,
    ) {
      if (value != nullptr) onGap(_tiCloudStorageCopyRecordingGap(value));
    });
    final Pointer<abi.TiCloudStorageReplayCallbacks> callbacks = calloc<abi.TiCloudStorageReplayCallbacks>();
    callbacks.ref
      ..on_time_changed = time.nativeFunction
      ..on_completed = completed.nativeFunction
      ..on_error = error.nativeFunction
      ..on_recording_gap = gap.nativeFunction
      ..dispatcher.dispatch = dispatcher.nativeFunction
      ..dispatcher.user_data = nullptr;
    final int callbackCode = api.bindings.ti_cloud_storage_replay_set_callbacks(out.value, callbacks, nullptr);
    if (callbackCode != 0) {
      api.bindings.ti_cloud_storage_replay_destroy(out.value);
      time.close();
      completed.close();
      error.close();
      gap.close();
      dispatcher.close();
      calloc.free(callbacks);
      calloc.free(out);
      return (code: callbackCode, handle: null);
    }
    final _TiCloudStorageReplayNativeHandle handle =
        _TiCloudStorageReplayNativeHandle._(out.value, callbacks, dispatcher, time, completed, error, gap);
    calloc.free(out);
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_CLOUD_STORAGE', operation: 'replay_create', code: kTiCloudStorageErrorOk);
    return (code: 0, handle: handle);
  }

  int command(String symbol) {
    final abi.TiRtcRuntimeBindings bindings = _TiCloudStorageBridge.instance.api.bindings;
    return switch (symbol) {
      'ti_cloud_storage_replay_pause' => bindings.ti_cloud_storage_replay_pause(pointer),
      'ti_cloud_storage_replay_resume' => bindings.ti_cloud_storage_replay_resume(pointer),
      'ti_cloud_storage_replay_stop' => bindings.ti_cloud_storage_replay_stop(pointer),
      'ti_cloud_storage_replay_destroy' => bindings.ti_cloud_storage_replay_destroy(pointer),
      _ => throw ArgumentError.value(symbol, 'symbol', 'unsupported replay operation'),
    };
  }

  int play(int start, int end, int? initial) => initial == null
      ? _TiCloudStorageBridge.instance.api.bindings.ti_cloud_storage_replay_play(pointer, start, end)
      : _TiCloudStorageBridge.instance.api.bindings.ti_cloud_storage_replay_play_at(pointer, start, end, initial);
  int seek(int time) => _TiCloudStorageBridge.instance.api.bindings.ti_cloud_storage_replay_seek(pointer, time);
  int setSpeed(int speed) =>
      _TiCloudStorageBridge.instance.api.bindings.ti_cloud_storage_replay_set_speed(pointer, speed);

  ({int code, int address}) startRecording(int videoChannelId, int? audioChannelId) {
    final Pointer<abi.TiCloudStorageStartRecordingOptions> options = calloc();
    final Pointer<Pointer<abi.TiCloudStorageRecordingTask>> out = calloc();
    try {
      options.ref
        ..video_channel_id = videoChannelId
        ..audio_channel_id = audioChannelId ?? abi.TI_CLOUD_STORAGE_CHANNEL_ID_NONE;
      final int code =
          _TiCloudStorageBridge.instance.api.bindings.ti_cloud_storage_replay_start_recording(pointer, options, out);
      return (code: code, address: out.value.address);
    } finally {
      calloc.free(out);
      calloc.free(options);
    }
  }

  int destroy() {
    if (disposed) return 0;
    final int code = command('ti_cloud_storage_replay_destroy');
    if (code == 0) {
      disposed = true;
      _time.close();
      _completed.close();
      _error.close();
      _gap.close();
      _dispatcher.close();
      calloc.free(_callbacks);
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_CLOUD_STORAGE', operation: 'replay_dispose', code: code);
    return code;
  }
}

final class _TiCloudStorageBridge {
  _TiCloudStorageBridge._();
  static final _TiCloudStorageBridge instance = _TiCloudStorageBridge._();
  late final _TiCloudStorageNativeApi api = _TiCloudStorageNativeApi();

  Future<int> initialize(String appId, String endpoint, bool consoleLogEnabled) async {
    final ({int code, String? path}) cache = await TiRtcHostPlatformApi.instance.getCacheRootDir();
    if (cache.code != 0 || cache.path == null || cache.path!.isEmpty) {
      final int code = cache.code == 0 ? kTiCloudStorageErrorNotConfigured : cache.code;
      _TiRtcStartupLogger.preLoggingFailure(
        product: 'cloud_storage',
        stage: 'cache_root',
        code: code,
        consoleLogEnabled: consoleLogEnabled,
      );
      return code;
    }
    final Pointer<abi.TiCloudStorageInitOptions> options = calloc<abi.TiCloudStorageInitOptions>();
    final Pointer<Utf8> app = appId.toNativeUtf8();
    final Pointer<Utf8> endpointValue = endpoint.toNativeUtf8();
    final Pointer<Utf8> cacheValue = cache.path!.toNativeUtf8();
    try {
      options.ref
        ..app_id = app.cast()
        ..endpoint = endpointValue.cast()
        ..cache_root_dir = cacheValue.cast()
        ..console_log_enabled = consoleLogEnabled ? 1 : 0;
      final int code = api.bindings.ti_cloud_storage_init(options);
      if (code == 0) {
        TiRtcRuntimeBridge.instance.setCloudStorageInitialized(true, consoleLogEnabled: consoleLogEnabled);
        _TiRtcStartupLogger.identity('cloud_storage');
      }
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_CLOUD_STORAGE', operation: 'cloud_storage_initialize', code: code);
      return code;
    } on Object {
      if (TiRtcRuntimeBridge.instance.hasSharedCoreLease) {
        _tiRtcSdkOutcome(
          tag: 'TIRTC_FLUTTER_CLOUD_STORAGE',
          operation: 'cloud_storage_initialize',
          code: kTiCloudStorageErrorIoFailed,
        );
      } else {
        _TiRtcStartupLogger.preLoggingFailure(
          product: 'cloud_storage',
          stage: 'native_load',
          code: kTiCloudStorageErrorIoFailed,
          consoleLogEnabled: consoleLogEnabled,
        );
      }
      return kTiCloudStorageErrorIoFailed;
    } finally {
      calloc.free(cacheValue);
      calloc.free(endpointValue);
      calloc.free(app);
      calloc.free(options);
    }
  }

  int shutdown() {
    try {
      final int nativeCode = api.bindings.ti_cloud_storage_uninit();
      final int code = nativeCode == kTiCloudStorageErrorNotInitialized ? kTiCloudStorageErrorOk : nativeCode;
      if (code == kTiCloudStorageErrorOk) TiRtcRuntimeBridge.instance.setCloudStorageInitialized(false);
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_CLOUD_STORAGE', operation: 'cloud_storage_shutdown', code: code);
      return code;
    } on Object {
      _tiRtcSdkOutcome(
          tag: 'TIRTC_FLUTTER_CLOUD_STORAGE', operation: 'cloud_storage_shutdown', code: kTiCloudStorageErrorIoFailed);
      return kTiCloudStorageErrorIoFailed;
    }
  }

  int audioAttach(int logicalOutput, _TiCloudStorageReplayNativeHandle replay, int channelId) {
    final Pointer<Void>? output = TiRtcRuntimeBridge.instance.nativeAudioOutputHandle(logicalOutput);
    return output == null
        ? kTiCloudStorageErrorNotInitialized
        : api.bindings.ti_cloud_storage_audio_output_attach(output.cast(), replay.pointer, channelId);
  }

  int audioDetach(int logicalOutput) {
    final Pointer<Void>? output = TiRtcRuntimeBridge.instance.nativeAudioOutputHandle(logicalOutput);
    return output == null
        ? kTiCloudStorageErrorNotInitialized
        : api.bindings.ti_cloud_storage_audio_output_detach(output.cast());
  }

  int videoAttach(int logicalOutput, _TiCloudStorageReplayNativeHandle replay, int channelId) {
    final Pointer<Void>? output = TiRtcRuntimeBridge.instance.nativeVideoOutputHandle(logicalOutput);
    return output == null
        ? kTiCloudStorageErrorNotInitialized
        : api.bindings.ti_cloud_storage_video_output_attach(output.cast(), replay.pointer, channelId);
  }

  int videoDetach(int logicalOutput) {
    final Pointer<Void>? output = TiRtcRuntimeBridge.instance.nativeVideoOutputHandle(logicalOutput);
    return output == null
        ? kTiCloudStorageErrorNotInitialized
        : api.bindings.ti_cloud_storage_video_output_detach(output.cast());
  }
}

({int code, String? path, int durationMs}) _stopTiCloudStorageRecordingWorker(int address) {
  final abi.TiRtcRuntimeBindings bindings = abi.TiRtcRuntimeBindings(tiRtcOpenDynamicLibrary());
  final Pointer<abi.TiCloudStorageMp4File> file = calloc<abi.TiCloudStorageMp4File>();
  final Pointer<abi.TiCloudStorageRecordingTask> task = Pointer.fromAddress(address);
  try {
    final int code = bindings.ti_cloud_storage_recording_task_stop(task, file);
    final String? path =
        code == 0 && file.ref.file_path != nullptr ? file.ref.file_path.cast<Utf8>().toDartString() : null;
    final int destroyCode = bindings.ti_cloud_storage_recording_task_destroy(task);
    return (code: code == 0 ? destroyCode : code, path: path, durationMs: file.ref.duration_ms);
  } finally {
    calloc.free(file);
  }
}

/// A sendable recording stop command that does not retain the Dart task owner.
final class _TiCloudStorageRecordingStopCommand {
  const _TiCloudStorageRecordingStopCommand(this.address);

  final int address;

  ({int code, String? path, int durationMs}) call() => _stopTiCloudStorageRecordingWorker(address);
}

({int code, String? path, int durationMs}) _stopTiCloudStorageExportWorker(int address) {
  final abi.TiRtcRuntimeBindings bindings = abi.TiRtcRuntimeBindings(tiRtcOpenDynamicLibrary());
  final Pointer<abi.TiCloudStorageMp4File> file = calloc<abi.TiCloudStorageMp4File>();
  final Pointer<abi.TiCloudStorageExportTask> task = Pointer.fromAddress(address);
  try {
    final int code = bindings.ti_cloud_storage_export_task_stop(task, file);
    final String? path =
        code == 0 && file.ref.file_path != nullptr ? file.ref.file_path.cast<Utf8>().toDartString() : null;
    return (code: code, path: path, durationMs: file.ref.duration_ms);
  } finally {
    calloc.free(file);
  }
}

/// Send only the native address to the isolate performing the blocking Stop.
final class _TiCloudStorageExportStopCommand {
  const _TiCloudStorageExportStopCommand(this.address);

  final int address;

  ({int code, String? path, int durationMs}) call() => _stopTiCloudStorageExportWorker(address);
}

({int code, TiCloudStorageExportProgress progress, TiCloudStorageExportReport? report}) _tiCloudStorageCopyExportReport(
    Pointer<abi.TiCloudStorageExportTask> task) {
  final abi.TiRtcRuntimeBindings bindings = _TiCloudStorageBridge.instance.api.bindings;
  final Pointer<abi.TiCloudStorageExportProgress> nativeProgress = calloc();
  final Pointer<abi.TiCloudStorageExportReport> nativeReport = calloc();
  try {
    int code = bindings.ti_cloud_storage_export_task_get_progress_detail(task, nativeProgress);
    final TiCloudStorageExportProgress progress = TiCloudStorageExportProgress(
      fraction: code == kTiCloudStorageErrorOk ? nativeProgress.ref.fraction : 0,
      coveredDuration: Duration(
        milliseconds: code == kTiCloudStorageErrorOk ? nativeProgress.ref.covered_duration_ms : 0,
      ),
    );
    if (code != kTiCloudStorageErrorOk) return (code: code, progress: progress, report: null);
    code = bindings.ti_cloud_storage_export_task_get_report(task, nativeReport);
    if (code != kTiCloudStorageErrorOk) return (code: code, progress: progress, report: null);
    final List<TiCloudStorageExportSegment> segments = <TiCloudStorageExportSegment>[];
    final Pointer<abi.TiCloudStorageExportSegment> nativeSegment = calloc();
    try {
      for (int index = 0; index < nativeReport.ref.segment_count; index += 1) {
        code = bindings.ti_cloud_storage_export_task_get_segment(task, index, nativeSegment);
        if (code != kTiCloudStorageErrorOk) break;
        segments.add(TiCloudStorageExportSegment(
          sourceRange: TiCloudStorageRecordingRange(
            nativeSegment.ref.source_range.start_time_ms,
            nativeSegment.ref.source_range.end_time_ms,
          ),
          outputStart: Duration(milliseconds: nativeSegment.ref.output_start_ms),
          outputEnd: Duration(milliseconds: nativeSegment.ref.output_end_ms),
        ));
      }
    } finally {
      calloc.free(nativeSegment);
    }
    final List<TiCloudStorageRecordingGap> gaps = <TiCloudStorageRecordingGap>[];
    final Pointer<abi.TiCloudStorageRecordingGap> nativeGap = calloc();
    try {
      for (int index = 0; code == kTiCloudStorageErrorOk && index < nativeReport.ref.gap_count; index += 1) {
        code = bindings.ti_cloud_storage_export_task_get_gap(task, index, nativeGap);
        if (code != kTiCloudStorageErrorOk) break;
        final List<TiCloudStorageRecordingTrack> tracks = <TiCloudStorageRecordingTrack>[];
        final Pointer<abi.TiCloudStorageRecordingTrack> nativeTrack = calloc();
        try {
          for (int trackIndex = 0; trackIndex < nativeGap.ref.track_count; trackIndex += 1) {
            code = bindings.ti_cloud_storage_export_task_get_gap_track(task, index, trackIndex, nativeTrack);
            if (code != kTiCloudStorageErrorOk) break;
            final TiCloudStorageRecordingTrackKind kind = switch (nativeTrack.ref.kind) {
              abi.TI_CLOUD_STORAGE_RECORDING_TRACK_VIDEO => TiCloudStorageRecordingTrackKind.video,
              abi.TI_CLOUD_STORAGE_RECORDING_TRACK_AUDIO => TiCloudStorageRecordingTrackKind.audio,
              _ => throw StateError('invalid recording track kind ${nativeTrack.ref.kind}'),
            };
            tracks.add(TiCloudStorageRecordingTrack(kind: kind, channelId: nativeTrack.ref.channel_id));
          }
        } finally {
          calloc.free(nativeTrack);
        }
        final List<TiCloudStorageRecordingGapReason> reasons = <TiCloudStorageRecordingGapReason>[];
        final Pointer<Uint32> nativeReason = calloc();
        try {
          for (int reasonIndex = 0;
              code == kTiCloudStorageErrorOk && reasonIndex < nativeGap.ref.reason_count;
              reasonIndex += 1) {
            code = bindings.ti_cloud_storage_export_task_get_gap_reason(task, index, reasonIndex, nativeReason);
            if (code == kTiCloudStorageErrorOk) {
              final TiCloudStorageRecordingGapReason? mapped = _tiCloudStorageGapReasonFromNative(nativeReason.value);
              if (mapped == null) {
                code = kTiCloudStorageErrorInvalidArgument;
              } else {
                reasons.add(mapped);
              }
            }
          }
        } finally {
          calloc.free(nativeReason);
        }
        if (code == kTiCloudStorageErrorOk) {
          gaps.add(TiCloudStorageRecordingGap(
            range: TiCloudStorageRecordingRange(
              nativeGap.ref.range.start_time_ms,
              nativeGap.ref.range.end_time_ms,
            ),
            tracks: List<TiCloudStorageRecordingTrack>.unmodifiable(tracks),
            reasons: List<TiCloudStorageRecordingGapReason>.unmodifiable(reasons),
          ));
        }
      }
    } finally {
      calloc.free(nativeGap);
    }
    final List<TiCloudStorageRecordingRange> unprocessed = <TiCloudStorageRecordingRange>[];
    final Pointer<abi.TiCloudStorageRecordingRange> nativeRange = calloc();
    try {
      for (int index = 0;
          code == kTiCloudStorageErrorOk && index < nativeReport.ref.unprocessed_range_count;
          index += 1) {
        code = bindings.ti_cloud_storage_export_task_get_unprocessed_range(task, index, nativeRange);
        if (code == kTiCloudStorageErrorOk) {
          unprocessed.add(TiCloudStorageRecordingRange(nativeRange.ref.start_time_ms, nativeRange.ref.end_time_ms));
        }
      }
    } finally {
      calloc.free(nativeRange);
    }
    if (code != kTiCloudStorageErrorOk) return (code: code, progress: progress, report: null);
    final TiCloudStorageExportTermination? termination =
        _tiCloudStorageExportTerminationFromNative(nativeReport.ref.termination);
    if (termination == null) {
      return (code: kTiCloudStorageErrorInvalidArgument, progress: progress, report: null);
    }
    final TiCloudStorageExportReport report = TiCloudStorageExportReport(
      requestedRange: TiCloudStorageRecordingRange(
        nativeReport.ref.requested_range.start_time_ms,
        nativeReport.ref.requested_range.end_time_ms,
      ),
      coveredDuration: Duration(milliseconds: nativeReport.ref.covered_duration_ms),
      segments: List<TiCloudStorageExportSegment>.unmodifiable(segments),
      gaps: List<TiCloudStorageRecordingGap>.unmodifiable(gaps),
      unprocessedRanges: List<TiCloudStorageRecordingRange>.unmodifiable(unprocessed),
      complete: nativeReport.ref.complete != 0,
      termination: termination,
      cause: nativeReport.ref.cause,
    );
    return (code: kTiCloudStorageErrorOk, progress: progress, report: report);
  } finally {
    calloc.free(nativeReport);
    calloc.free(nativeProgress);
  }
}

int _destroyTiCloudStorageExportWorker(int address) {
  final abi.TiRtcRuntimeBindings bindings = abi.TiRtcRuntimeBindings(tiRtcOpenDynamicLibrary());
  final Pointer<abi.TiCloudStorageExportTask> task = Pointer.fromAddress(address);
  final Pointer<abi.TiCloudStorageMp4File> file = calloc();
  try {
    // Wait returns the operation's terminal code and drains accepted callbacks.
    // The terminal callback already supplied the result; release follows the barrier.
    bindings.ti_cloud_storage_export_task_wait(task, file);
    return bindings.ti_cloud_storage_export_task_destroy(task);
  } finally {
    calloc.free(file);
  }
}

/// A deliberately sendable command for the blocking export release barrier.
///
/// Keeping only the native address here prevents [Isolate.run] from retaining
/// the Dart task, its callbacks, or its completer in the isolate message.
final class _TiCloudStorageExportDestroyCommand {
  const _TiCloudStorageExportDestroyCommand(this.address);

  final int address;

  int call() => _destroyTiCloudStorageExportWorker(address);
}

// Checked destroy is the only proof that Runtime released the callback table. Retain the Dart side
// on an unexpected destroy failure so a cleanup error cannot become native use-after-free.
final Set<TiCloudStorageExportTask> _retainedCloudStorageExportTasks = <TiCloudStorageExportTask>{};

final class TiCloudStorageExportTask {
  TiCloudStorageExportTask._(
      this._pointer,
      this._owner,
      this._callbacks,
      this._dispatcher,
      this._progressCallback,
      this._progressDetailCallback,
      this._gapCallback,
      this._completedCallback,
      this._resultCompleter,
      this._outcomeCompleter,
      this._onProgress,
      this._onProgressDetail,
      this._onRecordingGap);
  final Pointer<abi.TiCloudStorageExportTask> _pointer;
  final _TiCloudStorageNativeHandle _owner;
  final Pointer<abi.TiCloudStorageExportCallbacks> _callbacks;
  final TiRtcRuntimeCallbackDispatcher _dispatcher;
  final NativeCallable<Void Function(Pointer<abi.TiCloudStorageExportTask>, Double, Pointer<Void>)> _progressCallback;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiCloudStorageExportTask>,
        Pointer<abi.TiCloudStorageExportProgress>,
        Pointer<Void>,
      )> _progressDetailCallback;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiCloudStorageExportTask>,
        Pointer<abi.TiCloudStorageRecordingGap>,
        Pointer<Void>,
      )> _gapCallback;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiCloudStorageExportTask>,
        Int32,
        Pointer<abi.TiCloudStorageMp4File>,
        Pointer<Void>,
      )> _completedCallback;
  final Completer<Resp<TiCloudStorageRecordingFile>> _resultCompleter;
  final Completer<TiCloudStorageExportOutcome> _outcomeCompleter;
  final void Function(double)? _onProgress;
  final void Function(TiCloudStorageExportProgress)? _onProgressDetail;
  final void Function(TiCloudStorageRecordingGap)? _onRecordingGap;
  double _progress = 0;
  TiCloudStorageExportProgress _progressDetail =
      const TiCloudStorageExportProgress(fraction: 0, coveredDuration: Duration.zero);
  TiCloudStorageExportReport? _report;
  int _reportCode = kTiCloudStorageErrorInUse;
  bool _stopStarted = false;
  bool _destroyInFlight = false;
  ({int code, String? path, int durationMs})? _nativeTerminal;
  ({int code, String? path, int durationMs})? _stopTerminal;
  String? _destroyError;
  double get progress => _progress;
  TiCloudStorageExportProgress get progressDetail => _progressDetail;
  TiCloudStorageExportReport? get report => _report;
  Future<TiCloudStorageExportOutcome> get completion => _outcomeCompleter.future;
  Future<Resp<TiCloudStorageRecordingFile>> get result {
    assert(!_owner.disposed || _resultCompleter.isCompleted);
    return _resultCompleter.future;
  }

  static Resp<TiCloudStorageExportTask> _start(
      _TiCloudStorageNativeHandle owner,
      int start,
      int end,
      int videoChannel,
      int? audioChannel,
      void Function(double)? onProgress,
      void Function(TiCloudStorageExportProgress)? onProgressDetail,
      void Function(TiCloudStorageRecordingGap)? onRecordingGap) {
    final Pointer<abi.TiCloudStorageExportOptions> options = calloc();
    final Pointer<abi.TiCloudStorageExportCallbacks> callbacks = calloc();
    final Pointer<Pointer<abi.TiCloudStorageExportTask>> out = calloc();
    final Completer<Resp<TiCloudStorageRecordingFile>> completer = Completer();
    final Completer<TiCloudStorageExportOutcome> outcomeCompleter = Completer();
    final TiRtcRuntimeCallbackDispatcher dispatcher = TiRtcRuntimeCallbackDispatcher();
    late TiCloudStorageExportTask task;
    late final NativeCallable<Void Function(Pointer<abi.TiCloudStorageExportTask>, Double, Pointer<Void>)>
        progressCallback;
    late final NativeCallable<
        Void Function(
          Pointer<abi.TiCloudStorageExportTask>,
          Pointer<abi.TiCloudStorageExportProgress>,
          Pointer<Void>,
        )> progressDetailCallback;
    late final NativeCallable<
        Void Function(
          Pointer<abi.TiCloudStorageExportTask>,
          Pointer<abi.TiCloudStorageRecordingGap>,
          Pointer<Void>,
        )> gapCallback;
    late final NativeCallable<
        Void Function(
          Pointer<abi.TiCloudStorageExportTask>,
          Int32,
          Pointer<abi.TiCloudStorageMp4File>,
          Pointer<Void>,
        )> completedCallback;
    progressCallback =
        NativeCallable<Void Function(Pointer<abi.TiCloudStorageExportTask>, Double, Pointer<Void>)>.isolateLocal((
      Pointer<abi.TiCloudStorageExportTask> _,
      double value,
      Pointer<Void> __,
    ) {
      task._progress = math.max(task._progress, value.clamp(0, 1)).toDouble();
      task._onProgress?.call(task._progress);
    });
    progressDetailCallback = NativeCallable<
        Void Function(
          Pointer<abi.TiCloudStorageExportTask>,
          Pointer<abi.TiCloudStorageExportProgress>,
          Pointer<Void>,
        )>.isolateLocal((
      Pointer<abi.TiCloudStorageExportTask> _,
      Pointer<abi.TiCloudStorageExportProgress> value,
      Pointer<Void> __,
    ) {
      if (value == nullptr) return;
      task._progressDetail = TiCloudStorageExportProgress(
        fraction: math.max(task._progressDetail.fraction, value.ref.fraction.clamp(0, 1)).toDouble(),
        coveredDuration: Duration(
          milliseconds:
              math.max(task._progressDetail.coveredDuration.inMilliseconds, value.ref.covered_duration_ms).toInt(),
        ),
      );
      task._onProgressDetail?.call(task._progressDetail);
    });
    gapCallback = NativeCallable<
        Void Function(
          Pointer<abi.TiCloudStorageExportTask>,
          Pointer<abi.TiCloudStorageRecordingGap>,
          Pointer<Void>,
        )>.isolateLocal((
      Pointer<abi.TiCloudStorageExportTask> _,
      Pointer<abi.TiCloudStorageRecordingGap> value,
      Pointer<Void> __,
    ) {
      if (value != nullptr) task._onRecordingGap?.call(_tiCloudStorageCopyRecordingGap(value));
    });
    completedCallback = NativeCallable<
        Void Function(
          Pointer<abi.TiCloudStorageExportTask>,
          Int32,
          Pointer<abi.TiCloudStorageMp4File>,
          Pointer<Void>,
        )>.isolateLocal((
      Pointer<abi.TiCloudStorageExportTask> _,
      int code,
      Pointer<abi.TiCloudStorageMp4File> file,
      Pointer<Void> __,
    ) {
      final String? path = code == 0 && file != nullptr && file.ref.file_path != nullptr
          ? file.ref.file_path.cast<Utf8>().toDartString()
          : null;
      final int duration = file == nullptr ? 0 : file.ref.duration_ms;
      task._onNativeTerminal(code, path, duration);
    });
    options.ref
      ..start_time_ms = start
      ..end_time_ms = end
      ..video_channel_id = videoChannel
      ..audio_channel_id = audioChannel ?? -1;
    callbacks.ref
      ..on_progress = progressCallback.nativeFunction
      ..on_progress_detail = progressDetailCallback.nativeFunction
      ..on_recording_gap = gapCallback.nativeFunction
      ..on_completed = completedCallback.nativeFunction
      ..dispatcher.dispatch = dispatcher.nativeFunction
      ..dispatcher.user_data = nullptr;
    final int code = _TiCloudStorageBridge.instance.api.bindings
        .ti_cloud_storage_export_recording(owner.pointer, options, callbacks, nullptr, out);
    calloc.free(options);
    if (code != 0 || out.value == nullptr) {
      progressCallback.close();
      progressDetailCallback.close();
      gapCallback.close();
      completedCallback.close();
      dispatcher.close();
      calloc.free(callbacks);
      calloc.free(out);
      final int resultCode = code == 0 ? kTiCloudStorageErrorIoFailed : code;
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: 'export_start', code: resultCode);
      return Resp<TiCloudStorageExportTask>.failure(resultCode);
    }
    task = TiCloudStorageExportTask._(out.value, owner, callbacks, dispatcher, progressCallback, progressDetailCallback,
        gapCallback, completedCallback, completer, outcomeCompleter, onProgress, onProgressDetail, onRecordingGap);
    calloc.free(out);
    _tiRtcSdkOutcome(
      tag: 'TIRTC_FLUTTER_STORE',
      operation: 'export_start',
      code: kTiCloudStorageErrorOk,
      details: 'range_duration_ms=${end - start}',
    );
    return Resp<TiCloudStorageExportTask>.success(task);
  }

  Future<Resp<TiCloudStorageRecordingFile>> stop() {
    if (_resultCompleter.isCompleted || _stopStarted || _nativeTerminal != null) return result;
    _stopStarted = true;
    _tiRtcSdkLog(level: _kTiRtcLogInfo, tag: 'TIRTC_FLUTTER_STORE', message: '[export_stop] outcome=started');
    final int address = _pointer.address;
    unawaited(Isolate.run(_TiCloudStorageExportStopCommand(address).call).then<void>(
      (value) {
        _stopTerminal = value;
        _scheduleDestroy();
      },
      onError: (Object _, StackTrace __) {
        _stopTerminal = (code: kTiCloudStorageErrorIoFailed, path: null, durationMs: 0);
        _scheduleDestroy();
      },
    ));
    return result;
  }

  int cancel() {
    if (_resultCompleter.isCompleted || _nativeTerminal != null || _destroyInFlight) return kTiCloudStorageErrorOk;
    final int code = _TiCloudStorageBridge.instance.api.bindings.ti_cloud_storage_export_task_cancel(_pointer);
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_STORE', operation: 'export_cancel', code: code);
    return code;
  }

  void _onNativeTerminal(int code, String? path, int durationMs) {
    if (_resultCompleter.isCompleted) return;
    _nativeTerminal ??= (code: code, path: path, durationMs: durationMs);
    _scheduleDestroy();
  }

  void _scheduleDestroy() {
    if (_resultCompleter.isCompleted || _destroyInFlight) return;
    if (_stopStarted && _stopTerminal == null) return;
    if (_report == null) {
      final ({int code, TiCloudStorageExportProgress progress, TiCloudStorageExportReport? report}) copied =
          _tiCloudStorageCopyExportReport(_pointer);
      _reportCode = copied.code;
      _progressDetail = copied.progress;
      _progress = math.max(_progress, copied.progress.fraction).toDouble();
      _report = copied.report;
    }
    _destroyInFlight = true;
    final int address = _pointer.address;
    unawaited(Isolate.run(_TiCloudStorageExportDestroyCommand(address).call).then<void>(
      (destroyCode) {
        _destroyInFlight = false;
        final terminal = _nativeTerminal ?? _stopTerminal;
        _finish(terminal?.code ?? kTiCloudStorageErrorIoFailed, terminal?.path, terminal?.durationMs ?? 0, destroyCode);
      },
      onError: (Object error, StackTrace _) {
        _destroyInFlight = false;
        _destroyError = error.toString();
        final terminal = _nativeTerminal ?? _stopTerminal;
        _finish(terminal?.code ?? kTiCloudStorageErrorIoFailed, terminal?.path, terminal?.durationMs ?? 0,
            kTiCloudStorageErrorIoFailed);
      },
    ));
  }

  void _finish(int code, String? path, int durationMs, int destroyCode) {
    if (_resultCompleter.isCompleted) return;
    if (destroyCode == kTiCloudStorageErrorOk) {
      _progressCallback.close();
      _progressDetailCallback.close();
      _gapCallback.close();
      _completedCallback.close();
      _dispatcher.close();
      calloc.free(_callbacks);
      _retainedCloudStorageExportTasks.remove(this);
    } else {
      _destroyError ??= 'native export task destroy failed with code $destroyCode';
      _retainedCloudStorageExportTasks.add(this);
    }
    final int resultCode = code != 0
        ? code
        : _reportCode != kTiCloudStorageErrorOk
            ? _reportCode
            : destroyCode != 0
                ? destroyCode
                : path == null
                    ? kTiCloudStorageErrorIoFailed
                    : kTiCloudStorageErrorOk;
    _tiRtcSdkOutcome(
      tag: 'TIRTC_FLUTTER_STORE',
      operation: 'export_terminal',
      code: resultCode,
      details: 'duration_ms=$durationMs',
    );
    final TiCloudStorageRecordingFile? file =
        path == null ? null : TiCloudStorageRecordingFile._(path, Duration(milliseconds: durationMs));
    _outcomeCompleter.complete(TiCloudStorageExportOutcome(code: resultCode, file: file, report: _report));
    _resultCompleter.complete(resultCode == kTiCloudStorageErrorOk && file != null
        ? Resp<TiCloudStorageRecordingFile>.success(file)
        : Resp<TiCloudStorageRecordingFile>.failure(resultCode, _destroyError));
  }
}
