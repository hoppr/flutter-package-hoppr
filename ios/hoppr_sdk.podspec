# CocoaPods integration of the Hoppr Flutter plugin (Flutter's default on iOS).
# HopprSDK.xcframework is vendored: the publish pipeline downloads it from the Swift Package
# release of the same version (hoppr/swift-package-manager-ios-hoppr), locally it is built by
# Flutter/scripts/build_ios_sdk.sh.
Pod::Spec.new do |s|
  s.name             = 'hoppr_sdk'
  # Version set by the publish pipeline, same as the Flutter SDK and HopprSDK versions
  s.version          = '2.0.12'
  s.summary          = 'Hoppr SDK for Flutter (iOS).'
  s.description      = 'Flutter plugin wrapping the native Hoppr iOS SDK (HopprSDK.xcframework).'
  s.homepage         = 'https://hopprtv.com'
  s.license          = { :type => 'Proprietary', :file => '../LICENSE' }
  s.author           = { 'Hoppr' => 'contact@hopprtv.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'hoppr_sdk/Sources/hoppr_sdk/**/*.swift'
  s.resource_bundles = { 'hoppr_sdk_privacy' => ['hoppr_sdk/Sources/hoppr_sdk/PrivacyInfo.xcprivacy'] }
  s.vendored_frameworks = 'Frameworks/HopprSDK.xcframework'
  s.dependency 'Flutter'
  # HopprSDK minimum
  s.platform = :ios, '15.0'
  # HopprSDK has no x86_64 simulator slice (the KMP engine is arm64 only): run on Apple silicon
  # simulators (`flutter run` builds the active architecture only)
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'
end
