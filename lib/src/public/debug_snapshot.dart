typedef TiRtcAudioOutputDebugSnapshotResult = ({
  int code,
  TiRtcAudioOutputDebugSnapshot? snapshot,
});

typedef TiRtcVideoOutputDebugSnapshotResult = ({
  int code,
  TiRtcVideoOutputDebugSnapshot? snapshot,
});

final class TiRtcAudioOutputDebugSnapshot {
  const TiRtcAudioOutputDebugSnapshot({
    required this.codec,
    this.bitstreamFormat = 0,
    required this.sampleRate,
    required this.channels,
  });

  final int codec;

  final int bitstreamFormat;

  final int sampleRate;

  final int channels;
}

final class TiRtcVideoOutputDebugSnapshot {
  const TiRtcVideoOutputDebugSnapshot({
    required this.codec,
    required this.bitstreamFormat,
    required this.width,
    required this.height,
    required this.decoderPreference,
    required this.resolvedDecoderBackend,
  });

  final int codec;

  final int bitstreamFormat;

  final int width;

  final int height;

  final int decoderPreference;

  final int resolvedDecoderBackend;
}
