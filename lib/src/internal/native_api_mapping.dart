part of 'native_api.dart';

void _fillOutputBufferOptions(
  abi.TiOutputBufferOptions target,
  TiRtcOutputBufferStrategy strategy,
  int? maxBufferWatermarkMs,
) {
  target
    ..strategy = strategy == TiRtcOutputBufferStrategy.noBuffer
        ? kTiRtcOutputBufferStrategyNoBuffer
        : kTiRtcOutputBufferStrategyAutomatic
    ..has_max_buffer_watermark_ms = maxBufferWatermarkMs == null ? 0 : 1
    ..max_buffer_watermark_ms = maxBufferWatermarkMs ?? 0;
}

DynamicLibrary _openDynamicLibrary() {
  if (Platform.isAndroid) {
    return DynamicLibrary.open(kTiRtcAndroidFfiLibraryName);
  }
  if (_tiRtcIsOhos) {
    return DynamicLibrary.open(kTiRtcOhosFfiLibraryName);
  }
  if (Platform.isWindows) {
    return DynamicLibrary.open(kTiRtcWindowsRuntimeLibraryName);
  }
  if (Platform.isIOS || Platform.isMacOS) {
    return DynamicLibrary.process();
  }
  throw UnsupportedError(
    'Flutter TiRTC FFI is only supported on Android, iOS, macOS, and OHOS.',
  );
}

Pointer<Uint8> _copyBytes(List<int> data, Allocator allocator) {
  if (data.isEmpty) {
    return nullptr.cast();
  }
  final Pointer<Uint8> buffer = allocator<Uint8>(data.length);
  buffer.asTypedList(data.length).setAll(0, data);
  return buffer;
}

TiRtcConnMetricsSnapshot _mapConnMetricsSnapshot(
  abi.TiRtcConnMetricsSnapshot source,
) {
  return TiRtcConnMetricsSnapshot(
    hasConnectStart: source.has_connect_start != 0,
    hasConnected: source.has_connected != 0,
    connectStartMonotonicMs: source.connect_start_monotonic_ms,
    connectedMonotonicMs: source.connected_monotonic_ms,
  );
}

TiRtcOutputStutterMetrics _mapOutputStutterMetrics(
  abi.TiRtcOutputStutterMetrics source,
) {
  return TiRtcOutputStutterMetrics(
    stutterThresholdMs: source.stutter_threshold_ms,
    outputDurationMs: source.output_duration_ms,
    stutterTotalMs: source.stutter_total_ms,
    stutterCount: source.stutter_count,
    stutterPeakMs: source.stutter_peak_ms,
    stutterAverageMs: source.stutter_average_ms,
    stutterRate: source.stutter_rate,
  );
}

TiRtcOutputStartupMetrics _mapOutputStartupMetrics(
  abi.TiRtcOutputStartupMetrics source,
) {
  return TiRtcOutputStartupMetrics(
    hasConnectStart: source.has_connect_start != 0,
    hasConnected: source.has_connected != 0,
    hasFirstPacket: source.has_first_packet != 0,
    hasFirstOutput: source.has_first_output != 0,
    connectStartMonotonicMs: source.connect_start_monotonic_ms,
    connectedMonotonicMs: source.connected_monotonic_ms,
    firstPacketMonotonicMs: source.first_packet_monotonic_ms,
    firstOutputMonotonicMs: source.first_output_monotonic_ms,
    firstPacketAfterConnectedMs: source.first_packet_after_connected_ms,
    firstOutputAfterConnectedMs: source.first_output_after_connected_ms,
    timeToFirstOutputMs: source.time_to_first_output_ms,
  );
}

TiRtcAudioOutputMetricsSnapshot _mapAudioOutputMetricsSnapshot(
  abi.TiRtcAudioOutputMetricsSnapshot source,
) {
  return TiRtcAudioOutputMetricsSnapshot(
    startup: _mapOutputStartupMetrics(source.startup),
    stutter: _mapOutputStutterMetrics(source.stutter),
    estimatedOutputLatencyMs: source.estimated_output_latency_ms,
    audioCodec: source.audio_codec,
    audioSampleRateHz: source.audio_sample_rate_hz,
    audioChannels: source.audio_channels,
    audioInputBitrateKbps: source.audio_input_bitrate_kbps,
    audioInputPacketRate: source.audio_input_packet_rate,
    audioRenderCallbackRate: source.audio_render_callback_rate,
    statsRefreshIntervalMs: source.stats_refresh_interval_ms,
    statsUpdatedAtMs: source.stats_updated_at_ms,
  );
}

TiRtcAudioOutputContinuityMetricsSnapshot _mapAudioOutputContinuityMetricsSnapshot(
  abi.TiRtcAudioOutputContinuityMetricsSnapshot source,
) {
  return TiRtcAudioOutputContinuityMetricsSnapshot(
    observedSourceFrameCount: source.observed_source_frame_count,
    acceptedSourceFrameCount: source.accepted_source_frame_count,
    missingSourceDurationMs: source.missing_source_duration_ms,
  );
}

TiRtcAudioOutputDebugSnapshot _mapAudioOutputDebugSnapshot(
  abi.TiAudioOutputDebugSnapshot source,
) {
  return TiRtcAudioOutputDebugSnapshot(
    codec: source.codec,
    bitstreamFormat: source.bitstream_format,
    sampleRate: source.sample_rate_hz,
    channels: source.channels,
  );
}

TiRtcVideoOutputMetricsSnapshot _mapVideoOutputMetricsSnapshot(
  abi.TiRtcVideoOutputMetricsSnapshot source,
) {
  return TiRtcVideoOutputMetricsSnapshot(
    startup: _mapOutputStartupMetrics(source.startup),
    stutter: _mapOutputStutterMetrics(source.stutter),
    estimatedOutputLatencyMs: source.estimated_output_latency_ms,
    videoCodec: source.video_codec,
    videoWidth: source.video_width,
    videoHeight: source.video_height,
    decoderBackend: source.decoder_backend,
    videoInputBitrateKbps: source.video_input_bitrate_kbps,
    videoInputFps: source.video_input_fps,
    videoDecodedFps: source.video_decoded_fps,
    videoRenderFps: source.video_render_fps,
    statsRefreshIntervalMs: source.stats_refresh_interval_ms,
    statsUpdatedAtMs: source.stats_updated_at_ms,
  );
}

TiRtcVideoOutputDebugSnapshot _mapVideoOutputDebugSnapshot(
  abi.TiVideoOutputDebugSnapshot source,
) {
  return TiRtcVideoOutputDebugSnapshot(
    codec: source.codec,
    bitstreamFormat: source.bitstream_format,
    width: source.width,
    height: source.height,
    decoderPreference: source.requested_decoder_preference,
    resolvedDecoderBackend: source.resolved_decoder_backend,
  );
}
