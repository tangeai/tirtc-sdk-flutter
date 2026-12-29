part of '../../tirtc_flutter.dart';

enum TiRtcVideoDecoderPreference { auto, software, hardware }

final class TiRtcVideoOutputOptions {
  const TiRtcVideoOutputOptions({
    this.decoderPreference = TiRtcVideoDecoderPreference.auto,
    this.bufferStrategy = TiRtcOutputBufferStrategy.automatic,
    this.maxBufferWatermarkMs,
  });

  final TiRtcVideoDecoderPreference decoderPreference;

  final TiRtcOutputBufferStrategy bufferStrategy;

  final int? maxBufferWatermarkMs;
}

enum TiRtcVideoOutputState { idle, buffering, rendering, failed, paused, completed }

typedef TiRtcOnVideoOutputStateChanged = void Function(TiRtcVideoOutputState state);

typedef TiRtcOnVideoOutputRenderSizeChanged = void Function(Size size);

typedef TiRtcOnVideoOutputError = void Function(int code);

final class TiRtcVideoOutput {
  TiRtcVideoOutput() : _controller = _TiRtcVideoOutputController();

  final _TiRtcVideoOutputController _controller;

  TiRtcVideoOutputState get state => _controller.state;

  Size? get renderSize => _controller.renderSize;

  TiRtcOnVideoOutputStateChanged? get onStateChanged => _controller.onStateChanged;
  set onStateChanged(TiRtcOnVideoOutputStateChanged? value) {
    _controller.onStateChanged = value;
  }

  TiRtcOnVideoOutputRenderSizeChanged? get onRenderSizeChanged => _controller.onRenderSizeChanged;
  set onRenderSizeChanged(TiRtcOnVideoOutputRenderSizeChanged? value) {
    _controller.onRenderSizeChanged = value;
  }

  TiRtcOnVideoOutputError? get onError => _controller.onError;
  set onError(TiRtcOnVideoOutputError? value) {
    _controller.onError = value;
  }

  int setOptions(TiRtcVideoOutputOptions options) => _controller.setOptions(options);

  int attach({required TiRtcConn connection, required int streamId}) =>
      _controller.attach(connection: connection, streamId: streamId);

  int detach() => _controller.detach();

  Widget view() => _controller.buildView();

  /// Releases the native resource and returns the Runtime result.
  int dispose() => _controller.dispose();

  TiRtcVideoOutputMetricsResult getMetricsSnapshot() => _controller.getMetricsSnapshot();

  int resetMetricsSession() => _controller.resetMetricsSession();

  TiRtcVideoOutputDebugSnapshotResult getDebugSnapshot() => _controller.getDebugSnapshot();
}
