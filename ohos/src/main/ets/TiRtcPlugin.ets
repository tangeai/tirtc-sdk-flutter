import common from '@ohos.app.ability.common';
import { fileIo as fs } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { util } from '@kit.ArkTS';
import {
  Any,
  AbilityAware,
  AbilityPluginBinding,
  FlutterPlugin,
  FlutterPluginBinding,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  SurfaceTextureEntry,
  TextureRegistry,
} from '@ohos/flutter_ohos';
import {
  TiRtcAudioInputHostEvent,
  TiRtcNativeHandleResult,
  TiRtcRuntimeHostInterop,
  TiRtcVideoInputActualConfig,
} from 'tirtc/HostInterop';
import { TiRtcLogging } from 'tirtc/Index';

const kChannelName = 'tirtc/platform';
const kOk = 0;
const kCacheRootUnavailable = 6030;
const kFileOpenFailed = 6044;
const kInvalidArgument = 1100;
const kHandleUnavailable = 1101;
const kSurfaceUnavailable = 1102;
const kRenderBindFailed = 1103;
const kAlreadyBound = 1104;
const kInUse = 1105;
const kNotBound = 1106;
const kNativeInvalidArgument = 1002;
const kRuntimeInvalidArgument = 6000;
const kRuntimeAlreadyBound = 6025;
const kRuntimeInUse = 6026;
const kRuntimeVideoOutputTargetUnavailable = 6041;
const kRuntimeFacadeHandleUnavailable = 6091;
const kMaxNativeHandle = BigInt(0xffffffff);
const kDefaultVideoWidth = 640;
const kDefaultVideoHeight = 480;
const kDefaultVideoFps = 15;
const kLogTag = 'FlutterOHOSHost';

function galleryFileName(value: Object | null, video: boolean): string | undefined {
  if (value === null || value === undefined) {
    return `${Date.now().toString()}.${video ? 'mp4' : 'jpg'}`;
  }
  if (typeof value !== 'string') {
    return undefined;
  }
  const fileName = value as string;
  if (fileName.length === 0 || fileName.trim().length === 0 ||
    fileName === '.' || fileName === '..' || fileName.includes('/') ||
    fileName.includes('\\') || fileName.includes('\0')) {
    return undefined;
  }
  const extension = video ? '.mp4' : '.jpg';
  let stem: string;
  let normalized: string;
  if (fileName.toLowerCase().endsWith(extension)) {
    stem = fileName.substring(0, fileName.length - extension.length);
    normalized = fileName;
  } else if (fileName.includes('.')) {
    return undefined;
  } else {
    stem = fileName;
    normalized = `${fileName}${extension}`;
  }
  const textEncoder: util.TextEncoder = new util.TextEncoder();
  const stemBytes = textEncoder.encodeInto(stem).length;
  return stemBytes >= 1 && stemBytes <= 200 ? normalized : undefined;
}

interface SurfaceTextureEntryWithNativeWindowPtr extends SurfaceTextureEntry {
  getNativeWindowPtr?: () => bigint;
}

class VideoInputConfig {
  public width: number = kDefaultVideoWidth;
  public height: number = kDefaultVideoHeight;
  public fps: number = kDefaultVideoFps;
}

class TextureHost {
  public readonly surfaceId: bigint;
  public readonly nativeWindowPtr: bigint;
  private readonly registry: TextureRegistry;
  private readonly textureId: number;
  private boundOutputHandle?: bigint;
  private boundPreviewInputId?: number;

  public constructor(registry: TextureRegistry, textureId: number, surfaceId: bigint, nativeWindowPtr: bigint) {
    this.registry = registry;
    this.textureId = textureId;
    this.surfaceId = surfaceId;
    this.nativeWindowPtr = nativeWindowPtr;
  }

  public bindOutput(outputHandle: bigint): number {
    if (this.boundOutputHandle === outputHandle) {
      return kOk;
    }
    const unbindCode = this.unbindAll();
    if (unbindCode !== kOk) {
      return unbindCode;
    }
    const code = TiRtcRuntimeHostInterop.bindVideoOutputNativeWindowPtr(outputHandle, this.nativeWindowPtr);
    const mappedCode = hostCode(code);
    if (code === kOk) {
      this.boundOutputHandle = outputHandle;
    }
    return mappedCode;
  }

