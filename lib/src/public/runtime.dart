part of '../../tirtc_flutter.dart';

final class TiRtcInitOptions {
  const TiRtcInitOptions({
    this.appId = '',
    this.endpoint = '',
    this.consoleLogEnabled = false,
  });

  final String appId;
  final String endpoint;
  final bool consoleLogEnabled;
}

enum TiRtcConnectLinkMode { automatic, directOnly, relayOnly }

final class TiRtc {
  TiRtc._();

  static Future<int> init(TiRtcInitOptions config) async {
    final _TiRtcStartupSequence sequence = _TiRtcStartupLogger.nextSequence();
    final bool wasInitialized = TiRtcRuntimeBridge.instance.isInitialized;
    final ({int code, String? path}) cacheRootResult = await TiRtcHostPlatformApi.instance.getCacheRootDir();
    final String? cacheRootDir = cacheRootResult.path;
    if (cacheRootResult.code != kTiRtcErrorOk) {
      _TiRtcStartupLogger.failed(sequence, cacheRootResult.code, 'cache_root',
          consoleLogEnabled: config.consoleLogEnabled);
      return cacheRootResult.code;
    }
    if (cacheRootDir == null || cacheRootDir.isEmpty) {
      _TiRtcStartupLogger.failed(sequence, kTiRtcHostErrorCacheRootUnavailable, 'cache_root',
          consoleLogEnabled: config.consoleLogEnabled);
      return kTiRtcHostErrorCacheRootUnavailable;
    }

    final int initializeCode = TiRtcRuntimeBridge.instance.initialize(
      appId: config.appId,
      endpoint: config.endpoint,
      consoleLogEnabled: config.consoleLogEnabled,
      cacheRootDir: cacheRootDir,
    );
    if (wasInitialized && initializeCode == kTiRtcErrorOk) {
      _TiRtcStartupLogger.identity('rtc');
      _TiRtcStartupLogger.skipped(sequence, 'same_configuration');
    } else {
      _TiRtcStartupLogger.logInitialize(
        sequence: sequence,
        product: 'rtc',
        nativeInitCode: initializeCode,
        consoleLogEnabled: config.consoleLogEnabled,
      );
    }
    return initializeCode;
  }

  @Deprecated('Use TiRtc.init instead.')
  static Future<int> initialize(TiRtcInitOptions config) => init(config);

  static int shutdown() => TiRtcRuntimeBridge.instance.shutdown();

  static int setConnectLinkMode(TiRtcConnectLinkMode mode) {
    final int nativeMode = switch (mode) {
      TiRtcConnectLinkMode.automatic => abi.TI_RTC_CONNECT_LINK_MODE_AUTOMATIC,
      TiRtcConnectLinkMode.directOnly => abi.TI_RTC_CONNECT_LINK_MODE_DIRECT_ONLY,
      TiRtcConnectLinkMode.relayOnly => abi.TI_RTC_CONNECT_LINK_MODE_RELAY_ONLY,
    };
    return TiRtcRuntimeBridge.instance.setConnectLinkMode(nativeMode);
  }

  static String errorToString(int code) {
    return TiRtcRuntimeBridge.instance.errorToString(code);
  }

  static String formatError(int code) {
    return 'error ${errorToString(code)} ($code)';
  }
}
