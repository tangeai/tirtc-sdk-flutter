import 'runtime_bridge.dart';

final class TiRtcLoggingBridge {
  TiRtcLoggingBridge._();

  static final TiRtcLoggingBridge instance = TiRtcLoggingBridge._();

  void write({required int level, required String tag, required String message}) {
    TiRtcRuntimeBridge.instance.writeLog(
      level: level,
      tag: tag,
      message: message,
    );
  }

  TiRtcLoggingUploadResult upload() {
    return TiRtcRuntimeBridge.instance.uploadLogs();
  }

  TiRtcLoggingUploadResult uploadInBackground() {
    return TiRtcRuntimeBridge.instance.uploadLogsInBackground();
  }
}
