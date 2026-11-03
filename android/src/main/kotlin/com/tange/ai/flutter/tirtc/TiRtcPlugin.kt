package com.tange.ai.flutter.tirtc

import android.Manifest
import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.view.Surface
import androidx.annotation.VisibleForTesting
import com.tange.ai.tirtc.TiRtc
import com.tange.ai.tirtc.TiRtcLogging
import com.tange.ai.tirtc.internal.support.TiRtcAndroidHostInputBridge
import com.tange.ai.tirtc.internal.NativeBridge
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.view.TextureRegistry
import java.io.File
import java.io.FileInputStream
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.CountDownLatch
import java.util.concurrent.RejectedExecutionException
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit

class TiRtcPlugin : FlutterPlugin, MethodCallHandler {
    companion object {
        private const val TAG = "TiRtcPlugin"

        private const val TIRTC_ERROR_OK = 0
        private const val TIRTC_ERROR_INVALID_ARGUMENT = 6000
        private const val TIRTC_HOST_ERROR_PLATFORM_INTERNAL = 1001
        private const val TIRTC_HOST_ERROR_CACHE_ROOT_UNAVAILABLE = 6030
        private const val TIRTC_HOST_ERROR_FILE_OPEN_FAILED = 6044
        private const val TIRTC_ERROR_FILE_WRITE_FAILED = 6046
        private const val TIRTC_ERROR_PERMISSION_DENIED = 6024
        private const val TIRTC_ERROR_RESOURCE_EXHAUSTED = 6043

        private fun normalizeGalleryFileName(fileName: String?, video: Boolean): String? {
            if (fileName == null) {
                return "${System.currentTimeMillis()}.${if (video) "mp4" else "jpg"}"
            }
            if (
                fileName.isEmpty() ||
                fileName.isBlank() ||
                fileName == "." ||
                fileName == ".." ||
                fileName.contains('/') ||
                fileName.contains('\\') ||
                fileName.contains('\u0000')
            ) {
                return null
            }
            val extension = if (video) ".mp4" else ".jpg"
            val stem: String
            val normalized: String
            if (fileName.endsWith(extension, ignoreCase = true)) {
                stem = fileName.dropLast(extension.length)
                normalized = fileName
            } else if (fileName.contains('.')) {
                return null
            } else {
                stem = fileName
                normalized = fileName + extension
            }
            val stemBytes = stem.toByteArray(Charsets.UTF_8).size
            return normalized.takeIf { stemBytes in 1..200 }
        }
    }

