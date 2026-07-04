package com.nosmai.moderationreactnative

import android.graphics.BitmapFactory
import android.net.Uri
import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.bridge.ReadableArray
import com.nosmai.detection.NosmaiCategory
import com.nosmai.detection.NosmaiModel
import com.nosmai.detection.NosmaiNsfwClass
import com.nosmai.detection.NosmaiResult
import com.nosmai.detection.NosmaiSDK
import com.nosmai.detection.NosmaiTextResult
import com.nosmai.detection.NosmaiVideoResult
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.concurrent.Executors

class ModerationReactNativeModule(private val reactContext: ReactApplicationContext) :
  NativeModerationReactNativeSpec(reactContext) {

  // Blocking native calls (init, image, text) run here; the SDK manages its own
  // threading for video. Promises always resolve off the JS thread.
  private val io = Executors.newSingleThreadExecutor()

  override fun initialize(licenseKey: String, models: ReadableArray, promise: Promise) {
    io.execute {
      val o = JSONObject()
      try {
        val sdkModels = ArrayList<NosmaiModel>()
        for (i in 0 until models.size()) {
          when (models.getString(i)) {
            "objectDetection" -> sdkModels.add(NosmaiModel.OBJECT_DETECTION)
            "nsfw" -> sdkModels.add(NosmaiModel.NSFW)
            "text" -> sdkModels.add(NosmaiModel.TEXT)
          }
        }
        val ok = NosmaiSDK.init(reactContext, licenseKey, *sdkModels.toTypedArray())
        o.put("success", ok)
        if (!ok) o.put("error", "init/license failed")
      } catch (e: Throwable) {
        o.put("success", false)
        o.put("error", e.message ?: "initialization failed")
      }
      promise.resolve(o.toString())
    }
  }

  override fun initializeText(promise: Promise) {
    io.execute {
      try {
        promise.resolve(NosmaiSDK.initText(reactContext))
      } catch (e: Throwable) {
        promise.resolve(false)
      }
    }
  }

  override fun analyzeImage(filePath: String, promise: Promise) {
    io.execute {
      val bmp = BitmapFactory.decodeFile(filePath)
      if (bmp == null) {
        promise.reject("image_error", "Could not read image at path")
        return@execute
      }
      try {
        promise.resolve(jsonResult(NosmaiSDK.analyzeImage(bmp)))
      } catch (e: Throwable) {
        promise.reject("analyze_error", e.message ?: "Image analysis failed")
      } finally {
        bmp.recycle()
      }
    }
  }

  override fun analyzeVideo(filePath: String, frameIntervalMs: Double, promise: Promise) {
    try {
      NosmaiSDK.analyzeVideo(
        reactContext,
        Uri.fromFile(File(filePath)),
        frameIntervalMs.toLong(),
        {},
      ) { r -> promise.resolve(jsonVideoResult(r)) }
    } catch (e: Throwable) {
      promise.reject("video_error", e.message ?: "Video analysis failed")
    }
  }

  override fun moderateText(message: String, promise: Promise) {
    io.execute {
      try {
        promise.resolve(jsonTextResult(NosmaiSDK.moderateText(message)))
      } catch (e: Throwable) {
        promise.reject("text_error", e.message ?: "Text moderation failed (not initialized?)")
      }
    }
  }

  override fun setThreshold(category: String, value: Double) {
    NosmaiSDK.setThreshold(categoryFromString(category), value.toFloat())
  }

  override fun setNsfwThreshold(nsfwClass: String, value: Double) {
    NosmaiSDK.setNsfwThreshold(nsfwClassFromString(nsfwClass), value.toFloat())
  }

  override fun shutdown() {
    NosmaiSDK.shutdown()
  }

  // ---- enum mapping (JS string -> native enum) ----

  private fun categoryFromString(c: String): NosmaiCategory = when (c) {
    "drug" -> NosmaiCategory.DRUG
    "cigarette" -> NosmaiCategory.CIGARETTE
    "alcohol" -> NosmaiCategory.ALCOHOL
    else -> NosmaiCategory.WEAPON
  }

  private fun nsfwClassFromString(c: String): NosmaiNsfwClass = when (c) {
    "sexy" -> NosmaiNsfwClass.SEXY
    else -> NosmaiNsfwClass.EXPLICIT
  }

  // ---- native result -> JSON string (enums as ordinals) ----

  private fun jsonResult(r: NosmaiResult): String {
    val dets = JSONArray()
    for (d in r.detections) {
      dets.put(
        JSONObject()
          .put("category", d.category.ordinal)
          .put("confidence", d.confidence.toDouble()),
      )
    }
    return JSONObject()
      .put("isUnsafe", r.isUnsafe)
      .put("detections", dets)
      .put("nsfw", r.nsfw.ordinal)
      .put("nsfwSafe", r.nsfwScores.safe.toDouble())
      .put("nsfwSexy", r.nsfwScores.sexy.toDouble())
      .put("nsfwExplicit", r.nsfwScores.explicit.toDouble())
      .put("rawWeapon", r.rawScores.weapon.toDouble())
      .put("rawDrug", r.rawScores.drug.toDouble())
      .put("rawCigarette", r.rawScores.cigarette.toDouble())
      .put("rawAlcohol", r.rawScores.alcohol.toDouble())
      .toString()
  }

  private fun jsonTextResult(r: NosmaiTextResult): String =
    JSONObject()
      .put("blocked", r.blocked)
      .put("layer", r.layer.ordinal)
      .put("category", r.category.ordinal)
      .put("score", r.score.toDouble())
      .put("matchedWord", r.matchedWord)
      .toString()

  private fun jsonVideoResult(r: NosmaiVideoResult): String {
    val cats = JSONArray()
    for (c in r.categories) cats.put(c.ordinal)
    val flags = JSONArray()
    for (f in r.flags) {
      flags.put(
        JSONObject()
          .put("timestampMs", f.timestampMs.toDouble())
          .put("category", f.category.ordinal)
          .put("confidence", f.confidence.toDouble()),
      )
    }
    val nsfwFlagged = JSONArray()
    for (t in r.nsfwFlaggedMs) nsfwFlagged.put(t.toDouble())
    return JSONObject()
      .put("isUnsafe", r.isUnsafe)
      .put("framesAnalyzed", r.framesAnalyzed)
      .put("nsfw", r.nsfw.ordinal)
      .put("categories", cats)
      .put("flags", flags)
      .put("nsfwFlaggedMs", nsfwFlagged)
      .toString()
  }

  companion object {
    const val NAME = NativeModerationReactNativeSpec.NAME
  }
}
