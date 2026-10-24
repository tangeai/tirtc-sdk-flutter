part of '../../tirtc_flutter.dart';

const String _flutterReleaseVersion = '2.6.0-alpha.18';
const String _flutterBuildTimeUtc = '2026-10-25T00:02:20Z';
const String _flutterSourceRevision = '13856fde0b9ae33350d0188895e83f329cfc5ad2';
const int _flutterSourceDirty = 0;

final class _TiRtcStartupSequence {
  const _TiRtcStartupSequence({
    required this.id,
    required this.startedAt,
  });

  final int id;
  final DateTime startedAt;
}

final class _TiRtcStartupLogger {
  const _TiRtcStartupLogger._();

  static const String _event = '[flutter_startup]';
  static const String _tag = 'Startup';
  static int _nextId = 0;
  static final Set<String> _loggedProducts = <String>{};

  static _TiRtcStartupSequence nextSequence() {
    _nextId += 1;
    return _TiRtcStartupSequence(id: _nextId, startedAt: DateTime.now());
  }

  static void skipped(_TiRtcStartupSequence sequence, String reason) {
    _emit(
      level: _kTiRtcLogInfo,
      message: '$_event outcome=skipped stage=initialize code=0 reason=$reason '
          'startup_sequence=${sequence.id} elapsed_ms=${elapsedMs(sequence)}',
    );
  }

  static void logInitialize({
    required _TiRtcStartupSequence sequence,
    required String product,
    required int nativeInitCode,
    required bool consoleLogEnabled,
  }) {
    if (nativeInitCode == kTiRtcErrorOk) {
      identity(product);
      done(sequence, nativeInitCode);
    } else {
      failed(
        sequence,
        nativeInitCode,
        'runtime_init',
        consoleLogEnabled: consoleLogEnabled,
        allowConsoleFallback: !TiRtcRuntimeBridge.instance.hasNativeBindings,
      );
    }
  }

  static void identity(String product) {
    if (_loggedProducts.contains(product)) return;
    try {
      final int code = _emit(
        level: _kTiRtcLogInfo,
        message: '[build_identity] summary: component build identity; component=flutter '
            'product=$product release_version=$_flutterReleaseVersion '
            'build_time_utc=$_flutterBuildTimeUtc source_revision=$_flutterSourceRevision '
            'source_dirty=$_flutterSourceDirty',
      );
      if (code == kTiRtcErrorOk) _loggedProducts.add(product);
    } on Object {
      // Diagnostics must never change initialization results; a later init retries.
    }
  }

  static void done(_TiRtcStartupSequence sequence, int code) {
    _emit(
      level: _kTiRtcLogInfo,
      message: '$_event outcome=done stage=runtime_init code=$code '
          'startup_sequence=${sequence.id} elapsed_ms=${elapsedMs(sequence)}',
    );
  }

  static void failed(
    _TiRtcStartupSequence sequence,
    int code,
    String stage, {
    required bool consoleLogEnabled,
    bool allowConsoleFallback = true,
  }) {
    _emit(
      level: _kTiRtcLogError,
      message: '$_event outcome=failed stage=$stage code=$code '
          'startup_sequence=${sequence.id} elapsed_ms=${elapsedMs(sequence)}',
      fallbackConsoleLogEnabled: allowConsoleFallback && consoleLogEnabled,
    );
  }

  static void preLoggingFailure({
    required String product,
    required String stage,
    required int code,
    required bool consoleLogEnabled,
  }) {
    _emit(
      level: _kTiRtcLogError,
      message: '$_event outcome=failed product=$product stage=$stage code=$code',
      fallbackConsoleLogEnabled: consoleLogEnabled,
    );
  }

  static int elapsedMs(_TiRtcStartupSequence sequence) {
    return DateTime.now().difference(sequence.startedAt).inMilliseconds.clamp(0, 1 << 31).toInt();
  }

  static int _emit({
    required int level,
    required String message,
    bool fallbackConsoleLogEnabled = false,
  }) {
    if (TiRtcRuntimeBridge.instance.hasSharedCoreLease) {
      return TiRtcRuntimeBridge.instance.writeLog(
        level: level,
        tag: _tag,
        message: message,
      );
    }
    if (fallbackConsoleLogEnabled) {
      debugPrint('[TiRtc][$_tag] $message');
    }
    return kTiRtcErrorOk;
  }
}
