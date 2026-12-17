import 'package:flutter/material.dart';

import '../pdp/pdp_overlay_metrics.dart';
import '../pdp/pdp_page_chrome.dart';
import '../theme/appdrop_theme_config.dart';
import '../theme/appdrop_theme_scope.dart';

import '../theme_library.dart';
import '../utils/media_block_padding.dart';
import 'appdrop_app_bar.dart';
import 'appdrop_top_nav_swipe_body.dart';
import 'appdrop_top_tabs.dart';
import 'appdrop_side_menu.dart';
import 'appdrop_bottom_nav.dart';
import 'pdp_floating_chrome.dart';

class AppDropScaffold extends StatefulWidget {
  /// your theme JSON (app_styling, bottom_bar, product_block, side_menu, top_navigation)
  final Map<String, dynamic> themeJson;

  /// your page widgets json (banner/slider/product_grid etc.)
  final List<dynamic> pageJson;

  final String title;
  final double appbarHeight;

  final void Function(int index, TopNavTabEntry tab)? onTabChanged;

  /// Selects which top tab is highlighted (e.g. current storefront page).
  final int initialTopTabIndex;
  final void Function(SideMenuItemEntry item)? onMenuItemTap;
  final void Function(int index, BottomBarItemConfig item)? onBottomNavTap;
  final VoidCallback? onCartTap;

  final void Function(BuildContext ctx, Map<String, dynamic> action)? onAction;
  final bool showTopTabs;

  /// When false, omits [AppDropBottomNav] (e.g. product detail pushed above the shell).
  final bool showBottomNav;

  /// Index among **enabled** bottom bar items (same order as [AppDropBottomNav]).
  final int initialBottomNavIndex;

  /// PLP product grid: per-product quantity in cart for stepper UI.
  final CartQuantityResolver? cartQuantityForProduct;

  /// Product-card wishlist state, used to render filled heart icons.
  final WishlistContainsResolver? wishlistContainsProduct;

  /// Total units in cart; badge on app bar cart icon when > 0.
  final int? cartBadgeCount;

  /// Optional per-page toolbar (Home / PLP / custom). When null, uses [title] + drawer + cart.
  final PageToolbarConfig? pageToolbar;

  final VoidCallback? onWishlistTap;
  final bool wishlistSelected;
  final VoidCallback? onSearchTap;
  final VoidCallback? onBack;
  final GlobalKey<ScaffoldState>? scaffoldKey;
  final Widget? bodyOverride;

  /// Optional widget registry. When provided, replaces [WidgetRegistry.defaults] so
  /// host apps (e.g. `pilot`) can register additional block builders such as
  /// `custom_block` (HTML/CSS/JS via webview) without forcing the dependency on
  /// `frontend_commons`.
  final WidgetRegistry? registry;

  /// When true, hides [AppDropAppBar] and shows [PdpFloatingChrome] instead.
  final bool hideAppBar;

  /// When false, omits [AppDropAppBar] without enabling PDP floating chrome.
  /// Bound to the dashboard `APP_TOOLBAR.visible` flag.
  final bool showToolbar;

  /// When true, product grid title / view-all rows render (home page only).
  final bool showProductGridHomeTitle;

  /// Enables PDP staggered enter animations (image → title → price → …).
  final bool enablePdpEnterAnimation;

  /// Overrides default [SingleChildScrollView] padding (e.g. cart: vertical only).
  final EdgeInsets? scrollBodyPadding;

  const AppDropScaffold({
    super.key,
    required this.themeJson,
    required this.pageJson,
    required this.appbarHeight,
    this.title = 'Store',
    this.initialBottomNavIndex = 0,
    this.onTabChanged,
    this.initialTopTabIndex = 0,
    this.onMenuItemTap,
    this.onBottomNavTap,
    this.onCartTap,
    this.onAction,
    this.showTopTabs = true,
    this.showBottomNav = true,
    this.cartQuantityForProduct,
    this.wishlistContainsProduct,
    this.cartBadgeCount,
    this.pageToolbar,
    this.onWishlistTap,
    this.wishlistSelected = false,
    this.onSearchTap,
    this.onBack,
    this.scaffoldKey,
    this.bodyOverride,
    this.registry,
    this.hideAppBar = false,
    this.showToolbar = true,
    this.showProductGridHomeTitle = false,
    this.enablePdpEnterAnimation = false,
    this.scrollBodyPadding,
  });