  public unbindOutput(): number {
    const outputHandle = this.boundOutputHandle;
    if (outputHandle === undefined) {
      return kOk;
    }
    const code = TiRtcRuntimeHostInterop.unbindVideoOutputNativeWindow(outputHandle);
    const mappedCode = hostCode(code);
    if (code === kOk) {
      this.boundOutputHandle = undefined;
    }
    return mappedCode;
  }

  public bindPreview(inputId: number): number {
    if (this.boundPreviewInputId === inputId) {
      return kOk;
    }
    const unbindCode = this.unbindAll();
    if (unbindCode !== kOk) {
      return unbindCode;
    }
    const code = TiRtcRuntimeHostInterop.bindVideoInputPreviewSurfaceId(inputId, this.surfaceId);
    const mappedCode = hostCode(code);
    if (code === kOk) {
      this.boundPreviewInputId = inputId;
    }
    return mappedCode;
  }

  public unbindPreview(inputId?: number): number {
    const boundInputId = this.boundPreviewInputId;
    if (boundInputId === undefined || (inputId !== undefined && inputId !== boundInputId)) {
      return kOk;
    }
    const code = TiRtcRuntimeHostInterop.unbindVideoInputPreviewSurface(boundInputId);
    const mappedCode = hostCode(code);
    if (code === kOk) {
      this.boundPreviewInputId = undefined;
    }
    return mappedCode;
  }

  public dispose(): number {
    const code = this.unbindAll();
    if (code === kOk) {
      this.registry.unregisterTexture(this.textureId);
    }
    return code;
  }

  private unbindAll(): number {
    const outputCode = this.unbindOutput();
    if (outputCode !== kOk) {
      return outputCode;
    }
    return this.unbindPreview();
  }
}

export class TiRtcPlugin implements FlutterPlugin, MethodCallHandler, AbilityAware {
  private channel?: MethodChannel;
  private context?: common.Context;
  private abilityContext?: common.UIAbilityContext;
  private textureRegistry?: TextureRegistry;
  private readonly textureHosts: Map<number, TextureHost> = new Map();
  private readonly audioInputs: Set<number> = new Set();
  private readonly audioPcmTimers: Map<number, number> = new Map();
  private readonly videoInputs: Map<number, VideoInputConfig> = new Map();

  public getUniqueClassName(): string {
    return 'TiRtcPlugin';
  }

  public onAttachedToEngine(binding: FlutterPluginBinding): void {
    this.context = binding.getApplicationContext();
    this.textureRegistry = binding.getTextureRegistry();
    this.channel = new MethodChannel(binding.getBinaryMessenger(), kChannelName);
    this.channel.setMethodCallHandler(this);
  }

  public onDetachedFromEngine(binding: FlutterPluginBinding): void {
    this.textureHosts.forEach((host: TextureHost): void => {
      host.dispose();
    });
    this.textureHosts.clear();
    this.audioInputs.forEach((inputId: number): void => {
      this.stopAudioInputPcmEvents(inputId);
      TiRtcRuntimeHostInterop.setAudioInputPcmCallbackEnabled(inputId, false);
      TiRtcRuntimeHostInterop.disposeAudioInput(inputId);
    });
    this.audioInputs.clear();
    this.videoInputs.forEach((_config: VideoInputConfig, inputId: number): void => {
      TiRtcRuntimeHostInterop.disposeVideoInput(inputId);
    });
    this.videoInputs.clear();
    this.channel?.setMethodCallHandler(null);
    this.channel = undefined;
    this.context = undefined;
    this.textureRegistry = undefined;
  }

  public onAttachedToAbility(binding: AbilityPluginBinding): void {
    this.abilityContext = binding.getAbility().context;
  }

  public onDetachedFromAbility(): void {
    this.abilityContext = undefined;
  }

