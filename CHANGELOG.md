# Changelog

## Next version (unreleased)

- `HopprAd` widget: an ad placed in your layout, on Android phones and iPhone, with `HopprAdController`
  to send messages to its page, and `HopprTestAd` ad units to test with.
- **Breaking:** `initialize` takes `androidAppKey` and `iosAppKey` (one Hoppr app key per
  platform) instead of `appKey`. The SDK uses the key of the running platform.

## 2.0.1

- First release: Android (phones, Android TV) and iOS plugin over `com.hoppr:hoppr-android` 2.0.1
  and `HopprSDK` 2.0.1.
- `initialize`, `trigger`, host actions, `HopprRouteObserver`, `HopprScreen`.
- Manual ads: `loadAdvert`, `showAdvert`, `getAdvertState`, `requestVideoAd`, `requestVideoTag`,
  `requestBannerAd`.
- Flutter 3.44+ / Dart 3.12+, built-in Kotlin on Android, Swift Package Manager and CocoaPods on iOS.
