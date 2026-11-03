import 'dart:convert';

import 'generated/runtime_bindings.g.dart' as abi;

import 'runtime_bridge.dart'
    show kTiRtcErrorInUse, kTiRtcErrorInvalidArgument, kTiRtcErrorOk, kTiRtcHostErrorPlatformInternal;

enum TiRtcMediaKind {
  video(extension: '.mp4', hostValue: 'video'),
  image(extension: '.jpg', hostValue: 'image');

  const TiRtcMediaKind({required this.extension, required this.hostValue});

  final String extension;
  final String hostValue;
}

final class TiRtcGalleryPublishResult {
  const TiRtcGalleryPublishResult({required this.code, this.uri});

  final int code;
  final String? uri;
}

final class TiRtcMediaFileMoveResult {
  const TiRtcMediaFileMoveResult._({required this.code, this.uri});

  const TiRtcMediaFileMoveResult.success(Uri assetUri) : this._(code: kTiRtcErrorOk, uri: assetUri);

  const TiRtcMediaFileMoveResult.failure(int errorCode) : this._(code: errorCode);

  final int code;
  final Uri? uri;

  bool get success => code == kTiRtcErrorOk && uri != null;
}

typedef TiRtcGalleryPublisher = Future<TiRtcGalleryPublishResult> Function({
  required String path,
  required String mediaType,
  required String? fileName,
});
typedef TiRtcMediaSourceDeleter = Future<int> Function(String path);
typedef TiRtcMediaFileOutcome = void Function(String operation, int code);

/// Owns the lifecycle of one temporary media file while it is published or deleted.
///
/// This type is internal to the package. The public media file objects provide the
/// real host publisher and Runtime source deleter when they create it.
final class TiRtcMediaFileOperations {
  TiRtcMediaFileOperations({
    required this.path,
    required this.mediaKind,
    required TiRtcGalleryPublisher publish,
    required TiRtcMediaSourceDeleter deleteSource,
    required TiRtcMediaFileOutcome onOutcome,
  })  : _publish = publish,
        _deleteSource = deleteSource,
        _onOutcome = onOutcome;

  static const int sourceUnavailableCode = abi.TI_ERROR_FILE_READ_FAILED;

  final String path;
  final TiRtcMediaKind mediaKind;
  final TiRtcGalleryPublisher _publish;
  final TiRtcMediaSourceDeleter _deleteSource;
  final TiRtcMediaFileOutcome _onOutcome;

  Future<TiRtcMediaFileMoveResult>? _moveInFlight;
  String? _moveInFlightName;
  Future<int>? _deleteInFlight;
  bool _deleted = false;
  Uri? _assetUri;
  Uri? _publishedAssetPendingDelete;

  Future<TiRtcMediaFileMoveResult> move({String? fileName}) {
    final ({int code, String? fileName}) normalized = _normalizeGalleryFileName(fileName);
    if (normalized.code != kTiRtcErrorOk) {
      return Future<TiRtcMediaFileMoveResult>.value(TiRtcMediaFileMoveResult.failure(normalized.code));
    }

    final Uri? assetUri = _assetUri;
    if (assetUri != null) {
      return Future<TiRtcMediaFileMoveResult>.value(TiRtcMediaFileMoveResult.success(assetUri));
    }
    if (_deleted) {
      return Future<TiRtcMediaFileMoveResult>.value(
        const TiRtcMediaFileMoveResult.failure(sourceUnavailableCode),
      );
    }

    final Future<TiRtcMediaFileMoveResult>? moveInFlight = _moveInFlight;
    if (moveInFlight != null) {
      return normalized.fileName == _moveInFlightName
          ? moveInFlight
          : Future<TiRtcMediaFileMoveResult>.value(
              const TiRtcMediaFileMoveResult.failure(kTiRtcErrorInUse),
            );
    }
    if (_deleteInFlight != null) {
      return Future<TiRtcMediaFileMoveResult>.value(
        const TiRtcMediaFileMoveResult.failure(kTiRtcErrorInUse),
      );
    }

    late final Future<TiRtcMediaFileMoveResult> operation;
    operation = _moveOnce(normalized.fileName).then((TiRtcMediaFileMoveResult result) {
      if (result.success) {
        _assetUri = result.uri;
        _deleted = true;
      }
      return result;
    }).whenComplete(() {
      if (identical(_moveInFlight, operation)) {
        _moveInFlight = null;
        _moveInFlightName = null;
      }
    });
    _moveInFlightName = normalized.fileName;
    _moveInFlight = operation;
    return operation;
  }

