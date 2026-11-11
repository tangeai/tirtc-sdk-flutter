import CoreVideo
import Darwin
import Flutter
import Photos
import TiRTC
import UIKit

private typealias TiRtcNativeHandle = UnsafeMutableRawPointer
private typealias TiRtcHostAudioInputOnPcmCapturedFn =
  @convention(c) (Int64, UnsafePointer<UInt8>?, Int, UnsafeMutableRawPointer?) -> Void
private typealias TiRtcHostVideoOutputOnPixelBufferFn =
  @convention(c) (
    UnsafeMutableRawPointer?,
    UnsafeMutableRawPointer?
  ) -> Int32

private let tiRtcErrorOk: Int32 = 0
private let tiRtcErrorInvalidArgument: Int32 = 6000
private let tiRtcHostErrorPlatformInternal: Int32 = 1001
private let tiRtcHostErrorCacheRootUnavailable: Int32 = 6030
private let tiRtcHostErrorFileOpenFailed: Int32 = 6044
private let tiRtcHostErrorObjectReleased: Int32 = 1008
private let tiRtcHostCallbackFailure: Int32 = -1
private let tiRtcHostLogTag = "FlutterIOSHost"

private func tiRtcGalleryFileName(_ value: Any?, video: Bool) -> String? {
  if value == nil || value is NSNull {
    let milliseconds = Int64(Date().timeIntervalSince1970 * 1000)
    return "\(milliseconds).\(video ? "mp4" : "jpg")"
  }
  guard let fileName = value as? String,
    !fileName.isEmpty,
    !fileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
    fileName != ".",
    fileName != "..",
    !fileName.contains("/"),
    !fileName.contains("\\"),
    !fileName.contains("\0")
  else {
    return nil
  }
  let extensionName = video ? ".mp4" : ".jpg"
  let stem: String
  let normalized: String
  if fileName.lowercased().hasSuffix(extensionName) {
    stem = String(fileName.dropLast(extensionName.count))
    normalized = fileName
  } else if fileName.contains(".") {
    return nil
  } else {
    stem = fileName
    normalized = fileName + extensionName
  }
  let stemBytes = stem.lengthOfBytes(using: .utf8)
  return (1...200).contains(stemBytes) ? normalized : nil
}

private struct TiRtcHostAudioInputOptions {
  var codec: Int32
  var sampleRate: Int32
  var channels: Int32
  var aecMode: Int32
  var agcLevel: Int32
  var ansLevel: Int32
  var mode: Int32
  var captureEnabled: UInt8
}

private struct TiRtcHostVideoInputOptions {
  var codec: Int32
  var width: UInt32
  var height: UInt32
  var frameRate: Int32
  var bitrateKbps: UInt32
  var cameraFacing: Int32
}

private struct TiRtcHostVideoInputActualConfig {
  var width: UInt32
  var height: UInt32
  var fps: UInt32
}

#if targetEnvironment(simulator) && DEBUG
  private struct TiRtcTextureEvidence {
    let textureId: Int64
    let frameCount: Int64
    let width: Int
    let height: Int
    let nonBlackRatio: Double
    let brightnessSamples: [UInt8]

    var dictionary: [String: Any] {
      [
        "textureId": textureId,
        "frameCount": frameCount,
        "width": width,
        "height": height,
        "nonBlackRatio": nonBlackRatio,
        "brightnessSamples": FlutterStandardTypedData(bytes: Data(brightnessSamples)),
      ]
    }
  }
#endif

@_silgen_name("ti_rtc_host_video_output_bind_pixel_buffer")
private func tiRtcHostVideoOutputBindPixelBuffer(
  _ output: TiRtcNativeHandle,
  _ onPixelBuffer: TiRtcHostVideoOutputOnPixelBufferFn,
  _ context: UnsafeMutableRawPointer?,
  _ outBinding: UnsafeMutablePointer<TiRtcNativeHandle?>
) -> Int32

@_silgen_name("ti_rtc_host_video_output_unbind_pixel_buffer")
private func tiRtcHostVideoOutputUnbindPixelBuffer(_ binding: TiRtcNativeHandle) -> Int32

@_silgen_name("ti_rtc_host_audio_input_create")
private func tiRtcHostAudioInputCreate(_ outInputId: UnsafeMutablePointer<Int64>) -> Int32

@_silgen_name("ti_rtc_host_audio_input_set_options")
private func tiRtcHostAudioInputSetOptions(
  _ inputId: Int64,
  _ options: UnsafePointer<TiRtcHostAudioInputOptions>
) -> Int32

@_silgen_name("ti_rtc_host_audio_input_set_pcm_callback")
private func tiRtcHostAudioInputSetPcmCallback(
  _ inputId: Int64,
  _ callback: TiRtcHostAudioInputOnPcmCapturedFn?,
  _ context: UnsafeMutableRawPointer?
) -> Int32

@_silgen_name("ti_rtc_host_audio_input_submit_pcm")
private func tiRtcHostAudioInputSubmitPcm(
  _ inputId: Int64,
  _ pcm: UnsafePointer<UInt8>?,
  _ byteCount: Int
) -> Int32

