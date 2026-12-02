import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_commons/utils/theme_contract_values.dart';

void main() {
  test('aspect accepts index and slug', () {
    expect(ThemeContractValues.aspectRatio(2), 4 / 5);
    expect(ThemeContractValues.aspectRatio('portrait'), 4 / 5);
    expect(ThemeContractValues.aspectSlug(3), 'landscape');
  });

  test('position and align dual-read', () {
    expect(ThemeContractValues.imageBoxFit(1), BoxFit.contain);
    expect(ThemeContractValues.imageBoxFit('fit'), BoxFit.contain);
    expect(ThemeContractValues.textAlign(2), TextAlign.right);
    expect(ThemeContractValues.textAlign('center'), TextAlign.center);
  });

  test('legacy title behavior index 1 is clip', () {
    expect(ThemeContractValues.titleClips(1), isTrue);
    expect(ThemeContractValues.titleClips(0), isFalse);
    expect(ThemeContractValues.titleClips('clip'), isTrue);
    expect(ThemeContractValues.titleClips('wrap'), isFalse);
  });

  test('empty slug falls back to index', () {
    expect(
      ThemeContractValues.pick(
        {'image_aspect_ratio': '', 'image_aspect_ratio_index': 2},
        'image_aspect_ratio',
        'image_aspect_ratio_index',
      ),
      2,
    );
  });

  test('dashboard clip is UI index 0 and stored index 1', () {
    expect(ThemeContractValues.behaviorUiIndex('clip'), 0);
    expect(ThemeContractValues.behaviorUiIndex('wrap'), 1);
    expect(ThemeContractValues.behaviorIndex('clip'), 1);
    expect(ThemeContractValues.behaviorSlugFromUiIndex(0), 'clip');
  });
}
