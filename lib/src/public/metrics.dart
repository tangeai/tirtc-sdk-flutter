typedef TiRtcConnMetricsResult = ({
  int code,
  TiRtcConnMetricsSnapshot? snapshot,
});

typedef TiRtcUplinkMetricsResult = ({
  int code,
  TiRtcUplinkMetricsSnapshot? snapshot,
});

enum TiRtcUplinkMediaKind { audio, encodedAudio, video, encodedVideo }

/// Current Facade routing conditions. [ready] does not imply frame delivery.
enum TiRtcUplinkRouteState { notBound, noTransport, waitingSubscriber, ready }

/// Connection-lifetime delivery totals for one connection, stream, and media kind.
final class TiRtcUplinkMetricsSnapshot {
  const TiRtcUplinkMetricsSnapshot({
    required this.routeState,
    required this.sentToTransportFrames,
    required this.droppedNoTransportFrames,
    required this.droppedNoSubscriberFrames,
    required this.droppedTransportRejectedFrames,
  });

  final TiRtcUplinkRouteState routeState;
  final int sentToTransportFrames;
  final int droppedNoTransportFrames;
  final int droppedNoSubscriberFrames;
  final int droppedTransportRejectedFrames;
}

typedef TiRtcAudioOutputMetricsResult = ({
  int code,
  TiRtcAudioOutputMetricsSnapshot? snapshot,
});

typedef TiRtcAudioOutputContinuityMetricsResult = ({
  int code,
  TiRtcAudioOutputContinuityMetricsSnapshot? snapshot,
});

typedef TiRtcVideoOutputMetricsResult = ({
  int code,
  TiRtcVideoOutputMetricsSnapshot? snapshot,
});

final class TiRtcConnMetricsSnapshot {
  const TiRtcConnMetricsSnapshot({
    required this.hasConnectStart,
    required this.hasConnected,
    required this.connectStartMonotonicMs,
    required this.connectedMonotonicMs,
  });

  final bool hasConnectStart;
  final bool hasConnected;
  final int connectStartMonotonicMs;
  final int connectedMonotonicMs;

  bool get isReady => hasConnectStart && hasConnected && connectedMonotonicMs >= connectStartMonotonicMs;

  int? get connectDurationMs => isReady ? connectedMonotonicMs - connectStartMonotonicMs : null;
}

final class TiRtcOutputStartupMetrics {
  const TiRtcOutputStartupMetrics({
    required this.hasConnectStart,
    required this.hasConnected,
    required this.hasFirstPacket,
    required this.hasFirstOutput,
    required this.connectStartMonotonicMs,
    required this.connectedMonotonicMs,
    required this.firstPacketMonotonicMs,
    required this.firstOutputMonotonicMs,
    required this.firstPacketAfterConnectedMs,
    required this.firstOutputAfterConnectedMs,
    required this.timeToFirstOutputMs,
  });

  final bool hasConnectStart;
  final bool hasConnected;
  final bool hasFirstPacket;
  final bool hasFirstOutput;
  final int connectStartMonotonicMs;
  final int connectedMonotonicMs;
  final int firstPacketMonotonicMs;
  final int firstOutputMonotonicMs;
  final int firstPacketAfterConnectedMs;
  final int firstOutputAfterConnectedMs;
  final int timeToFirstOutputMs;
}

final class TiRtcOutputStutterMetrics {
  const TiRtcOutputStutterMetrics({
    required this.stutterThresholdMs,
    required this.outputDurationMs,
    required this.stutterTotalMs,
    required this.stutterCount,
    required this.stutterPeakMs,
    required this.stutterAverageMs,
    required this.stutterRate,
  });

  final int stutterThresholdMs;
  final int outputDurationMs;
  final int stutterTotalMs;
  final int stutterCount;
  final int stutterPeakMs;
  final int stutterAverageMs;
  final double stutterRate;
}

final class TiRtcAudioOutputMetricsSnapshot {
  const TiRtcAudioOutputMetricsSnapshot({
    required this.startup,
    required this.stutter,
    required this.estimatedOutputLatencyMs,
    required this.audioCodec,
    required this.audioSampleRateHz,
    required this.audioChannels,
    required this.audioInputBitrateKbps,
    required this.audioInputPacketRate,
    required this.audioRenderCallbackRate,
    required this.statsRefreshIntervalMs,
    required this.statsUpdatedAtMs,
  });

  final TiRtcOutputStartupMetrics startup;
  final TiRtcOutputStutterMetrics stutter;

  /// Current estimated output latency in milliseconds, or -1 when unavailable.
  final int estimatedOutputLatencyMs;
  final int audioCodec;
  final int audioSampleRateHz;
  final int audioChannels;
  final double audioInputBitrateKbps;
  final double audioInputPacketRate;
  final double audioRenderCallbackRate;
  final int statsRefreshIntervalMs;
  final int statsUpdatedAtMs;
}

/// Source-frame continuity facts for the current RTC audio-output attachment.
///
/// Observed frames are valid RTC source frames seen before the bounded media
/// queue; accepted frames are the subset admitted to that queue. Missing source
/// duration is derived only from positive source-PTS gaps, so continuous-PTS
/// arrival stalls and local queue rejection do not add missing duration. A
/// transport generation or codec tuple change resets the PTS anchor while the
/// attachment-scoped counters continue. Detach freezes the value until the next
/// attach, which starts from zero. Ti Cloud Storage Replay is excluded.
final class TiRtcAudioOutputContinuityMetricsSnapshot {
  const TiRtcAudioOutputContinuityMetricsSnapshot({
    required this.observedSourceFrameCount,
    required this.acceptedSourceFrameCount,
    required this.missingSourceDurationMs,
  });

  final int observedSourceFrameCount;
  final int acceptedSourceFrameCount;
  final int missingSourceDurationMs;
}

final class TiRtcVideoOutputMetricsSnapshot {
  const TiRtcVideoOutputMetricsSnapshot({
    required this.startup,
    required this.stutter,
    required this.estimatedOutputLatencyMs,
    required this.videoCodec,
    required this.videoWidth,
    required this.videoHeight,
    required this.decoderBackend,
    required this.videoInputBitrateKbps,
    required this.videoInputFps,
    required this.videoDecodedFps,
    required this.videoRenderFps,
    required this.statsRefreshIntervalMs,
    required this.statsUpdatedAtMs,
  });

  final TiRtcOutputStartupMetrics startup;
  final TiRtcOutputStutterMetrics stutter;

  /// Current estimated output latency in milliseconds, or -1 when unavailable.
  final int estimatedOutputLatencyMs;
  final int videoCodec;
  final int videoWidth;
  final int videoHeight;
  final int decoderBackend;
  final double videoInputBitrateKbps;
  final double videoInputFps;
  final double videoDecodedFps;
  final double videoRenderFps;
  final int statsRefreshIntervalMs;
  final int statsUpdatedAtMs;
}
