part of '../../tirtc_flutter.dart';

const int _kTiRtcLogDebug = abi.TI_LOG_LEVEL_DEBUG;
const int _kTiRtcLogInfo = abi.TI_LOG_LEVEL_INFO;
const int _kTiRtcLogWarning = abi.TI_LOG_LEVEL_WARNING;
const int _kTiRtcLogError = abi.TI_LOG_LEVEL_ERROR;

final class TiRtcLogging {
  TiRtcLogging._();

  static void d(String tag, String message) => _log(level: _kTiRtcLogDebug, tag: tag, message: message);

  static void i(String tag, String message) => _log(level: _kTiRtcLogInfo, tag: tag, message: message);

  static void w(String tag, String message) => _log(level: _kTiRtcLogWarning, tag: tag, message: message);

  static void e(String tag, String message) => _log(level: _kTiRtcLogError, tag: tag, message: message);

  static Future<({int code, String? logId})> upload() {
    return Isolate.run<({int code, String? logId})>(_uploadLogsInBackground);
  }

  static void _log({
    required int level,
    required String tag,
    required String message,
  }) {
    tiRtcLog(level: level, tag: tag, message: message);
  }
}

TiRtcLoggingUploadResult _uploadLogsInBackground() {
  return TiRtcLoggingBridge.instance.uploadInBackground();
}

void _tiRtcSdkLog({required int level, required String tag, required String message}) {
  try {
    if (TiRtcRuntimeBridge.instance.hasSharedCoreLease) {
      if (level >= _kTiRtcLogError) {
        TiRtcLogging.e(tag, message);
      } else if (level == _kTiRtcLogWarning) {
        TiRtcLogging.w(tag, message);
      } else {
        TiRtcLogging.i(tag, message);
      }
      return;
    }
  } on Object {
    // Product logging must never change the SDK operation's result.
  }
  if (TiRtcRuntimeBridge.instance.consoleLogEnabled) {
    debugPrint('[TiRtc][$tag] $message');
  }
}

void _tiRtcSdkOutcome({
  required String tag,
  required String operation,
  required int code,
  String details = '',
}) {
  final String outcome = code == kTiRtcErrorOk ? 'done' : 'failed';
  _tiRtcSdkLog(
    level: code == kTiRtcErrorOk ? _kTiRtcLogInfo : _kTiRtcLogError,
    tag: tag,
    message: '[$operation] outcome=$outcome error_code=$code${details.isEmpty ? '' : ' $details'}',
  );
}