  Future<int> delete() {
    if (_deleted || _assetUri != null) {
      return Future<int>.value(kTiRtcErrorOk);
    }
    final Future<int>? deleteInFlight = _deleteInFlight;
    if (deleteInFlight != null) {
      return deleteInFlight;
    }
    if (_moveInFlight != null) {
      return Future<int>.value(kTiRtcErrorInUse);
    }

    late final Future<int> operation;
    operation = _deleteOnce().whenComplete(() {
      if (identical(_deleteInFlight, operation)) {
        _deleteInFlight = null;
      }
    });
    _deleteInFlight = operation;
    return operation;
  }

  Future<int> _deleteOnce() async {
    final int code = await _deleteSource(path);
    if (code == kTiRtcErrorOk) {
      _deleted = true;
      _assetUri = _publishedAssetPendingDelete;
      _publishedAssetPendingDelete = null;
    }
    _onOutcome('media_delete', code);
    return code;
  }

  Future<TiRtcMediaFileMoveResult> _moveOnce(String? fileName) async {
    Uri? assetUri = _publishedAssetPendingDelete;
    if (assetUri == null) {
      final TiRtcGalleryPublishResult result = await _publish(
        path: path,
        mediaType: mediaKind.hostValue,
        fileName: fileName,
      );
      final Uri? publishedUri = result.uri == null ? null : Uri.tryParse(result.uri!);
      if (result.code != kTiRtcErrorOk || publishedUri == null || !publishedUri.hasScheme) {
        final int code = result.code == kTiRtcErrorOk ? kTiRtcHostErrorPlatformInternal : result.code;
        _onOutcome('gallery_publish', code);
        return TiRtcMediaFileMoveResult.failure(code);
      }
      assetUri = publishedUri;
      _publishedAssetPendingDelete = publishedUri;
    }

    final int deleteCode = await _deleteSource(path);
    if (deleteCode != kTiRtcErrorOk) {
      _onOutcome('gallery_source_delete', deleteCode);
      return TiRtcMediaFileMoveResult.failure(deleteCode);
    }
    _publishedAssetPendingDelete = null;
    _onOutcome('gallery_move', kTiRtcErrorOk);
    return TiRtcMediaFileMoveResult.success(assetUri);
  }

  ({int code, String? fileName}) _normalizeGalleryFileName(String? fileName) {
    if (fileName == null) {
      return (code: kTiRtcErrorOk, fileName: null);
    }
    if (fileName.isEmpty ||
        fileName.trim().isEmpty ||
        fileName == '.' ||
        fileName == '..' ||
        fileName.contains('/') ||
        fileName.contains(r'\') ||
        fileName.contains('\u0000')) {
      return (code: kTiRtcErrorInvalidArgument, fileName: null);
    }

    final String lowerName = fileName.toLowerCase();
    final String stem;
    final String normalizedName;
    if (lowerName.endsWith(mediaKind.extension)) {
      stem = fileName.substring(0, fileName.length - mediaKind.extension.length);
      normalizedName = fileName;
    } else if (fileName.contains('.')) {
      return (code: kTiRtcErrorInvalidArgument, fileName: null);
    } else {
      stem = fileName;
      normalizedName = '$fileName${mediaKind.extension}';
    }
    final int stemBytes = utf8.encode(stem).length;
    if (stemBytes < 1 || stemBytes > 200) {
      return (code: kTiRtcErrorInvalidArgument, fileName: null);
    }
    return (code: kTiRtcErrorOk, fileName: normalizedName);
  }
}
