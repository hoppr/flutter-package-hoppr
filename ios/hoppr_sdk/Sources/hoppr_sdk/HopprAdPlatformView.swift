import Flutter
import HopprSDK
import UIKit

/// The native view of the Dart `HopprAd` widget (lib/src/hoppr_ad.dart).
final class HopprAdPlatformView: NSObject, FlutterPlatformView {
    static let viewType = "com.hoppr/hoppr_ad"

    private let channel: FlutterMethodChannel
    private let slot: HopprAd

    @MainActor
    init(messenger: FlutterBinaryMessenger, params: [String: Any]) {
        channel = FlutterMethodChannel(name: "\(Self.viewType)_\(params["id"] ?? "")", binaryMessenger: messenger)
        slot = HopprAd(adUnit: params["adUnit"] as? String)
        super.init()
        // Until Dart knows where the slot is.
        slot.setHostVisibility(screenShown: true, ratio: 0)
        slot.onMessage = { [channel] in channel.invokeMethod("message", arguments: HopprSdkPlugin.json($0)) }
        slot.onError = { [channel] in channel.invokeMethod("error", arguments: $0) }
        slot.onRatioChange = { [channel] in channel.invokeMethod("ratio", arguments: Double($0)) }
        channel.setMethodCallHandler { [weak slot] call, result in
            switch call.method {
            case "sendMessage":
                let data = Data((call.arguments as? String ?? "").utf8)
                if let message = try? JSONSerialization.jsonObject(with: data) as? [String: Any] { slot?.sendMessage(message) }
            case "visibility":
                let arguments = call.arguments as? [String: Any] ?? [:]
                slot?.setHostVisibility(
                    screenShown: arguments["screenShown"] as? Bool ?? true, ratio: arguments["ratio"] as? Double ?? 1
                )
            default:
                return result(FlutterMethodNotImplemented)
            }
            result(nil)
        }
    }

    func view() -> UIView { slot }

    /// Flutter releases the view with its widget, there is no dispose call.
    deinit {
        channel.setMethodCallHandler(nil)
        let slot = slot
        DispatchQueue.main.async { slot.destroy() }
    }

    final class Factory: NSObject, FlutterPlatformViewFactory {
        private let messenger: FlutterBinaryMessenger

        init(messenger: FlutterBinaryMessenger) {
            self.messenger = messenger
        }

        func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol { FlutterStandardMessageCodec.sharedInstance() }

        func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
            let params = args as? [String: Any] ?? [:]
            return MainActor.assumeIsolated { HopprAdPlatformView(messenger: messenger, params: params) }
        }
    }
}