  @override
  State<AppDropScaffold> createState() => _AppDropScaffoldState();
}

class _AppDropScaffoldState extends State<AppDropScaffold> {
  late int tabIndex;
  late int bottomIndex;

  Map<String, dynamic>? _themeCacheKey;
  String? _appearanceCacheKey;
  AppDropThemeConfig? _cachedConfig;
  ThemeData? _cachedTheme;

  bool get _isBottomNavControlled => widget.onBottomNavTap != null;

  /// Reparses [AppDropScaffold.themeJson] only when the map itself changes.
  ///
  /// Storefront branches rebuild on every cart / wishlist mutation, and
  /// [AppDropThemeData.buildFromConfig] builds a full [ThemeData] with a Google
  /// Fonts text theme — far too expensive to redo per tap when the theme JSON is
  /// a stable object from app config.
  void _ensureThemeCache() {
    final appearanceKey = widget.pageToolbar?.appearanceCacheKey ?? '';
    if (identical(_themeCacheKey, widget.themeJson) &&
        _appearanceCacheKey == appearanceKey &&
        _cachedConfig != null &&
        _cachedTheme != null) {
      return;
    }
    final cfg = AppDropThemeConfig.fromJson(widget.themeJson)
        .withPageToolbarAppearance(widget.pageToolbar);
    _themeCacheKey = widget.themeJson;
    _appearanceCacheKey = appearanceKey;
    _cachedConfig = cfg;
    _cachedTheme = AppDropThemeData.buildFromConfig(cfg);
  }

  int _sanitizeNavIndex(int index, int itemCount) {
    if (itemCount <= 0) return 0;
    return index.clamp(0, itemCount - 1);
  }

  @override
  void initState() {
    super.initState();
    bottomIndex = widget.initialBottomNavIndex;
    tabIndex = widget.initialTopTabIndex;
  }

