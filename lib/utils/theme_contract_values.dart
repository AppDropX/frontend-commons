import 'package:flutter/painting.dart';

/// Shared slug/index dual-read for theme product-card and PDP fields.
///
/// New JSON uses snake_case slugs (`portrait`, `crop`, `left`). Stored themes
/// still have `*_index` numbers; keep both until every client writes slugs.
class ThemeContractValues {
  ThemeContractValues._();

  static const aspectSmart = 'smart';
  static const aspectSquare = 'square';
  static const aspectPortrait = 'portrait';
  static const aspectLandscape = 'landscape';

  static const positionCrop = 'crop';
  static const positionFit = 'fit';

  static const behaviorClip = 'clip';
  static const behaviorWrap = 'wrap';

  static const alignLeft = 'left';
  static const alignCenter = 'center';
  static const alignRight = 'right';

  static const aspectSlugs = [
    aspectSmart,
    aspectSquare,
    aspectPortrait,
    aspectLandscape,
  ];

  static const positionSlugs = [positionCrop, positionFit];
  static const behaviorSlugs = [behaviorClip, behaviorWrap];
  static const alignSlugs = [alignLeft, alignCenter, alignRight];

  /// Prefer a non-empty [slugKey], then [indexKey].
  static dynamic pick(Map<String, dynamic>? map, String slugKey, String indexKey) {
    if (map == null) return null;
    if (map.containsKey(slugKey) && map[slugKey] != null) {
      final slug = map[slugKey].toString().trim();
      if (slug.isNotEmpty) return map[slugKey];
    }
    return map[indexKey];
  }

  static String aspectSlug(dynamic raw, {String fallback = aspectSmart}) {
    if (raw is num) {
      switch (raw.toInt()) {
        case 1:
          return aspectSquare;
        case 2:
          return aspectPortrait;
        case 3:
          return aspectLandscape;
        default:
          return aspectSmart;
      }
    }
    final s = raw?.toString().trim().toLowerCase() ?? '';
    if (aspectSlugs.contains(s)) return s;
    return fallback;
  }

  static int aspectIndex(dynamic raw) {
    switch (aspectSlug(raw)) {
      case aspectSquare:
        return 1;
      case aspectPortrait:
        return 2;
      case aspectLandscape:
        return 3;
      default:
        return 0;
    }
  }

  static double aspectRatio(dynamic raw) {
    switch (aspectSlug(raw)) {
      case aspectPortrait:
        return 4 / 5;
      case aspectLandscape:
        return 16 / 9;
      default:
        return 1.0;
    }
  }

  static String positionSlug(dynamic raw, {String fallback = positionCrop}) {
    if (raw is num) return raw.toInt() == 1 ? positionFit : positionCrop;
    final s = raw?.toString().trim().toLowerCase() ?? '';
    if (s == 'fit' || s == 'contain') return positionFit;
    if (s == 'crop' || s == 'cover') return positionCrop;
    return fallback;
  }

  static int positionIndex(dynamic raw) =>
      positionSlug(raw) == positionFit ? 1 : 0;

  static BoxFit imageBoxFit(dynamic raw) =>
      positionSlug(raw) == positionFit ? BoxFit.contain : BoxFit.cover;

  /// Live renderer treated index 0 as wrap and 1 as clip, even though the
  /// dashboard list was Clip/Wrap. Number dual-read keeps that behavior.
  static String behaviorSlug(dynamic raw, {String fallback = behaviorWrap}) {
    if (raw is num) return raw.toInt() == 1 ? behaviorClip : behaviorWrap;
    final s = raw?.toString().trim().toLowerCase() ?? '';
    if (s == behaviorClip || s == 'ellipsis') return behaviorClip;
    if (s == behaviorWrap) return behaviorWrap;
    return fallback;
  }

  static int behaviorIndex(dynamic raw) =>
      behaviorSlug(raw) == behaviorClip ? 1 : 0;

  /// Dashboard list is Clip, Wrap. Stored index stays 0=wrap 1=clip.
  static int behaviorUiIndex(dynamic raw) =>
      behaviorSlug(raw) == behaviorWrap ? 1 : 0;

  static String behaviorSlugFromUiIndex(int uiIndex) =>
      uiIndex == 1 ? behaviorWrap : behaviorClip;

  static bool titleClips(dynamic raw) => behaviorSlug(raw) == behaviorClip;

  static String alignSlug(dynamic raw, {String fallback = alignLeft}) {
    if (raw is num) {
      switch (raw.toInt()) {
        case 1:
          return alignCenter;
        case 2:
          return alignRight;
        default:
          return alignLeft;
      }
    }
    final s = raw?.toString().trim().toLowerCase() ?? '';
    if (alignSlugs.contains(s)) return s;
    return fallback;
  }

  static int alignIndex(dynamic raw) {
    switch (alignSlug(raw)) {
      case alignCenter:
        return 1;
      case alignRight:
        return 2;
      default:
        return 0;
    }
  }

  static TextAlign textAlign(dynamic raw) {
    switch (alignSlug(raw)) {
      case alignCenter:
        return TextAlign.center;
      case alignRight:
        return TextAlign.right;
      default:
        return TextAlign.left;
    }
  }
}
