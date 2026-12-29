part of 'native_api.dart';

DynamicLibrary? _tiRtcWindowsPluginLibrary;
win.TiRtcWindowsInteropBindings? _tiRtcWindowsInteropBindings;

win.TiRtcWindowsInteropBindings _windowsInteropBindings() {
  return _tiRtcWindowsInteropBindings ??= win.TiRtcWindowsInteropBindings(
    _tiRtcWindowsPluginLibrary ??= DynamicLibrary.open(kTiRtcWindowsPluginLibraryName),
  );
}

abi.TiVideoOutputOnFrameFn tiRtcWindowsVideoOutputOnFrameCallback() {
  if (!Platform.isWindows) {
    return nullptr;
  }
  return _windowsInteropBindings().addresses.ti_rtc_windows_flutter_video_output_on_frame.cast();
}

int tiRtcWindowsBindVideoOutputBgraTexture(int outputAddress, int textureId) {
  if (!Platform.isWindows) {
    return kTiRtcErrorOk;
  }
  return _windowsInteropBindings().ti_rtc_windows_flutter_video_output_bind_bgra_texture(outputAddress, textureId);
}

int tiRtcWindowsClearVideoOutputBgraTexture(int outputAddress) {
  if (!Platform.isWindows) {
    return kTiRtcErrorOk;
  }
  return _windowsInteropBindings().ti_rtc_windows_flutter_video_output_clear_bgra_texture(outputAddress);
}

final class TiRtcNativeLoadException implements Exception {
  const TiRtcNativeLoadException({
    required this.error,
    required this.stackTrace,
  });

  final Object error;
  final StackTrace stackTrace;

  @override
  String toString() {
    return 'TiRtcNativeLoadException: failed to load TiRTC native runtime. '
        'This is fatal because the Flutter SDK cannot safely continue without FFI bindings. '
        '${_nativeLoadContext()} cause=$error';
  }
}

final class TiRtcNativeSymbolLookupException implements Exception {
  const TiRtcNativeSymbolLookupException({
    required this.symbol,
    required this.context,
    required this.error,
    required this.stackTrace,
  });

  final String symbol;
  final String context;
  final Object error;
  final StackTrace stackTrace;

  @override
  String toString() {
    return 'TiRtcNativeSymbolLookupException: failed to resolve required TiRTC FFI symbol. '
        'symbol=$symbol $context cause=$error';
  }
}

String _nativeLoadContext() {
  if (Platform.isAndroid) {
    return 'platform=android aggregate=$kTiRtcAndroidFfiLibraryName';
  }
  if (_tiRtcIsOhos) {
    return 'platform=ohos aggregate=$kTiRtcOhosFfiLibraryName';
  }
  if (Platform.isIOS || Platform.isMacOS) {
    return 'platform=${Platform.operatingSystem} '
        'aggregate=DynamicLibrary.process';
  }
  return 'platform=${Platform.operatingSystem} supported_platforms=android,ios,macos,ohos';
}

String get _platformAudioOutputUseDefaultDeviceSymbolName {
  if (Platform.isAndroid) {
    return 'ti_android_audio_output_use_default_device';
  }
  if (_tiRtcIsOhos) {
    return 'ti_ohos_audio_output_use_default_device';
  }
  if (Platform.isWindows) {
    return 'ti_windows_audio_output_use_default_device';
  }
  if (Platform.isIOS || Platform.isMacOS) {
    return 'ti_apple_audio_output_use_default_device';
  }
  throw UnsupportedError(
    'Flutter TiRTC audio output is only supported on Android, iOS, macOS, and OHOS.',
  );
}

bool get _tiRtcIsOhos => Platform.operatingSystem == 'ohos';
