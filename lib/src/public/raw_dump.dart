part of '../../tirtc_flutter.dart';

enum TiRawDumpStopReason { unknown, user, timeLimit, byteLimit, sourceClosed, resourceLimit, writeFailed }

TiRawDumpStopReason _tiRawDumpStopReason(int value) => switch (value) {
      abi.TI_RAW_DUMP_STOP_REASON_USER => TiRawDumpStopReason.user,
      abi.TI_RAW_DUMP_STOP_REASON_TIME_LIMIT => TiRawDumpStopReason.timeLimit,
      abi.TI_RAW_DUMP_STOP_REASON_BYTE_LIMIT => TiRawDumpStopReason.byteLimit,
      abi.TI_RAW_DUMP_STOP_REASON_SOURCE_CLOSED => TiRawDumpStopReason.sourceClosed,
      abi.TI_RAW_DUMP_STOP_REASON_RESOURCE_LIMIT => TiRawDumpStopReason.resourceLimit,
      abi.TI_RAW_DUMP_STOP_REASON_WRITE_FAILED => TiRawDumpStopReason.writeFailed,
      _ => TiRawDumpStopReason.unknown,
    };

List<int> _validatedRawDumpIds(Iterable<int> values, int maximum, String name) {
  final List<int> ids = values.toSet().toList(growable: false)..sort();
  if (ids.any((int value) => value < 0 || value > maximum)) {
    throw ArgumentError.value(values, name, 'each id must be in 0..$maximum');
  }
  return List<int>.unmodifiable(ids);
}

final class TiRtcRawDumpOptions {
  TiRtcRawDumpOptions({
    Iterable<int> audioStreamIds = const <int>[],
    Iterable<int> videoStreamIds = const <int>[],
    Iterable<int> uplinkAudioStreamIds = const <int>[],
  })  : audioStreamIds = _validatedRawDumpIds(audioStreamIds, 15, 'audioStreamIds'),
        videoStreamIds = _validatedRawDumpIds(videoStreamIds, 15, 'videoStreamIds'),
        uplinkAudioStreamIds = _validatedRawDumpIds(uplinkAudioStreamIds, 15, 'uplinkAudioStreamIds') {
    if (this.audioStreamIds.isEmpty && this.videoStreamIds.isEmpty && this.uplinkAudioStreamIds.isEmpty) {
      throw ArgumentError('at least one downlink or uplink stream id is required');
    }
  }

  /// Remote downlink audio stream IDs.
  final List<int> audioStreamIds;

  /// Remote downlink video stream IDs.
  final List<int> videoStreamIds;

  /// Local uplink audio stream IDs used by [TiRtcAudioInput.attach].
  final List<int> uplinkAudioStreamIds;
}

final class TiCloudStorageRawDumpOptions {
  TiCloudStorageRawDumpOptions({
    Iterable<int> audioChannelIds = const <int>[],
    Iterable<int> videoChannelIds = const <int>[],
  })  : audioChannelIds = _validatedRawDumpIds(audioChannelIds, 255, 'audioChannelIds'),
        videoChannelIds = _validatedRawDumpIds(videoChannelIds, 255, 'videoChannelIds') {
    if (this.audioChannelIds.isEmpty && this.videoChannelIds.isEmpty) {
      throw ArgumentError('at least one audio or video channel id is required');
    }
  }

  final List<int> audioChannelIds;
  final List<int> videoChannelIds;
}

final class TiRawDumpArchive {
  const TiRawDumpArchive._({
    required this.captureId,
    required this.path,
    required this.size,
    required this.sha256,
    required this.capturedDuration,
    required this.captureComplete,
    required this.stopReason,
    required this.unsavedPacketCount,
    required this.unsavedByteCount,
    required this.empty,
  });

  final String captureId;
  final String path;
  final int size;
  final String sha256;
  final Duration capturedDuration;
  final bool captureComplete;
  final TiRawDumpStopReason stopReason;
  final int unsavedPacketCount;
  final int unsavedByteCount;
  final bool empty;
}

