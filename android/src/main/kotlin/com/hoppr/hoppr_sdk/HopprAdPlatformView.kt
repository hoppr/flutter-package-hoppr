package com.hoppr.hoppr_sdk

import android.content.Context
import android.view.View
import android.view.ViewGroup
import com.hoppr.hopprtvandroid.external.ad.HopprAd
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import org.json.JSONObject

/** The native view of the Dart `HopprAd` widget (lib/src/hoppr_ad.dart). */
internal class HopprAdPlatformView(
    context: Context,
    messenger: BinaryMessenger,
    params: Map<*, *>,
) : PlatformView {
    private val channel = MethodChannel(messenger, "${VIEW_TYPE}_${params["id"]}")
    private val slot = HopprAd(context, adUnit = params["adUnit"] as String)

    init {
        // Flutter has the focus of the app: a tap on the ad must not take it, nor a remote enter it.
        slot.descendantFocusability = ViewGroup.FOCUS_BLOCK_DESCENDANTS
        // Until Dart knows where the slot is.
        slot.setHostVisibility(screenShown = true, ratio = 0f)
        slot.onMessage = { channel.invokeMethod("message", it.toString()) }
        slot.onError = { channel.invokeMethod("error", it) }
        slot.onRatioChange = { channel.invokeMethod("ratio", it.toDouble()) }
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "sendMessage" -> slot.sendMessage(JSONObject(call.arguments<String>()!!))
                "visibility" -> slot.setHostVisibility(
                    screenShown = call.argument<Boolean>("screenShown")!!,
                    ratio = call.argument<Double>("ratio")!!.toFloat(),
                )
                else -> return@setMethodCallHandler result.notImplemented()
            }
            result.success(null)
        }
    }

    override fun getView(): View = slot

    override fun dispose() {
        channel.setMethodCallHandler(null)
        slot.destroy()
    }

    class Factory(private val messenger: BinaryMessenger) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
        override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
            HopprAdPlatformView(context, messenger, args as Map<*, *>)
    }

    companion object {
        const val VIEW_TYPE = "com.hoppr/hoppr_ad"
    }
}