@_silgen_name("ti_rtc_host_audio_input_start")
private func tiRtcHostAudioInputStart(_ inputId: Int64) -> Int32

@_silgen_name("ti_rtc_host_audio_input_attach")
private func tiRtcHostAudioInputAttach(_ inputId: Int64, _ nativeConnHandle: Int64, _ streamId: UInt8) -> Int32

@_silgen_name("ti_rtc_host_audio_input_detach")
private func tiRtcHostAudioInputDetach(_ inputId: Int64, _ nativeConnHandle: Int64) -> Int32

@_silgen_name("ti_rtc_host_audio_input_stop")
private func tiRtcHostAudioInputStop(_ inputId: Int64) -> Int32

@_silgen_name("ti_rtc_host_audio_input_destroy")
private func tiRtcHostAudioInputDestroy(_ inputId: Int64) -> Int32

@_silgen_name("ti_rtc_host_video_input_create")
private func tiRtcHostVideoInputCreate(_ outInputId: UnsafeMutablePointer<Int64>) -> Int32

@_silgen_name("ti_rtc_host_video_input_set_options")
private func tiRtcHostVideoInputSetOptions(
  _ inputId: Int64,
  _ options: UnsafePointer<TiRtcHostVideoInputOptions>
) -> Int32

@_silgen_name("ti_rtc_host_video_input_get_actual_config")
private func tiRtcHostVideoInputGetActualConfig(
  _ inputId: Int64,
  _ outConfig: UnsafeMutablePointer<TiRtcHostVideoInputActualConfig>
) -> Int32

@_silgen_name("ti_rtc_host_video_input_start")
private func tiRtcHostVideoInputStart(_ inputId: Int64) -> Int32

@_silgen_name("ti_rtc_host_video_input_attach")
private func tiRtcHostVideoInputAttach(_ inputId: Int64, _ nativeConnHandle: Int64, _ streamId: UInt8) -> Int32

@_silgen_name("ti_rtc_host_video_input_detach")
private func tiRtcHostVideoInputDetach(_ inputId: Int64, _ nativeConnHandle: Int64) -> Int32

@_silgen_name("ti_rtc_host_video_input_stop")
private func tiRtcHostVideoInputStop(_ inputId: Int64) -> Int32

@_silgen_name("ti_rtc_host_video_input_bind_preview_output")
private func tiRtcHostVideoInputBindPreviewOutput(_ inputId: Int64, _ nativeVideoOutputHandle: Int64) -> Int32

@_silgen_name("ti_rtc_host_video_input_unbind_preview_output")
private func tiRtcHostVideoInputUnbindPreviewOutput(_ inputId: Int64) -> Int32

@_silgen_name("ti_rtc_host_video_input_destroy")
private func tiRtcHostVideoInputDestroy(_ inputId: Int64) -> Int32

private final class TiRtcPcmMethodChannelDelivery {
  private final class Pending {
    let generation: UInt64
    let completed = DispatchSemaphore(value: 0)
    var workItem: DispatchWorkItem?

    init(generation: UInt64) {
      self.generation = generation
    }
  }

  private let lock = NSLock()
  private var enabledInputIds: Set<Int64> = []
  private var generations: [Int64: UInt64] = [:]
  private var pendingByInputId: [Int64: Pending] = [:]

  func enable(_ inputId: Int64) {
    cancel(inputId, disable: false)
    lock.lock()
    enabledInputIds.insert(inputId)
    lock.unlock()
  }

  func disable(_ inputId: Int64) {
    cancel(inputId, disable: true)
  }

  func deliver(inputId: Int64, invoke: @escaping (@escaping () -> Void) -> Void) {
    let onMainThread = Thread.isMainThread
    lock.lock()
    guard enabledInputIds.contains(inputId), pendingByInputId[inputId] == nil else {
      lock.unlock()
      return
    }
    let pending = Pending(generation: generations[inputId] ?? 0)
    pendingByInputId[inputId] = pending
    lock.unlock()

    let workItem = DispatchWorkItem { [weak self, weak pending] in
      guard let self, let pending else { return }
      self.lock.lock()
      let current = self.pendingByInputId[inputId]
      let shouldInvoke =
        current === pending && self.generations[inputId] == pending.generation
        && self.enabledInputIds.contains(inputId)
      self.lock.unlock()
      guard shouldInvoke else {
        self.complete(inputId, pending: pending)
        return
      }
      invoke { [weak self, weak pending] in
        guard let self, let pending else { return }
        self.complete(inputId, pending: pending)
      }
    }
    pending.workItem = workItem
    if onMainThread {
      workItem.perform()
      return
    }
    DispatchQueue.main.async(execute: workItem)
    pending.completed.wait()
  }

  private func complete(_ inputId: Int64, pending: Pending) {
    lock.lock()
    if pendingByInputId[inputId] === pending {
      pendingByInputId.removeValue(forKey: inputId)
    }
    lock.unlock()
    pending.completed.signal()
  }

