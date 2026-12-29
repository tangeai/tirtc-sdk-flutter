part of '../../tirtc_flutter.dart';

enum _TiRawDumpSource { rtc, cloudStorage }

({int code, int address}) _startRawDumpWorker(_TiRawDumpStartCommand command) {
  final abi.TiRtcRuntimeBindings bindings = abi.TiRtcRuntimeBindings(tiRtcOpenDynamicLibrary());
  final Pointer<Pointer<abi.TiRawDump>> out = calloc();
  final Pointer<Uint8> audio = command.audioIds.isEmpty ? nullptr : calloc<Uint8>(command.audioIds.length);
  final Pointer<Uint8> video = command.videoIds.isEmpty ? nullptr : calloc<Uint8>(command.videoIds.length);
  final Pointer<Uint8> uplinkAudio =
      command.uplinkAudioIds.isEmpty ? nullptr : calloc<Uint8>(command.uplinkAudioIds.length);
  try {
    if (audio != nullptr) {
      audio.asTypedList(command.audioIds.length).setAll(0, command.audioIds);
    }
    if (video != nullptr) {
      video.asTypedList(command.videoIds.length).setAll(0, command.videoIds);
    }
    if (uplinkAudio != nullptr) {
      uplinkAudio.asTypedList(command.uplinkAudioIds.length).setAll(0, command.uplinkAudioIds);
    }
    final int code;
    if (command.source == _TiRawDumpSource.rtc) {
      final Pointer<abi.TiRtcRawDumpOptions> options = calloc();
      try {
        options.ref
          ..audio_stream_ids = audio
          ..audio_stream_id_count = command.audioIds.length
          ..video_stream_ids = video
          ..video_stream_id_count = command.videoIds.length
          ..uplink_audio_stream_ids = uplinkAudio
          ..uplink_audio_stream_id_count = command.uplinkAudioIds.length;
        code =
            bindings.tirtc_conn_start_raw_dump(Pointer<abi.TiRtcConn>.fromAddress(command.ownerAddress), options, out);
      } finally {
        calloc.free(options);
      }
    } else {
      final Pointer<abi.TiCloudStorageRawDumpOptions> options = calloc();
      try {
        options.ref
          ..audio_channel_ids = audio
          ..audio_channel_id_count = command.audioIds.length
          ..video_channel_ids = video
          ..video_channel_id_count = command.videoIds.length;
        code = bindings.ti_cloud_storage_replay_start_raw_dump(
            Pointer<abi.TiCloudStorageReplay>.fromAddress(command.ownerAddress), options, out);
      } finally {
        calloc.free(options);
      }
    }
    return (code: code, address: code == 0 ? out.value.address : 0);
  } finally {
    if (uplinkAudio != nullptr) calloc.free(uplinkAudio);
    if (video != nullptr) calloc.free(video);
    if (audio != nullptr) calloc.free(audio);
    calloc.free(out);
  }
}

final class _TiRawDumpStartCommand {
  const _TiRawDumpStartCommand({
    required this.ownerAddress,
    required this.source,
    required this.audioIds,
    required this.videoIds,
    required this.uplinkAudioIds,
  });

  final int ownerAddress;
  final _TiRawDumpSource source;
  final List<int> audioIds;
  final List<int> videoIds;
  final List<int> uplinkAudioIds;

  ({int code, int address}) call() => _startRawDumpWorker(this);
}

({int code, TiRawDumpArchive? archive, bool released}) _stopRawDumpWorker(int address) {
  final abi.TiRtcRuntimeBindings bindings = abi.TiRtcRuntimeBindings(tiRtcOpenDynamicLibrary());
  final Pointer<abi.TiRawDump> dump = Pointer.fromAddress(address);
  final Pointer<abi.TiRawDumpArchive> nativeArchive = calloc();
  try {
    final int stopCode = bindings.ti_raw_dump_stop(dump, nativeArchive);
    TiRawDumpArchive? archive;
    if (stopCode == 0 &&
        nativeArchive.ref.capture_id != nullptr &&
        nativeArchive.ref.file_path != nullptr &&
        nativeArchive.ref.sha256 != nullptr) {
      archive = TiRawDumpArchive._(
        captureId: nativeArchive.ref.capture_id.cast<Utf8>().toDartString(),
        path: nativeArchive.ref.file_path.cast<Utf8>().toDartString(),
        size: nativeArchive.ref.file_size,
        sha256: nativeArchive.ref.sha256.cast<Utf8>().toDartString(),
        capturedDuration: Duration(milliseconds: nativeArchive.ref.captured_duration_ms),
        captureComplete: nativeArchive.ref.capture_complete != 0,
        stopReason: _tiRawDumpStopReason(nativeArchive.ref.stop_reason),
        unsavedPacketCount: nativeArchive.ref.unsaved_packet_count,
        unsavedByteCount: nativeArchive.ref.unsaved_byte_count,
        empty: nativeArchive.ref.empty != 0,
      );
    }
    final int destroyCode = bindings.ti_raw_dump_destroy(dump);
    return (
      code: stopCode == 0 ? destroyCode : stopCode,
      archive: stopCode == 0 && destroyCode == 0 ? archive : null,
      released: destroyCode == 0,
    );
  } finally {
    calloc.free(nativeArchive);
  }
}

final class _TiRawDumpStopCommand {
  const _TiRawDumpStopCommand(this.address);

  final int address;

  ({int code, TiRawDumpArchive? archive, bool released}) call() => _stopRawDumpWorker(address);
}
