package com.nosmai.moderationreactnative

import android.content.Context
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import com.nosmai.detection.NosmaiListener
import com.nosmai.detection.NosmaiResult
import com.nosmai.detection.NosmaiSDK
import java.util.concurrent.Executors

// Drives CameraX, feeds frames to the SDK, and delivers per-frame results.
// Mirrors the Flutter NosmaiLiveCamera. Single active session at a time.
object NosmaiLiveCamera {
  private val analysisExecutor = Executors.newSingleThreadExecutor()
  private var provider: ProcessCameraProvider? = null
  private var started = false
  private var generation = 0L

  @Synchronized
  fun start(
    context: Context,
    owner: LifecycleOwner,
    preview: PreviewView,
    lensFacing: Int,
    onResult: (NosmaiResult) -> Unit,
  ) {
    stopLocked()
    val startGeneration = ++generation
    val future = ProcessCameraProvider.getInstance(context)
    future.addListener({
      synchronized(this) {
        if (startGeneration != generation) return@synchronized
        try {
          val cp = future.get()
          provider = cp

          val previewUseCase = Preview.Builder().build().also {
            it.surfaceProvider = preview.surfaceProvider
          }
          val analysis = ImageAnalysis.Builder()
            .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
            .setOutputImageRotationEnabled(true)
            .build()
          analysis.setAnalyzer(analysisExecutor) { proxy -> NosmaiSDK.pushFrame(proxy) }

          val selector = CameraSelector.Builder().requireLensFacing(lensFacing).build()
          cp.unbindAll()
          cp.bindToLifecycle(owner, selector, previewUseCase, analysis)

          NosmaiSDK.startStream(object : NosmaiListener {
            override fun onResult(result: NosmaiResult) {
              onResult(result)
            }
          })
          started = true
        } catch (_: Throwable) {
          // camera unavailable / bind failed
        }
      }
    }, ContextCompat.getMainExecutor(context))
  }

  @Synchronized
  fun stop() {
    ++generation
    stopLocked()
  }

  private fun stopLocked() {
    if (started) {
      started = false
      try {
        NosmaiSDK.stopStream()
      } catch (_: Throwable) {
      }
    }
    try {
      provider?.unbindAll()
    } catch (_: Throwable) {
    }
    provider = null
  }
}