  private func cancel(_ inputId: Int64, disable: Bool) {
    lock.lock()
    generations[inputId] = (generations[inputId] ?? 0) &+ 1
    if disable {
      enabledInputIds.remove(inputId)
    }
    let pending = pendingByInputId.removeValue(forKey: inputId)
    lock.unlock()
    pending?.workItem?.cancel()
    pending?.completed.signal()
  }
}

private func tiRtcFlutterAudioInputPcmCaptured(
  _ inputId: Int64,
  _ pcm: UnsafePointer<UInt8>?,
  _ byteCount: Int,
  _ context: UnsafeMutableRawPointer?
) {
  guard let pcm, byteCount > 0, let context else { return }
  let plugin = Unmanaged<TiRtcPlugin>.fromOpaque(context).takeUnretainedValue()
  plugin.deliverAudioInputPcm(inputId: inputId, pcm: Data(bytes: pcm, count: byteCount))
}

public final class TiRtcPlugin: NSObject, FlutterPlugin {
  private static let channelName = "tirtc/platform"

  private let textureRegistry: FlutterTextureRegistry?
  private var methodChannel: FlutterMethodChannel?
  private var textures: [Int64: TiRtcTexture] = [:]
  private var videoBindings: [Int64: TiRtcVideoOutputBinding] = [:]
  private let audioLeaseQueue = DispatchQueue(label: "com.tange.ai.tirtc.flutter.audio-leases")
  private var outputAudioSessionLeases: [TiRtcAudioSessionLease] = []
  private var audioInputSessionLeases: [Int64: TiRtcAudioSessionLease] = [:]
  private var audioInputCaptureEnabled: [Int64: Bool] = [:]
  private var pcmInputIds: Set<Int64> = []
  private let pcmMethodChannelDelivery = TiRtcPcmMethodChannelDelivery()

