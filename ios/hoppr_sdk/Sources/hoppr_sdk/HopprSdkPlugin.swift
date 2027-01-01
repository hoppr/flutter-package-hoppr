import Flutter
import HopprSDK
import UIKit

/// Flutter bridge to the Hoppr iOS SDK (`Hoppr.shared`).
///
/// Metadata, trigger params and host action data cross the channel as JSON strings, so the
/// map order is kept. Flutter calls `handle` on the main thread and every SDK completion runs
/// on the main thread, where the Flutter result must be completed.
public final class HopprSdkPlugin: NSObject, FlutterPlugin {
    static let channelName = "com.hoppr/hoppr_sdk"

    private let channel: FlutterMethodChannel

    init(channel: FlutterMethodChannel) {
        self.channel = channel
    }

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: channelName, binaryMessenger: registrar.messenger())
        registrar.addMethodCallDelegate(HopprSdkPlugin(channel: channel), channel: channel)
        registrar.register(HopprAdPlatformView.Factory(messenger: registrar.messenger()), withId: HopprAdPlatformView.viewType)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        let arguments = call.arguments as? [String: Any] ?? [:]
        let hoppr = Hoppr.shared

        if Self.adUnitMethods.contains(call.method) {
            guard let adUnit = arguments["adUnit"] as? String else {
                result(FlutterError(code: "ARGUMENT", message: "adUnit is required", details: nil))
                return
            }
            handleAdvert(call.method, adUnit: adUnit, result: result)
            return
        }

        switch call.method {
        case "initialize":
            guard let appKey = arguments["appKey"] as? String else {
                result(FlutterError(code: "ARGUMENT", message: "appKey is required", details: nil))
                return
            }
            hoppr.initialize(
                appKey: appKey,
                userId: arguments["userId"] as? String,
                metadataJson: arguments["metadataJson"] as? String ?? "{}",
                onHostAction: { [weak self] actionType, data in
                    self?.sendHostAction(actionType, data: data)
                    return nil // Dart answers asynchronously, the node output stays empty
                }
            )
            result(nil)

        case "trigger":
            guard let name = arguments["name"] as? String else {
                result(FlutterError(code: "ARGUMENT", message: "name is required", details: nil))
                return
            }
            let completion = MainResult(result)
            hoppr.trigger(name, paramsJson: arguments["paramsJson"] as? String ?? "{}") {
                completion.send(nil)
            }

        case "setLoggingEnabled":
            hoppr.setLoggingEnabled(arguments["enabled"] as? Bool ?? false)
            result(nil)

        case "getVersion":
            result(Hoppr.version)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private static let adUnitMethods: Set<String> = [
        "loadAdvert", "showAdvert", "getAdvertState", "requestVideoAd", "requestVideoTag", "requestBannerAd",
    ]

    private func handleAdvert(_ method: String, adUnit: String, result: @escaping FlutterResult) {
        let hoppr = Hoppr.shared
        let completion = MainResult(result)
        switch method {
        case "loadAdvert":
            hoppr.loadAdvert(adUnit) { completion.send($0.flutterValue) }
        case "showAdvert":
            hoppr.showAdvert(adUnit) { completion.send($0.flutterValue) }
        case "getAdvertState":
            let state = MainActor.assumeIsolated { hoppr.queryAdvert(adUnit) }
            result(state.rawValue)
        case "requestVideoAd":
            hoppr.requestVideoAd(adUnit) { completion.send($0.flutterValue) }
        case "requestVideoTag":
            hoppr.requestVideoTag(adUnit) { completion.send($0.flutterValue) }
        case "requestBannerAd":
            hoppr.requestBannerAd(adUnit) { completion.send($0.flutterValue) }
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func sendHostAction(_ actionType: String, data: [String: Any]) {
        let arguments: [String: Any] = ["actionType": actionType, "dataJson": Self.json(data)]
        DispatchQueue.main.async { [channel] in
            channel.invokeMethod("onHostAction", arguments: arguments)
        }
    }

    /// Host action data as a JSON object, values JSON cannot represent are sent as strings.
    static func json(_ object: [String: Any]) -> String {
        let sanitized = sanitize(object)
        guard JSONSerialization.isValidJSONObject(sanitized),
              let data = try? JSONSerialization.data(withJSONObject: sanitized),
              let string = String(data: data, encoding: .utf8)
        else { return "{}" }
        return string
    }

    private static func sanitize(_ value: Any) -> Any {
        switch value {
        case let dictionary as [String: Any]:
            return dictionary.mapValues(sanitize)
        case let array as [Any]:
            return array.map(sanitize)
        case is String, is NSNumber, is NSNull:
            return value
        case let double as Double where !double.isFinite:
            return String(describing: double)
        default:
            return String(describing: value)
        }
    }
}

/// FlutterResult completed on the main thread, from the SDK's `@Sendable` completions.
private final class MainResult: @unchecked Sendable {
    private let result: FlutterResult

    init(_ result: @escaping FlutterResult) {
        self.result = result
    }

    func send(_ value: Any?) {
        let value = UncheckedValue(value)
        if Thread.isMainThread {
            result(value.value)
        } else {
            DispatchQueue.main.async { self.result(value.value) }
        }
    }
}

private struct UncheckedValue: @unchecked Sendable {
    let value: Any?
    init(_ value: Any?) { self.value = value }
}

private extension AdvertLoadResult {
    var flutterValue: [String: Any] {
        switch self {
        case let .success(adUnit, type): return ["type": "success", "adUnit": adUnit, "advertType": type.rawValue]
        case let .error(message): return ["type": "error", "message": message]
        }
    }
}

private extension AdvertShowResult {
    var flutterValue: [String: Any] {
        switch self {
        case let .terminated(adUnit, type): return ["type": "terminated", "adUnit": adUnit, "advertType": type.rawValue]
        case let .error(message): return ["type": "error", "message": message]
        }
    }
}

private extension VideoResult {
    var flutterValue: [String: Any] {
        switch self {
        case let .success(content): return ["type": "success", "content": content]
        case let .error(message): return ["type": "error", "message": message]
        }
    }
}

private extension BannerAdResult {
    var flutterValue: [String: Any] {
        switch self {
        case let .success(banner):
            return [
                "type": "success",
                "bannerAdData": [
                    "content": banner.content,
                    "width": banner.width,
                    "height": banner.height,
                    "baseUrl": banner.baseUrl,
                ],
            ]
        case let .error(message):
            return ["type": "error", "message": message]
        }
    }
}
