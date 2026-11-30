/// Type of advertisement behind an ad unit.
enum AdvertType {
  video,

  /// Full screen or floating web advertisement.
  interstitial;

  static AdvertType _parse(Object? value) =>
      value == 'INTERSTITIAL' ? AdvertType.interstitial : AdvertType.video;
}

/// State of an ad unit, see `Hoppr.getAdvertState`.
enum AdvertState {
  none,
  loading,
  loaded,
  showing;

  static AdvertState parse(Object? value) => switch (value) {
    'LOADING' => AdvertState.loading,
    'LOADED' => AdvertState.loaded,
    'SHOWING' => AdvertState.showing,
    _ => AdvertState.none,
  };
}

String _message(Map<Object?, Object?>? map) =>
    (map?['message'] as String?) ?? 'Unknown error';

/// Result of `Hoppr.loadAdvert`.
sealed class AdvertLoadResult {
  const AdvertLoadResult();

  static AdvertLoadResult fromMap(Map<Object?, Object?>? map) {
    if (map?['type'] == 'success') {
      return AdvertLoadSuccess(
        adUnit: map!['adUnit'] as String,
        type: AdvertType._parse(map['advertType']),
      );
    }
    return AdvertLoadError(_message(map));
  }
}

/// The advertisement is loaded and ready to be shown with `Hoppr.showAdvert`.
final class AdvertLoadSuccess extends AdvertLoadResult {
  const AdvertLoadSuccess({required this.adUnit, required this.type});

  final String adUnit;
  final AdvertType type;

  @override
  bool operator ==(Object other) =>
      other is AdvertLoadSuccess &&
      other.adUnit == adUnit &&
      other.type == type;

  @override
  int get hashCode => Object.hash(adUnit, type);

  @override
  String toString() => 'AdvertLoadSuccess($adUnit, ${type.name})';
}

final class AdvertLoadError extends AdvertLoadResult {
  const AdvertLoadError(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      other is AdvertLoadError && other.message == message;

  @override
  int get hashCode => message.hashCode;

  @override
  String toString() => 'AdvertLoadError($message)';
}

/// Result of `Hoppr.showAdvert`.
sealed class AdvertShowResult {
  const AdvertShowResult();

  static AdvertShowResult fromMap(Map<Object?, Object?>? map) {
    if (map?['type'] == 'terminated') {
      return AdvertShowTerminated(
        adUnit: map!['adUnit'] as String,
        type: AdvertType._parse(map['advertType']),
      );
    }
    return AdvertShowError(_message(map));
  }
}

/// The advertisement was shown and is now closed: resume your content.
final class AdvertShowTerminated extends AdvertShowResult {
  const AdvertShowTerminated({required this.adUnit, required this.type});

  final String adUnit;
  final AdvertType type;

  @override
  bool operator ==(Object other) =>
      other is AdvertShowTerminated &&
      other.adUnit == adUnit &&
      other.type == type;

  @override
  int get hashCode => Object.hash(adUnit, type);

  @override
  String toString() => 'AdvertShowTerminated($adUnit, ${type.name})';
}

/// The advertisement was not shown.
final class AdvertShowError extends AdvertShowResult {
  const AdvertShowError(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      other is AdvertShowError && other.message == message;

  @override
  int get hashCode => message.hashCode;

  @override
  String toString() => 'AdvertShowError($message)';
}

/// Result of `Hoppr.requestVideoAd` (VAST XML) and `Hoppr.requestVideoTag`
/// (ad tag URL with macros replaced).
sealed class VideoResult {
  const VideoResult();

  static VideoResult fromMap(Map<Object?, Object?>? map) {
    if (map?['type'] == 'success') {
      return VideoSuccess(map!['content'] as String);
    }
    return VideoError(_message(map));
  }
}

final class VideoSuccess extends VideoResult {
  const VideoSuccess(this.content);

  final String content;

  @override
  bool operator ==(Object other) =>
      other is VideoSuccess && other.content == content;

  @override
  int get hashCode => content.hashCode;

  @override
  String toString() => 'VideoSuccess(${content.length} characters)';
}

final class VideoError extends VideoResult {
  const VideoError(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      other is VideoError && other.message == message;

  @override
  int get hashCode => message.hashCode;

  @override
  String toString() => 'VideoError($message)';
}

/// Banner returned by `Hoppr.requestBannerAd`: HTML to load in your own web
/// view with [baseUrl], displayed at [width] x [height].
class BannerAdData {
  const BannerAdData({
    required this.content,
    required this.width,
    required this.height,
    required this.baseUrl,
  });

  final String content;
  final int width;
  final int height;
  final String baseUrl;

  @override
  bool operator ==(Object other) =>
      other is BannerAdData &&
      other.content == content &&
      other.width == width &&
      other.height == height &&
      other.baseUrl == baseUrl;

  @override
  int get hashCode => Object.hash(content, width, height, baseUrl);

  @override
  String toString() =>
      'BannerAdData(${width}x$height, ${content.length} characters, $baseUrl)';
}

sealed class BannerAdResult {
  const BannerAdResult();

  static BannerAdResult fromMap(Map<Object?, Object?>? map) {
    if (map?['type'] == 'success') {
      final data = map!['bannerAdData'] as Map<Object?, Object?>;
      return BannerAdSuccess(
        BannerAdData(
          content: data['content'] as String,
          width: (data['width'] as num).toInt(),
          height: (data['height'] as num).toInt(),
          baseUrl: data['baseUrl'] as String,
        ),
      );
    }
    return BannerAdError(_message(map));
  }
}

final class BannerAdSuccess extends BannerAdResult {
  const BannerAdSuccess(this.bannerAdData);

  final BannerAdData bannerAdData;

  @override
  bool operator ==(Object other) =>
      other is BannerAdSuccess && other.bannerAdData == bannerAdData;

  @override
  int get hashCode => bannerAdData.hashCode;

  @override
  String toString() => 'BannerAdSuccess($bannerAdData)';
}

final class BannerAdError extends BannerAdResult {
  const BannerAdError(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      other is BannerAdError && other.message == message;

  @override
  int get hashCode => message.hashCode;

  @override
  String toString() => 'BannerAdError($message)';
}