  public onMethodCall(call: MethodCall, result: MethodResult): void {
    switch (call.method) {
      case 'getCacheRootDir':
        this.getRuntimeRootDir(result);
        break;
      case 'publishMediaToGallery':
        this.publishMediaToGallery(call, result);
        break;
      case 'createVideoTexture':
        this.createVideoTexture(result);
        break;
      case 'bindVideoTexture':
        this.bindVideoTexture(call, result);
        break;
      case 'unbindVideoTexture':
        this.unbindVideoTexture(call, result);
        break;
      case 'disposeVideoTexture':
        this.disposeVideoTexture(call, result);
        break;
      case 'bindVideoInputPreviewTexture':
        this.bindVideoInputPreviewTexture(call, result);
        break;
      case 'unbindVideoInputPreviewTexture':
        this.unbindVideoInputPreviewTexture(call, result);
        break;
      case 'createAudioInput':
        this.createAudioInput(result);
        break;
      case 'createVideoInput':
        this.createVideoInput(result);
        break;
      case 'setAudioInputOptions':
        this.setAudioInputOptions(call, result);
        break;
      case 'setAudioInputPcmCallbackEnabled':
        this.setAudioInputPcmCallbackEnabled(call, result);
        break;
      case 'submitAudioInputPcm':
        this.submitAudioInputPcm(call, result);
        break;
      case 'setVideoInputOptions':
        this.setVideoInputOptions(call, result);
        break;
      case 'startAudioInput':
        this.unaryAudioInput(call, result, TiRtcRuntimeHostInterop.startAudioInput);
        break;
      case 'startVideoInput':
        this.unaryVideoInput(call, result, TiRtcRuntimeHostInterop.startVideoInput);
        break;
      case 'attachAudioInput':
        this.attachAudioInput(call, result);
        break;
      case 'attachVideoInput':
        this.attachVideoInput(call, result);
        break;
      case 'detachAudioInput':
        this.detachAudioInput(call, result);
        break;
      case 'detachVideoInput':
        this.detachVideoInput(call, result);
        break;
      case 'stopAudioInput':
        this.unaryAudioInput(call, result, TiRtcRuntimeHostInterop.stopAudioInput);
        break;
      case 'stopVideoInput':
        this.unaryVideoInput(call, result, TiRtcRuntimeHostInterop.stopVideoInput);
        break;
      case 'bindVideoInputPreview':
        result.success(kInUse);
        break;
      case 'unbindVideoInputPreview':
        this.unbindVideoInputPreview(call, result);
        break;
      case 'disposeAudioInput':
        this.disposeAudioInput(call, result);
        break;
      case 'disposeVideoInput':
        this.disposeVideoInput(call, result);
        break;
      case 'getVideoInputActualConfig':
        this.getVideoInputActualConfig(call, result);
        break;
      default:
        result.notImplemented();
        break;
    }
  }

  private getRuntimeRootDir(result: MethodResult): void {
    const context = this.context;
    const baseDir = context?.cacheDir;
    if (baseDir === undefined || baseDir.length < 2 || !baseDir.startsWith('/')) {
      result.success(kCacheRootUnavailable);
      return;
    }
    const path = `${baseDir}/tirtc`;
    result.success(this.prepareWritableDirectory(path) ? path : kFileOpenFailed);
  }

