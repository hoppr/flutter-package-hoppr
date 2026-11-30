import 'package:flutter/widgets.dart';

import 'constants.dart';
import 'hoppr.dart';

/// Reports `ON_SCREEN_ENTER` / `ON_SCREEN_EXIT` with `SCREEN_NAME` for every
/// named route pushed or popped.
///
/// Flutter draws every screen in a single Android activity / iOS view
/// controller, so the native SDKs cannot see route changes on their own.
///
/// ```dart
/// MaterialApp(navigatorObservers: [HopprRouteObserver()], ...)
/// ```
///
/// Routes without a name (`RouteSettings.name == null`) are ignored, unless
/// [screenName] returns a name for them. Dialogs and popups are ignored.
class HopprRouteObserver extends NavigatorObserver {
  HopprRouteObserver({
    Hoppr? hoppr,
    String? Function(Route<dynamic>)? screenName,
  }) : _hoppr = hoppr ?? Hoppr.instance,
       _screenName = screenName ?? _defaultName;

  final Hoppr _hoppr;
  final String? Function(Route<dynamic>) _screenName;

  static String? _defaultName(Route<dynamic> route) =>
      route is PageRoute ? route.settings.name : null;

  void _report(String trigger, Route<dynamic>? route) {
    if (route == null) return;
    final name = _screenName(route);
    if (name == null) return;
    _hoppr.trigger(trigger, {HopprParameter.screenName: name});
  }

  /// A dialog, bottom sheet or popup without a screen name leaves the screen
  /// below it entered.
  bool _ignored(Route<dynamic> route) =>
      route is! PageRoute && _screenName(route) == null;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_ignored(route)) return;
    _report(HopprTrigger.onScreenExit, previousRoute);
    _report(HopprTrigger.onScreenEnter, route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_ignored(route)) return;
    _report(HopprTrigger.onScreenExit, route);
    _report(HopprTrigger.onScreenEnter, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _report(HopprTrigger.onScreenExit, oldRoute);
    _report(HopprTrigger.onScreenEnter, newRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _report(HopprTrigger.onScreenExit, route);
  }
}

/// Reports `ON_SCREEN_ENTER` when inserted in the tree and `ON_SCREEN_EXIT`
/// when removed, with `SCREEN_NAME` = [name] and the extra [params]. Use it
/// for screens that are not routes (tabs, pages of a `PageView`), or instead
/// of [HopprRouteObserver].
class HopprScreen extends StatefulWidget {
  const HopprScreen({
    super.key,
    required this.name,
    this.params = const {},
    required this.child,
    this.hoppr,
  });

  final String name;
  final Map<String, dynamic> params;
  final Widget child;

  /// Defaults to [Hoppr.instance].
  final Hoppr? hoppr;

  @override
  State<HopprScreen> createState() => _HopprScreenState();
}

class _HopprScreenState extends State<HopprScreen> {
  Hoppr get _hoppr => widget.hoppr ?? Hoppr.instance;

  Map<String, dynamic> get _params => {
    HopprParameter.screenName: widget.name,
    ...widget.params,
  };

  @override
  void initState() {
    super.initState();
    _hoppr.trigger(HopprTrigger.onScreenEnter, _params);
  }

  @override
  void dispose() {
    _hoppr.trigger(HopprTrigger.onScreenExit, _params);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