  init(textureRegistry: FlutterTextureRegistry? = nil) {
    self.textureRegistry = textureRegistry
    super.init()
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: registrar.messenger())
    let instance = TiRtcPlugin(textureRegistry: registrar.textures())
    instance.methodChannel = channel
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getCacheRootDir":
      do {
        result(try runtimeRootDir().path)
      } catch TiRtcRuntimeDirectoryError.fileOpenFailed {
        result(tiRtcHostErrorFileOpenFailed)
      } catch {
        result(tiRtcHostErrorCacheRootUnavailable)
      }
    case "publishMediaToGallery":
      guard let arguments = call.arguments as? [String: Any],
        let path = arguments["path"] as? String,
        let mediaType = arguments["mediaType"] as? String,
        mediaType == "video" || mediaType == "image",
        let fileName = tiRtcGalleryFileName(arguments["fileName"], video: mediaType == "video"),
        FileManager.default.fileExists(atPath: path)
      else {
        result(["code": tiRtcErrorInvalidArgument, "uri": NSNull()])
        return
      }
      let authorization: PHAuthorizationStatus
      if #available(iOS 14.0, *) {
        authorization = PHPhotoLibrary.authorizationStatus(for: .addOnly)
      } else {
        authorization = PHPhotoLibrary.authorizationStatus()
      }
      let canAddToPhotoLibrary: Bool
      if #available(iOS 14.0, *) {
        canAddToPhotoLibrary = authorization == .authorized || authorization == .limited
      } else {
        canAddToPhotoLibrary = authorization == .authorized
      }
      if !canAddToPhotoLibrary {
        result(["code": 6024, "uri": NSNull()])
        return
      }
      var localIdentifier: String?
      PHPhotoLibrary.shared().performChanges({
        let source = URL(fileURLWithPath: path)
        let request = PHAssetCreationRequest.forAsset()
        let options = PHAssetResourceCreationOptions()
        options.originalFilename = fileName
        request.addResource(
          with: mediaType == "video" ? .video : .photo,
          fileURL: source,
          options: options
        )
        localIdentifier = request.placeholderForCreatedAsset?.localIdentifier
      }) { success, _ in
        DispatchQueue.main.async {
          guard success, let localIdentifier else {
            result(["code": 6046, "uri": NSNull()])
            return
          }
          result(["code": tiRtcErrorOk, "uri": "ph://\(localIdentifier)"])
        }
      }
    case "createVideoTexture":
      createVideoTexture(result: result)
    #if targetEnvironment(simulator) && DEBUG
      case "getVideoTextureEvidence":
        guard
          let arguments = call.arguments as? [String: Any],
          let textureNumber = arguments["textureId"] as? NSNumber,
          let texture = textures[textureNumber.int64Value]
        else {
          result(nil)
          break
        }
        result(texture.evidence().dictionary)
    #endif
    case "bindVideoTexture":
      bindVideoTexture(call: call, result: result)
    case "unbindVideoTexture":
      unbindVideoTexture(call: call, result: result)
    case "disposeVideoTexture":
      disposeVideoTexture(call: call, result: result)
    case "createAudioInput":
      createAudioInput(result: result)
    case "createVideoInput":
      createVideoInput(result: result)
    case "setAudioInputOptions":
      setAudioInputOptions(call: call, result: result)
    case "setAudioInputPcmCallbackEnabled":
      result(setAudioInputPcmCallbackEnabled(call: call))
    case "submitAudioInputPcm":
      result(submitAudioInputPcm(call: call))
    case "setVideoInputOptions":
      setVideoInputOptions(call: call, result: result)
    case "startAudioInput":
      result(unaryInputCode(call: call, body: tiRtcHostAudioInputStart))
    case "startVideoInput":
      result(unaryInputCode(call: call, body: tiRtcHostVideoInputStart))
    case "attachAudioInput":
      result(attachAudioInputCode(call: call))
    case "attachVideoInput":
      result(attachInputCode(call: call, body: tiRtcHostVideoInputAttach))
    case "detachAudioInput":
      result(detachAudioInputCode(call: call))
    case "detachVideoInput":
      result(detachInputCode(call: call, body: tiRtcHostVideoInputDetach))
    case "stopAudioInput":
      result(stopAudioInputCode(call: call))
    case "stopVideoInput":
      result(unaryInputCode(call: call, body: tiRtcHostVideoInputStop))
    case "bindVideoInputPreview":
      result(bindVideoInputPreviewCode(call: call))
    case "unbindVideoInputPreview":
      result(unaryInputCode(call: call, body: tiRtcHostVideoInputUnbindPreviewOutput))
    case "getVideoInputActualConfig":
      getVideoInputActualConfig(call: call, result: result)
    case "disposeAudioInput":
      result(disposeAudioInputCode(call: call))
    case "disposeVideoInput":
      result(unaryInputCode(call: call, body: tiRtcHostVideoInputDestroy))
    case "retainOutputAudioSession":
      result(retainOutputAudioSession())
    case "releaseOutputAudioSession":
      result(releaseOutputAudioSession())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  deinit {
    pcmInputIds.forEach {
      pcmMethodChannelDelivery.disable($0)
      _ = tiRtcHostAudioInputSetPcmCallback($0, nil, nil)
    }
    pcmInputIds.removeAll()
    let audioLeases = audioLeaseQueue.sync {
      let leases = outputAudioSessionLeases + Array(audioInputSessionLeases.values)
      outputAudioSessionLeases.removeAll()
      audioInputSessionLeases.removeAll()
      return leases
    }
    audioLeases.forEach { _ = $0.dispose() }
    videoBindings.values.forEach { _ = $0.dispose() }
    videoBindings.removeAll()
    textures.values.forEach { $0.dispose() }
    textures.removeAll()
  }

  private func createVideoTexture(result: @escaping FlutterResult) {
    guard let textureRegistry else {
      result(-tiRtcHostErrorPlatformInternal)
      return
    }

    let texture = TiRtcTexture()
    let textureId = textureRegistry.register(texture)
    texture.textureId = textureId
    texture.textureRegistry = textureRegistry
    textures[textureId] = texture
    result(textureId)
  }

  private func createAudioInput(result: @escaping FlutterResult) {
    var inputId: Int64 = 0
    let code = tiRtcHostAudioInputCreate(&inputId)
    if code == tiRtcErrorOk { audioInputCaptureEnabled[inputId] = true }
    result(code == tiRtcErrorOk ? inputId : -Int64(code))
  }

  private func createVideoInput(result: @escaping FlutterResult) {
    var inputId: Int64 = 0
    let code = tiRtcHostVideoInputCreate(&inputId)
    result(code == tiRtcErrorOk ? inputId : -Int64(code))
  }

  private func setAudioInputOptions(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId"),
      let codec = int32Argument(arguments, "codec"),
      let sampleRate = int32Argument(arguments, "sampleRate"),
      let channels = int32Argument(arguments, "channels"),
      let aecMode = int32Argument(arguments, "aecMode"),
      let agcLevel = int32Argument(arguments, "agcLevel"),
      let ansLevel = int32Argument(arguments, "ansLevel"),
      let mode = int32Argument(arguments, "mode"),
      let captureEnabled = arguments["captureEnabled"] as? Bool
    else {
      result(tiRtcHostErrorPlatformInternal)
      return
    }
    guard isValidAudioInputOptions(
      codec: codec,
      sampleRate: sampleRate,
      channels: channels,
      aecMode: aecMode,
      agcLevel: agcLevel,
      ansLevel: ansLevel,
      mode: mode,
      captureEnabled: captureEnabled
    ) else {
      result(tiRtcErrorInvalidArgument)
      return
    }
    var options = TiRtcHostAudioInputOptions(
      codec: codec,
      sampleRate: sampleRate,
      channels: channels,
      aecMode: aecMode,
      agcLevel: agcLevel,
      ansLevel: ansLevel,
      mode: mode,
      captureEnabled: captureEnabled ? 1 : 0
    )
    let code = withUnsafePointer(to: &options) { tiRtcHostAudioInputSetOptions(inputId, $0) }
    if code == tiRtcErrorOk { audioInputCaptureEnabled[inputId] = captureEnabled }
    result(code)
  }

  private func isValidAudioInputOptions(
    codec: Int32,
    sampleRate: Int32,
    channels: Int32,
    aecMode: Int32,
    agcLevel: Int32,
    ansLevel: Int32,
    mode: Int32,
    captureEnabled: Bool
  ) -> Bool {
    return (codec == 1 || codec == 2 || codec == 3 || codec == 4 || codec == 5)
      && (sampleRate == 8000 || sampleRate == 16000)
      && channels == 1
      && (codec != 5 || sampleRate == 8000)
      && (aecMode == 0 || aecMode == 1)
      && (0...3).contains(agcLevel)
      && (0...3).contains(ansLevel)
      && (0...1).contains(mode)
      && (mode != 0 || captureEnabled)
  }

  private func setAudioInputPcmCallbackEnabled(call: FlutterMethodCall) -> Int32 {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId"),
      let enabled = arguments["enabled"] as? Bool
    else { return tiRtcHostErrorPlatformInternal }
    var resumeDelivery = pcmInputIds.contains(inputId)
    // Close relay admission while the native callback generation is being drained.
    pcmMethodChannelDelivery.disable(inputId)
    defer { if resumeDelivery { pcmMethodChannelDelivery.enable(inputId) } }
    let code: Int32
    if enabled {
      code = tiRtcHostAudioInputSetPcmCallback(
        inputId, tiRtcFlutterAudioInputPcmCaptured, Unmanaged.passUnretained(self).toOpaque())
    } else {
      code = tiRtcHostAudioInputSetPcmCallback(inputId, nil, nil)
    }
    if code == tiRtcErrorOk {
      resumeDelivery = enabled
      if enabled {
        pcmInputIds.insert(inputId)
      } else {
        pcmInputIds.remove(inputId)
      }
    }
    return code
  }

  private func submitAudioInputPcm(call: FlutterMethodCall) -> Int32 {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId"),
      let data = (arguments["pcm"] as? FlutterStandardTypedData)?.data
    else { return tiRtcHostErrorPlatformInternal }
    return data.withUnsafeBytes { bytes in
      tiRtcHostAudioInputSubmitPcm(
        inputId, bytes.baseAddress?.assumingMemoryBound(to: UInt8.self), data.count)
    }
  }

  fileprivate func deliverAudioInputPcm(inputId: Int64, pcm: Data) {
    pcmMethodChannelDelivery.deliver(inputId: inputId) { [weak self] complete in
      guard let self, pcmInputIds.contains(inputId), let methodChannel else {
        complete()
        return
      }
      methodChannel.invokeMethod(
        "audioInputPcmCaptured",
        arguments: ["inputId": inputId, "pcm": FlutterStandardTypedData(bytes: pcm)],
        result: { _ in complete() })
    }
  }

  private func setVideoInputOptions(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId"),
      let codec = int32Argument(arguments, "codec"),
      let width = uint32Argument(arguments, "width"),
      let height = uint32Argument(arguments, "height"),
      let frameRate = int32Argument(arguments, "frameRate"),
      let bitrateKbps = uint32Argument(arguments, "bitrateKbps"),
      let cameraFacing = int32Argument(arguments, "cameraFacing")
    else {
      result(tiRtcHostErrorPlatformInternal)
      return
    }
    var options = TiRtcHostVideoInputOptions(
      codec: codec,
      width: width,
      height: height,
      frameRate: frameRate,
      bitrateKbps: bitrateKbps,
      cameraFacing: cameraFacing
    )
    result(withUnsafePointer(to: &options) { tiRtcHostVideoInputSetOptions(inputId, $0) })
  }

  private func getVideoInputActualConfig(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId")
    else {
      result(["code": tiRtcHostErrorPlatformInternal])
      return
    }
    var config = TiRtcHostVideoInputActualConfig(width: 0, height: 0, fps: 0)
    let code = tiRtcHostVideoInputGetActualConfig(inputId, &config)
    if code != tiRtcErrorOk {
      result(["code": code])
      return
    }
    result(["code": code, "width": Int(config.width), "height": Int(config.height), "fps": Int(config.fps)])
  }

  private func unaryInputCode(
    call: FlutterMethodCall,
    body: (Int64) -> Int32
  ) -> Int32 {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId")
    else {
      return tiRtcHostErrorPlatformInternal
    }
    return body(inputId)
  }

  private func attachInputCode(
    call: FlutterMethodCall,
    body: (Int64, Int64, UInt8) -> Int32
  ) -> Int32 {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId"),
      let nativeConnHandle = int64Argument(arguments, "nativeConnHandle")
    else {
      return tiRtcHostErrorPlatformInternal
    }
    let streamId = (arguments["streamId"] as? NSNumber)?.uint8Value ?? 0
    return body(inputId, nativeConnHandle, streamId)
  }

  private func attachAudioInputCode(call: FlutterMethodCall) -> Int32 {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId"),
      let nativeConnHandle = int64Argument(arguments, "nativeConnHandle")
    else {
      return tiRtcHostErrorPlatformInternal
    }
    let streamId = (arguments["streamId"] as? NSNumber)?.uint8Value ?? 0

    return audioLeaseQueue.sync {
      if audioInputSessionLeases[inputId] != nil {
        return tiRtcHostAudioInputAttach(inputId, nativeConnHandle, streamId)
      }

      if audioInputCaptureEnabled[inputId] == false {
        return tiRtcHostAudioInputAttach(inputId, nativeConnHandle, streamId)
      }

      let acquired = TiRtcAudioSessionLease.acquire()
      guard acquired.code == tiRtcErrorOk, let lease = acquired.lease else {
        return acquired.code == tiRtcErrorOk ? tiRtcHostErrorPlatformInternal : acquired.code
      }
      let code = tiRtcHostAudioInputAttach(inputId, nativeConnHandle, streamId)
      guard code == tiRtcErrorOk else {
        _ = lease.dispose()
        return code
      }
      audioInputSessionLeases[inputId] = lease
      return tiRtcErrorOk
    }
  }

  private func detachInputCode(
    call: FlutterMethodCall,
    body: (Int64, Int64) -> Int32
  ) -> Int32 {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId"),
      let nativeConnHandle = int64Argument(arguments, "nativeConnHandle")
    else {
      return tiRtcHostErrorPlatformInternal
    }
    return body(inputId, nativeConnHandle)
  }

  private func detachAudioInputCode(call: FlutterMethodCall) -> Int32 {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId"),
      let nativeConnHandle = int64Argument(arguments, "nativeConnHandle")
    else {
      return tiRtcHostErrorPlatformInternal
    }

    return audioLeaseQueue.sync {
      let code = tiRtcHostAudioInputDetach(inputId, nativeConnHandle)
      guard code == tiRtcErrorOk else {
        return code
      }
      return audioInputSessionLeases.removeValue(forKey: inputId)?.dispose() ?? tiRtcErrorOk
    }
  }

  private func disposeAudioInputCode(call: FlutterMethodCall) -> Int32 {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId")
    else {
      return tiRtcHostErrorPlatformInternal
    }

    pcmMethodChannelDelivery.disable(inputId)
    return audioLeaseQueue.sync {
      let callbackCode = tiRtcHostAudioInputSetPcmCallback(inputId, nil, nil)
      guard callbackCode == tiRtcErrorOk else {
        return callbackCode
      }
      let code = tiRtcHostAudioInputDestroy(inputId)
      guard code == tiRtcErrorOk else {
        return code
      }
      pcmInputIds.remove(inputId)
      audioInputCaptureEnabled.removeValue(forKey: inputId)
      return audioInputSessionLeases.removeValue(forKey: inputId)?.dispose() ?? tiRtcErrorOk
    }
  }

  private func stopAudioInputCode(call: FlutterMethodCall) -> Int32 {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId")
    else { return tiRtcHostErrorPlatformInternal }
    let resumeDelivery = pcmInputIds.contains(inputId)
    pcmMethodChannelDelivery.disable(inputId)
    defer { if resumeDelivery { pcmMethodChannelDelivery.enable(inputId) } }
    return tiRtcHostAudioInputStop(inputId)
  }

  private func retainOutputAudioSession() -> Int32 {
    return audioLeaseQueue.sync {
      let acquired = TiRtcAudioSessionLease.acquire()
      guard acquired.code == tiRtcErrorOk, let lease = acquired.lease else {
        return acquired.code == tiRtcErrorOk ? tiRtcHostErrorPlatformInternal : acquired.code
      }
      outputAudioSessionLeases.append(lease)
      return tiRtcErrorOk
    }
  }

  private func releaseOutputAudioSession() -> Int32 {
    audioLeaseQueue.sync {
      outputAudioSessionLeases.popLast()?.dispose() ?? tiRtcErrorOk
    }
  }

  private func bindVideoInputPreviewCode(call: FlutterMethodCall) -> Int32 {
    guard let arguments = call.arguments as? [String: Any],
      let inputId = int64Argument(arguments, "inputId"),
      let nativeVideoOutputHandle = int64Argument(arguments, "nativeVideoOutputHandle")
    else {
      return tiRtcHostErrorPlatformInternal
    }
    return tiRtcHostVideoInputBindPreviewOutput(inputId, nativeVideoOutputHandle)
  }

  private func bindVideoTexture(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let arguments = call.arguments as? [String: Any],
      let textureNumber = arguments["textureId"] as? NSNumber,
      let outputNumber = arguments["outputHandle"] as? NSNumber,
      let texture = textures[textureNumber.int64Value],
      let binding = TiRtcVideoOutputBinding(
        texture: texture,
        outputHandle: outputNumber.int64Value
      )
    else {
      result(tiRtcHostErrorPlatformInternal)
      return
    }

    let textureId = textureNumber.int64Value
    if let existingBinding = videoBindings[textureId] {
      let disposeCode = existingBinding.dispose()
      guard disposeCode == tiRtcErrorOk else {
        result(disposeCode)
        return
      }
      videoBindings.removeValue(forKey: textureId)
    }
    let code = binding.bind()
    if code != tiRtcErrorOk {
      _ = binding.dispose()
      result(code)
      return
    }
    videoBindings[textureId] = binding
    result(code)
  }

  private func unbindVideoTexture(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let arguments = call.arguments as? [String: Any],
      let textureNumber = arguments["textureId"] as? NSNumber
    else {
      result(tiRtcHostErrorPlatformInternal)
      return
    }

    let textureId = textureNumber.int64Value
    guard let binding = videoBindings[textureId] else {
      result(tiRtcErrorOk)
      return
    }
    let code = binding.dispose()
    if code == tiRtcErrorOk {
      videoBindings.removeValue(forKey: textureId)
    }
    result(code)
  }

  private func disposeVideoTexture(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let arguments = call.arguments as? [String: Any],
      let number = arguments["textureId"] as? NSNumber
    else {
      result(tiRtcHostErrorPlatformInternal)
      return
    }

    let textureId = number.int64Value
    if let binding = videoBindings[textureId] {
      let code = binding.dispose()
      guard code == tiRtcErrorOk else {
        result(code)
        return
      }
      videoBindings.removeValue(forKey: textureId)
    }
    textures.removeValue(forKey: textureId)?.dispose()
    textureRegistry?.unregisterTexture(textureId)
    result(tiRtcErrorOk)
  }

  private enum TiRtcRuntimeDirectoryError: Error {
    case unavailable
    case fileOpenFailed
  }

  private func runtimeRootDir() throws -> URL {
    let fileManager = FileManager.default
    let baseDir: URL
    do {
      baseDir = try fileManager.url(
        for: .cachesDirectory,
        in: .userDomainMask,
        appropriateFor: nil,
        create: true
      )
    } catch {
      throw TiRtcRuntimeDirectoryError.unavailable
    }
    let directory = baseDir.appendingPathComponent("tirtc", isDirectory: true)
    guard directory.path.hasPrefix("/") else {
      throw TiRtcRuntimeDirectoryError.unavailable
    }
    do {
      try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
      let probe = directory.appendingPathComponent(".tirtc-write-probe-\(UUID().uuidString)")
      try Data([0]).write(to: probe, options: .atomic)
      try fileManager.removeItem(at: probe)
      return directory
    } catch {
      throw TiRtcRuntimeDirectoryError.fileOpenFailed
    }
  }

  private func int64Argument(_ arguments: [String: Any], _ name: String) -> Int64? {
    (arguments[name] as? NSNumber)?.int64Value
  }

  private func int32Argument(_ arguments: [String: Any], _ name: String) -> Int32? {
    (arguments[name] as? NSNumber)?.int32Value
  }

  private func uint32Argument(_ arguments: [String: Any], _ name: String) -> UInt32? {
    guard let value = (arguments[name] as? NSNumber)?.int64Value, value >= 0 else {
      return nil
    }
    return UInt32(value)
  }

}

