import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'results.dart';

/// Called when a deployment asks the host app to do something (HostActionNode),
/// with the action type and its data. Runs on the UI isolate.
///
/// The native SDK does not wait for Dart, so the node output is always empty.
typedef HostActionHandler =
    void Function(String actionType, Map<String, dynamic> data);

/// Main entry point of the Hoppr SDK, a wrapper around the native Android and
/// iOS SDKs.
///
/// Call [initialize] once, as early as possible (before `runApp` or in the
/// first widget's `initState`), then report triggers. No method throws: an
/// error is returned as an error result, or logged.
class Hoppr {
  Hoppr._(this._channel);

  /// Shared instance.
  static final Hoppr instance = Hoppr._(
    const MethodChannel('com.hoppr/hoppr_sdk'),
  );

  /// Instance on a custom channel, for tests.
  @visibleForTesting
  factory Hoppr.withChannel(MethodChannel channel) => Hoppr._(channel);

  final MethodChannel _channel;
  HostActionHandler? _onHostAction;

  // MARK: Initialization

  /// Initializes the SDK.
  ///
  /// - [androidAppKey], [iosAppKey]: app keys provided by Hoppr, one per
  ///   platform. The one of the running platform is used.
  /// - [userId]: optional host user identifier.
  /// - [metadata]: extra values sent with the device info (strings, numbers,
  ///   booleans, lists and maps of those).
  /// - [onHostAction]: called when a deployment sends an action to the app.
  ///
  /// A second call is ignored by the native SDK.
  Future<void> initialize({
    required String androidAppKey,
    required String iosAppKey,
    String? userId,
    Map<String, dynamic> metadata = const {},
    HostActionHandler? onHostAction,
  }) async {
    _onHostAction = onHostAction;
    _channel.setMethodCallHandler(_handleNativeCall);
    await _invoke<void>('initialize', {
      'appKey': defaultTargetPlatform == TargetPlatform.iOS
          ? iosAppKey
          : androidAppKey,
      'userId': userId,
      'metadataJson': _encode(metadata),
    });
  }

  Future<Object?> _handleNativeCall(MethodCall call) async {
    if (call.method != 'onHostAction') return null;
    final arguments = call.arguments as Map<Object?, Object?>;
    final actionType = arguments['actionType'] as String? ?? '';
    final data = _decodeObject(arguments['dataJson'] as String?);
    try {
      _onHostAction?.call(actionType, data);
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'hoppr_sdk',
          context: ErrorDescription('while handling host action $actionType'),
        ),
      );
    }
    return null;
  }

  // MARK: Triggers

  /// Reports a trigger with its parameters. Completes once the deployment
  /// handled it (or later when a video defers it until it ends).
  Future<void> trigger(
    String triggerName, [
    Map<String, dynamic> params = const {},
  ]) {
    return _invoke<void>('trigger', {
      'name': triggerName,
      'paramsJson': _encode(params),
    });
  }

  // MARK: Adverts

  /// Loads the advertisement of [adUnit] so it is ready to be shown (a video
  /// or an interstitial, depending on the SDK configuration). A load that does
  /// not complete within 30 seconds fails.
  Future<AdvertLoadResult> loadAdvert(String adUnit) async {
    try {
      return AdvertLoadResult.fromMap(await _map('loadAdvert', adUnit));
    } on PlatformException catch (e) {
      return AdvertLoadError(e.message ?? e.code);
    }
  }

  /// Shows the advertisement of [adUnit] previously loaded with [loadAdvert].
  /// Completes once: when the advertisement closes, or right away when it
  /// cannot be shown.
  Future<AdvertShowResult> showAdvert(String adUnit) async {
    try {
      return AdvertShowResult.fromMap(await _map('showAdvert', adUnit));
    } on PlatformException catch (e) {
      return AdvertShowError(e.message ?? e.code);
    }
  }

  /// Current state of the advertisement of [adUnit].
  Future<AdvertState> getAdvertState(String adUnit) async {
    try {
      return AdvertState.parse(
        await _channel.invokeMethod<String>('getAdvertState', {
          'adUnit': adUnit,
        }),
      );
    } on PlatformException {
      return AdvertState.none;
    } on MissingPluginException {
      return AdvertState.none;
    }
  }

  // MARK: External requests

  /// VAST XML of the video advertisement of [adUnit], for your own player.
  Future<VideoResult> requestVideoAd(String adUnit) =>
      _video('requestVideoAd', adUnit);

  /// Ad tag URL of [adUnit] with macros replaced, for your own VAST fetching.
  Future<VideoResult> requestVideoTag(String adUnit) =>
      _video('requestVideoTag', adUnit);

  /// HTML banner of [adUnit] to display in your own web view.
  Future<BannerAdResult> requestBannerAd(String adUnit) async {
    try {
      return BannerAdResult.fromMap(await _map('requestBannerAd', adUnit));
    } on PlatformException catch (e) {
      return BannerAdError(e.message ?? e.code);
    }
  }

  // MARK: Logging and version

  /// Turns SDK logs on or off (iOS, persisted across launches). No-op on
  /// Android, where logs are controlled with the Hoppr debugger and adb.
  Future<void> setLoggingEnabled(bool enabled) =>
      _invoke<void>('setLoggingEnabled', {'enabled': enabled});

  /// Version of the native Hoppr SDK.
  Future<String> get version async =>
      await _invoke<String>('getVersion') ?? 'unknown';

  // MARK: Channel helpers

  Future<VideoResult> _video(String method, String adUnit) async {
    try {
      return VideoResult.fromMap(await _map(method, adUnit));
    } on PlatformException catch (e) {
      return VideoError(e.message ?? e.code);
    }
  }

  /// Ad calls: a missing plugin is reported as an error result.
  Future<Map<Object?, Object?>?> _map(String method, String adUnit) async {
    try {
      return await _channel.invokeMethod<Map<Object?, Object?>>(method, {
        'adUnit': adUnit,
      });
    } on MissingPluginException {
      return {
        'type': 'error',
        'message': 'Hoppr plugin not available on this platform',
      };
    }
  }

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (e) {
      debugPrint('[Hoppr] $method failed: ${e.message ?? e.code}');
    } on MissingPluginException {
      debugPrint('[Hoppr] $method: plugin not available on this platform');
    }
    return null;
  }

  /// JSON keeps the map order (the engine depends on it) and avoids per
  /// platform type conversions. Unsupported values are sent as strings.
  static String _encode(Map<String, dynamic> map) =>
      jsonEncode(map, toEncodable: (value) => value.toString());

  static Map<String, dynamic> _decodeObject(String? json) {
    if (json == null || json.isEmpty) return {};
    try {
      final value = jsonDecode(json);
      return value is Map<String, dynamic> ? value : {};
    } on FormatException {
      return {};
    }
  }
}
