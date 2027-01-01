# Hoppr SDK for Flutter

Video, interstitial and banner advertising for Flutter apps on **Android phones and tablets, Android
TV, iPhone and iPad**. The plugin wraps the native Hoppr Android SDK (`com.hoppr:hoppr-android`) and
iOS SDK (`HopprSDK`) of the same version. Apple TV is not supported by Flutter: use the native iOS /
tvOS SDK there.

Full documentation: the Hoppr SDK documentation, section **Flutter**.

## Installation

```yaml
dependencies:
  hoppr_sdk:
    git:
      url: https://github.com/hoppr/flutter-package-hoppr.git
      ref: 2.0.1 # SDK version
```

### Android

Flutter 3.44+ / Dart 3.12+.

| Setting | Minimum |
| --- | --- |
| Android Gradle plugin / Gradle | 9.1 |
| Kotlin | 2.3 |
| `compileSdk` | 37 (Flutter templates default to 36: set it) |
| `minSdk` | 24 |

Apps created with Flutter 3.50 already meet the rest. Older apps: update AGP, Gradle and Kotlin and
add `android.newDsl=false` and `android.builtInKotlin=false` to `android/gradle.properties`.

The plugin adds the Hoppr Maven repository to the Gradle projects. Projects using
`RepositoriesMode.FAIL_ON_PROJECT_REPOS` add it to `dependencyResolutionManagement.repositories`:
`https://us-central1-maven.pkg.dev/hoppr-androidtv-prod/maven-repo/`.

### iOS

iOS 15 or later. With Swift Package Manager (Flutter's default) the plugin uses the
`swift-package-manager-ios-hoppr` package of the same version; with CocoaPods the included
`HopprSDK.xcframework` (`platform :ios, '15.0'` in `ios/Podfile`). Simulators: Apple silicon only
(arm64). iOS 27 requires the UIScene lifecycle (Flutter 3.50 template).

## Usage

```dart
import 'package:flutter/material.dart';
import 'package:hoppr_sdk/hoppr_sdk.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Hoppr.instance.initialize(
    androidAppKey: 'ANDROID_APP_KEY', // one key per platform, provided by Hoppr
    iosAppKey: 'IOS_APP_KEY',
    userId: 'USER_ID',
    metadata: {'isLoggedIn': true},
    onHostAction: (actionType, data) {},
  );
  runApp(MaterialApp(
    // ON_SCREEN_ENTER / ON_SCREEN_EXIT with SCREEN_NAME = route name
    navigatorObservers: [HopprRouteObserver()],
    initialRoute: 'Home',
    routes: {'Home': (_) => const HomeScreen()},
  ));
}

// Clicks: await before opening content so Hoppr can play a pre-roll first
await Hoppr.instance.trigger(HopprTrigger.onElementClicked, {HopprParameter.buttonId: 'Play'});

// Manual ads
final load = await Hoppr.instance.loadAdvert('Video');
if (load is AdvertLoadSuccess) {
  final show = await Hoppr.instance.showAdvert('Video'); // AdvertShowTerminated when closed
}
final state = await Hoppr.instance.getAdvertState('Video');
final vast = await Hoppr.instance.requestVideoAd('Video');   // VideoSuccess(content: VAST XML)
final tag = await Hoppr.instance.requestVideoTag('Video');   // VideoSuccess(content: tag URL)
final banner = await Hoppr.instance.requestBannerAd('Banner'); // BannerAdSuccess(BannerAdData)

// An ad placed in your layout (Android phones and iPhone)
HopprAd(adUnit: HopprTestAd.masthead, onMessage: (message) {}, onError: (error) {})
```
