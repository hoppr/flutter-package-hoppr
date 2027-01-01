package com.hoppr.hoppr_sdk

import android.app.Activity
import android.app.Application
import android.content.Context
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import com.hoppr.hopprtvandroid.Hoppr
import com.hoppr.hopprtvandroid.external.advert.AdvertLoadResult
import com.hoppr.hopprtvandroid.external.advert.AdvertShowResult
import com.hoppr.hopprtvandroid.external.banner.BannerAdResult
import com.hoppr.hopprtvandroid.external.video.VideoResult
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

/**
 * Flutter bridge to the Hoppr Android SDK (`com.hoppr:hoppr-android`).
 *
 * Metadata, trigger params and host action data cross the channel as JSON strings, so the
 * map order is kept. Every SDK call runs on the main thread and every SDK callback is
 * delivered on the main thread, where the Flutter result must be completed.
 */
class HopprSdkPlugin : FlutterPlugin, MethodChannel.MethodCallHandler, ActivityAware {
    private var channel: MethodChannel? = null
    private var context: Context? = null
    private var activity: Activity? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
        binding.platformViewRegistry.registerViewFactory(
            HopprAdPlatformView.VIEW_TYPE, HopprAdPlatformView.Factory(binding.binaryMessenger)
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
    }

    // The SDK tracks activities itself once initialized, the activity is only needed by init.
    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val adUnit: String? = call.argument("adUnit")
        when (call.method) {
            "initialize" -> initialize(call, result)
            "trigger" -> {
                val name: String = call.argument("name") ?: return result.error("ARGUMENT", "name is required", null)
                val params: String = call.argument("paramsJson") ?: "{}"
                Hoppr.trigger(name, params) { result.success(null) }
            }
            "loadAdvert" -> withAdUnit(adUnit, result) {
                Hoppr.loadAdvert(it) { load -> result.success(load.toMap()) }
            }
            "showAdvert" -> withAdUnit(adUnit, result) {
                Hoppr.showAdvert(it) { show -> result.success(show.toMap()) }
            }
            "getAdvertState" -> withAdUnit(adUnit, result) {
                result.success(Hoppr.getAdvertState(it).name)
            }
            "requestVideoAd" -> withAdUnit(adUnit, result) {
                Hoppr.requestVideoAd(it) { video -> result.success(video.toMap()) }
            }
            "requestVideoTag" -> withAdUnit(adUnit, result) {
                Hoppr.requestVideoTag(it) { video -> result.success(video.toMap()) }
            }
            "requestBannerAd" -> withAdUnit(adUnit, result) {
                Hoppr.requestBannerAd(it) { banner -> result.success(banner.toMap()) }
            }
            // Android logs are controlled by the Hoppr debugger and adb (hoppr-android-command.sh)
            "setLoggingEnabled" -> result.success(null)
            "getVersion" -> result.success(sdkVersion())
            else -> result.notImplemented()
        }
    }

    private fun initialize(call: MethodCall, result: MethodChannel.Result) {
        val application = context?.applicationContext as? Application
            ?: return result.error("NO_APPLICATION", "Application context not available", null)
        val appKey: String = call.argument("appKey")
            ?: return result.error("ARGUMENT", "appKey is required", null)
        Hoppr.init(
            application = application,
            activity = activity,
            metadata = call.argument<String>("metadataJson") ?: "{}",
            appKey = appKey,
            userId = call.argument("userId"),
            onHostAction = { actionType, data ->
                sendHostAction(actionType, data)
                null // Dart answers asynchronously, the node output stays empty
            },
        )
        result.success(null)
    }

    private inline fun withAdUnit(adUnit: String?, result: MethodChannel.Result, block: (String) -> Unit) {
        if (adUnit == null) result.error("ARGUMENT", "adUnit is required", null) else block(adUnit)
    }

    private fun sendHostAction(actionType: String, data: Bundle) {
        val arguments = mapOf("actionType" to actionType, "dataJson" to data.toJson().toString())
        mainHandler.post { channel?.invokeMethod("onHostAction", arguments) }
    }

    /** `publishing_version` string resource of the Hoppr SDK, merged into the app resources. */
    private fun sdkVersion(): String? {
        val context = context ?: return null
        val id = context.resources.getIdentifier("publishing_version", "string", context.packageName)
        return if (id != 0) context.getString(id) else null
    }

    companion object {
        const val CHANNEL = "com.hoppr/hoppr_sdk"
    }
}

private fun AdvertLoadResult.toMap(): Map<String, Any> = when (this) {
    is AdvertLoadResult.Success -> mapOf("type" to "success", "adUnit" to adUnit, "advertType" to type.name)
    is AdvertLoadResult.Error -> mapOf("type" to "error", "message" to message)
}

private fun AdvertShowResult.toMap(): Map<String, Any> = when (this) {
    is AdvertShowResult.Terminated -> mapOf("type" to "terminated", "adUnit" to adUnit, "advertType" to type.name)
    is AdvertShowResult.Error -> mapOf("type" to "error", "message" to message)
}

private fun VideoResult.toMap(): Map<String, Any> = when (this) {
    is VideoResult.Success -> mapOf("type" to "success", "content" to content)
    is VideoResult.Error -> mapOf("type" to "error", "message" to message)
}

private fun BannerAdResult.toMap(): Map<String, Any> = when (this) {
    is BannerAdResult.Success -> mapOf(
        "type" to "success",
        "bannerAdData" to mapOf(
            "content" to bannerAdData.content,
            "width" to bannerAdData.width,
            "height" to bannerAdData.height,
            "baseUrl" to bannerAdData.baseUrl,
        ),
    )
    is BannerAdResult.Error -> mapOf("type" to "error", "message" to message)
}

/** Host action data to JSON, nested bundles and lists included. */
@Suppress("DEPRECATION")
internal fun Bundle.toJson(): JSONObject {
    val json = JSONObject()
    for (key in keySet()) json.put(key, jsonValue(get(key)))
    return json
}

private fun jsonValue(value: Any?): Any = when (value) {
    null -> JSONObject.NULL
    is Bundle -> value.toJson()
    is Collection<*> -> JSONArray(value.map(::jsonValue))
    is Array<*> -> JSONArray(value.map(::jsonValue))
    is IntArray -> JSONArray(value.toList())
    is LongArray -> JSONArray(value.toList())
    is DoubleArray -> JSONArray(value.toList())
    is FloatArray -> JSONArray(value.map { item -> item.toDouble() })
    is BooleanArray -> JSONArray(value.toList())
    is String, is Boolean, is Int, is Long, is Double -> value
    is Float -> value.toDouble()
    is Number -> value.toDouble()
    else -> value.toString()
}