final class TiRawDump {
  TiRawDump._(this._address, this._owner);

  final int _address;
  final Object _owner;
  final TiRawDumpHandleOperationGate _operationGate = TiRawDumpHandleOperationGate();
  Future<Resp<TiRawDumpArchive>>? _stopFuture;

  bool get _released => _operationGate.released;

  Future<Resp<TiRawDumpArchive>> stop() {
    if (identical(_owner, this)) {
      return Future<Resp<TiRawDumpArchive>>.value(
        const Resp<TiRawDumpArchive>.failure(kTiRtcHostErrorPlatformInternal),
      );
    }
    final Future<Resp<TiRawDumpArchive>>? cached = _stopFuture;
    if (cached != null) return cached;
    if (!_operationGate.reserveStop()) {
      return Future<Resp<TiRawDumpArchive>>.value(
        const Resp<TiRawDumpArchive>.failure(kTiRtcHostErrorObjectReleased),
      );
    }
    final Future<Resp<TiRawDumpArchive>> future = () async {
      try {
        final result = await Isolate.run(_TiRawDumpStopCommand(_address).call);
        _operationGate.finishStop(released: result.released);
        if (!result.released) _stopFuture = null;
        if (result.code != 0 || result.archive == null) return Resp<TiRawDumpArchive>.failure(result.code);
        final TiRawDumpArchive archive = result.archive!;
        return Resp<TiRawDumpArchive>.success(archive);
      } on Object {
        _operationGate.finishStop(released: false);
        _stopFuture = null;
        rethrow;
      }
    }();
    _stopFuture = future;
    return future;
  }
}

extension TiRtcConnRawDump on TiRtcConn {
  Future<Resp<TiRawDump>> startRawDump(TiRtcRawDumpOptions options) async {
    if (!_rawDumpStartReservation.tryReserve(hasActiveDump: _rawDump?._released == false)) {
      return const Resp<TiRawDump>.failure(kTiRtcErrorInUse);
    }
    try {
      final Pointer<Void>? owner = TiRtcRuntimeBridge.instance.nativeConnectionHandle(_handle);
      if (owner == null) return const Resp<TiRawDump>.failure(kTiRtcHostErrorObjectReleased);
      final result = await Isolate.run(
        _TiRawDumpStartCommand(
          ownerAddress: owner.address,
          source: _TiRawDumpSource.rtc,
          audioIds: options.audioStreamIds,
          videoIds: options.videoStreamIds,
          uplinkAudioIds: options.uplinkAudioStreamIds,
        ).call,
      );
      if (result.code != 0 || result.address == 0) return Resp<TiRawDump>.failure(result.code);
      final TiRawDump dump = TiRawDump._(result.address, this);
      _rawDump = dump;
      return Resp<TiRawDump>.success(dump);
    } finally {
      _rawDumpStartReservation.release();
    }
  }
}

extension TiCloudStorageReplayRawDump on TiCloudStorageReplay {
  Future<Resp<TiRawDump>> startRawDump(TiCloudStorageRawDumpOptions options) async {
    if (!_rawDumpStartReservation.tryReserve(hasActiveDump: _rawDump?._released == false)) {
      return const Resp<TiRawDump>.failure(kTiCloudStorageErrorInUse);
    }
    try {
      final result = _ensureHandle();
      if (result.handle == null) return Resp<TiRawDump>.failure(result.code);
      final started = await Isolate.run(
        _TiRawDumpStartCommand(
          ownerAddress: result.handle!.pointer.address,
          source: _TiRawDumpSource.cloudStorage,
          audioIds: options.audioChannelIds,
          videoIds: options.videoChannelIds,
          uplinkAudioIds: const <int>[],
        ).call,
      );
      if (started.code != 0 || started.address == 0) return Resp<TiRawDump>.failure(started.code);
      final TiRawDump dump = TiRawDump._(started.address, this);
      _rawDump = dump;
      return Resp<TiRawDump>.success(dump);
    } finally {
      _rawDumpStartReservation.release();
    }
  }
}
