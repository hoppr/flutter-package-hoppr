import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Ad units for testing [HopprAd] without any setup by Hoppr. Their content is
/// in the SDK: they work with any app key and offline, and send no ad request,
/// tracker or analytics.
///
/// Replace them with your own ad units before release: they show a "Test ad"
/// label.
abstract final class HopprTestAd {
  /// 728 x 90.
  static const leaderboard = 'hoppr-test-leaderboard';

  /// 970 x 90.
  static const superLeaderboard = 'hoppr-test-super-leaderboard';

  /// 970 x 250.
  static const billboard = 'hoppr-test-billboard';

  /// 300 x 250.
  static const mediumRectangle = 'hoppr-test-medium-rectangle';

  /// 300 x 600.
  static const halfPage = 'hoppr-test-half-page';

  /// 160 x 600.
  static const skyscraper = 'hoppr-test-skyscraper';

  /// 320 x 50.
  static const smartphoneBanner = 'hoppr-test-smartphone-banner';

  /// 1920 x 480: the Hoppr masthead, a carousel with an ad, a QR code and
  /// buttons.
  static const masthead = 'hoppr-test-masthead';
}

/// Sends messages to the page of a [HopprAd]. Use one controller per ad.
class HopprAdController {
  _HopprAdSlotState? _slot;
  final List<String> _pending = [];

  /// Sends a message to the page, as a `hoppr` event. Queued until the page is
  /// ready.
  void sendMessage(Map<String, dynamic> message) {
    final json = jsonEncode(message, toEncodable: (value) => value.toString());
    final slot = _slot;
    slot == null ? _pending.add(json) : slot._sendMessage(json);
  }

  void _attach(_HopprAdSlotState slot) {
    _slot = slot;
    _pending.forEach(slot._sendMessage);
    _pending.clear();
  }

  void _detach(_HopprAdSlotState slot) {
    if (_slot == slot) _slot = null;
  }
}

/// A slot the app places in its layout, filled with the web content of a Hoppr
/// ad unit. Android phones and iPhone.
///
/// The page does its own logic (ad requests, rotation, trackers) and exchanges
/// messages with the app. The slot takes the available width, or yours
/// (`SizedBox(width: 300)`). Unless you set a height, height = width / the
/// ratio of the ad unit's display in the Hoppr portal, which the page can
/// change. In a list, the ad stays loaded when it scrolls away.
///
/// ```dart
/// HopprAd(
///   adUnit: 'masthead',
///   onMessage: (message) {
///     if (message['type'] == 'open') openPage(message);
///   },
/// )
/// ```
///
/// [HopprTestAd] has ad units to test with.
class HopprAd extends StatelessWidget {
  const HopprAd({
    super.key,
    required this.adUnit,
    this.controller,
    this.onMessage,
    this.onError,
  });

  /// Name or key of the ad unit. Another ad unit loads a new ad.
  final String adUnit;

  /// Sends messages to the page.
  final HopprAdController? controller;

  /// Page messages not reserved by the SDK.
  final void Function(Map<String, dynamic> message)? onMessage;

  /// Load failures: SDK not initialized, ad unit not found, page crashed,
  /// platform not supported.
  final void Function(String error)? onError;

  @override
  Widget build(BuildContext context) =>
      _HopprAdSlot(key: ValueKey(adUnit), ad: this);
}

class _HopprAdSlot extends StatefulWidget {
  const _HopprAdSlot({super.key, required this.ad});

  final HopprAd ad;

  @override
  State<_HopprAdSlot> createState() => _HopprAdSlotState();
}