@objcMembers
private final class TiRtcTexture: NSObject, FlutterTexture {
  var textureId: Int64 = 0
  weak var textureRegistry: FlutterTextureRegistry?

  private let lock = NSLock()
  private var pixelBuffer: CVPixelBuffer?
  #if targetEnvironment(simulator) && DEBUG
    private var frameCount: Int64 = 0
    private var nonBlackRatio = 0.0
    private var brightnessSamples: [UInt8] = []
  #endif

  func copyPixelBuffer() -> Unmanaged<CVPixelBuffer>? {
    lock.lock()
    let current = pixelBuffer
    lock.unlock()
    guard let current else {
      return nil
    }
    return Unmanaged.passRetained(current)
  }

  func updatePixelBuffer(_ rawPixelBuffer: UnsafeMutableRawPointer?) {
    let nextPixelBuffer = rawPixelBuffer.map {
      Unmanaged<CVPixelBuffer>.fromOpaque($0).takeUnretainedValue()
    }
    #if targetEnvironment(simulator) && DEBUG
      let sampledBrightness = nextPixelBuffer.flatMap(sampleBrightness)
    #endif
    lock.lock()
    pixelBuffer = nextPixelBuffer
    #if targetEnvironment(simulator) && DEBUG
      if nextPixelBuffer != nil {
        frameCount += 1
        if let sampledBrightness, !sampledBrightness.isEmpty {
          let nonBlackCount = sampledBrightness.filter { $0 > 32 }.count
          nonBlackRatio = Double(nonBlackCount) / Double(sampledBrightness.count)
          brightnessSamples = sampledBrightness
        }
      }
    #endif
    lock.unlock()
    textureRegistry?.textureFrameAvailable(textureId)
  }

