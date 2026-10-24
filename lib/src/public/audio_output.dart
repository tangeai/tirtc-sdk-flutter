part of '../../tirtc_flutter.dart';

final class TiRtcAudioOutputOptions {
  const TiRtcAudioOutputOptions({
    this.agcLevel = TiRtcAudioAgcLevel.disabled,
    this.ansLevel = TiRtcAudioAnsLevel.disabled,
    this.bufferStrategy = TiRtcOutputBufferStrategy.automatic,
    this.maxBufferWatermarkMs,
    this.adaptivePlayoutEnabled = true,
  });

  final TiRtcAudioAgcLevel agcLevel;

  final TiRtcAudioAnsLevel ansLevel;

  final TiRtcOutputBufferStrategy bufferStrategy;

  final int? maxBufferWatermarkMs;

  /// Uses adaptive encoded-packet NetEQ playout for RTC live audio.
  ///
  /// Enabled by default and configured before [TiRtcAudioOutput.attach]. TiCloudStorage
  /// timeline playback is unaffected.
  final bool adaptivePlayoutEnabled;
}

enum TiRtcAudioOutputState { idle, buffering, playing, failed, paused, completed }

typedef TiRtcOnAudioOutputStateChanged = void Function(TiRtcAudioOutputState state);

typedef TiRtcOnAudioOutputError = void Function(int code);

final class TiRtcAudioOutput {
  TiRtcAudioOutput() : _controller = _TiRtcAudioOutputController();

  final _TiRtcAudioOutputController _controller;

  TiRtcAudioOutputState get state => _controller.state;

  TiRtcOnAudioOutputStateChanged? get onStateChanged => _controller.onStateChanged;
  set onStateChanged(TiRtcOnAudioOutputStateChanged? value) {
    _controller.onStateChanged = value;
  }

  TiRtcOnAudioOutputError? get onError => _controller.onError;
  set onError(TiRtcOnAudioOutputError? value) {
    _controller.onError = value;
  }

  int attach({required TiRtcConn connection, required int streamId}) =>
      _controller.attach(connection: connection, streamId: streamId);

  int detach() => _controller.detach();

  int configure(TiRtcAudioOutputOptions options) => _controller.configure(options);

  int setVolume(int volumePercent) => _controller.setVolume(volumePercent);

  /// Releases the native resource and returns the Runtime result.
  int dispose() => _controller.dispose();

  TiRtcAudioOutputMetricsResult getMetricsSnapshot() => _controller.getMetricsSnapshot();

  /// Returns source-continuity facts scoped to the current RTC attachment.
  TiRtcAudioOutputContinuityMetricsResult getContinuityMetricsSnapshot() => _controller.getContinuityMetricsSnapshot();

  /// Resets session metrics without changing attachment-scoped continuity facts.
  int resetMetricsSession() => _controller.resetMetricsSession();

  TiRtcAudioOutputDebugSnapshotResult getDebugSnapshot() => _controller.getDebugSnapshot();
}
