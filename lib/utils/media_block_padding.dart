import '../src/widget_node.dart';

/// Missing keys default to on so existing banners keep the current padded look.
bool mediaBlockPaddingToggleEnabled(
  WidgetNode node,
  String camel,
  String snake,
) {
  final v = node.props[camel] ?? node.props[snake];
  if (v is bool) return v;
  if (v is String) return v.toLowerCase() != 'false';
  return true;
}

bool mediaBlockHorizontalPaddingEnabled(WidgetNode node) =>
    mediaBlockPaddingToggleEnabled(node, 'horizontalPadding', 'horizontal_padding');

bool mediaBlockVerticalPaddingEnabled(WidgetNode node) =>
    mediaBlockPaddingToggleEnabled(node, 'verticalPadding', 'vertical_padding');

bool isMediaPaddingToggleBlock(WidgetNode node) {
  final type = node.type.toLowerCase().trim();
  return type == 'image_banner' ||
      type == 'image_grid' ||
      type == 'video' ||
      type == 'pdp_product_image' ||
      type == 'expandable_info' ||
      type == 'custom_block';
}

bool _isNonVisualPageShellBlock(WidgetNode node) {
  switch (node.type.toLowerCase().trim()) {
    case 'search_bar':
    case 'app_toolbar':
      return true;
    case 'spacer':
      final size = node.props['sizeDp'];
      final height = size is num ? size.toDouble() : 12.0;
      return height <= 0;
    default:
      return false;
  }
}

/// First real block with vertical padding off sits flush under the toolbar.
/// Do not translate it into page padding — that clips the top of the banner.
bool firstPageBlockOmitsTopInset(List<WidgetNode> nodes) {
  for (final node in nodes) {
    if (_isNonVisualPageShellBlock(node)) continue;
    if (!isMediaPaddingToggleBlock(node)) return false;
    return !mediaBlockVerticalPaddingEnabled(node);
  }
  return false;
}