  #if targetEnvironment(simulator) && DEBUG
    func evidence() -> TiRtcTextureEvidence {
      lock.lock()
      let evidence = TiRtcTextureEvidence(
        textureId: textureId,
        frameCount: frameCount,
        width: pixelBuffer.map { CVPixelBufferGetWidth($0) } ?? 0,
        height: pixelBuffer.map { CVPixelBufferGetHeight($0) } ?? 0,
        nonBlackRatio: nonBlackRatio,
        brightnessSamples: brightnessSamples,
      )
      lock.unlock()
      return evidence
    }
  #endif

  func dispose() {
    lock.lock()
    pixelBuffer = nil
    #if targetEnvironment(simulator) && DEBUG
      frameCount = 0
      nonBlackRatio = 0
      brightnessSamples = []
    #endif
    lock.unlock()
  }

  #if targetEnvironment(simulator) && DEBUG
    private func sampleBrightness(_ buffer: CVPixelBuffer) -> [UInt8]? {
      guard CVPixelBufferLockBaseAddress(buffer, .readOnly) == kCVReturnSuccess else {
        return nil
      }
      defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
      let width = CVPixelBufferGetWidth(buffer)
      let height = CVPixelBufferGetHeight(buffer)
      guard width > 0, height > 0 else {
        return nil
      }
      let pixelCount = width * height
      let sampleStride = max(1, pixelCount / 4096)
      var samples: [UInt8] = []
      samples.reserveCapacity(min(pixelCount, 4096) + 1)
      let pixelFormat = CVPixelBufferGetPixelFormatType(buffer)
      if pixelFormat == kCVPixelFormatType_32BGRA,
        let base = CVPixelBufferGetBaseAddress(buffer)
      {
        let bytes = base.assumingMemoryBound(to: UInt8.self)
        let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
        for pixel in stride(from: 0, to: pixelCount, by: sampleStride) {
          let offset = (pixel / width) * rowBytes + (pixel % width) * 4
          samples.append(max(bytes[offset], max(bytes[offset + 1], bytes[offset + 2])))
        }
        return samples
      }
      if pixelFormat == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
        || pixelFormat == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange,
        let base = CVPixelBufferGetBaseAddressOfPlane(buffer, 0)
      {
        let bytes = base.assumingMemoryBound(to: UInt8.self)
        let rowBytes = CVPixelBufferGetBytesPerRowOfPlane(buffer, 0)
        for pixel in stride(from: 0, to: pixelCount, by: sampleStride) {
          samples.append(bytes[(pixel / width) * rowBytes + (pixel % width)])
        }
        return samples
      }
      return nil
    }
  #endif
}