    private var channel: MethodChannel? = null
    private var applicationContext: Context? = null
    private var textureRegistry: TextureRegistry? = null
    private val textureEntries = mutableMapOf<Long, TextureHost>()
    private val galleryExecutor =
        ThreadPoolExecutor(
            1,
            2,
            30L,
            TimeUnit.SECONDS,
            ArrayBlockingQueue(16),
            { work -> Thread(work, "tirtc-flutter-gallery-move").apply { isDaemon = true } },
            ThreadPoolExecutor.AbortPolicy(),
        )
    private val mainHandler = Handler(Looper.getMainLooper())
    private val pcmListenerInputIds = mutableSetOf<Long>()
    private val pcmMethodChannelDelivery = PcmMethodChannelDelivery(mainHandler)

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        val context = flutterPluginBinding.applicationContext
        applicationContext = context
        textureRegistry = flutterPluginBinding.textureRegistry
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "tirtc/platform")
        channel?.setMethodCallHandler(this)

        val hostAttachCode = TiRtcAndroidHostInputBridge.attachRuntimeHost(context)
        if (hostAttachCode != TIRTC_ERROR_OK) {
            TiRtcLogging.w(
                TAG,
                "[plugin_attach] failed: Android runtime host attachment failed; code=$hostAttachCode",
            )
        }
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "getCacheRootDir" -> {
                val context = applicationContext
                if (context == null) {
                    result.success(TIRTC_HOST_ERROR_CACHE_ROOT_UNAVAILABLE)
                    return
                }
                val cacheDir = ensureRuntimeRootDir(context.cacheDir)
                if (cacheDir == null) {
                    result.success(TIRTC_HOST_ERROR_FILE_OPEN_FAILED)
                    return
                }
                result.success(cacheDir.absolutePath)
            }
            "publishMediaToGallery" -> publishMediaToGallery(call, result)
            "createVideoTexture" -> createVideoTexture(result)
            "bindVideoTexture" -> bindVideoTexture(call, result)
            "unbindVideoTexture" -> unbindVideoTexture(call, result)
            "disposeVideoTexture" -> disposeVideoTexture(call, result)
            "createAudioInput" -> result.success(TiRtcAndroidHostInputBridge.createAudioInput())
            "createVideoInput" -> result.success(TiRtcAndroidHostInputBridge.createVideoInput())
            "setAudioInputOptions" -> setAudioInputOptions(call, result)
            "setAudioInputPcmCallbackEnabled" -> setAudioInputPcmCallbackEnabled(call, result)
            "submitAudioInputPcm" -> submitAudioInputPcm(call, result)
            "setVideoInputOptions" -> setVideoInputOptions(call, result)
            "startAudioInput" -> unaryInput(
                call,
                result,
                TiRtcAndroidHostInputBridge::startAudioInput,
            )
            "startVideoInput" -> unaryInput(
                call,
                result,
                TiRtcAndroidHostInputBridge::startVideoInput,
            )
            "attachAudioInput" -> attachInput(
                call,
                result,
                TiRtcAndroidHostInputBridge::attachAudioInput,
            )
            "attachVideoInput" -> attachInput(
                call,
                result,
                TiRtcAndroidHostInputBridge::attachVideoInput,
            )
            "detachAudioInput" -> detachInput(
                call,
                result,
                TiRtcAndroidHostInputBridge::detachAudioInput,
            )
            "detachVideoInput" -> detachInput(
                call,
                result,
                TiRtcAndroidHostInputBridge::detachVideoInput,
            )
            "stopAudioInput" -> stopAudioInput(call, result)
            "stopVideoInput" -> unaryInput(
                call,
                result,
                TiRtcAndroidHostInputBridge::stopVideoInput,
            )
            "bindVideoInputPreview" -> bindVideoInputPreview(call, result)
            "bindVideoInputPreviewTexture" -> bindVideoInputPreviewTexture(call, result)
            "unbindVideoInputPreviewTexture" -> unbindVideoInputPreviewTexture(call, result)
            "unbindVideoInputPreview" -> unaryInput(
                call,
                result,
                TiRtcAndroidHostInputBridge::unbindVideoInputPreview,
            )
            "getVideoInputActualConfig" -> getVideoInputActualConfig(call, result)
            "disposeAudioInput" -> disposeAudioInput(call, result)
            "disposeVideoInput" -> unaryInput(
                call,
                result,
                TiRtcAndroidHostInputBridge::destroyVideoInput,
            )
            else -> result.notImplemented()
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        pcmListenerInputIds.forEach { inputId ->
            pcmMethodChannelDelivery.disable(inputId)
            TiRtcAndroidHostInputBridge.setAudioInputPcmCapturedListener(inputId, null)
        }
        pcmListenerInputIds.clear()
        textureEntries.values.forEach { entry -> entry.dispose() }
        textureEntries.clear()
        channel?.setMethodCallHandler(null)
        channel = null
        applicationContext = null
        textureRegistry = null
    }

    private fun createVideoTexture(result: Result) {
        val registry = textureRegistry
        if (registry == null) {
            result.success(-TIRTC_HOST_ERROR_PLATFORM_INTERNAL.toLong())
            return
        }

        val entry = registry.createSurfaceTexture()
        entry.surfaceTexture().setDefaultBufferSize(1, 1)
        textureEntries[entry.id()] = TextureHost(entry)
        result.success(entry.id())
    }

    private fun publishMediaToGallery(call: MethodCall, result: Result) {
        val context = applicationContext
        val path = call.argument<String>("path")
        val mediaType = call.argument<String>("mediaType")
        val fileNameValue = call.argument<Any?>("fileName")
        val source = path?.let(::File)
        if (context == null || source == null || !source.isFile ||
            (mediaType != "video" && mediaType != "image") ||
            (fileNameValue != null && fileNameValue !is String)
        ) {
            result.success(mapOf("code" to TIRTC_ERROR_INVALID_ARGUMENT, "uri" to null))
            return
        }
        val displayName = normalizeGalleryFileName(fileNameValue as String?, mediaType == "video")
        if (displayName == null) {
            result.success(mapOf("code" to TIRTC_ERROR_INVALID_ARGUMENT, "uri" to null))
            return
        }
        if (
            Build.VERSION.SDK_INT <= Build.VERSION_CODES.P &&
            context.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED
        ) {
            result.success(mapOf("code" to TIRTC_ERROR_PERMISSION_DENIED, "uri" to null))
            return
        }
        try {
            galleryExecutor.execute {
                val resolver = context.contentResolver
                val video = mediaType == "video"
                val collection =
                    if (video) MediaStore.Video.Media.EXTERNAL_CONTENT_URI else MediaStore.Images.Media.EXTERNAL_CONTENT_URI
                val directory = if (video) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES
                val values = ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
                    put(MediaStore.MediaColumns.MIME_TYPE, if (video) "video/mp4" else "image/jpeg")
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        put(MediaStore.MediaColumns.RELATIVE_PATH, "$directory/TiRTC")
                        put(MediaStore.MediaColumns.IS_PENDING, 1)
                    } else {
                        @Suppress("DEPRECATION")
                        val targetDirectory = File(Environment.getExternalStoragePublicDirectory(directory), "TiRTC")
                        if (!targetDirectory.exists() && !targetDirectory.mkdirs()) {
                            mainHandler.post {
                                result.success(mapOf("code" to TIRTC_ERROR_FILE_WRITE_FAILED, "uri" to null))
                            }
                            return@execute
                        }
                        @Suppress("DEPRECATION")
                        put(
                            MediaStore.MediaColumns.DATA,
                            File(targetDirectory, displayName).absolutePath,
                        )
                    }
                }
                val uri = try {
                    resolver.insert(collection, values)
                } catch (_: SecurityException) {
                    mainHandler.post {
                        result.success(mapOf("code" to TIRTC_ERROR_PERMISSION_DENIED, "uri" to null))
                    }
                    return@execute
                } catch (_: Throwable) {
                    mainHandler.post {
                        result.success(mapOf("code" to TIRTC_ERROR_FILE_WRITE_FAILED, "uri" to null))
                    }
                    return@execute
                }
                var code = TIRTC_ERROR_OK
                if (uri == null) {
                    code = TIRTC_ERROR_FILE_WRITE_FAILED
                } else {
                    try {
                        resolver.openOutputStream(uri, "w").use { output ->
                            requireNotNull(output)
                            FileInputStream(source).use { input -> input.copyTo(output) }
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            val publish = ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }
                            if (resolver.update(uri, publish, null, null) != 1) {
                                throw IllegalStateException("MediaStore publish failed")
                            }
                        }
                    } catch (_: SecurityException) {
                        code = TIRTC_ERROR_PERMISSION_DENIED
                        try {
                            resolver.delete(uri, null, null)
                        } catch (_: Throwable) {
                        }
                    } catch (_: Throwable) {
                        code = TIRTC_ERROR_FILE_WRITE_FAILED
                        try {
                            resolver.delete(uri, null, null)
                        } catch (_: Throwable) {
                        }
                    }
                }
                val response = mapOf("code" to code, "uri" to if (code == 0) uri.toString() else null)
                mainHandler.post { result.success(response) }
            }
        } catch (_: RejectedExecutionException) {
            result.success(mapOf("code" to TIRTC_ERROR_RESOURCE_EXHAUSTED, "uri" to null))
        }
    }

    private fun bindVideoTexture(call: MethodCall, result: Result) {
        val textureId = call.argument<Number>("textureId")?.toLong()
        val outputHandle = call.argument<Number>("outputHandle")?.toLong()
        if (textureId == null || outputHandle == null || outputHandle == 0L) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        val host = textureEntries[textureId]
        if (host == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }

        val code = ensureNativeLoaded()
        if (code != TIRTC_ERROR_OK) {
            result.success(code)
            return
        }

        val bindCode = host.bind(outputHandle)
        result.success(bindCode)
    }

    private fun unbindVideoTexture(call: MethodCall, result: Result) {
        val textureId = call.argument<Number>("textureId")?.toLong()
        if (textureId == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }

        val code = textureEntries[textureId]?.unbind() ?: TIRTC_ERROR_OK
        result.success(code)
    }

    private fun disposeVideoTexture(call: MethodCall, result: Result) {
        val textureId = call.argument<Number>("textureId")?.toLong()
        if (textureId == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }

        val host = textureEntries[textureId]
        val code = host?.dispose() ?: TIRTC_ERROR_OK
        if (code == TIRTC_ERROR_OK) {
            textureEntries.remove(textureId)
        }
        result.success(code)
    }

    private fun setAudioInputOptions(call: MethodCall, result: Result) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        val codec = call.argument<Number>("codec")?.toInt()
        val sampleRate = call.argument<Number>("sampleRate")?.toInt()
        val channels = call.argument<Number>("channels")?.toInt()
        val aecMode = call.argument<Number>("aecMode")?.toInt()
        val agcLevel = call.argument<Number>("agcLevel")?.toInt()
        val ansLevel = call.argument<Number>("ansLevel")?.toInt()
        val mode = call.argument<Number>("mode")?.toInt()
        val captureEnabled = call.argument<Boolean>("captureEnabled")
        if (inputId == null ||
            codec == null ||
            sampleRate == null ||
            channels == null ||
            aecMode == null ||
            agcLevel == null ||
            ansLevel == null ||
            mode == null ||
            captureEnabled == null
        ) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        if (!isValidAudioInputOptions(codec, sampleRate, channels, aecMode, agcLevel, ansLevel, mode, captureEnabled)) {
            result.success(TIRTC_ERROR_INVALID_ARGUMENT)
            return
        }
        result.success(
            TiRtcAndroidHostInputBridge.setAudioInputOptions(
                inputId,
                codec,
                sampleRate,
                channels,
                aecMode,
                agcLevel,
                ansLevel,
                mode,
                captureEnabled,
            ),
        )
    }

    private fun isValidAudioInputOptions(
        codec: Int,
        sampleRate: Int,
        channels: Int,
        aecMode: Int,
        agcLevel: Int,
        ansLevel: Int,
        mode: Int,
        captureEnabled: Boolean,
    ): Boolean {
        return (codec == 1 || codec == 2 || codec == 3 || codec == 4 || codec == 5) &&
            (sampleRate == 8000 || sampleRate == 16000) &&
            channels == 1 &&
            (codec != 5 || sampleRate == 8000) &&
            (aecMode == 0 || aecMode == 1) &&
            agcLevel in 0..3 &&
            ansLevel in 0..3 &&
            mode in 0..1 &&
            (mode != 0 || captureEnabled)
    }

    private fun setAudioInputPcmCallbackEnabled(call: MethodCall, result: Result) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        val enabled = call.argument<Boolean>("enabled")
        if (inputId == null || enabled == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        var resumeDelivery = pcmListenerInputIds.contains(inputId)
        // The native barrier can wait for a callback that is awaiting this thread.
        // Close admission before draining so a new delivery cannot replace the old one.
        pcmMethodChannelDelivery.disable(inputId)
        val code = try {
            val callbackCode = TiRtcAndroidHostInputBridge.setAudioInputPcmCapturedListener(
                inputId,
                if (enabled) {
                    { pcm ->
                        val owned = pcm.copyOf()
                        pcmMethodChannelDelivery.deliver(inputId) { deliveryResult ->
                            val currentChannel = channel
                            if (pcmListenerInputIds.contains(inputId) && currentChannel != null) {
                                currentChannel.invokeMethod(
                                    "audioInputPcmCaptured",
                                    mapOf("inputId" to inputId, "pcm" to owned),
                                    deliveryResult,
                                )
                            } else {
                                deliveryResult.success(null)
                            }
                        }
                    }
                } else {
                    null
                },
            )
            if (callbackCode == TIRTC_ERROR_OK) {
                resumeDelivery = enabled
                if (enabled) pcmListenerInputIds.add(inputId) else pcmListenerInputIds.remove(inputId)
            }
            callbackCode
        } finally {
            if (resumeDelivery) pcmMethodChannelDelivery.enable(inputId)
        }
        result.success(code)
    }

    private fun submitAudioInputPcm(call: MethodCall, result: Result) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        val pcm = call.argument<ByteArray>("pcm")
        if (inputId == null || pcm == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        result.success(TiRtcAndroidHostInputBridge.submitAudioInputPcm(inputId, pcm.copyOf()))
    }

    private fun disposeAudioInput(call: MethodCall, result: Result) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        if (inputId == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        pcmMethodChannelDelivery.disable(inputId)
        TiRtcAndroidHostInputBridge.setAudioInputPcmCapturedListener(inputId, null)
        pcmListenerInputIds.remove(inputId)
        result.success(TiRtcAndroidHostInputBridge.destroyAudioInput(inputId))
    }

    private fun stopAudioInput(call: MethodCall, result: Result) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        if (inputId == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        val resumeDelivery = pcmListenerInputIds.contains(inputId)
        pcmMethodChannelDelivery.disable(inputId)
        val code = try {
            TiRtcAndroidHostInputBridge.stopAudioInput(inputId)
        } finally {
            if (resumeDelivery) pcmMethodChannelDelivery.enable(inputId)
        }
        result.success(code)
    }

    private fun setVideoInputOptions(call: MethodCall, result: Result) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        val codec = call.argument<Number>("codec")?.toInt()
        val width = call.argument<Number>("width")?.toInt()
        val height = call.argument<Number>("height")?.toInt()
        val frameRate = call.argument<Number>("frameRate")?.toInt()
        val bitrateKbps = call.argument<Number>("bitrateKbps")?.toInt()
        val cameraFacing = call.argument<Number>("cameraFacing")?.toInt()
        if (inputId == null ||
            codec == null ||
            width == null ||
            height == null ||
            frameRate == null ||
            bitrateKbps == null ||
            cameraFacing == null
        ) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        result.success(
            TiRtcAndroidHostInputBridge.setVideoInputOptions(
                inputId,
                codec,
                width,
                height,
                frameRate,
                bitrateKbps,
                cameraFacing,
            ),
        )
    }

    private fun unaryInput(call: MethodCall, result: Result, action: (Long) -> Int) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        if (inputId == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        result.success(action(inputId))
    }

    private fun attachInput(call: MethodCall, result: Result, action: (Long, Long, Int) -> Int) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        val nativeConnHandle = call.argument<Number>("nativeConnHandle")?.toLong()
        val streamId = call.argument<Number>("streamId")?.toInt() ?: 0
        if (inputId == null || nativeConnHandle == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        result.success(action(inputId, nativeConnHandle, streamId))
    }

    private fun detachInput(call: MethodCall, result: Result, action: (Long, Long) -> Int) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        val nativeConnHandle = call.argument<Number>("nativeConnHandle")?.toLong()
        if (inputId == null || nativeConnHandle == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        result.success(action(inputId, nativeConnHandle))
    }

    private fun bindVideoInputPreview(call: MethodCall, result: Result) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        val nativeVideoOutputHandle = call.argument<Number>("nativeVideoOutputHandle")?.toLong()
        if (inputId == null || nativeVideoOutputHandle == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        result.success(
            TiRtcAndroidHostInputBridge.bindVideoInputPreview(inputId, nativeVideoOutputHandle),
        )
    }

    private fun bindVideoInputPreviewTexture(call: MethodCall, result: Result) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        val textureId = call.argument<Number>("textureId")?.toLong()
        if (inputId == null || textureId == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        val host = textureEntries[textureId]
        if (host == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        val code = ensureNativeLoaded()
        if (code != TIRTC_ERROR_OK) {
            result.success(code)
            return
        }
        val previewConfig = TiRtcAndroidHostInputBridge.getVideoInputPreviewSurfaceConfig(inputId)
        if (previewConfig == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        result.success(host.bindInputPreview(inputId, previewConfig.width, previewConfig.height))
    }

    private fun unbindVideoInputPreviewTexture(call: MethodCall, result: Result) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        val textureId = call.argument<Number>("textureId")?.toLong()
        if (inputId == null) {
            result.success(TIRTC_HOST_ERROR_PLATFORM_INTERNAL)
            return
        }
        val host = if (textureId == null) null else textureEntries[textureId]
        result.success(
            host?.unbindInputPreview(inputId)
                ?: TextureHost.unbindPlatformEncodedPreviewSurface(inputId),
        )
    }

    private fun getVideoInputActualConfig(call: MethodCall, result: Result) {
        val inputId = call.argument<Number>("inputId")?.toLong()
        if (inputId == null) {
            result.success(mapOf("code" to TIRTC_HOST_ERROR_PLATFORM_INTERNAL))
            return
        }
        val config = TiRtcAndroidHostInputBridge.getVideoInputActualConfig(inputId)
        if (config == null) {
            result.success(mapOf("code" to TIRTC_HOST_ERROR_PLATFORM_INTERNAL))
            return
        }
        result.success(
            mapOf(
                "code" to TIRTC_ERROR_OK,
                "width" to config.width,
                "height" to config.height,
                "fps" to config.fps,
            ),
        )
    }

    private fun ensureRuntimeRootDir(baseDir: File): File? {
        val directory = File(baseDir, "tirtc")
        if ((!directory.exists() && !directory.mkdirs()) || !directory.isAbsolute || !directory.isDirectory) {
            return null
        }
        return try {
            val probe = File.createTempFile(".tirtc-write-probe-", ".tmp", directory)
            if (!probe.delete()) {
                probe.deleteOnExit()
            }
            directory
        } catch (_: Exception) {
            null
        }
    }

    private class PcmMethodChannelDelivery(
        private val handler: Handler,
    ) {
        private class Pending(
            val generation: Long,
            val completed: CountDownLatch = CountDownLatch(1),
        ) {
            var runnable: Runnable? = null
        }

        private val lock = Any()
        private val enabledInputIds = mutableSetOf<Long>()
        private val generations = mutableMapOf<Long, Long>()
        private val pendingByInputId = mutableMapOf<Long, Pending>()

        fun enable(inputId: Long) {
            cancel(inputId, disable = false)
            synchronized(lock) {
                enabledInputIds.add(inputId)
            }
        }

        fun disable(inputId: Long) {
            cancel(inputId, disable = true)
        }

        fun deliver(inputId: Long, invoke: (Result) -> Unit) {
            val onHandlerThread = Looper.myLooper() == handler.looper
            val pending =
                synchronized(lock) {
                    if (!enabledInputIds.contains(inputId) || pendingByInputId.containsKey(inputId)) {
                        return
                    }
                    Pending(generations[inputId] ?: 0L).also { pendingByInputId[inputId] = it }
                }
            val runnable =
                Runnable {
                    val shouldInvoke =
                        synchronized(lock) {
                            val current = pendingByInputId[inputId]
                            val currentGeneration = generations[inputId] ?: 0L
                            current === pending &&
                                currentGeneration == pending.generation &&
                                enabledInputIds.contains(inputId)
                        }
                    if (!shouldInvoke) {
                        completeSpecific(inputId, pending)
                        return@Runnable
                    }
                    try {
                        invoke(
                            object : Result {
                                override fun success(result: Any?) = completeSpecific(inputId, pending)

                                override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) =
                                    completeSpecific(inputId, pending)

                                override fun notImplemented() = completeSpecific(inputId, pending)
                            },
                        )
                    } catch (_: Throwable) {
                        completeSpecific(inputId, pending)
                    }
                }
            pending.runnable = runnable
            if (onHandlerThread) {
                runnable.run()
                return
            }
            if (!handler.post(runnable)) {
                synchronized(lock) {
                    if (pendingByInputId[inputId] === pending) pendingByInputId.remove(inputId)
                }
                pending.completed.countDown()
                return
            }
            try {
                pending.completed.await()
            } catch (_: InterruptedException) {
                cancelSpecific(inputId, pending)
                Thread.currentThread().interrupt()
            }
        }

        private fun cancel(inputId: Long, disable: Boolean) {
            val pending =
                synchronized(lock) {
                    generations[inputId] = (generations[inputId] ?: 0L) + 1L
                    if (disable) enabledInputIds.remove(inputId)
                    pendingByInputId.remove(inputId)
                }
            if (pending != null) {
                pending.runnable?.let { handler.removeCallbacks(it) }
                pending.completed.countDown()
            }
        }

        private fun cancelSpecific(inputId: Long, pending: Pending) {
            synchronized(lock) {
                if (pendingByInputId[inputId] === pending) pendingByInputId.remove(inputId)
            }
            pending.runnable?.let { handler.removeCallbacks(it) }
            pending.completed.countDown()
        }

        private fun completeSpecific(inputId: Long, pending: Pending) {
            synchronized(lock) {
                if (pendingByInputId[inputId] === pending) pendingByInputId.remove(inputId)
            }
            pending.completed.countDown()
        }
    }

    @VisibleForTesting
    internal fun ensureNativeLoaded(): Int {
        return NativeBridge.ensureLoaded()
    }

    @VisibleForTesting
    internal class TextureHost(
        private val entry: TextureRegistry.SurfaceTextureEntry,
    ) {
        private var boundOutputHandle: Long? = null
        private var boundPreviewInputId: Long? = null
        private var previewSurface: Surface? = null
        private var previewWidth: Int = 0
        private var previewHeight: Int = 0

        fun bind(outputHandle: Long): Int {
            if (boundOutputHandle == outputHandle) {
                return TIRTC_ERROR_OK
            }
            if (boundPreviewInputId != null) {
                val unbindInputCode = unbindInputPreview()
                if (unbindInputCode != TIRTC_ERROR_OK) {
                    return unbindInputCode
                }
            }
            if (boundOutputHandle != null) {
                val unbindCode = unbind()
                if (unbindCode != TIRTC_ERROR_OK) {
                    return unbindCode
                }
            }
            val surface = Surface(entry.surfaceTexture())
            val code = try {
                TiRtcAndroidHostInputBridge.attachTextureView(outputHandle, surface)
            } finally {
                surface.release()
            }
            if (code == TIRTC_ERROR_OK) {
                boundOutputHandle = outputHandle
            }
            return code
        }

        fun bindInputPreview(
            inputId: Long,
            width: Int,
            height: Int,
        ): Int {
            val bufferWidth = width.coerceAtLeast(1)
            val bufferHeight = height.coerceAtLeast(1)
            if (boundPreviewInputId == inputId && previewWidth == bufferWidth && previewHeight == bufferHeight) {
                return TIRTC_ERROR_OK
            }
            if (boundOutputHandle != null) {
                val unbindOutputCode = unbind()
                if (unbindOutputCode != TIRTC_ERROR_OK) {
                    return unbindOutputCode
                }
            }
            if (boundPreviewInputId != null) {
                val unbindInputCode = unbindInputPreview()
                if (unbindInputCode != TIRTC_ERROR_OK) {
                    return unbindInputCode
                }
            }
            entry.surfaceTexture().setDefaultBufferSize(bufferWidth, bufferHeight)
            val surface =
                previewSurface ?: Surface(entry.surfaceTexture()).also {
                    previewSurface = it
                }
            val code = bindPlatformEncodedPreviewSurface(inputId, surface)
            if (code == TIRTC_ERROR_OK) {
                boundPreviewInputId = inputId
                previewWidth = bufferWidth
                previewHeight = bufferHeight
            }
            return code
        }

        fun unbindInputPreview(inputId: Long? = null): Int {
            val boundInputId = boundPreviewInputId ?: return TIRTC_ERROR_OK
            if (inputId != null && inputId != boundInputId) {
                return TIRTC_ERROR_OK
            }
            val code = unbindPlatformEncodedPreviewSurface(boundInputId)
            if (code == TIRTC_ERROR_OK) {
                boundPreviewInputId = null
                previewWidth = 0
                previewHeight = 0
                previewSurface?.release()
                previewSurface = null
            }
            return code
        }

        fun unbind(): Int {
            val outputHandle = boundOutputHandle ?: return TIRTC_ERROR_OK
            val code = TiRtcAndroidHostInputBridge.detachView(outputHandle)
            if (code == TIRTC_ERROR_OK) {
                boundOutputHandle = null
                return TIRTC_ERROR_OK
            }
            return code
        }

        fun dispose(): Int {
            val outputCode = unbind()
            if (outputCode != TIRTC_ERROR_OK) {
                return outputCode
            }
            val previewCode = unbindInputPreview()
            if (previewCode != TIRTC_ERROR_OK) {
                return previewCode
            }
            entry.release()
            return TIRTC_ERROR_OK
        }

        companion object {
            fun bindPlatformEncodedPreviewSurface(
                inputId: Long,
                surface: Surface,
            ): Int = setPlatformEncodedPreviewSurface(inputId, surface)

            fun unbindPlatformEncodedPreviewSurface(inputId: Long): Int =
                setPlatformEncodedPreviewSurface(inputId, null)

            private fun setPlatformEncodedPreviewSurface(
                inputId: Long,
                surface: Surface?,
            ): Int {
                return if (surface == null) {
                    TiRtcAndroidHostInputBridge.unbindVideoInputPreviewSurface(inputId)
                } else {
                    TiRtcAndroidHostInputBridge.bindVideoInputPreviewSurface(inputId, surface)
                }
            }
        }
    }
}
