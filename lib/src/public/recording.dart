part of '../../tirtc_flutter.dart';

final class TiRtcGalleryAsset {
  const TiRtcGalleryAsset._(this.uri);

  final Uri uri;
}

final class TiRtcRecordingFile {
  TiRtcRecordingFile._({required this.path, required this.duration})
      : _operations = _createTiRtcMediaFileOperations(path: path, mediaKind: TiRtcMediaKind.video);

  final String path;
  final Duration duration;
  final TiRtcMediaFileOperations _operations;

  Future<Resp<TiRtcGalleryAsset>> moveToGallery({String? fileName}) =>
      _moveTiRtcMediaFileToGallery(_operations, fileName: fileName);

  Future<int> delete() => _operations.delete();
}

final class TiRtcSnapshotFile {
  TiRtcSnapshotFile._(this.path)
      : _operations = _createTiRtcMediaFileOperations(path: path, mediaKind: TiRtcMediaKind.image);

  final String path;
  final TiRtcMediaFileOperations _operations;

  Future<Resp<TiRtcGalleryAsset>> moveToGallery({String? fileName}) =>
      _moveTiRtcMediaFileToGallery(_operations, fileName: fileName);

  Future<int> delete() => _operations.delete();
}

TiRtcMediaFileOperations _createTiRtcMediaFileOperations({required String path, required TiRtcMediaKind mediaKind}) {
  return TiRtcMediaFileOperations(
    path: path,
    mediaKind: mediaKind,
    publish: ({required String path, required String mediaType, required String? fileName}) async {
      final ({int code, String? uri}) result = await TiRtcHostPlatformApi.instance.publishMediaToGallery(
        path: path,
        mediaType: mediaType,
        fileName: fileName,
      );
      return TiRtcGalleryPublishResult(code: result.code, uri: result.uri);
    },
    deleteSource: _TiRtcMediaFileBridge.instance.delete,
    onOutcome: (String operation, int code) {
      _tiRtcSdkOutcome(
        tag: 'TIRTC_FLUTTER_MEDIA',
        operation: operation,
        code: code,
        details: 'media_type=${mediaKind.hostValue}',
      );
    },
  );
}

Future<Resp<TiRtcGalleryAsset>> _moveTiRtcMediaFileToGallery(
  TiRtcMediaFileOperations operations, {
  required String? fileName,
}) async {
  final TiRtcMediaFileMoveResult result = await operations.move(fileName: fileName);
  return result.success
      ? Resp<TiRtcGalleryAsset>.success(TiRtcGalleryAsset._(result.uri!))
      : Resp<TiRtcGalleryAsset>.failure(result.code);
}

final class TiRtcRecordingTask {
  TiRtcRecordingTask._(this._address);

  final int _address;
  Future<Resp<TiRtcRecordingFile>>? _stopFuture;

  Future<Resp<TiRtcRecordingFile>> stop() {
    return _stopFuture ??= _TiRtcMediaFileBridge.instance.stop(_address).then((result) {
      _tiRtcSdkOutcome(
        tag: 'TIRTC_FLUTTER_RECORDING',
        operation: 'recording_stop',
        code: result.code,
        details: 'duration_ms=${result.durationMs}',
      );
      if (result.code != 0 || result.path == null) {
        return Resp<TiRtcRecordingFile>.failure(result.code);
      }
      return Resp<TiRtcRecordingFile>.success(
        TiRtcRecordingFile._(
          path: result.path!,
          duration: Duration(milliseconds: result.durationMs),
        ),
      );
    });
  }
}

extension TiRtcConnRecording on TiRtcConn {
  Resp<TiRtcRecordingTask> startRecording({
    required int videoStreamId,
    int? audioStreamId,
  }) {
    final ({int code, int? taskAddress}) result = _TiRtcMediaFileBridge.instance.start(
      connectionHandle: _handle,
      videoStreamId: videoStreamId,
      audioStreamId: audioStreamId,
    );
    if (result.code != 0 || result.taskAddress == null) {
      _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_RECORDING', operation: 'recording_start', code: result.code);
      return Resp<TiRtcRecordingTask>.failure(result.code);
    }
    _tiRtcSdkOutcome(tag: 'TIRTC_FLUTTER_RECORDING', operation: 'recording_start', code: kTiRtcErrorOk);
    return Resp<TiRtcRecordingTask>.success(TiRtcRecordingTask._(result.taskAddress!));
  }
}

extension TiRtcVideoOutputSnapshot on TiRtcVideoOutput {
  Future<Resp<TiRtcSnapshotFile>> takeSnapshot() => _controller.takeSnapshot();
}
