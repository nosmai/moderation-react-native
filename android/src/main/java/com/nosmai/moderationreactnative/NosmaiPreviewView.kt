package com.nosmai.moderationreactnative

import android.content.Context
import android.widget.FrameLayout
import androidx.camera.view.PreviewView

// PreviewView is final, so it is wrapped in this layout. React Native does not lay
// out the children of a custom native view, so when CameraX adds its internal
// surface (asynchronously, after RN's layout pass) that child never gets measured
// and its surface is never created, which makes the capture session time out.
// Re-applying measure+layout on every requestLayout keeps the surface sized.
class NosmaiPreviewView(context: Context) : FrameLayout(context) {
  var facing: String = "back"
  var active: Boolean = true

  // TextureView (COMPATIBLE) composites inside the RN view tree; SurfaceView
  // (PERFORMANCE) renders in a separate window and shows black under RN.
  val previewView = PreviewView(context).apply {
    implementationMode = PreviewView.ImplementationMode.COMPATIBLE
    scaleType = PreviewView.ScaleType.FILL_CENTER
  }

  init {
    addView(previewView, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
  }

  private val layoutRunnable = Runnable {
    measure(
      MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY),
      MeasureSpec.makeMeasureSpec(height, MeasureSpec.EXACTLY),
    )
    layout(left, top, right, bottom)
  }

  override fun requestLayout() {
    super.requestLayout()
    post(layoutRunnable)
  }
}
