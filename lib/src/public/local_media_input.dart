part of '../../tirtc_flutter.dart';

enum TiRtcInputState { idle, running, stopped, failed }

/// Encoded format used by [TiRtcAudioInput] for local microphone transfer.
@Deprecated('Use TiRtcAudioInputOptions.media with Nano media numbers')
enum TiRtcAudioCodec { g711a, aac, pcm, opus, amr }

/// Capture sample rate used by [TiRtcAudioInput].
enum TiRtcAudioSampleRate { rate8k, rate16k }

/// Capture channel count used by [TiRtcAudioInput].
enum TiRtcAudioChannelCount { mono }

/// Acoustic echo cancellation mode applied before [TiRtcAudioInput.start].
enum TiRtcAudioAecMode { disabled, enabled }

/// Automatic gain control level applied before [TiRtcAudioInput.start].
enum TiRtcAudioAgcLevel { disabled, low, medium, high }

/// Ambient noise suppression level applied before [TiRtcAudioInput.start].
enum TiRtcAudioAnsLevel { disabled, low, medium, high }

/// Selects automatic microphone transfer or application-submitted PCM.
enum TiRtcAudioInputMode { builtIn, custom }

enum TiRtcVideoFrameRate { fps10, fps15, fps30 }

enum TiRtcCameraFacing { front, back }

typedef TiRtcOnInputStateChanged = void Function(TiRtcInputState state);
typedef TiRtcOnInputError = void Function(int code, String? message);
typedef TiRtcOnPcmCaptured = void Function(Uint8List pcm);
typedef TiRtcOnVideoInputActualConfigChanged = void Function(Size size, int fps);

/// Start-time microphone capture and transfer configuration.
///
/// Options are copied into the native host with [TiRtcAudioInput.setOptions].
/// The current implementation applies them before capture starts; changing
/// options while the input is running returns an in-use error. A stopped input
/// may keep its binding while options are updated for the next start.
final class TiRtcAudioInputOptions {
  const TiRtcAudioInputOptions({
    this.media = -1,
    this.codec = TiRtcAudioCodec.g711a,
    this.sampleRate = TiRtcAudioSampleRate.rate16k,
    this.channels = TiRtcAudioChannelCount.mono,
    this.aecMode = TiRtcAudioAecMode.disabled,
    this.agcLevel = TiRtcAudioAgcLevel.disabled,
    this.ansLevel = TiRtcAudioAnsLevel.disabled,
    this.mode = TiRtcAudioInputMode.builtIn,
    this.captureEnabled = true,
  });

  /// Nano audio media: 1 PCM, 2 G711A, 3 AAC, 4 Opus, 5 AMR.
  /// Omitted or -1 uses the legacy codec, which defaults to G711A.
  final int media;

  /// Legacy input codec used only when media is -1.
  @Deprecated('Use media; -1 keeps the legacy codec selection')
  final TiRtcAudioCodec codec;

  /// Microphone capture sample rate. Defaults to 16 kHz.
  final TiRtcAudioSampleRate sampleRate;

  /// Microphone channel count. The current public contract supports mono.
  final TiRtcAudioChannelCount channels;

  /// Echo cancellation mode. Configure before [TiRtcAudioInput.start].
  final TiRtcAudioAecMode aecMode;

  /// Gain control level. Configure before [TiRtcAudioInput.start].
  final TiRtcAudioAgcLevel agcLevel;

  /// Noise suppression level. Configure before [TiRtcAudioInput.start].
  final TiRtcAudioAnsLevel ansLevel;

  /// Automatic microphone transfer or application-submitted PCM.
  final TiRtcAudioInputMode mode;

  /// Enables SDK microphone capture. Custom mode can disable capture entirely.
  final bool captureEnabled;
}

final class TiRtcVideoInputOptions {
  const TiRtcVideoInputOptions({
    this.media = 66,
    this.width = 640,
    this.height = 480,
    this.frameRate = TiRtcVideoFrameRate.fps15,
    this.bitrateKbps = 0,
    this.cameraFacing = TiRtcCameraFacing.front,
  });

  /// Nano video media: 66 H.264 (default) or 65 MJPEG.
  final int media;
  final int width;
  final int height;
  final TiRtcVideoFrameRate frameRate;
  final int bitrateKbps;
  final TiRtcCameraFacing cameraFacing;
}

/// Local microphone capture and transfer object.
///
/// Create one input for the session that owns local audio, configure it with
/// [setOptions], bind it to a live [TiRtcConn] and stream id with
/// [attach], then use [start] and [stop] for repeated capture windows.
/// [stop] keeps the current binding so a later [start] can reuse it. Pair
/// [attach] with [detach] before disposing or changing the connection/stream.
/// Microphone permission is owned by the application, not by the SDK.
final class TiRtcAudioInput {
  TiRtcAudioInput() : _controller = _TiRtcAudioInputController();