private final class TiRtcVideoOutputBinding {
  private let outputHandle: TiRtcNativeHandle
  private let texture: TiRtcTexture
  private var callbackContext: UnsafeMutableRawPointer?
  private var binding: TiRtcNativeHandle?
  private var disposed = false

  init?(texture: TiRtcTexture, outputHandle: Int64) {
    guard let nativeOutput = UnsafeMutableRawPointer(bitPattern: UInt(outputHandle)) else {
      return nil
    }
    self.outputHandle = nativeOutput
    self.texture = texture
  }

  deinit {
    releaseCallbackContext()
  }

  func bind() -> Int32 {
    guard !disposed else {
      return tiRtcHostErrorObjectReleased
    }
    if binding != nil {
      return tiRtcErrorOk
    }

    let callbackContext =
      callbackContext ?? Unmanaged.passRetained(self).toOpaque()
    self.callbackContext = callbackContext

    var createdBinding: TiRtcNativeHandle?
    let bindCode = tiRtcHostVideoOutputBindPixelBuffer(
      outputHandle,
      TiRtcVideoOutputBinding.onPixelBuffer,
      callbackContext,
      &createdBinding
    )
    guard bindCode == tiRtcErrorOk, let createdBinding else {
      releaseCallbackContext()
      return bindCode
    }
    binding = createdBinding
    return tiRtcErrorOk
  }

  func dispose() -> Int32 {
    if disposed {
      return tiRtcErrorOk
    }
    if let currentBinding = binding {
      let code = tiRtcHostVideoOutputUnbindPixelBuffer(currentBinding)
      guard code == tiRtcErrorOk else {
        return code
      }
      binding = nil
    }
    disposed = true
    texture.dispose()
    releaseCallbackContext()
    return tiRtcErrorOk
  }

  private func releaseCallbackContext() {
    guard let callbackContext else {
      return
    }
    Unmanaged<TiRtcVideoOutputBinding>.fromOpaque(callbackContext).release()
    self.callbackContext = nil
  }

  private static let onPixelBuffer: TiRtcHostVideoOutputOnPixelBufferFn = {
    rawPixelBuffer,
    userData in
    guard let userData else {
      return tiRtcHostCallbackFailure
    }
    let binding = Unmanaged<TiRtcVideoOutputBinding>
      .fromOpaque(userData)
      .takeUnretainedValue()
    binding.texture.updatePixelBuffer(rawPixelBuffer)
    return tiRtcErrorOk
  }
}