  @override
  void didUpdateWidget(AppDropScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isBottomNavControlled &&
        oldWidget.initialBottomNavIndex != widget.initialBottomNavIndex) {
      bottomIndex = widget.initialBottomNavIndex;
    }
    if (oldWidget.initialTopTabIndex != widget.initialTopTabIndex) {
      tabIndex = widget.initialTopTabIndex;
    }
  }

  /// Splits pageJson into inline blocks and CTA blocks with scrollStyle "fixed_at_bottom".
  static void _splitPageJson(List<dynamic> pageJson, List<dynamic> inlineOut,
      List<dynamic> fixedBottomOut) {
    for (final item in pageJson) {
      final map = item is Map ? item as Map<String, dynamic> : null;
      if (map == null) {
        inlineOut.add(item);
        continue;
      }
      final type = (map['type'] ?? '').toString();
      final scrollStyle =
          (map['scrollStyle'] ?? 'inline').toString().toLowerCase();
      final isFixed =
          scrollStyle == 'fixed_at_bottom' &&
          (type == 'cta_button' ||
              type == 'product_block' ||
              type == 'pdp_product_cta');
      if (isFixed) {
        fixedBottomOut.add(Map<String, dynamic>.from(map));
      } else {
        inlineOut.add(item);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _ensureThemeCache();
    final cfg = _cachedConfig!;
    final topItems = cfg.topNavigation.items;
    final safeTopTabIndex =
        topItems.isEmpty ? 0 : tabIndex.clamp(0, topItems.length - 1);
    final inlineJson = <dynamic>[];
    final fixedBottomJson = <dynamic>[];
    _splitPageJson(widget.pageJson, inlineJson, fixedBottomJson);

    final inlineNodes = WidgetNode.listFromJson(inlineJson);
    final fixedBottomNodes = fixedBottomJson.isEmpty
        ? <WidgetNode>[]
        : WidgetNode.listFromJson(fixedBottomJson);

    final hasDrawer = cfg.sideMenu.menuItems.isNotEmpty;
    final bottomItems = cfg.bottomBar.items.where((e) => e.enabled).toList();
    final theme = _cachedTheme!;

    final safeBottomIndex = _sanitizeNavIndex(
      _isBottomNavControlled ? widget.initialBottomNavIndex : bottomIndex,
      bottomItems.length,
    );
    if (!_isBottomNavControlled && bottomIndex != safeBottomIndex) {
      bottomIndex = safeBottomIndex;
    }

    final registry = widget.registry ?? WidgetRegistry.defaults();
    final onAction = widget.onAction != null
        ? (dynamic ctx, Map<String, dynamic> action) =>
            widget.onAction!.call(ctx as BuildContext, action)
        : null;

    return AppDropThemeScope(
      config: cfg,
      child: Theme(
        data: theme,
        child: Scaffold(
          key: widget.scaffoldKey,
          extendBodyBehindAppBar: false,
          drawer: hasDrawer
              ? AppDropSideMenu(
                  styling: cfg.appStyling,
                  config: cfg.sideMenu,
                  onItemTap: (item) => widget.onMenuItemTap?.call(item),
                )
              : null,
          appBar: widget.hideAppBar || !widget.showToolbar
              ? null
              : AppDropAppBar(
                  toolbarHeight: widget.appbarHeight,
                  styling: cfg.appStyling,
                  title: widget.title,
                  showMenu: hasDrawer,
                  showCart: widget.pageToolbar == null,
                  onCartTap: widget.onCartTap,
                  cartBadgeCount: widget.cartBadgeCount,
                  pageToolbar: widget.pageToolbar,
                  hasDrawer: hasDrawer,
                  onBack: widget.onBack,
                  onWishlistTap: widget.onWishlistTap,
                  wishlistSelected: widget.wishlistSelected,
                  onSearchTap: widget.onSearchTap,
                ),
          bottomNavigationBar: widget.showBottomNav
              ? AppDropBottomNav(
                  styling: cfg.appStyling,
                  config: cfg.bottomBar,
                  currentIndex: safeBottomIndex,
                  cartBadgeCount: widget.cartBadgeCount,
                  onTap: (i) {
                    if (!_isBottomNavControlled) {
                      setState(() => bottomIndex = i);
                    }
                    if (i < bottomItems.length) {
                      widget.onBottomNavTap?.call(i, bottomItems[i]);
                    }
                  },
                )
              : null,
          body: widget.hideAppBar
              ? SafeArea(
                  child: _buildBodyStack(
                    context: context,
                    cfg: cfg,
                    topItems: topItems,
                    safeTopTabIndex: safeTopTabIndex,
                    inlineNodes: inlineNodes,
                    fixedBottomNodes: fixedBottomNodes,
                    registry: registry,
                    onAction: onAction,
                    applyChromeSafeAreaTop: false,
                  ),
                )
              : !widget.showToolbar
                  ? SafeArea(
                      child: _buildBodyStack(
                        context: context,
                        cfg: cfg,
                        topItems: topItems,
                        safeTopTabIndex: safeTopTabIndex,
                        inlineNodes: inlineNodes,
                        fixedBottomNodes: fixedBottomNodes,
                        registry: registry,
                        onAction: onAction,
                        applyChromeSafeAreaTop: true,
                      ),
                    )
                  : _buildBodyStack(
                      context: context,
                      cfg: cfg,
                      topItems: topItems,
                      safeTopTabIndex: safeTopTabIndex,
                      inlineNodes: inlineNodes,
                      fixedBottomNodes: fixedBottomNodes,
                      registry: registry,
                      onAction: onAction,
                      applyChromeSafeAreaTop: true,
                    ),
        ),
      ),
    );
  }

  Widget _buildBodyStack({
    required BuildContext context,
    required AppDropThemeConfig cfg,
    required List<TopNavTabEntry> topItems,
    required int safeTopTabIndex,
    required List<WidgetNode> inlineNodes,
    required List<WidgetNode> fixedBottomNodes,
    required WidgetRegistry registry,
    required AppDropActionHandler? onAction,
    required bool applyChromeSafeAreaTop,
  }) {
    return Stack(
      children: [
        Column(
          children: [
            if (widget.showTopTabs &&
                cfg.topNavigation.enabled &&
                topItems.isNotEmpty)
              Transform.translate(
                offset: const Offset(0, -1),
                child: AppDropTopTabs(
                  styling: cfg.appStyling,
                  config: cfg.topNavigation,
                  selectedIndex: safeTopTabIndex,
                  onChanged: (i) => _selectTopTab(i, topItems),
                ),
              ),
            Expanded(
              child: _wrapTopNavSwipeBody(
                topNavEnabled: cfg.topNavigation.enabled,
                topItems: topItems,
                safeTopTabIndex: safeTopTabIndex,
                child: widget.bodyOverride ??
                    _buildScrollBody(
                      context: context,
                      inlineNodes: inlineNodes,
                      registry: registry,
                      onAction: onAction,
                    ),
              ),
            ),
            if (widget.bodyOverride == null && fixedBottomNodes.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(
                  PdpOverlayMetrics.contentPadding,
                  PdpOverlayMetrics.blockSpacing,
                  PdpOverlayMetrics.contentPadding,
                  PdpOverlayMetrics.contentPadding,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Builder(
                  builder: (ctx) {
                    final fixed = AppDropRenderer(
                      nodes: fixedBottomNodes,
                      registry: registry,
                      onAction: onAction,
                      cartQuantityForProduct: widget.cartQuantityForProduct,
                      wishlistContainsProduct: widget.wishlistContainsProduct,
                      showProductGridHomeTitle:
                          widget.showProductGridHomeTitle,
                    );
                    if (!widget.enablePdpEnterAnimation) return fixed;
                    return PdpEnterAnimationScope(
                      enabled: true,
                      child: wrapPdpStagger(
                        ctx,
                        PdpStaggerSlot.addToCart,
                        fixed,
                      ),
                    );
                  },
                ),
                ),
              ),
          ],
        ),
        if (widget.hideAppBar)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Builder(
              builder: (context) {
                final chrome =
                    PdpImageChromeSettings.fromPageJson(widget.pageJson);
                return PdpFloatingChrome(
                  onBack: widget.onBack,
                  showWishlist: chrome.showWishlistButton,
                  wishlistColor: chrome.wishlistColor,
                  onWishlistTap: resolvePdpWishlistTap(
                    context: context,
                    hideAppBar: widget.hideAppBar,
                    showWishlistButton: chrome.showWishlistButton,
                    onAction: widget.onAction,
                    onWishlistTap: widget.onWishlistTap,
                  ),
                  wishlistSelected: widget.wishlistSelected,
                  applySafeAreaTop: applyChromeSafeAreaTop,
                );
              },
            ),
          ),
      ],
    );
  }

  void _selectTopTab(int index, List<TopNavTabEntry> topItems) {
    setState(() => tabIndex = index);
    widget.onTabChanged?.call(index, topItems[index]);
  }

  Widget _wrapTopNavSwipeBody({
    required bool topNavEnabled,
    required List<TopNavTabEntry> topItems,
    required int safeTopTabIndex,
    required Widget child,
  }) {
    if (!widget.showTopTabs || !topNavEnabled || topItems.length <= 1) {
      return child;
    }
    return AppDropTopNavSwipeBody(
      selectedIndex: safeTopTabIndex,
      tabCount: topItems.length,
      onSwipeToTab: (index) => _selectTopTab(index, topItems),
      child: child,
    );
  }

  Widget _buildScrollBody({
    required BuildContext context,
    required List<WidgetNode> inlineNodes,
    required WidgetRegistry registry,
    required AppDropActionHandler? onAction,
  }) {
    // Vertical inset on the scroll view; horizontal inset is applied per block
    // in [AppDropRenderer] so image / video banners can opt out.
    const pageInset = kPageContentInset;
    final flushFirstBlock = firstPageBlockOmitsTopInset(inlineNodes);
    final topInset = flushFirstBlock ? 0.0 : pageInset;
    final scrollPadding = widget.scrollBodyPadding ??
        (widget.hideAppBar
            ? const EdgeInsets.only(bottom: PdpOverlayMetrics.contentPadding)
            : EdgeInsets.fromLTRB(0, topInset, 0, pageInset));

    final renderer = AppDropRenderer(
      nodes: inlineNodes,
      registry: registry,
      onAction: onAction,
      cartQuantityForProduct: widget.cartQuantityForProduct,
      wishlistContainsProduct: widget.wishlistContainsProduct,
      contentHorizontalPadding:
          widget.hideAppBar ? PdpOverlayMetrics.contentPadding : null,
      parentHorizontalInset:
          widget.hideAppBar ? 0 : pageInset,
      parentTopInset: scrollPadding.top,
      blockSpacing:
          widget.hideAppBar ? PdpOverlayMetrics.blockSpacing : 12,
      showProductGridHomeTitle: widget.showProductGridHomeTitle,
    );

    final body = widget.enablePdpEnterAnimation
        ? PdpEnterAnimationScope(
            enabled: true,
            child: renderer,
          )
        : renderer;

    // Scaffold can leave residual top MediaQuery padding under the app bar /
    // top tabs on some platforms — strip it so only [scrollPadding] applies.
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: SingleChildScrollView(
        padding: scrollPadding,
        child: body,
      ),
    );
  }
}
