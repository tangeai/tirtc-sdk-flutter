part of '../../tirtc_flutter.dart';

({int code, String? path, int durationMs}) _stopRecordingInWorker(int address) {
  final abi.TiRtcRuntimeBindings bindings = abi.TiRtcRuntimeBindings(tiRtcOpenDynamicLibrary());
  final Pointer<abi.TiRtcMp4File> result = calloc<abi.TiRtcMp4File>();
  try {
    final Pointer<abi.TiRtcRecordingTask> task = Pointer<abi.TiRtcRecordingTask>.fromAddress(address);
    final int code = bindings.tirtc_recording_task_stop(task, result);
    final String? path =
        code == 0 && result.ref.file_path != nullptr ? result.ref.file_path.cast<Utf8>().toDartString() : null;
    final int durationMs = result.ref.duration_ms;
    final int destroyCode = bindings.tirtc_recording_task_destroy(task);
    if (destroyCode != 0) {
      TiRtcLogging.e('TIRTC_FLUTTER_RECORDING', 'recording_task_destroy_failed error_code=$destroyCode');
    }
    return (code: code, path: path, durationMs: durationMs);
  } finally {
    calloc.free(result);
  }
}

int _deleteMediaFileInWorker(String path) {
  final abi.TiRtcRuntimeBindings bindings = abi.TiRtcRuntimeBindings(tiRtcOpenDynamicLibrary());
  final Pointer<Utf8> nativePath = path.toNativeUtf8();
  try {
    return bindings.ti_local_media_file_delete(nativePath.cast());
  } finally {
    calloc.free(nativePath);
  }
}

({int code, String? path}) _takeSnapshotInWorker(int outputAddress) {
  final abi.TiRtcRuntimeBindings bindings = abi.TiRtcRuntimeBindings(tiRtcOpenDynamicLibrary());
  final Pointer<abi.TiVideoSnapshotFile> file = calloc<abi.TiVideoSnapshotFile>();
  try {
    final int code =
        bindings.ti_video_output_take_snapshot(Pointer<abi.TiVideoOutput>.fromAddress(outputAddress), file);
    final String? path =
        code == 0 && file.ref.file_path != nullptr ? file.ref.file_path.cast<Utf8>().toDartString() : null;
    return (code: code, path: path);
  } finally {
    calloc.free(file);
  }
}

void _recordingStopWorkerMain(SendPort resultPort) {
  final ReceivePort requests = ReceivePort();
  resultPort.send(requests.sendPort);
  requests.listen((Object? message) {
    final List<Object?> request = message! as List<Object?>;
    final int requestId = request[0]! as int;
    final String operation = request[1]! as String;
    if (operation == 'delete') {
      int code;
      try {
        code = _deleteMediaFileInWorker(request[2]! as String);
      } on Object {
        code = abi.TI_ERROR_IO_FAILED;
      }
      resultPort.send(<Object?>[requestId, operation, code]);
      return;
    }
    if (operation == 'snapshot') {
      ({int code, String? path}) result;
      try {
        result = _takeSnapshotInWorker(request[2]! as int);
      } on Object {
        result = (code: abi.TI_ERROR_IO_FAILED, path: null);
      }
      resultPort.send(<Object?>[requestId, operation, result.code, result.path]);
      return;
    }
    ({int code, String? path, int durationMs}) result;
    try {
      result = _stopRecordingInWorker(request[2]! as int);
    } on Object {
      result = (code: abi.TI_ERROR_IO_FAILED, path: null, durationMs: 0);
    }
    resultPort.send(<Object?>[requestId, operation, result.code, result.path, result.durationMs]);
  });
}

final class _RecordingStopWorker {
  _RecordingStopWorker() {
    _responses.listen((Object? message) {
      if (message is SendPort) {
        _ready.complete(message);
        return;
      }
      final List<Object?> response = message! as List<Object?>;
      _pending.remove(response[0]! as int)?.complete(response);
    });
    unawaited(_spawn());
  }

  final ReceivePort _responses = ReceivePort();
  final Completer<SendPort> _ready = Completer<SendPort>();
  final Map<int, Completer<List<Object?>>> _pending = <int, Completer<List<Object?>>>{};
  int _nextRequestId = 1;

  Future<void> _spawn() async {
    try {
      await Isolate.spawn(_recordingStopWorkerMain, _responses.sendPort);
    } on Object catch (error) {
      if (!_ready.isCompleted) {
        _ready.completeError(error);
      }
      for (final Completer<List<Object?>> completer in _pending.values) {
        completer.completeError(error);
      }
      _pending.clear();
    }
  }

