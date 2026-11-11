part of '../../tirtc_flutter.dart';

enum TiRtcConnState { idle, connecting, connected, disconnected }

typedef TiRtcOnConnStateChanged = void Function(
  TiRtcConnState state,
  int errorCode,
);

typedef TiRtcOnConnCommand = void Function(int commandId, Uint8List data);

typedef TiRtcOnConnStreamMessage = void Function(
  int streamId,
  int timestampMs,
  Uint8List data,
);

final class TiRtcConn {
  TiRtcConn() : _controller = _TiRtcConnController();

  TiRtcConn._accepted(int handle) : _controller = _TiRtcConnController.accepted(handle);

  final _TiRtcConnController _controller;
  TiRawDump? _rawDump;
  final TiRawDumpStartReservation _rawDumpStartReservation = TiRawDumpStartReservation();

  TiRtcConnState get state => _controller.state;

  TiRtcOnConnStateChanged? get onStateChanged => _controller.onStateChanged;
  set onStateChanged(TiRtcOnConnStateChanged? value) {
    _controller.onStateChanged = value;
  }

  TiRtcOnConnCommand? get onCommand => _controller.onCommand;
  set onCommand(TiRtcOnConnCommand? value) {
    _controller.onCommand = value;
  }

  TiRtcOnConnStreamMessage? get onStreamMessage => _controller.onStreamMessage;
  set onStreamMessage(TiRtcOnConnStreamMessage? value) {
    _controller.onStreamMessage = value;
  }

  int get _handle => _controller.handle;

  int connect({required String remoteId, required String token}) =>
      _controller.connect(remoteId: remoteId, token: token);

  int disconnect() => _controller.disconnect();

  /// Releases the native resource and returns the Runtime result.
  int dispose() {
    final bool hasActiveDump = _rawDump?._released == false;
    if (_rawDumpStartReservation.blocksDispose(hasActiveDump: hasActiveDump)) {
      return kTiRtcErrorInUse;
    }
    return _controller.dispose();
  }

  int sendCommand({required int commandId, required Uint8List data}) =>
      _controller.sendCommand(commandId: commandId, data: data);

  int sendStreamMessage({
    required int streamId,
    required int timestampMs,
    required Uint8List data,
  }) {
    return _controller.sendStreamMessage(
      streamId: streamId,
      timestampMs: timestampMs,
      data: data,
    );
  }

  int subscribeVideo({required int streamId}) => _controller.subscribeVideo(streamId: streamId);

  int unsubscribeVideo({required int streamId}) => _controller.unsubscribeVideo(streamId: streamId);

  int subscribeAudio({required int streamId}) => _controller.subscribeAudio(streamId: streamId);

  int unsubscribeAudio({required int streamId}) => _controller.unsubscribeAudio(streamId: streamId);

  int requestKeyFrame({required int streamId}) => _controller.requestKeyFrame(streamId: streamId);

  TiRtcConnMetricsResult getMetricsSnapshot() => _controller.getMetricsSnapshot();

  /// Returns route conditions and connection-lifetime delivery totals for one uplink tuple.
  ///
  /// A `ready` route only describes the current binding, transport, and subscription gate.
  /// Compare counter deltas to observe transport acceptance.
  TiRtcUplinkMetricsResult getUplinkMetricsSnapshot({
    required int streamId,
    required TiRtcUplinkMediaKind mediaKind,
  }) =>
      _controller.getUplinkMetricsSnapshot(streamId: streamId, mediaKind: mediaKind);
}
