import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_commons/theme_library.dart';
import 'package:frontend_commons/utils/media_block_padding.dart';

void main() {
  test('custom_block supports the same padding toggles as image banners', () {
    final node = WidgetNode(
      type: 'custom_block',
      props: {
        'horizontalPadding': false,
        'verticalPadding': true,
      },
    );

    expect(isMediaPaddingToggleBlock(node), isTrue);
    expect(mediaBlockHorizontalPaddingEnabled(node), isFalse);
    expect(mediaBlockVerticalPaddingEnabled(node), isTrue);
  });

  test('custom_block padding defaults on when flags are omitted', () {
    final node = WidgetNode(type: 'custom_block');

    expect(mediaBlockHorizontalPaddingEnabled(node), isTrue);
    expect(mediaBlockVerticalPaddingEnabled(node), isTrue);
  });

  test('first banner with vertical padding off omits top page inset', () {
    final nodes = [
      WidgetNode(type: 'app_toolbar'),
      WidgetNode(
        type: 'image_banner',
        props: {'verticalPadding': false},
      ),
    ];
    expect(firstPageBlockOmitsTopInset(nodes), isTrue);
  });

  test('first banner with vertical padding on keeps top page inset', () {
    final nodes = [
      WidgetNode(
        type: 'image_banner',
        props: {'verticalPadding': true},
      ),
    ];
    expect(firstPageBlockOmitsTopInset(nodes), isFalse);
  });

  test('image_grid supports horizontal and vertical padding toggles', () {
    final node = WidgetNode(
      type: 'image_grid',
      props: {
        'horizontalPadding': false,
        'verticalPadding': true,
      },
    );

    expect(isMediaPaddingToggleBlock(node), isTrue);
    expect(mediaBlockHorizontalPaddingEnabled(node), isFalse);
    expect(mediaBlockVerticalPaddingEnabled(node), isTrue);
  });
}