  private publishMediaToGallery(call: MethodCall, result: MethodResult): void {
    const value: Object | null = call.argument('path') as Object | null;
    const path = typeof value === 'string' ? value : undefined;
    const mediaValue: Object | null = call.argument('mediaType') as Object | null;
    const mediaType = typeof mediaValue === 'string' ? mediaValue : undefined;
    const fileNameValue: Object | null = call.argument('fileName') as Object | null;
    const context = this.abilityContext;
    let sourceExists = false;
    try {
      sourceExists = path !== undefined && fs.accessSync(path);
    } catch (_) {
      sourceExists = false;
    }
    if (path === undefined || context === undefined || !sourceExists ||
      (mediaType !== 'video' && mediaType !== 'image')) {
      result.success({ 'code': kRuntimeInvalidArgument, 'uri': null });
      return;
    }
    const normalizedName = galleryFileName(fileNameValue, mediaType === 'video');
    if (normalizedName === undefined) {
      result.success({ 'code': kRuntimeInvalidArgument, 'uri': null });
      return;
    }
    try {
      const helper = photoAccessHelper.getPhotoAccessHelper(context);
      const extension = mediaType === 'video' ? 'mp4' : 'jpg';
      const stem = normalizedName.substring(0, normalizedName.length - extension.length - 1);
      const photoType = mediaType === 'video'
        ? photoAccessHelper.PhotoType.VIDEO
        : photoAccessHelper.PhotoType.IMAGE;
      helper.showAssetsCreationDialog([path], [{
        title: stem,
        fileNameExtension: extension,
        photoType,
      }]).then(async (destinations: Array<string>): Promise<void> => {
        let code = destinations.length === 1 ? kOk : kFileOpenFailed;
        let uri: string | null = null;
        if (code === kOk && destinations.length === 1) {
          let sourceFile: fs.File | undefined;
          let destinationFile: fs.File | undefined;
          try {
            sourceFile = await fs.open(path, fs.OpenMode.READ_ONLY);
            destinationFile = await fs.open(destinations[0], fs.OpenMode.WRITE_ONLY);
            await fs.copyFile(sourceFile.fd, destinationFile.fd);
            uri = destinations[0];
          } catch (_) {
            code = kFileOpenFailed;
          } finally {
            if (sourceFile !== undefined) {
              fs.closeSync(sourceFile);
            }
            if (destinationFile !== undefined) {
              fs.closeSync(destinationFile);
            }
          }
        }
        if (code === kOk) {
          TiRtcLogging.i(kLogTag,
            `[media_gallery_move] done: temporary media published; error_code=0 media_kind=${mediaType}`);
        } else {
          TiRtcLogging.e(kLogTag,
            `[media_gallery_move] failed: temporary media was not published; error_code=${code} ` +
            `phase=write_asset reason=platform_failure media_kind=${mediaType}`);
        }
        result.success({ 'code': code, 'uri': uri });
      }).catch((_error: BusinessError): void => {
        TiRtcLogging.w(kLogTag,
          '[media_gallery_move] rejected: asset creation dialog was denied or cancelled; ' +
          'error_code=6024 phase=create_asset reason=permission_or_cancelled');
        result.success({ 'code': 6024, 'uri': null });
      });
    } catch (_) {
      TiRtcLogging.e(kLogTag,
        `[media_gallery_move] failed: photo library API was unavailable; error_code=${kFileOpenFailed} ` +
        'phase=create_asset reason=platform_failure');
      result.success({ 'code': kFileOpenFailed, 'uri': null });
    }
  }