  Future<({int code, String? path, int durationMs})> submit(int address) async {
    try {
      final List<Object?> response = await _submit(<Object?>['stop', address]);
      return (code: response[2]! as int, path: response[3] as String?, durationMs: response[4]! as int);
    } on Object {
      TiRtcLogging.w(
        'TIRTC_FLUTTER_RECORDING',
        'recording_stop_worker_unavailable fallback=isolate_run',
      );
      return Isolate.run(() => _stopRecordingInWorker(address));
    }
  }

  Future<int> submitDelete(String path) async {
    try {
      final List<Object?> response = await _submit(<Object?>['delete', path]);
      return response[2]! as int;
    } on Object {
      TiRtcLogging.w(
        'TIRTC_FLUTTER_RECORDING',
        'media_file_worker_unavailable operation=delete fallback=isolate_run',
      );
      return Isolate.run(() => _deleteMediaFileInWorker(path));
    }
  }

  Future<({int code, String? path})> submitSnapshot(int outputAddress) async {
    try {
      final List<Object?> response = await _submit(<Object?>['snapshot', outputAddress]);
      return (code: response[2]! as int, path: response[3] as String?);
    } on Object {
      TiRtcLogging.w(
        'TIRTC_FLUTTER_SNAPSHOT',
        'snapshot_worker_unavailable fallback=isolate_run',
      );
      return Isolate.run(() => _takeSnapshotInWorker(outputAddress));
    }
  }

  Future<List<Object?>> _submit(List<Object?> request) async {
    final int requestId = _nextRequestId++;
    final Completer<List<Object?>> completer = Completer<List<Object?>>();
    _pending[requestId] = completer;
    try {
      final SendPort requests = await _ready.future;
      requests.send(<Object?>[requestId, ...request]);
      return await completer.future;
    } on Object {
      _pending.remove(requestId);
      rethrow;
    }
  }
}

final class _TiRtcMediaFileBridge {
  _TiRtcMediaFileBridge._();
  static final _TiRtcMediaFileBridge instance = _TiRtcMediaFileBridge._();

  final _RecordingStopWorker _stopWorker = _RecordingStopWorker();
  int _stopReservations = 0;
  int _deleteReservations = 0;
  int _snapshotReservations = 0;

  ({int code, int? taskAddress}) start({
    required int connectionHandle,
    required int videoStreamId,
    required int? audioStreamId,
  }) {
    if (_stopReservations >= 16) {
      return (code: 6043, taskAddress: null);
    }
    bool reserved = false;
    try {
      final abi.TiRtcRuntimeBindings bindings = abi.TiRtcRuntimeBindings(tiRtcOpenDynamicLibrary());
      final Pointer<abi.TiRtcStartRecordingOptions> options = calloc<abi.TiRtcStartRecordingOptions>();
      final Pointer<Pointer<abi.TiRtcRecordingTask>> task = calloc<Pointer<abi.TiRtcRecordingTask>>();
      try {
        options.ref
          ..video_stream_id = videoStreamId
          ..audio_stream_id = audioStreamId ?? -1;
        _stopReservations += 1;
        reserved = true;
        final int code =
            bindings.tirtc_conn_start_recording(Pointer<abi.TiRtcConn>.fromAddress(connectionHandle), options, task);
        if (code != 0 || task.value == nullptr) {
          _stopReservations -= 1;
          reserved = false;
          return (code: code == 0 ? 6114 : code, taskAddress: null);
        }
        return (code: 0, taskAddress: task.value.address);
      } finally {
        calloc.free(task);
        calloc.free(options);
      }
    } on Object {
      if (reserved) {
        _stopReservations -= 1;
      }
      TiRtcLogging.e('TIRTC_FLUTTER_RECORDING', 'recording_start_bridge_failed error_code=6114');
      return (code: 6114, taskAddress: null);
    }
  }

  Future<({int code, String? path, int durationMs})> stop(int address) {
    return _stopWorker.submit(address).whenComplete(() {
      _stopReservations = math.max(0, _stopReservations - 1);
    });
  }

  Future<int> delete(String path) {
    if (_deleteReservations >= 16) {
      return Future<int>.value(6043);
    }
    _deleteReservations += 1;
    return _stopWorker.submitDelete(path).whenComplete(() {
      _deleteReservations = math.max(0, _deleteReservations - 1);
    });
  }

  ({int code, Future<({int code, String? path})> future}) takeSnapshot(int outputHandle) {
    if (_snapshotReservations >= 16) {
      return (code: 6043, future: Future.value((code: 6043, path: null)));
    }
    _snapshotReservations += 1;
    final Future<({int code, String? path})> future = _stopWorker.submitSnapshot(outputHandle).whenComplete(() {
      _snapshotReservations = math.max(0, _snapshotReservations - 1);
    });
    return (code: 0, future: future);
  }
}