  final _TiRtcAudioInputController _controller;

  /// Runtime code returned when the PCM admission budget has no remaining space.
  static const int errorBufferFull = 6139;

  TiRtcInputState get state => _controller.state;

  TiRtcOnInputStateChanged? get onStateChanged => _controller.onStateChanged;
  set onStateChanged(TiRtcOnInputStateChanged? value) {
    _controller.onStateChanged = value;
  }

  TiRtcOnInputError? get onError => _controller.onError;
  set onError(TiRtcOnInputError? value) {
    _controller.onError = value;
  }

  TiRtcOnPcmCaptured? get onPcmCaptured => _controller.onPcmCaptured;
  set onPcmCaptured(TiRtcOnPcmCaptured? value) {
    _controller.setOnPcmCaptured(value);
  }

  /// Applies options for the next capture start.
  ///
  /// Returns an in-use error while the input is running. A stopped input may
  /// keep its binding; this call does not attach or start capture.
  Future<int> setOptions(TiRtcAudioInputOptions options) => _controller.setOptions(options);

  /// Starts microphone capture and transfers audio through the current binding.
  ///
  /// Returns not-bound when [attach] has not established a valid binding.
  /// Repeated calls while running return in-use.
  Future<int> start() => _controller.start();

  /// Atomically admits mono S16LE PCM for a running custom input.
  Future<int> submitPcm(Uint8List pcm) => _controller.submitPcm(pcm);

  /// Binds this input to a live TiRTC connection and local audio stream id.
  ///
  /// Stream ids must be in the range `0..15`. Repeating the same binding is
  /// idempotent; changing connection or stream requires a prior [detach].
  Future<int> attach({required TiRtcConn connection, required int streamId}) =>
      _controller.attach(connection: connection, streamId: streamId);

  /// Removes the current binding for [connection].
  ///
  /// Detach is idempotent when the input is not bound to [connection]. Detach
  /// while running returns in-use; call [stop] first.
  Future<int> detach({required TiRtcConn connection}) => _controller.detach(connection: connection);

  /// Stops capture and transfer while keeping the current binding.
  ///
  /// Calling [stop] when idle or already stopped succeeds.
  Future<int> stop() => _controller.stop();

  /// Releases the host object after every binding has been detached and returns the Runtime result.
  Future<int> dispose() => _controller.dispose();
}

/// Local camera capture and transfer object.
///
/// Configure with [setOptions], bind to a live [TiRtcConn] using
/// [attach], then call [start]. [stop] keeps the binding for a later [start].
/// Call [detach] before changing the connection or disposing the input.
final class TiRtcVideoInput {
  TiRtcVideoInput() : _controller = _TiRtcVideoInputController();

  final _TiRtcVideoInputController _controller;

  TiRtcInputState get state => _controller.state;

  Size? get outputSize => _controller.outputSize;

  int? get outputFps => _controller.outputFps;

  TiRtcOnInputStateChanged? get onStateChanged => _controller.onStateChanged;
  set onStateChanged(TiRtcOnInputStateChanged? value) {
    _controller.onStateChanged = value;
  }

  TiRtcOnVideoInputActualConfigChanged? get onActualConfigChanged => _controller.onActualConfigChanged;
  set onActualConfigChanged(TiRtcOnVideoInputActualConfigChanged? value) {
    _controller.onActualConfigChanged = value;
  }

  TiRtcOnInputError? get onError => _controller.onError;
  set onError(TiRtcOnInputError? value) {
    _controller.onError = value;
  }

  /// Applies options before the input is bound and started.
  ///
  /// Returns in-use while bound or running.
  Future<int> setOptions(TiRtcVideoInputOptions options) => _controller.setOptions(options);

  /// Starts camera capture through the current binding.
  Future<int> start() => _controller.start();

  /// Binds this input before [start]. Stream ids must be in `0..15`.
  Future<int> attach({required TiRtcConn connection, required int streamId}) =>
      _controller.attach(connection: connection, streamId: streamId);

  /// Removes the binding after [stop].
  Future<int> detach({required TiRtcConn connection}) => _controller.detach(connection: connection);

  /// Stops capture while keeping the current binding.
  Future<int> stop() => _controller.stop();

  Widget preview() => _controller.preview();

  /// Releases the host object after every binding has been detached and returns the Runtime result.
  Future<int> dispose() => _controller.dispose();
}