  private prepareWritableDirectory(path: string): boolean {
    const probePath = `${path}/.tirtc-write-probe`;
    let probe: fs.File | undefined = undefined;
    let wroteProbe = false;
    try {
      if (!fs.accessSync(path)) {
        fs.mkdirSync(path, true);
      }
      probe = fs.openSync(probePath,
        fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
      wroteProbe = fs.writeSync(probe.fd, 'tirtc') === 5;
    } catch (_) {
      wroteProbe = false;
    } finally {
      if (probe !== undefined) {
        try {
          fs.closeSync(probe);
        } catch (_) {
          wroteProbe = false;
        }
      }
      if (fs.accessSync(probePath)) {
        try {
          fs.unlinkSync(probePath);
        } catch (_) {
          // The write already proved this directory is usable.
        }
      }
    }
    return wroteProbe;
  }

  private createVideoTexture(result: MethodResult): void {
    const registry = this.textureRegistry;
    if (registry === undefined) {
      result.success(-kSurfaceUnavailable);
      return;
    }
    const textureId = registry.getTextureId();
    const entry = registry.registerTexture(textureId);
    const surfaceId = entry.getSurfaceId();
    const nativeWindowPtr = nativeWindowPtrForEntry(entry);
    if (surfaceId <= 0 || nativeWindowPtr === BigInt(0)) {
      registry.unregisterTexture(textureId);
      result.success(-kSurfaceUnavailable);
      return;
    }
    this.textureHosts.set(textureId, new TextureHost(registry, textureId, BigInt(surfaceId), nativeWindowPtr));
    result.success(textureId);
  }

  private createAudioInput(result: MethodResult): void {
    const createResult: TiRtcNativeHandleResult = TiRtcRuntimeHostInterop.createAudioInput();
    if (createResult.code !== kOk || createResult.handle === undefined) {
      result.success(-hostCode(createResult.code));
      return;
    }
    this.audioInputs.add(createResult.handle);
    result.success(createResult.handle.toString());
  }

  private createVideoInput(result: MethodResult): void {
    const createResult: TiRtcNativeHandleResult = TiRtcRuntimeHostInterop.createVideoInput();
    if (createResult.code !== kOk || createResult.handle === undefined) {
      result.success(-hostCode(createResult.code));
      return;
    }
    this.videoInputs.set(createResult.handle, new VideoInputConfig());
    result.success(createResult.handle.toString());
  }

  private bindVideoTexture(call: MethodCall, result: MethodResult): void {
    const textureId = numberArg(call, 'textureId');
    const outputHandle = bigintStringArg(call, 'outputHandle');
    if (textureId === undefined || outputHandle === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    const host = this.textureHosts.get(textureId);
    result.success(host === undefined ? kHandleUnavailable : host.bindOutput(outputHandle));
  }

  private unbindVideoTexture(call: MethodCall, result: MethodResult): void {
    const textureId = numberArg(call, 'textureId');
    if (textureId === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    result.success(this.textureHosts.get(textureId)?.unbindOutput() ?? kOk);
  }

  private disposeVideoTexture(call: MethodCall, result: MethodResult): void {
    const textureId = numberArg(call, 'textureId');
    if (textureId === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    const host = this.textureHosts.get(textureId);
    const code = host?.dispose() ?? kOk;
    result.success(code);
    if (code === kOk) {
      this.textureHosts.delete(textureId);
    }
  }

  private bindVideoInputPreviewTexture(call: MethodCall, result: MethodResult): void {
    const textureId = numberArg(call, 'textureId');
    const inputId = nativeHandleArg(call, 'inputId');
    if (textureId === undefined || inputId === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    const host = this.textureHosts.get(textureId);
    result.success(host === undefined ? kHandleUnavailable : host.bindPreview(inputId));
  }

  private unbindVideoInputPreviewTexture(call: MethodCall, result: MethodResult): void {
    const textureId = numberArg(call, 'textureId');
    const inputId = nativeHandleArg(call, 'inputId');
    if (inputId === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    const host = textureId === undefined ? undefined : this.textureHosts.get(textureId);
    result.success(host?.unbindPreview(inputId) ?? TiRtcRuntimeHostInterop.unbindVideoInputPreviewSurface(inputId));
  }

  private setAudioInputOptions(call: MethodCall, result: MethodResult): void {
    const inputId = nativeHandleArg(call, 'inputId');
    const codec = numberArg(call, 'codec');
    const sampleRate = numberArg(call, 'sampleRate');
    const channels = numberArg(call, 'channels');
    const aecMode = numberArg(call, 'aecMode');
    const agcLevel = numberArg(call, 'agcLevel');
    const ansLevel = numberArg(call, 'ansLevel');
    const mode = numberArg(call, 'mode');
    const captureEnabled = booleanArg(call, 'captureEnabled');
    if (
      inputId === undefined ||
      codec === undefined ||
      sampleRate === undefined ||
      channels === undefined ||
      aecMode === undefined ||
      agcLevel === undefined ||
      ansLevel === undefined ||
      mode === undefined ||
      captureEnabled === undefined
    ) {
      result.success(kInvalidArgument);
      return;
    }
    if (!this.audioInputs.has(inputId)) {
      result.success(kHandleUnavailable);
      return;
    }
    if (!isValidAudioInputOptions(codec, sampleRate, channels, aecMode, agcLevel, ansLevel) ||
      (mode !== 0 && mode !== 1) || (mode === 0 && !captureEnabled)) {
      result.success(kRuntimeInvalidArgument);
      return;
    }
    result.success(hostCode(TiRtcRuntimeHostInterop.setAudioInputOptions(
      inputId, codec, sampleRate, channels, aecMode, agcLevel, ansLevel, mode, captureEnabled)));
  }

  private setAudioInputPcmCallbackEnabled(call: MethodCall, result: MethodResult): void {
    const inputId = nativeHandleArg(call, 'inputId');
    const enabled = booleanArg(call, 'enabled');
    if (inputId === undefined || enabled === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    if (!this.audioInputs.has(inputId)) {
      result.success(kHandleUnavailable);
      return;
    }
    const code = hostCode(TiRtcRuntimeHostInterop.setAudioInputPcmCallbackEnabled(inputId, enabled));
    if (code === kOk) {
      if (enabled) {
        this.startAudioInputPcmEvents(inputId);
      } else {
        this.stopAudioInputPcmEvents(inputId);
      }
    }
    result.success(code);
  }

  private submitAudioInputPcm(call: MethodCall, result: MethodResult): void {
    const inputId = nativeHandleArg(call, 'inputId');
    const pcmValue: Object | null = call.argument('pcm') as Object | null;
    if (inputId === undefined || !(pcmValue instanceof Uint8Array)) {
      result.success(kInvalidArgument);
      return;
    }
    if (!this.audioInputs.has(inputId)) {
      result.success(kHandleUnavailable);
      return;
    }
    result.success(hostCode(TiRtcRuntimeHostInterop.submitAudioInputPcm(
      inputId, new Uint8Array(pcmValue as Uint8Array))));
  }

  private startAudioInputPcmEvents(inputId: number): void {
    if (this.audioPcmTimers.has(inputId)) {
      return;
    }
    const timer = setInterval((): void => {
      if (!this.audioInputs.has(inputId)) {
        this.stopAudioInputPcmEvents(inputId);
        return;
      }
      const events: TiRtcAudioInputHostEvent[] = TiRtcRuntimeHostInterop.drainAudioInputEvents(inputId);
      events.forEach((event: TiRtcAudioInputHostEvent): void => {
        if (event.type === 'pcm' && event.pcm !== undefined && event.deliveryId !== undefined) {
          const acknowledge = (): void => {
            TiRtcRuntimeHostInterop.acknowledgeAudioInputPcmEvent(inputId, event.deliveryId!);
          };
          const channel = this.channel;
          if (channel === undefined) {
            acknowledge();
          } else {
            const deliveryResult: MethodResult = {
              success: (_: Any): void => acknowledge(),
              error: (_errorCode: string, _errorMessage: string, _errorDetails: Any): void => acknowledge(),
              notImplemented: (): void => acknowledge(),
            };
            channel.invokeMethod('audioInputPcmCaptured', {
              'inputId': inputId,
              'pcm': event.pcm,
            }, deliveryResult);
          }
        }
      });
    }, 10);
    this.audioPcmTimers.set(inputId, timer);
  }

  private stopAudioInputPcmEvents(inputId: number): void {
    const timer = this.audioPcmTimers.get(inputId);
    if (timer !== undefined) {
      clearInterval(timer);
      this.audioPcmTimers.delete(inputId);
    }
  }

  private setVideoInputOptions(call: MethodCall, result: MethodResult): void {
    const inputId = nativeHandleArg(call, 'inputId');
    const codec = numberArg(call, 'codec');
    const width = numberArg(call, 'width');
    const height = numberArg(call, 'height');
    const frameRate = numberArg(call, 'frameRate');
    const bitrateKbps = numberArg(call, 'bitrateKbps');
    const cameraFacing = numberArg(call, 'cameraFacing');
    if (
      inputId === undefined ||
      codec === undefined ||
      width === undefined ||
      height === undefined ||
      frameRate === undefined ||
      bitrateKbps === undefined ||
      cameraFacing === undefined
    ) {
      result.success(kInvalidArgument);
      return;
    }
    const config = this.videoInputs.get(inputId);
    if (config === undefined) {
      result.success(kHandleUnavailable);
      return;
    }
    const code = TiRtcRuntimeHostInterop.setVideoInputOptions(
      inputId,
      codec,
      width,
      height,
      frameRate,
      bitrateKbps,
      cameraFacing,
    );
    if (code === kOk) {
      config.width = width;
      config.height = height;
      config.fps = frameRate;
    }
    result.success(hostCode(code));
  }

  private attachAudioInput(call: MethodCall, result: MethodResult): void {
    const inputId = nativeHandleArg(call, 'inputId');
    const connHandle = bigintStringArg(call, 'nativeConnHandle');
    const streamId = numberArg(call, 'streamId') ?? 0;
    if (inputId === undefined || connHandle === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    if (!this.audioInputs.has(inputId)) {
      result.success(kHandleUnavailable);
      return;
    }
    result.success(hostCode(TiRtcRuntimeHostInterop.attachAudioInputNativeConn(inputId, connHandle, streamId)));
  }

  private attachVideoInput(call: MethodCall, result: MethodResult): void {
    const inputId = nativeHandleArg(call, 'inputId');
    const connHandle = bigintStringArg(call, 'nativeConnHandle');
    const streamId = numberArg(call, 'streamId') ?? 0;
    if (inputId === undefined || connHandle === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    if (!this.videoInputs.has(inputId)) {
      result.success(kHandleUnavailable);
      return;
    }
    result.success(hostCode(TiRtcRuntimeHostInterop.attachVideoInputNativeConn(inputId, connHandle, streamId)));
  }

  private detachAudioInput(call: MethodCall, result: MethodResult): void {
    const inputId = nativeHandleArg(call, 'inputId');
    const connHandle = bigintStringArg(call, 'nativeConnHandle');
    if (inputId === undefined || connHandle === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    result.success(this.audioInputs.has(inputId) ? hostCode(TiRtcRuntimeHostInterop.detachAudioInputNativeConn(inputId, connHandle)) : kOk);
  }

  private detachVideoInput(call: MethodCall, result: MethodResult): void {
    const inputId = nativeHandleArg(call, 'inputId');
    const connHandle = bigintStringArg(call, 'nativeConnHandle');
    if (inputId === undefined || connHandle === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    result.success(this.videoInputs.has(inputId) ? hostCode(TiRtcRuntimeHostInterop.detachVideoInputNativeConn(inputId, connHandle)) : kOk);
  }

  private unbindVideoInputPreview(call: MethodCall, result: MethodResult): void {
    const inputId = nativeHandleArg(call, 'inputId');
    if (inputId === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    result.success(this.videoInputs.has(inputId) ? hostCode(TiRtcRuntimeHostInterop.unbindVideoInputPreviewSurface(inputId)) : kOk);
  }

  private disposeAudioInput(call: MethodCall, result: MethodResult): void {
    const inputId = nativeHandleArg(call, 'inputId');
    if (inputId === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    if (!this.audioInputs.has(inputId)) {
      result.success(kOk);
      return;
    }
    this.stopAudioInputPcmEvents(inputId);
    TiRtcRuntimeHostInterop.setAudioInputPcmCallbackEnabled(inputId, false);
    const code = hostCode(TiRtcRuntimeHostInterop.disposeAudioInput(inputId));
    if (code === kOk) {
      this.audioInputs.delete(inputId);
    }
    result.success(code);
  }

  private disposeVideoInput(call: MethodCall, result: MethodResult): void {
    const inputId = nativeHandleArg(call, 'inputId');
    if (inputId === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    if (!this.videoInputs.has(inputId)) {
      result.success(kOk);
      return;
    }
    const code = hostCode(TiRtcRuntimeHostInterop.disposeVideoInput(inputId));
    if (code === kOk) {
      this.videoInputs.delete(inputId);
    }
    result.success(code);
  }

  private getVideoInputActualConfig(call: MethodCall, result: MethodResult): void {
    const inputId = nativeHandleArg(call, 'inputId');
    if (inputId === undefined) {
      result.success({ 'code': kInvalidArgument });
      return;
    }
    const config = this.videoInputs.get(inputId);
    if (config === undefined) {
      result.success({ 'code': kHandleUnavailable });
      return;
    }
    const actual: TiRtcVideoInputActualConfig = TiRtcRuntimeHostInterop.videoInputActualConfig(inputId, config.width, config.height, config.fps);
    result.success({
      'code': hostCode(actual.code),
      'width': actual.width,
      'height': actual.height,
      'fps': actual.fps,
    });
  }

  private unaryAudioInput(call: MethodCall, result: MethodResult, operation: (inputId: number) => number): void {
    const inputId = nativeHandleArg(call, 'inputId');
    if (inputId === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    result.success(this.audioInputs.has(inputId) ? hostCode(operation(inputId)) : kHandleUnavailable);
  }

  private unaryVideoInput(call: MethodCall, result: MethodResult, operation: (inputId: number) => number): void {
    const inputId = nativeHandleArg(call, 'inputId');
    if (inputId === undefined) {
      result.success(kInvalidArgument);
      return;
    }
    result.success(this.videoInputs.has(inputId) ? hostCode(operation(inputId)) : kHandleUnavailable);
  }
}

function numberArg(call: MethodCall, key: string): number | undefined {
  const value: Object | null = call.argument(key) as Object | null;
  return typeof value === 'number' && Number.isInteger(value) && value >= 0 ? value : undefined;
}

function booleanArg(call: MethodCall, key: string): boolean | undefined {
  const value: Object | null = call.argument(key) as Object | null;
  return typeof value === 'boolean' ? value : undefined;
}

function isValidAudioInputOptions(
  codec: number,
  sampleRate: number,
  channels: number,
  aecMode: number,
  agcLevel: number,
  ansLevel: number,
): boolean {
  return (codec === 1 || codec === 2 || codec === 3 || codec === 4 || codec === 5) &&
    (sampleRate === 8000 || sampleRate === 16000) &&
    channels === 1 &&
    (codec !== 5 || sampleRate === 8000) &&
    (aecMode === 0 || aecMode === 1) &&
    agcLevel >= 0 &&
    agcLevel <= 3 &&
    ansLevel >= 0 &&
    ansLevel <= 3;
}

function bigintStringArg(call: MethodCall, key: string): bigint | undefined {
  const value: Object | null = call.argument(key) as Object | null;
  if (typeof value !== 'string' || value.length === 0 || !/^[1-9][0-9]*$/.test(value)) {
    return undefined;
  }
  return BigInt(value);
}

function nativeHandleArg(call: MethodCall, key: string): number | undefined {
  const value = bigintStringArg(call, key);
  return value === undefined || value > kMaxNativeHandle ? undefined : Number(value);
}

function nativeWindowPtrForEntry(entry: SurfaceTextureEntry): bigint {
  const typedEntry = entry as SurfaceTextureEntryWithNativeWindowPtr;
  if (typeof typedEntry.getNativeWindowPtr === 'function') {
    return typedEntry.getNativeWindowPtr();
  }
  const legacyWindowId = entry.getNativeWindowId();
  return legacyWindowId > 0 ? BigInt(legacyWindowId) : BigInt(0);
}

function hostCode(code: number): number {
  if (code === kNativeInvalidArgument) {
    return kHandleUnavailable;
  }
  switch (code) {
    case kOk:
    case kInvalidArgument:
    case kHandleUnavailable:
    case kSurfaceUnavailable:
    case kRenderBindFailed:
    case kAlreadyBound:
    case kInUse:
    case kNotBound:
      return code;
    case kRuntimeInvalidArgument:
      return kInvalidArgument;
    case kRuntimeAlreadyBound:
      return kAlreadyBound;
    case kRuntimeInUse:
      return kInUse;
    case kRuntimeVideoOutputTargetUnavailable:
      return kSurfaceUnavailable;
    case kRuntimeFacadeHandleUnavailable:
      return kHandleUnavailable;
    default:
      return code;
  }
}