class _HopprAdSlotState extends State<_HopprAdSlot>
    with AutomaticKeepAliveClientMixin {
  static const _viewType = 'com.hoppr/hoppr_ad';
  static int _nextId = 0;

  /// Taps and horizontal swipes go to the page, vertical drags scroll the app.
  static final _gestures = {
    Factory<OneSequenceGestureRecognizer>(HorizontalDragGestureRecognizer.new),
  };

  final int _id = _nextId++;

  // Not the id of the platform view: it is only known once the view exists,
  // when its first message may already be on its way.
  late final _channel = MethodChannel('${_viewType}_$_id');
  final _supported =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  double? _ratio;
  bool _created = false;
  final List<String> _pending = [];
  bool _screenShown = true;
  (bool, double)? _sentVisibility;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (_supported) {
      _channel.setMethodCallHandler(_handleNativeCall);
      SchedulerBinding.instance.addPostFrameCallback(_afterFrame);
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.ad.onError?.call('HopprAd is not available on this platform');
        }
      });
    }
    widget.ad.controller?._attach(this);
  }

  @override
  void didUpdateWidget(_HopprAdSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ad.controller != widget.ad.controller) {
      oldWidget.ad.controller?._detach(this);
      widget.ad.controller?._attach(this);
    }
  }

  @override
  void dispose() {
    widget.ad.controller?._detach(this);
    if (_supported) _channel.setMethodCallHandler(null);
    super.dispose();
  }

  // MARK: Messages

  Future<Object?> _handleNativeCall(MethodCall call) async {
    if (!mounted) return null;
    switch (call.method) {
      case 'ratio':
        // Infinite when the page closed the ad: no height.
        final ratio = (call.arguments as num).toDouble();
        if (ratio > 0) setState(() => _ratio = ratio);
      case 'message':
        final message = jsonDecode(call.arguments as String);
        if (message is Map<String, dynamic>) widget.ad.onMessage?.call(message);
      case 'error':
        widget.ad.onError?.call(call.arguments as String);
    }
    return null;
  }

  void _sendMessage(String json) {
    if (!_supported) return;
    _created ? _invoke('sendMessage', json) : _pending.add(json);
  }

  void _onCreated(int _) {
    if (!mounted) return;
    _created = true;
    _pending.forEach(_sendMessage);
    _pending.clear();
    _updateVisibility();
  }

  Future<void> _invoke(String method, Object? arguments) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // The native view was just released.
    }
  }

  // MARK: Visibility

  /// After every frame of the app, without asking for frames: a slot only moves
  /// when Flutter draws one.
  void _afterFrame(Duration _) {
    if (!mounted) return;
    SchedulerBinding.instance.addPostFrameCallback(_afterFrame);
    _updateVisibility();
  }

  /// The native view does not see the clips, scrolls and pages of Flutter.
  void _updateVisibility() {
    if (!_created) return;
    // Without a ratio, the slot is not in its place yet: it has one pixel.
    final state = (
      _screenShown,
      _screenShown && _ratio != null ? _visibleRatio() : 0.0,
    );
    if (state == _sentVisibility) return;
    _sentVisibility = state;
    _invoke('visibility', {'screenShown': state.$1, 'ratio': state.$2});
  }

  /// The part of the slot on screen, 0 to 1, rounded to limit the messages.
  double _visibleRatio() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return 0;
    var full = Offset.zero & box.size;
    var shown = full;
    RenderObject child = box;
    for (var parent = child.parent; parent != null; parent = child.parent) {
      if (!parent.paintsChild(child)) return 0;
      if (parent is RenderView) {
        shown = shown.intersect(Offset.zero & parent.size);
        break;
      }
      final transform = Matrix4.identity();
      parent.applyPaintTransform(child, transform);
      full = MatrixUtils.transformRect(transform, full);
      shown = MatrixUtils.transformRect(transform, shown);
      final clip = parent.describeApproximatePaintClip(child);
      if (clip != null) shown = shown.intersect(clip);
      // Before the next transform, which would make a negative size positive.
      if (shown.isEmpty) return 0;
      child = parent;
    }
    if (shown.isEmpty) return 0;
    final ratio = shown.width * shown.height / (full.width * full.height);
    return (ratio * 100).round() / 100;
  }

  // MARK: Widget

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (!_supported) return const SizedBox.shrink();
    // Off when another page covers this one.
    _screenShown = TickerMode.valuesOf(context).enabled;
    final params = {'adUnit': widget.ad.adUnit, 'id': _id};
    return CustomSingleChildLayout(
      delegate: _SlotLayout(_ratio),
      child: ExcludeFocus(
        child: defaultTargetPlatform == TargetPlatform.iOS
            ? UiKitView(
                viewType: _viewType,
                creationParams: params,
                creationParamsCodec: const StandardMessageCodec(),
                gestureRecognizers: _gestures,
                onPlatformViewCreated: _onCreated,
              )
            : AndroidView(
                viewType: _viewType,
                creationParams: params,
                creationParamsCodec: const StandardMessageCodec(),
                gestureRecognizers: _gestures,
                onPlatformViewCreated: _onCreated,
              ),
      ),
    );
  }
}

/// All the width, and the height that goes with the ratio unless the app sets
/// one. One pixel until the ratio is known: Flutter creates no native view
/// without a size.
class _SlotLayout extends SingleChildLayoutDelegate {
  const _SlotLayout(this.ratio);

  final double? ratio;

  @override
  Size getSize(BoxConstraints constraints) {
    final ratio = this.ratio;
    final width = constraints.maxWidth;
    return constraints.constrain(
      Size(width, ratio == null ? 1 : width / ratio),
    );
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tight(getSize(constraints));

  @override
  bool shouldRelayout(_SlotLayout oldDelegate) => oldDelegate.ratio != ratio;
}
