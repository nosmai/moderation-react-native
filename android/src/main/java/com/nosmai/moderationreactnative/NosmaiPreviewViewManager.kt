package com.nosmai.moderationreactnative

import androidx.camera.core.CameraSelector
import androidx.lifecycle.LifecycleOwner
import com.facebook.react.bridge.Arguments
import com.facebook.react.bridge.ReactContext
import com.facebook.react.bridge.WritableMap
import com.facebook.react.module.annotations.ReactModule
import com.facebook.react.uimanager.SimpleViewManager
import com.facebook.react.uimanager.ThemedReactContext
import com.facebook.react.uimanager.UIManagerHelper
import com.facebook.react.uimanager.ViewManagerDelegate
import com.facebook.react.uimanager.events.Event
import com.facebook.react.viewmanagers.NosmaiPreviewManagerDelegate
import com.facebook.react.viewmanagers.NosmaiPreviewManagerInterface
import com.nosmai.detection.NosmaiResult
import org.json.JSONObject

@ReactModule(name = NosmaiPreviewViewManager.NAME)
class NosmaiPreviewViewManager :
  SimpleViewManager<NosmaiPreviewView>(),
  NosmaiPreviewManagerInterface<NosmaiPreviewView> {

  private val managerDelegate = NosmaiPreviewManagerDelegate(this)

  override fun getName(): String = NAME

  override fun getDelegate(): ViewManagerDelegate<NosmaiPreviewView> = managerDelegate

  override fun createViewInstance(context: ThemedReactContext): NosmaiPreviewView {
    val view = NosmaiPreviewView(context)
    startCamera(context, view)
    return view
  }

  override fun setFacing(view: NosmaiPreviewView, value: String?) {
    val next = value ?: "back"
    if (next != view.facing) {
      view.facing = next
      if (view.active) {
        (view.context as? ThemedReactContext)?.let { startCamera(it, view) }
      }
    }
  }

  override fun setActive(view: NosmaiPreviewView, value: Boolean) {
    if (value == view.active) return
    view.active = value
    if (value) {
      (view.context as? ThemedReactContext)?.let { startCamera(it, view) }
    } else {
      NosmaiLiveCamera.stop()
    }
  }

  private fun startCamera(context: ThemedReactContext, view: NosmaiPreviewView) {
    if (!view.active) return
    val owner = context.currentActivity as? LifecycleOwner ?: return
    val lens =
      if (view.facing == "front") CameraSelector.LENS_FACING_FRONT
      else CameraSelector.LENS_FACING_BACK
    NosmaiLiveCamera.start(context, owner, view.previewView, lens) { result ->
      emitResult(context, view, result)
    }
  }

  override fun onDropViewInstance(view: NosmaiPreviewView) {
    super.onDropViewInstance(view)
    view.active = false
    NosmaiLiveCamera.stop()
  }

  private fun emitResult(context: ReactContext, view: NosmaiPreviewView, result: NosmaiResult) {
    val dispatcher = UIManagerHelper.getEventDispatcherForReactTag(context, view.id) ?: return
    val surfaceId = UIManagerHelper.getSurfaceId(context)
    dispatcher.dispatchEvent(OnResultEvent(surfaceId, view.id, jsonResult(result)))
  }

  override fun getExportedCustomDirectEventTypeConstants(): MutableMap<String, Any> =
    mutableMapOf("onResult" to mutableMapOf("registrationName" to "onResult"))

  private class OnResultEvent(surfaceId: Int, viewId: Int, private val json: String) :
    Event<OnResultEvent>(surfaceId, viewId) {
    override fun getEventName() = "onResult"
    override fun getEventData(): WritableMap =
      Arguments.createMap().apply { putString("result", json) }
  }

  private fun jsonResult(r: NosmaiResult): String {
    return JSONObject()
      .put("isUnsafe", r.isUnsafe)
      .put("nsfw", r.nsfw.ordinal)
      .put("nsfwSafe", r.nsfwScores.safe.toDouble())
      .put("nsfwSexy", r.nsfwScores.sexy.toDouble())
      .put("nsfwExplicit", r.nsfwScores.explicit.toDouble())
      .toString()
  }

  companion object {
    const val NAME = "NosmaiPreview"
  }
}
