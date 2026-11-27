package com.example.stone_paper

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Matrix
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.framework.image.MPImage
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Phase 15 — Native Android MediaPipe Tasks Vision Bridge.
 *
 * Connects Flutter camera image streams to Google MediaPipe Hand Landmarker.
 * Ingests YUV420 frame data, converts to upright Bitmap/MPImage, executes
 * on-device hand detection, and returns the 21 normalized landmarks,
 * world landmarks, and handedness metadata to Flutter.
 *
 * Improvements in Runtime Debugging:
 *   • Fixed premature Bitmap recycling bug in async LIVE_STREAM mode.
 *   • Added a 350ms watchdog to guarantee MethodChannel never deadlocks.
 *   • Optimized YUV420-to-ARGB with fast integer fixed-point conversion.
 *   • Added periodic diagnostic logging (FPS, inference count, detection rate).
 *   • Strictly monotonic timestamp enforcement for LIVE_STREAM stability.
 */
class MediaPipeBridge(
    private val context: Context,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler {

    companion object {
        private const val TAG = "MediaPipeBridge"
        private const val CHANNEL_NAME = "com.example.stone_paper/mediapipe"
        private const val DEFAULT_MODEL_ASSET = "assets/models/hand_landmarker.task"
        private const val WATCHDOG_TIMEOUT_MS = 1200L
    }

    // Keep the original Activity context for HandLandmarker.createFromOptions().
    // Some Android OEMs / versions throw "Context not associated with a display" when
    // applicationContext is used for MediaPipe init (it has no WindowManager display).
    // We use applicationContext only for asset loading, where it is safe.
    private val appContext: Context = context.applicationContext
    // Activity context — used only during HandLandmarker.createFromOptions() to avoid
    // the "Context not associated with a display" RuntimeException on physical devices.
    private val activityContext: Context = context
    private val channel = MethodChannel(messenger, CHANNEL_NAME)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val backgroundExecutor: ExecutorService = Executors.newSingleThreadExecutor()

    private var handLandmarker: HandLandmarker? = null
    private var isInitialized = false
    private var runningMode = RunningMode.LIVE_STREAM

    // Frame tracking for LIVE_STREAM strictly monotonic timestamps
    private var lastTimestampMs = 0L

    // Pending result for asynchronous LIVE_STREAM dispatch
    @Volatile
    private var pendingResult: MethodChannel.Result? = null
    private var watchdogRunnable: Runnable? = null

    // Double-buffered bitmap reference to safely recycle only after inference completes
    private var currentInferenceBitmap: Bitmap? = null
    private var previousInferenceBitmap: Bitmap? = null

    // Latency tracking breakdown
    private var lastConversionTimeMs = 0L
    private var lastInferenceDurationMs = 0L

    // Diagnostics & metrics
    private var totalFramesReceived = 0L
    private var handDetectedFrames = 0L
    private var noHandFrames = 0L
    private var droppedFrames = 0L
    private var lastDiagnosticLogTime = 0L
    private var lastInferenceStartTime = 0L
    private var totalInferenceTimeMs = 0L
    private var loggedFirstFrameGeometry = false

    init {
        channel.setMethodCallHandler(this)
        Log.i(TAG, "MediaPipeBridge created and channel registered.")
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "init" -> handleInit(call, result)
            "processFrame" -> handleProcessFrame(call, result)
            "close" -> handleClose(result)
            "isReady" -> result.success(isInitialized && handLandmarker != null)
            else -> result.notImplemented()
        }
    }

    // ── Initialization ──────────────────────────────────────────────────────────

    private fun handleInit(call: MethodCall, result: MethodChannel.Result) {
        backgroundExecutor.execute {
            try {
                closeInternal()

                val modelAsset = call.argument<String>("modelAsset") ?: DEFAULT_MODEL_ASSET
                val numHands = call.argument<Int>("numHands") ?: 1
                val minDetectionConfidence = (call.argument<Double>("minDetectionConfidence") ?: 0.5).toFloat()
                val minTrackingConfidence = (call.argument<Double>("minTrackingConfidence") ?: 0.5).toFloat()
                val minPresenceConfidence = (call.argument<Double>("minPresenceConfidence") ?: 0.5).toFloat()
                val modeStr = call.argument<String>("runningMode") ?: "LIVE_STREAM"

                runningMode = if (modeStr == "IMAGE") RunningMode.IMAGE else RunningMode.LIVE_STREAM

                // Resolve Flutter asset path inside APK
                val loader = FlutterInjector.instance().flutterLoader()
                val assetLookupKey = loader.getLookupKeyForAsset(modelAsset)

                Log.i(TAG, "Initializing MediaPipe with model asset: $assetLookupKey, mode: $runningMode")

                val baseOptions = BaseOptions.builder()
                    .setModelAssetPath(assetLookupKey)
                    .build()

                val optionsBuilder = HandLandmarker.HandLandmarkerOptions.builder()
                    .setBaseOptions(baseOptions)
                    .setRunningMode(runningMode)
                    .setNumHands(numHands)
                    .setMinHandDetectionConfidence(minDetectionConfidence)
                    .setMinTrackingConfidence(minTrackingConfidence)
                    .setMinHandPresenceConfidence(minPresenceConfidence)

                if (runningMode == RunningMode.LIVE_STREAM) {
                    optionsBuilder.setResultListener { landmarkerResult, mpImage ->
                        onLiveStreamResult(landmarkerResult, mpImage)
                    }
                    optionsBuilder.setErrorListener { error ->
                        onLiveStreamError(error)
                    }
                }

                handLandmarker = HandLandmarker.createFromOptions(activityContext, optionsBuilder.build())
                isInitialized = true
                lastTimestampMs = 0L
                lastDiagnosticLogTime = SystemClock.uptimeMillis()

                Log.i(TAG, "MediaPipe HandLandmarker successfully initialized in $runningMode mode.")

                mainHandler.post {
                    result.success(true)
                }
            } catch (e: Throwable) {
                Log.e(TAG, "Failed to initialize MediaPipe HandLandmarker", e)
                isInitialized = false
                mainHandler.post {
                    result.error(
                        "INIT_FAILED",
                        "MediaPipe init error (${e.javaClass.simpleName}): ${e.message}",
                        null
                    )
                }
            }
        }
    }

    // ── Live Stream Callbacks ───────────────────────────────────────────────────

    private fun onLiveStreamResult(landmarkerResult: HandLandmarkerResult, inputImage: MPImage) {
        val latencyMs = SystemClock.uptimeMillis() - lastInferenceStartTime
        lastInferenceDurationMs = latencyMs
        totalInferenceTimeMs += latencyMs

        val serialized = serializeLandmarkResult(landmarkerResult)

        mainHandler.post {
            cancelWatchdog()
            val pending = pendingResult
            pendingResult = null
            pending?.success(serialized)
        }
    }

    private fun onLiveStreamError(error: RuntimeException) {
        Log.e(TAG, "MediaPipe LIVE_STREAM error: ${error.message}", error)
        mainHandler.post {
            cancelWatchdog()
            val pending = pendingResult
            pendingResult = null
            pending?.error("INFERENCE_ERROR", error.message, null)
        }
    }

    private fun cancelWatchdog() {
        watchdogRunnable?.let { mainHandler.removeCallbacks(it) }
        watchdogRunnable = null
    }

    // ── Frame Processing ────────────────────────────────────────────────────────

    private fun handleProcessFrame(call: MethodCall, result: MethodChannel.Result) {
        if (!isInitialized || handLandmarker == null) {
            result.error("NOT_INITIALIZED", "MediaPipe HandLandmarker is not initialized", null)
            return
        }

        // Single-flight lock in LIVE_STREAM: drop frame if previous is still waiting
        if (runningMode == RunningMode.LIVE_STREAM && pendingResult != null) {
            droppedFrames++
            result.success(emptyResultMap("FRAME_DROPPED_BUSY"))
            return
        }

        val yPlane = call.argument<ByteArray>("yPlane")
        val uPlane = call.argument<ByteArray>("uPlane")
        val vPlane = call.argument<ByteArray>("vPlane")
        val width = call.argument<Int>("width") ?: 0
        val height = call.argument<Int>("height") ?: 0
        val yRowStride = call.argument<Int>("yRowStride") ?: width
        val uRowStride = call.argument<Int>("uRowStride") ?: call.argument<Int>("uvRowStride") ?: width
        val vRowStride = call.argument<Int>("vRowStride") ?: call.argument<Int>("uvRowStride") ?: width
        val uPixelStride = call.argument<Int>("uPixelStride") ?: call.argument<Int>("uvPixelStride") ?: 1
        val vPixelStride = call.argument<Int>("vPixelStride") ?: call.argument<Int>("uvPixelStride") ?: 1
        val rotation = call.argument<Int>("rotation") ?: 0
        val isFrontCamera = call.argument<Boolean>("isFrontCamera") ?: true

        if (yPlane == null || uPlane == null || vPlane == null || width <= 0 || height <= 0) {
            result.error("INVALID_ARGS", "Missing or invalid camera frame plane buffers", null)
            return
        }

        totalFramesReceived++

        if (runningMode == RunningMode.LIVE_STREAM) {
            // Cancel previous watchdog if any
            cancelWatchdog()

            pendingResult = result

            // Watchdog: If MediaPipe doesn't trigger resultListener within WATCHDOG_TIMEOUT_MS,
            // return empty result so Flutter pipeline never deadlocks.
            val watchdog = Runnable {
                if (pendingResult == result) {
                    Log.w(TAG, "MediaPipe LIVE_STREAM watchdog timeout ($WATCHDOG_TIMEOUT_MS ms) — returning empty result.")
                    pendingResult = null
                    result.success(emptyResultMap("TIMEOUT"))
                }
            }
            watchdogRunnable = watchdog
            mainHandler.postDelayed(watchdog, WATCHDOG_TIMEOUT_MS)
        }

        backgroundExecutor.execute {
            try {
                lastInferenceStartTime = SystemClock.uptimeMillis()

                // Safe Bitmap recycling: recycle the bitmap from 2 frames ago.
                // The current bitmap is being read by MediaPipe right now, so do NOT recycle it!
                try {
                    previousInferenceBitmap?.recycle()
                } catch (_: Exception) {}
                previousInferenceBitmap = currentInferenceBitmap

                // 1. Convert YUV420 to ARGB Bitmap and apply upright rotation
                val convStart = SystemClock.uptimeMillis()
                val bitmap = yuv420ToBitmap(
                    yPlane = yPlane,
                    uPlane = uPlane,
                    vPlane = vPlane,
                    width = width,
                    height = height,
                    yRowStride = yRowStride,
                    uRowStride = uRowStride,
                    vRowStride = vRowStride,
                    uPixelStride = uPixelStride,
                    vPixelStride = vPixelStride,
                    rotation = rotation,
                    isFrontCamera = isFrontCamera
                )
                lastConversionTimeMs = SystemClock.uptimeMillis() - convStart
                currentInferenceBitmap = bitmap

                // 2. Wrap into MediaPipe MPImage
                val mpImage = BitmapImageBuilder(bitmap).build()

                if (runningMode == RunningMode.LIVE_STREAM) {
                    // Strictly monotonically increasing timestamp
                    var timestamp = SystemClock.uptimeMillis()
                    if (timestamp <= lastTimestampMs) {
                        timestamp = lastTimestampMs + 1L
                    }
                    lastTimestampMs = timestamp

                    handLandmarker?.detectAsync(mpImage, timestamp)
                    // Result delivered via onLiveStreamResult -> pendingResult.success()
                } else {
                    // IMAGE running mode: synchronous detection
                    val detectionResult = handLandmarker?.detect(mpImage)
                    val response = if (detectionResult != null) {
                        serializeLandmarkResult(detectionResult)
                    } else {
                        emptyResultMap()
                    }
                    mainHandler.post {
                        result.success(response)
                    }
                }
            } catch (e: Throwable) {
                Log.e(TAG, "Frame processing error", e)
                mainHandler.post {
                    cancelWatchdog()
                    if (runningMode == RunningMode.LIVE_STREAM) {
                        val pending = pendingResult
                        pendingResult = null
                        pending?.error("PROCESS_FAILED", e.message, null)
                    } else {
                        result.error("PROCESS_FAILED", e.message, null)
                    }
                }
            }
            // NOTE: Do NOT call bitmap.recycle() here! MediaPipe detectAsync reads it asynchronously.
        }
    }

    // ── Optimized YUV420 to Upright ARGB Bitmap Converter ───────────────────────

    private fun yuv420ToBitmap(
        yPlane: ByteArray,
        uPlane: ByteArray,
        vPlane: ByteArray,
        width: Int,
        height: Int,
        yRowStride: Int,
        uRowStride: Int,
        vRowStride: Int,
        uPixelStride: Int,
        vPixelStride: Int,
        rotation: Int,
        isFrontCamera: Boolean
    ): Bitmap {
        val pixels = IntArray(width * height)
        var pixelIndex = 0

        val ySize = yPlane.size
        val uSize = uPlane.size
        val vSize = vPlane.size

        // Fast integer fixed-point conversion (BT.601 standard) supporting independent U/V strides
        for (j in 0 until height) {
            val yRowStart = j * yRowStride
            val uvRow = j shr 1
            val uRowStart = uvRow * uRowStride
            val vRowStart = uvRow * vRowStride

            for (i in 0 until width) {
                val yIdx = yRowStart + i
                val yValue = if (yIdx < ySize) (yPlane[yIdx].toInt() and 0xFF) else 0

                val uvCol = i shr 1
                val uOffset = uRowStart + uvCol * uPixelStride
                val vOffset = vRowStart + uvCol * vPixelStride
                val uValue = if (uOffset < uSize) (uPlane[uOffset].toInt() and 0xFF) - 128 else 0
                val vValue = if (vOffset < vSize) (vPlane[vOffset].toInt() and 0xFF) - 128 else 0

                // R = Y + 1.370705 * V  ->  Y + (351 * V) / 256
                // G = Y - 0.337633 * U - 0.698001 * V  ->  Y - (86 * U + 179 * V) / 256
                // B = Y + 1.732446 * U  ->  Y + (443 * U) / 256
                val r = (yValue + ((351 * vValue) shr 8)).coerceIn(0, 255)
                val g = (yValue - ((86 * uValue + 179 * vValue) shr 8)).coerceIn(0, 255)
                val b = (yValue + ((443 * uValue) shr 8)).coerceIn(0, 255)

                pixels[pixelIndex++] = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
            }
        }

        val baseBitmap = Bitmap.createBitmap(pixels, width, height, Bitmap.Config.ARGB_8888)

        // Dynamic upright rotation calculation matching AndroidX CameraOrientationUtil:
        // Accounts for:
        // 1. Camera sensor orientation (typically 270 for front, 90 for rear on phones).
        // 2. Display rotation relative to natural portrait orientation.
        // Note: Raw ImageAnalysis/CameraImage frames are NOT mirrored; HandLandmarksPainter handles selfie mirror.
        val displayRotation = getDisplayRotation()
        val deviceDegrees = when (displayRotation) {
            android.view.Surface.ROTATION_0 -> 0
            android.view.Surface.ROTATION_90 -> 90
            android.view.Surface.ROTATION_180 -> 180
            android.view.Surface.ROTATION_270 -> 270
            else -> 0
        }

        val uprightAngle = if (isFrontCamera) {
            (rotation + deviceDegrees) % 360
        } else {
            (rotation - deviceDegrees + 360) % 360
        }

        val finalBitmap = if (uprightAngle != 0) {
            val matrix = Matrix()
            matrix.postRotate(uprightAngle.toFloat())
            val rotated = Bitmap.createBitmap(baseBitmap, 0, 0, width, height, matrix, true)
            if (rotated != baseBitmap) {
                baseBitmap.recycle()
            }
            rotated
        } else {
            baseBitmap
        }

        if (!loggedFirstFrameGeometry) {
            loggedFirstFrameGeometry = true
            Log.i(
                TAG,
                "First frame converted: raw=${width}x$height -> upright=${finalBitmap.width}x${finalBitmap.height}, " +
                "sensorRot=$rotation, deviceDeg=$deviceDegrees, uprightAngle=$uprightAngle, isFrontCamera=$isFrontCamera"
            )
        }

        // Processing is strictly in-memory. No camera frames are saved to disk or cache.
        return finalBitmap
    }

    /**
     * Resolves the current Android display rotation safely across visual Activity contexts
     * and non-visual fallback contexts without throwing UnsupportedOperationException on API 30+.
     */
    private fun getDisplayRotation(): Int {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.R) {
            try {
                context.display?.let { return it.rotation }
            } catch (_: UnsupportedOperationException) {
                // Non-visual Context (e.g., applicationContext) is not associated with a Display.
            }
            val displayManager = appContext.getSystemService(Context.DISPLAY_SERVICE)
                as? android.hardware.display.DisplayManager
            return displayManager?.getDisplay(android.view.Display.DEFAULT_DISPLAY)?.rotation
                ?: android.view.Surface.ROTATION_0
        }

        @Suppress("DEPRECATION")
        val windowManager = appContext.getSystemService(Context.WINDOW_SERVICE)
            as? android.view.WindowManager
        @Suppress("DEPRECATION")
        return windowManager?.defaultDisplay?.rotation ?: android.view.Surface.ROTATION_0
    }

    // ── Landmark Serialization & Diagnostics ────────────────────────────────────

    private fun serializeLandmarkResult(result: HandLandmarkerResult): Map<String, Any?> {
        val allLandmarks = result.landmarks()
        if (allLandmarks.isEmpty()) {
            noHandFrames++
            logPeriodicDiagnostics(hasHand = false)
            return emptyResultMap()
        }

        handDetectedFrames++

        // Primary hand (index 0)
        val handLandmarks = allLandmarks[0]
        val landmarkList = ArrayList<Map<String, Double>>(handLandmarks.size)
        for (lm in handLandmarks) {
            landmarkList.add(
                mapOf(
                    "x" to lm.x().toDouble(),
                    "y" to lm.y().toDouble(),
                    "z" to lm.z().toDouble()
                )
            )
        }

        // World landmarks if available
        val allWorldLandmarks = result.worldLandmarks()
        val worldLandmarkList = ArrayList<Map<String, Double>>()
        if (allWorldLandmarks.isNotEmpty() && allWorldLandmarks[0].isNotEmpty()) {
            for (wlm in allWorldLandmarks[0]) {
                worldLandmarkList.add(
                    mapOf(
                        "x" to wlm.x().toDouble(),
                        "y" to wlm.y().toDouble(),
                        "z" to wlm.z().toDouble()
                    )
                )
            }
        }

        // Handedness if available
        var handednessName: String? = null
        var confidenceScore = 0.0
        val handednesses = result.handednesses()
        if (handednesses.isNotEmpty() && handednesses[0].isNotEmpty()) {
            val category = handednesses[0][0]
            handednessName = category.categoryName() // "Left" or "Right"
            confidenceScore = category.score().toDouble()
        }

        logPeriodicDiagnostics(hasHand = true, confidence = confidenceScore)

        return mapOf(
            "hasHand" to true,
            "landmarks" to landmarkList,
            "worldLandmarks" to worldLandmarkList,
            "handedness" to handednessName,
            "confidence" to confidenceScore,
            "conversionMs" to lastConversionTimeMs,
            "inferenceMs" to lastInferenceDurationMs,
            "totalLatencyMs" to (lastConversionTimeMs + lastInferenceDurationMs),
            "timestampMs" to System.currentTimeMillis()
        )
    }

    private fun logPeriodicDiagnostics(hasHand: Boolean, confidence: Double = 0.0) {
        val now = SystemClock.uptimeMillis()
        if (now - lastDiagnosticLogTime >= 2000L) {
            val elapsedSec = (now - lastDiagnosticLogTime) / 1000.0
            val fps = if (elapsedSec > 0) totalFramesReceived / elapsedSec else 0.0
            val avgLatency = if (totalFramesReceived > 0) totalInferenceTimeMs / totalFramesReceived else 0L

            Log.i(
                TAG,
                "[Native Diagnostics] Received: $totalFramesReceived (${String.format("%.1f", fps)} FPS) | " +
                "Dropped: $droppedFrames | Detected: $handDetectedFrames | No Hand: $noHandFrames | " +
                "Conv: ${lastConversionTimeMs}ms | Infer: ${lastInferenceDurationMs}ms | Latency: ${avgLatency}ms | " +
                "Latest: ${if (hasHand) "HAND (conf: ${String.format("%.2f", confidence)})" else "NO HAND"}"
            )

            lastDiagnosticLogTime = now
            totalFramesReceived = 0L
            droppedFrames = 0L
            totalInferenceTimeMs = 0L
        }
    }

    private fun emptyResultMap(statusNote: String? = null): Map<String, Any?> {
        return mapOf(
            "hasHand" to false,
            "landmarks" to emptyList<Map<String, Any>>(),
            "worldLandmarks" to emptyList<Map<String, Any>>(),
            "handedness" to null,
            "confidence" to 0.0,
            "timestampMs" to System.currentTimeMillis(),
            "statusNote" to statusNote
        )
    }

    // ── Disposal ─────────────────────────────────────────────────────────────────

    private fun handleClose(result: MethodChannel.Result) {
        backgroundExecutor.execute {
            closeInternal()
            mainHandler.post {
                result.success(true)
            }
        }
    }

    private fun closeInternal() {
        try {
            isInitialized = false
            loggedFirstFrameGeometry = false
            cancelWatchdog()
            pendingResult = null

            try {
                currentInferenceBitmap?.recycle()
                currentInferenceBitmap = null
                previousInferenceBitmap?.recycle()
                previousInferenceBitmap = null
            } catch (_: Exception) {}

            handLandmarker?.close()
            handLandmarker = null
            Log.i(TAG, "MediaPipe HandLandmarker closed and resources released.")
        } catch (e: Exception) {
            Log.w(TAG, "Error closing HandLandmarker", e)
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        closeInternal()
        backgroundExecutor.shutdown()
    }
}
