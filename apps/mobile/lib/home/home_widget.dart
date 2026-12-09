import '/auth/firebase_auth/auth_util.dart';
import '/components/product_bottom_info.dart';
import '/components/rotating_search_hint.dart';
import '/admin_category/admin_category_editor.dart';
import '/admin_category/category_service.dart';
import '/utils/responsive.dart';
import '/backend/backend.dart';
import '/models/category_config.dart';
import '/repositories/category_repository.dart';
import '/repositories/notification_repository.dart';
import '/location_modal/location_modal_widget.dart';
import '/flutter_flow/flutter_flow_animations.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/internationalization.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:math';
import 'dart:ui';
import '/index.dart';
import 'package:badges/badges.dart' as badges;
import 'package:smooth_page_indicator/smooth_page_indicator.dart'
    as smooth_page_indicator;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'home_model.dart';
import '/repositories/address_repository.dart';
import '/services/api_client.dart' as zannext_api;
import '/models/address.dart';
import '/components/shimmer.dart';
export 'home_model.dart';

/// ZanNext Home — professional e-commerce layout
/// Inspired by modern marketplace apps (AliExpress / Shopee style):
/// • Gradient header with location + notification
/// • Rounded search pill with orange border
/// • Horizontal category chip strip
/// • Clean banner slider (4 slides)
/// • "Shop by Category" grid
/// • Trending horizontal scroll
/// • New Arrivals horizontal scroll
/// • Full Catalog grid
class HomeWidget extends StatefulWidget {
  const HomeWidget({super.key});

  static String routeName = 'Home';
  static String routePath = '/home';

  @override
  State<HomeWidget> createState() => _HomeWidgetState();
}

class _HomeWidgetState extends State<HomeWidget> with TickerProviderStateMixin {
  late HomeModel _model;
  Future<List<CategoryConfig>>? _categoryConfigFuture;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  final animationsMap = <String, AnimationInfo>{};

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => HomeModel());
    _categoryConfigFuture = CategoryRepository.list();

    logFirebaseEvent('screen_view', parameters: {'screen_name': 'Home'});

    SchedulerBinding.instance.addPostFrameCallback((_) async {
      logFirebaseEvent('HOME_PAGE_Home_ON_INIT_STATE');
      logFirebaseEvent('Home_backend_call');

      if (currentUserUid.isNotEmpty) {
        try {
          await zannext_api.ApiClient.patch(
            '/users/$currentUserUid',
            body: {'is_online': true},
          );
        } catch (_) {
          // Presence is best-effort; it must never prevent the home screen loading.
        }
      }
    });

    animationsMap.addAll({
      'columnOnPageLoadAnimation': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          ScaleEffect(
            curve: Curves.easeInOut,
            delay: 0.0.ms,
            duration: 300.0.ms,
            begin: Offset(0.9, 0.9),
            end: Offset(1.0, 1.0),
          ),
        ],
      ),
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Future<List<Address>> _homeLocationFuture() async {
    if (currentUserUid.isEmpty) return const <Address>[];
    try {
      return await AddressRepository.listForUser(currentUserUid);
    } catch (_) {
      return const <Address>[];
    }
  }

  Widget build(BuildContext context) {
    context.watch<FFAppState>();

    final theme = FlutterFlowTheme.of(context);

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: theme.primaryBackground,
        body: SafeArea(
          top: false,
          child: Stack(
            children: [
              // ============ MAIN SCROLL CONTENT ============
              RefreshIndicator(
                color: theme.primary,
                backgroundColor: theme.secondaryBackground,
                onRefresh: () async {
                  _reshuffle();
                  await Future.delayed(const Duration(milliseconds: 600));
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Reserve space for the fixed header (170px tall)
                      SizedBox(height: 178),

                      // ============ BANNER SLIDER ============
                      Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(12, 6, 0, 0),
                        child: Container(
                          width: double.infinity,
                          height: 140,
                          child: Stack(
                            children: [
                              PageView.builder(
                                controller: _model.pageViewController ??=
                                    PageController(
                                  initialPage: 0,
                                  viewportFraction: 0.27,
                                ),
                                scrollDirection: Axis.horizontal,
                                padEnds: false,
                                itemCount: 5,
                                itemBuilder: (context, i) {
                                  final banners = _bannerData();
                                  if (i >= banners.length) {
                                    return const SizedBox.shrink();
                                  }
                                  final b = banners[i];
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4),
                                    child: _bannerCard(
                                      context: context,
                                      title: b.title,
                                      imageUrl: b.imageUrl,
                                      gradientColors: b.gradientColors,
                                      routeName: b.routeName,
                                    ),
                                  );
                                },
                              ),
                              // old PageView kept as dead code below:
                              if (false)
                                PageView.builder(
                                  controller: _model.pageViewController ??=
                                      PageController(
                                    initialPage: 0,
                                    viewportFraction: 0.27,
                                  ),
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _bannerData().length,
                                  itemBuilder: (context, i) {
                                    final b = _bannerData()[i];
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      child: _bannerCard(
                                        context: context,
                                        title: b.title,
                                        imageUrl: b.imageUrl,
                                        gradientColors: b.gradientColors,
                                        routeName: b.routeName,
                                      ),
                                    );
                                  },
                                ),
                              Align(
                                alignment: AlignmentDirectional(0, 1),
                                child: Padding(
                                  padding: EdgeInsetsDirectional.fromSTEB(
                                      0, 0, 0, 10),
                                  child:
                                      smooth_page_indicator.SmoothPageIndicator(
                                    controller: _model.pageViewController ??=
                                        PageController(initialPage: 0),
                                    count: _bannerData().length,
                                    axisDirection: Axis.horizontal,
                                    onDotClicked: (i) async {
                                      await _model.pageViewController!
                                          .animateToPage(
                                        i,
                                        duration: Duration(milliseconds: 500),
                                        curve: Curves.ease,
                                      );
                                      safeSetState(() {});
                                    },
                                    effect: smooth_page_indicator.SlideEffect(
                                      spacing: 6,
                                      radius: 6,
                                      dotWidth: 16,
                                      dotHeight: 6,
                                      dotColor: Colors.white54,
                                      activeDotColor: Colors.white,
                                      paintStyle: PaintingStyle.fill,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      SizedBox(height: 14),

                      // ============ CATEGORY GRID (2 ROWS x 4) ============
                      Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(
                          Responsive.horizontalPad(context),
                          0,
                          Responsive.horizontalPad(context),
                          0,
                        ),
                        child: GridView(
                          padding: EdgeInsets.zero,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: MediaQuery.of(context).size.width >=
                                    1200
                                ? 12
                                : MediaQuery.of(context).size.width >= 900
                                    ? 10
                                    : MediaQuery.of(context).size.width >= 600
                                        ? 8
                                        : 6,
                            crossAxisSpacing: 4,
                            mainAxisSpacing: 4,
                            mainAxisExtent: 94,
                          ),
                          primary: false,
                          shrinkWrap: true,
                          scrollDirection: Axis.vertical,
                          children: [
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/copm.png',
                              labelKey: 'cat_computers',
                              fallback: 'Computers & Laptops',
                              categoryValue: 'Computers & Laptops',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/mean.webp',
                              labelKey: 'cat_mens_wear',
                              fallback: 'Men’s Wear',
                              categoryValue: 'Men’s Wear',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/furniture.png',
                              labelKey: 'cat_furniture',
                              fallback: 'Furniture',
                              categoryValue: 'Furniture',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/W.webp',
                              labelKey: 'cat_wearables',
                              fallback: 'Wearables',
                              categoryValue: 'Wearables',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/Luxiary.webp',
                              labelKey: 'cat_luxury_watches',
                              fallback: 'Luxury Watches',
                              categoryValue: 'Luxury Watches',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/9f05b_B.png',
                              labelKey: 'cat_bracelets',
                              fallback: 'Bracelets & Earrings',
                              categoryValue: 'Bracelets & Earrings',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/1yi0p_L.png',
                              labelKey: 'cat_laundry',
                              fallback: 'Laundry',
                              categoryValue: 'Laundry',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/mean.webp',
                              labelKey: 'cat_women',
                              fallback: 'Women',
                              categoryValue: 'Womens Wear',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/Luxiary.webp',
                              labelKey: 'cat_beauty',
                              fallback: 'Beauty',
                              categoryValue: 'Skincare',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/phone.png',
                              labelKey: 'cat_phones',
                              fallback: 'Phones',
                              categoryValue: 'Smart Phone',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/home.png',
                              labelKey: 'cat_home_decor',
                              fallback: 'Home Decor',
                              categoryValue: 'Furniture',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/sport.png',
                              labelKey: 'cat_sports',
                              fallback: 'Sports',
                              categoryValue: 'Team Sports',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/shoes.png',
                              labelKey: 'cat_shoes',
                              fallback: 'Shoes',
                              categoryValue: 'Formal Shoes',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/bag.png',
                              labelKey: 'cat_handbags',
                              fallback: 'Handbags',
                              categoryValue: 'Bracelets & Earrings',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/copm.png',
                              labelKey: 'cat_audio',
                              fallback: 'Audio',
                              categoryValue: 'Audio & Sound',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/furniture.png',
                              labelKey: 'cat_bedding',
                              fallback: 'Bedding',
                              categoryValue: 'Bedding',
                            ),
                            _categoryTile(
                              context,
                              assetImage: 'assets/images/1yi0p_L.png',
                              labelKey: 'cat_kitchen',
                              fallback: 'Kitchen',
                              categoryValue: 'Kitchen',
                            ),
                            _moreTile(context),
                          ],
                        ),
                      ),

                      SizedBox(height: 14),

                      // ============ BOOSTED (admin-promoted, auto-hide)
                      _buildBoostedSection(theme),

                      // ============ TRENDING PRODUCTS (auto-hidden if empty)
                      _buildTrendingSection(theme),

                      // ============ NEW ARRIVALS (auto-hidden if empty)
                      _buildNewArrivalsSection(theme),

                      // ============ SELLER CTA BANNER ============
                      Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
                        child: InkWell(
                          splashColor: Colors.transparent,
                          focusColor: Colors.transparent,
                          hoverColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          onTap: () async {
                            logFirebaseEvent(
                                'HOME_PAGE_Container_pvqlulbp_ON_TAP');
                            logFirebaseEvent('Container_navigate_to');

                            context.pushNamed(
                              SelectAdWidget.routeName,
                              extra: <String, dynamic>{
                                '__transition_info__': TransitionInfo(
                                  hasTransition: true,
                                  transitionType:
                                      PageTransitionType.rightToLeft,
                                  duration: Duration(milliseconds: 250),
                                ),
                              },
                            );
                          },
                          child: Container(
                            width: double.infinity,
                            height: 150,
                            decoration: BoxDecoration(
                              color: theme.secondary,
                              image: DecorationImage(
                                fit: BoxFit.cover,
                                image: Image.asset(
                                  'assets/images/Sub_banner.png',
                                ).image,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding:
                                  EdgeInsetsDirectional.fromSTEB(20, 0, 0, 0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    FFLocalizations.of(context)
                                        .getText('home_seller_cta_title'),
                                    style: theme.bodyMedium.override(
                                      font: GoogleFonts.inter(
                                        fontWeight: FontWeight.bold,
                                        fontStyle: theme.bodyMedium.fontStyle,
                                      ),
                                      color: theme.primary,
                                      fontSize: 18,
                                      letterSpacing: 0.0,
                                      fontWeight: FontWeight.bold,
                                      fontStyle: theme.bodyMedium.fontStyle,
                                    ),
                                  ),
                                  SizedBox(height: 12),
                                  Container(
                                    width: 190,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: theme.secondaryBackground,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    alignment: AlignmentDirectional(0, 0),
                                    child: Center(
                                      child: Text(
                                        FFLocalizations.of(context)
                                            .getText('home_seller_cta_button'),
                                        style: theme.bodyMedium.override(
                                          font: GoogleFonts.inter(
                                            fontWeight: FontWeight.bold,
                                            fontStyle:
                                                theme.bodyMedium.fontStyle,
                                          ),
                                          color: theme.primaryText,
                                          fontSize: 16,
                                          letterSpacing: 0.0,
                                          fontWeight: FontWeight.bold,
                                          fontStyle: theme.bodyMedium.fontStyle,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: 22),

                      // ============ FULL CATALOG (no title) ============
                      SizedBox(height: 4),

                      Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(0, 0, 0, 0),
                        child: StreamBuilder<List<InventoryRecord>>(
                          stream: queryInventoryRecord(
                            queryBuilder: (inventoryRecord) => inventoryRecord
                                .where('all_products', isEqualTo: true),
                          ),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: ShimmerProductRow(height: 210),
                              );
                            }
                            final items = _shuffleList(snapshot.data!);

                            if (items.isEmpty) {
                              return _emptyState(
                                context,
                                FFLocalizations.of(context)
                                    .getText('home_no_products'),
                              );
                            }

                            return GridView.builder(
                              padding: EdgeInsets.zero,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: Responsive.productCols(context),
                                crossAxisSpacing: 0,
                                mainAxisSpacing: 0,
                                childAspectRatio: 0.66,
                              ),
                              primary: false,
                              shrinkWrap: true,
                              physics: NeverScrollableScrollPhysics(),
                              itemCount: items.length,
                              itemBuilder: (context, index) {
                                final item = items[index];
                                return _productCard(
                                  context,
                                  record: item,
                                  badge: null,
                                  width: null,
                                  height: null,
                                );
                              },
                            );
                          },
                        ),
                      ),

                      SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // ============ FIXED PROFESSIONAL HEADER ============
              _buildHeader(context),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // HEADER — gradient top bar with location + notification
  // + rounded search pill
  // ============================================================
  Widget _buildHeader(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final topPad = MediaQuery.of(context).padding.top;

    return Align(
      alignment: AlignmentDirectional(0, -1),
      child: Container(
        padding: EdgeInsetsDirectional.fromSTEB(0, 0, 0, 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.primary,
              Color(0xFF053020),
            ],
            stops: [0, 1],
            begin: AlignmentDirectional(0, -1),
            end: AlignmentDirectional(0, 1),
          ),
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(28),
            bottomRight: Radius.circular(28),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: topPad + 12),

            // -------- Row 1: location + notification --------
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Location pill
                  Expanded(
                    child: InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        logFirebaseEvent('HOME_PAGE_Row_rh81ucyu_ON_TAP');
                        logFirebaseEvent('Row_bottom_sheet');
                        showModalBottomSheet(
                          isScrollControlled: true,
                          backgroundColor: Color(0x98000000),
                          context: context,
                          builder: (context) {
                            return GestureDetector(
                              onTap: () {
                                FocusScope.of(context).unfocus();
                                FocusManager.instance.primaryFocus?.unfocus();
                              },
                              child: Padding(
                                padding: MediaQuery.viewInsetsOf(context),
                                child: LocationModalWidget(),
                              ),
                            );
                          },
                        ).then((value) => safeSetState(() {}));
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  FFLocalizations.of(context)
                                      .getText('home_deliver_to'),
                                  style: theme.bodyMedium.override(
                                    font: GoogleFonts.inter(
                                      fontWeight: FontWeight.normal,
                                      fontStyle: theme.bodyMedium.fontStyle,
                                    ),
                                    color: Colors.white70,
                                    fontSize: 11,
                                    letterSpacing: 0.0,
                                    fontWeight: FontWeight.normal,
                                    fontStyle: theme.bodyMedium.fontStyle,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: FutureBuilder<List<Address>>(
                                        future: _homeLocationFuture(),
                                        builder: (context, snapshot) {
                                          String label = FFLocalizations.of(
                                                  context)
                                              .getText('home_default_location');
                                          if (snapshot.hasData &&
                                              snapshot.data!.isNotEmpty) {
                                            final a = snapshot.data!.first;
                                            final city = (a.city ?? '').trim();
                                            if (city.isNotEmpty &&
                                                city != 'Set your city') {
                                              label = city;
                                            }
                                          }
                                          return Text(
                                            label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.bodyMedium.override(
                                              font: GoogleFonts.inter(
                                                fontWeight: FontWeight.w700,
                                                fontStyle:
                                                    theme.bodyMedium.fontStyle,
                                              ),
                                              color: Colors.white,
                                              fontSize: 14,
                                              letterSpacing: 0.0,
                                              fontWeight: FontWeight.w700,
                                              fontStyle:
                                                  theme.bodyMedium.fontStyle,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Notification button — only for signed-in users
                  if (currentUserUid.isNotEmpty)
                    FutureBuilder(
                      future: NotificationRepository.listForUser(
                        currentUserUid,
                        unreadOnly: true,
                      ),
                      builder: (context, snapshot) {
                        final count = snapshot.data?.length ?? 0;
                        return _notificationButton(
                          context,
                          count: count,
                          showBadge: count >= 1,
                        );
                      },
                    )
                  else
                    // Not signed in — show icon without badge
                    FlutterFlowIconButton(
                      borderRadius: 12,
                      buttonSize: 42,
                      fillColor: Colors.white.withOpacity(0.15),
                      icon: const Icon(
                        Icons.notifications_active_outlined,
                        color: Colors.white,
                        size: 22,
                      ),
                      onPressed: () async {
                        context.pushNamed(LogInWidget.routeName);
                      },
                    ),
                ],
              ),
            ),

            // -------- Row 2: search pill --------
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
              child: InkWell(
                splashColor: Colors.transparent,
                focusColor: Colors.transparent,
                hoverColor: Colors.transparent,
                highlightColor: Colors.transparent,
                onTap: () async {
                  logFirebaseEvent('HOME_PAGE_Container_is0fbmqo_ON_TAP');
                  logFirebaseEvent('Container_navigate_to');

                  context.pushNamed(
                    SearchWidget.routeName,
                    extra: <String, dynamic>{
                      '__transition_info__': TransitionInfo(
                        hasTransition: true,
                        transitionType: PageTransitionType.rightToLeft,
                        duration: Duration(milliseconds: 250),
                      ),
                    },
                  );
                },
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: theme.primary,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: EdgeInsetsDirectional.fromSTEB(16, 0, 6, 0),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        color: theme.secondaryText,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: const RotatingSearchHint(),
                      ),
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: theme.primary,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(
                          Icons.tune_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _notificationButton(
    BuildContext context, {
    required int count,
    required bool showBadge,
  }) {
    final theme = FlutterFlowTheme.of(context);

    return badges.Badge(
      showBadge: showBadge,
      badgeContent: Text(
        valueOrDefault<String>(
          formatNumber(count, formatType: FormatType.compact),
          '0',
        ),
        style: theme.titleSmall.override(
          font: GoogleFonts.interTight(
            fontWeight: theme.titleSmall.fontWeight,
            fontStyle: theme.titleSmall.fontStyle,
          ),
          color: Colors.white,
          fontSize: 10,
          letterSpacing: 0.0,
          fontWeight: theme.titleSmall.fontWeight,
          fontStyle: theme.titleSmall.fontStyle,
        ),
      ),
      shape: badges.BadgeShape.circle,
      badgeColor: Color(0xFFF8070A),
      elevation: 4,
      padding: EdgeInsetsDirectional.fromSTEB(8, 8, 8, 8),
      position: badges.BadgePosition.topEnd(),
      animationType: badges.BadgeAnimationType.scale,
      toAnimate: true,
      child: FlutterFlowIconButton(
        borderRadius: 12,
        buttonSize: 42,
        fillColor: Colors.white.withOpacity(0.15),
        icon: Icon(
          Icons.notifications_active_outlined,
          color: Colors.white,
          size: 22,
        ),
        onPressed: () async {
          logFirebaseEvent('HOME_notifications_active_ICN_ON_TAP');
          logFirebaseEvent('IconButton_navigate_to');

          context.pushNamed(
            NotificationWidget.routeName,
            extra: <String, dynamic>{
              '__transition_info__': TransitionInfo(
                hasTransition: true,
                transitionType: PageTransitionType.rightToLeft,
                duration: Duration(milliseconds: 250),
              ),
            },
          );

          logFirebaseEvent('IconButton_update_app_state');
          FFAppState().notificationSeen = true;
          safeSetState(() {});
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // BANNER DATA — 5 slides with images
  // ═══════════════════════════════════════════════════════════
  List<_BannerItem> _bannerData() {
    return const [
      _BannerItem(
        title: '',
        imageUrl: 'assets/images/banner1.jpg',
        gradientColors: [Color(0xFF1B7A4E), Color(0xFF053020)],
        routeName: 'CategorysZ',
      ),
      _BannerItem(
        title: '',
        imageUrl: 'assets/images/banner2.jpg',
        gradientColors: [Color(0xFFDC0F0F), Color(0xFF7A0808)],
        routeName: 'New_Products',
      ),
      _BannerItem(
        title: '',
        imageUrl: 'assets/images/banner3.jpg',
        gradientColors: [Color(0xFF0D6EFD), Color(0xFF082A5C)],
        routeName: 'TrendingProduct',
      ),
      _BannerItem(
        title: '',
        imageUrl: 'assets/images/banner4.jpg',
        gradientColors: [Color(0xFF7B1FA2), Color(0xFF3A0B4D)],
        routeName: 'CategorysZ',
      ),
      _BannerItem(
        title: '',
        imageUrl: 'assets/images/banner5.jpg',
        gradientColors: [Color(0xFFFF6F00), Color(0xFF7A3500)],
        routeName: 'SupportChat',
      ),
    ];
  }

  // ═══════════════════════════════════════════════════════════
  // BANNER CARD — compact peek card with image + text overlay
  // ═══════════════════════════════════════════════════════════
  Widget _bannerCard({
    required BuildContext context,
    required String title,
    required String imageUrl,
    required List<Color> gradientColors,
    required String routeName,
  }) {
    return GestureDetector(
      onTap: () {
        try {
          context.pushNamed(routeName);
        } catch (_) {}
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ─── Image from assets (you control it) ───
            Image.asset(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradientColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Icon(
                  Icons.image_rounded,
                  color: Colors.white24,
                  size: 40,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BANNER SLIDE
  // ============================================================
  Widget _bannerSlide(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String buttonLabel,
    required IconData heroIcon,
    required List<Color> gradientColors,
    required Color accentColor,
    String? routeName,
    DocumentReference? productRef,
  }) {
    return GestureDetector(
      onTap: () {
        if (routeName == null) return;
        try {
          if (routeName == ProductDetailsWidget.routeName &&
              productRef != null) {
            context.pushNamed(
              routeName,
              queryParameters: {
                'inventoryRef': serializeParam(productRef, ParamType.String),
              }.withoutNulls,
            );
          } else {
            context.pushNamed(routeName);
          }
        } catch (e) {
          debugPrint('Banner nav error: $e');
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              stops: const [0, 1],
              begin: AlignmentDirectional(-1, -1),
              end: AlignmentDirectional(1, 1),
            ),
          ),
          child: Stack(
            children: [
              // ─── Decorative circles (Alibaba-style) ───
              Positioned(
                top: -30,
                right: -20,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.06),
                  ),
                ),
              ),
              Positioned(
                top: 60,
                right: 40,
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.05),
                  ),
                ),
              ),
              // ─── Big hero icon on the right ───
              Positioned(
                right: -10,
                bottom: -20,
                child: Transform.rotate(
                  angle: -0.18,
                  child: Icon(
                    heroIcon,
                    size: 120,
                    color: Colors.white.withOpacity(0.14),
                  ),
                ),
              ),
              // ─── Content ───
              Padding(
                padding: EdgeInsets.all(14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Small badge chip
                        Container(
                          padding:
                              EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'LIMITED OFFER',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        SizedBox(height: 10),
                        // Main headline
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            height: 1.15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                            shadows: [
                              Shadow(
                                color: Colors.black.withOpacity(0.15),
                                offset: Offset(0, 1),
                                blurRadius: 3,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 11,
                            height: 1.3,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    // CTA button
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            buttonLabel,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.2,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: accentColor,
                            size: 14,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // CATEGORY TILE
  // ============================================================
  Widget _categoryTile(
    BuildContext context, {
    required String assetImage,
    required String labelKey,
    required String fallback,
    required String categoryValue,
  }) {
    final theme = FlutterFlowTheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Translate the label (falls back to hardcoded `fallback` if key missing)
    final translatedLabel =
        FFLocalizations.of(context).getText(labelKey).isEmpty
            ? fallback
            : FFLocalizations.of(context).getText(labelKey);

    // 🔄 Load admin override for this category (if any)
    return FutureBuilder<List<CategoryConfig>>(
      future: _categoryConfigFuture,
      builder: (context, snap) {
        final list = snap.data ?? const <CategoryConfig>[];
        CategoryConfig? override;
        for (final c in list) {
          if (c.categoryKey == categoryValue) {
            override = c;
            break;
          }
        }
        final overrideImage = override?.imageUrl;
        final overrideLabel = override?.label;
        return _categoryTileInner(
          context: context,
          theme: theme,
          isDark: isDark,
          assetImage: overrideImage ?? assetImage,
          label: overrideLabel ?? translatedLabel,
          categoryValue: categoryValue,
          isUrl: overrideImage != null,
        );
      },
    );
  }

  Widget _categoryTileInner({
    required BuildContext context,
    required FlutterFlowTheme theme,
    required bool isDark,
    required String assetImage,
    required String label,
    required String categoryValue,
    required bool isUrl,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        // Check if current user is admin
        final isAdmin =
            valueOrDefault<bool>(currentUserDocument?.isAdmin, false) == true;

        if (isAdmin) {
          // Show admin menu: Edit or Continue
          _showAdminCategoryMenu(categoryValue, assetImage, categoryValue);
          return;
        }

        // Normal user → navigate directly
        logFirebaseEvent('HOME_PAGE_Column_cat_ON_TAP');
        logFirebaseEvent('Column_navigate_to');

        context.pushNamed(
          SpecificCategoriesWidget.routeName,
          extra: <String, dynamic>{
            '__transition_info__': TransitionInfo(
              hasTransition: true,
              transitionType: PageTransitionType.rightToLeft,
              duration: const Duration(milliseconds: 250),
            ),
          },
        );
        FFAppState().categories = categoryValue;
        safeSetState(() {});
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Circle image with soft shadow
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.3 : 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border.all(
                color: theme.primary.withOpacity(0.15),
                width: 1.5,
              ),
            ),
            padding: const EdgeInsets.all(10),
            child: _buildCategoryImage(
              context: context,
              theme: theme,
              path: assetImage,
              isUrl: isUrl,
            ),
          ),
          const SizedBox(height: 6),
          // Clean label — no box
          SizedBox(
            height: 24,
            child: Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: theme.bodyMedium.override(
                font: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontStyle: theme.bodyMedium.fontStyle,
                ),
                color: theme.primaryText,
                fontSize: 10,
                letterSpacing: 0.0,
                fontWeight: FontWeight.w600,
                fontStyle: theme.bodyMedium.fontStyle,
                lineHeight: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // CATEGORY IMAGE — network with asset fallback
  // ═══════════════════════════════════════════════════════════
  Widget _buildCategoryImage({
    required BuildContext context,
    required FlutterFlowTheme theme,
    required String path,
    required bool isUrl,
  }) {
    final fallbackIcon = Icon(
      Icons.category_outlined,
      color: theme.primary,
      size: 26,
    );

    if (isUrl) {
      return Image.network(
        _urlOf(path),
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => fallbackIcon,
      );
    }
    return Image.asset(
      path,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => fallbackIcon,
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ICON-BASED CATEGORY TILE (for categories without images)
  // ═══════════════════════════════════════════════════════════
  Widget _categoryIconTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String categoryValue,
  }) {
    final theme = FlutterFlowTheme.of(context);

    return InkWell(
      splashColor: Colors.transparent,
      focusColor: Colors.transparent,
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      onTap: () async {
        logFirebaseEvent('HOME_PAGE_cat_ICN_ON_TAP');
        logFirebaseEvent('Column_navigate_to');

        context.pushNamed(
          SpecificCategoriesWidget.routeName,
          extra: <String, dynamic>{
            '__transition_info__': TransitionInfo(
              hasTransition: true,
              transitionType: PageTransitionType.rightToLeft,
              duration: Duration(milliseconds: 250),
            ),
          },
        );

        logFirebaseEvent('Column_update_app_state');
        FFAppState().categories = categoryValue;
        safeSetState(() {});
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: theme.secondary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: theme.primary,
              size: 22,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: theme.bodyMedium.override(
              font: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontStyle: theme.bodyMedium.fontStyle,
              ),
              color: theme.primaryText,
              fontSize: 10,
              letterSpacing: 0.0,
              fontWeight: FontWeight.w600,
              fontStyle: theme.bodyMedium.fontStyle,
              lineHeight: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _moreTile(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        logFirebaseEvent('HOME_PAGE_Column_more_ON_TAP');
        context.pushNamed(
          CategorysZWidget.routeName,
          extra: <String, dynamic>{
            '__transition_info__': TransitionInfo(
              hasTransition: true,
              transitionType: PageTransitionType.rightToLeft,
              duration: const Duration(milliseconds: 250),
            ),
          },
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.primary,
              boxShadow: [
                BoxShadow(
                  color: theme.primary.withOpacity(0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.grid_view_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 24,
            child: Text(
              FFLocalizations.of(context).getText('home_more'),
              style: theme.bodyMedium.override(
                font: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontStyle: theme.bodyMedium.fontStyle,
                ),
                color: theme.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontStyle: theme.bodyMedium.fontStyle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BOOSTED SECTION — admin-promoted products
  // ============================================================
  Widget _buildBoostedSection(FlutterFlowTheme theme) {
    return StreamBuilder<List<InventoryRecord>>(
      stream: queryInventoryRecord(
        queryBuilder: (r) => r.where('boosted', isEqualTo: true),
        limit: 20,
      ),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final items = _shuffleList(snap.data!);
        if (items.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 220,
              child: ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: items.length + 1,
                itemBuilder: (context, i) {
                  if (i == items.length) {
                    return Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(0, 4, 8, 4),
                      child: _seeAllCard(
                        context,
                        BoostedProductsWidget.routeName,
                        FFLocalizations.of(context).getText('home_boosted'),
                      ),
                    );
                  }
                  return Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(0, 4, 8, 4),
                    child: _productCard(
                      context,
                      record: items[i],
                      badge: _badgeBoosted(context),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 14),
          ],
        );
      },
    );
  }

  Widget _badgeBoosted(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Color(0xFFFFB300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, color: Colors.white, size: 11),
          SizedBox(width: 3),
          Text(
            FFLocalizations.of(context).getText('home_badge_boosted'),
            style: TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TRENDING SECTION — auto-hidden if empty
  // ============================================================
  Widget _buildTrendingSection(FlutterFlowTheme theme) {
    return StreamBuilder<List<InventoryRecord>>(
      stream: queryInventoryRecord(
        queryBuilder: (r) => r.orderBy('view_count', descending: true),
        limit: 20,
      ),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final items = _shuffleList(snap.data!).take(10).toList();
        if (items.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 220,
              child: ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: items.length + 1,
                itemBuilder: (context, i) {
                  if (i == items.length) {
                    return Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(0, 4, 8, 4),
                      child: _seeAllCard(
                        context,
                        TrendingProductWidget.routeName,
                        FFLocalizations.of(context).getText('home_trending'),
                      ),
                    );
                  }
                  return Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(0, 4, 8, 4),
                    child: _productCard(
                      context,
                      record: items[i],
                      badge: _badgeFire(context),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 14),
          ],
        );
      },
    );
  }

  // ============================================================
  // NEW ARRIVALS SECTION — auto-hidden if empty
  // ============================================================
  Widget _buildNewArrivalsSection(FlutterFlowTheme theme) {
    return StreamBuilder<List<InventoryRecord>>(
      stream: queryInventoryRecord(
        queryBuilder: (r) => r.orderBy('created_at', descending: true),
        limit: 20,
      ),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();

        final cutoff = DateTime.now().subtract(const Duration(days: 7));
        final items = snap.data!.where((p) {
          try {
            final data = (p as dynamic).snapshotData;
            if (data is Map) {
              final created = data['created_at'];
              if (created is DateTime) return created.isAfter(cutoff);
            }
          } catch (_) {}
          return true;
        }).toList();

        final shuffled = _shuffleList(items);
        if (shuffled.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 220,
              child: ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: shuffled.length + 1,
                itemBuilder: (context, i) {
                  if (i == shuffled.length) {
                    return Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(0, 4, 8, 4),
                      child: _seeAllCard(
                        context,
                        NewProductsWidget.routeName,
                        FFLocalizations.of(context)
                            .getText('home_new_arrivals'),
                      ),
                    );
                  }
                  return Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(0, 4, 8, 4),
                    child: _productCard(
                      context,
                      record: items[i],
                      badge: _badgeNew(context),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 14),
          ],
        );
      },
    );
  }

  String _urlOf(String url) {
    final u = url.trim();
    if (u.isEmpty) return u;
    return u.startsWith('http://') ? u.replaceFirst('http://', 'https://') : u;
  }

  // ============================================================
  // SEE ALL CARD — last item in horizontal scrollers
  // ============================================================
  Widget _seeAllCard(BuildContext context, String routeName, String label) {
    final theme = FlutterFlowTheme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        try {
          context.pushNamed(routeName);
        } catch (_) {}
      },
      child: Container(
        width: 130,
        decoration: BoxDecoration(
          color: theme.primary.withOpacity(0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.primary.withOpacity(0.35),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: theme.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: theme.primary.withOpacity(0.35),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              FFLocalizations.of(context).getText('home_see_all'),
              style: theme.bodyMedium.override(
                font: GoogleFonts.inter(
                  fontWeight: FontWeight.w800,
                  fontStyle: theme.bodyMedium.fontStyle,
                ),
                color: theme.primary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                fontStyle: theme.bodyMedium.fontStyle,
              ),
            ),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: theme.bodySmall.override(
                  font: GoogleFonts.inter(
                    fontWeight: FontWeight.w500,
                    fontStyle: theme.bodySmall.fontStyle,
                  ),
                  color: theme.secondaryText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  fontStyle: theme.bodySmall.fontStyle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ADMIN: Category menu (Edit / Continue)
  // ============================================================
  Future<void> _showAdminCategoryMenu(
    String categoryKey,
    String currentImage,
    String currentLabel,
  ) async {
    final theme = FlutterFlowTheme.of(context);
    final bg = theme.secondaryBackground;
    final text = theme.primaryText;
    final muted = theme.secondaryText;

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: muted.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              categoryKey,
              style: TextStyle(
                  color: text, fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              FFLocalizations.of(context).getText('home_admin_menu_title'),
              style: TextStyle(color: muted, fontSize: 12),
            ),
            const SizedBox(height: 20),
            _menuOption(
              ctx,
              icon: Icons.edit_rounded,
              label: FFLocalizations.of(context)
                  .getText('home_admin_edit_category'),
              color: const Color(0xFF1B7A4E),
              value: 'edit',
              text: text,
              muted: muted,
            ),
            const SizedBox(height: 10),
            _menuOption(
              ctx,
              icon: Icons.arrow_forward_rounded,
              label: FFLocalizations.of(context).getText('home_admin_continue'),
              color: const Color(0xFF3B82F6),
              value: 'continue',
              text: text,
              muted: muted,
            ),
          ],
        ),
      ),
    );

    if (!mounted || action == null) return;

    if (action == 'edit') {
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => AdminCategoryEditor(
          categoryKey: categoryKey,
          currentImage: currentImage,
          currentLabel: currentLabel,
          currentRoute: 'Specific_categories',
        ),
      );
    } else if (action == 'continue') {
      context.pushNamed(
        SpecificCategoriesWidget.routeName,
        extra: <String, dynamic>{
          '__transition_info__': TransitionInfo(
            hasTransition: true,
            transitionType: PageTransitionType.rightToLeft,
            duration: const Duration(milliseconds: 250),
          ),
        },
      );
      FFAppState().categories = categoryKey;
      safeSetState(() {});
    }
  }

  Widget _menuOption(
    BuildContext ctx, {
    required IconData icon,
    required String label,
    required Color color,
    required String value,
    required Color text,
    required Color muted,
  }) {
    return GestureDetector(
      onTap: () => Navigator.pop(ctx, value),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3), width: 1.2),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          color: text,
                          fontSize: 14,
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color, size: 22),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // PRODUCT CARD
  // ============================================================
  Widget _productCard(
    BuildContext context, {
    required InventoryRecord record,
    Widget? badge,
    double? width = 145,
    double? height = 220,
  }) {
    final theme = FlutterFlowTheme.of(context);

    // Alibaba-style card — compact, image-forward, bold price
    Widget buildCard({bool grid = false}) {
      final card = Container(
        width: grid ? null : width,
        height: grid ? null : height,
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.primary.withOpacity(0.06),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          splashColor: Colors.transparent,
          focusColor: Colors.transparent,
          hoverColor: Colors.transparent,
          highlightColor: Colors.transparent,
          onTap: () async {
            context.pushNamed(
              ProductDetailsWidget.routeName,
              queryParameters: {
                'inventoryRef': serializeParam(record.id, ParamType.String),
              }.withoutNulls,
              extra: <String, dynamic>{
                '__transition_info__': TransitionInfo(
                  hasTransition: true,
                  transitionType: PageTransitionType.rightToLeft,
                  duration: Duration(milliseconds: 250),
                ),
              },
            );
          },
          child: Padding(
            padding: EdgeInsets.all(5),
            child: Column(
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── IMAGE BLOCK ───
                Expanded(
                  flex: 7,
                  child: Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        height: double.infinity,
                        decoration: BoxDecoration(
                          color: theme.primaryBackground,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: EdgeInsets.all(4),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Hero(
                            tag: 'product-image-${record.id}',
                            child: Image.network(
                              valueOrDefault<String>(
                                record.inventoryImages.firstOrNull,
                                'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRyxz9T3n9wAdGgBp1oXZxkQMdECuc3cuvcOw&s',
                              ),
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Icon(
                                  Icons.image_not_supported_outlined,
                                  color: theme.secondaryText,
                                  size: 28,
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      if (badge != null)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: badge,
                        ),
                    ],
                  ),
                ),
                SizedBox(height: 6),

                // ─── TITLE ───
                Text(
                  valueOrDefault<String>(
                      record.inventoryName,
                      FFLocalizations.of(context)
                          .getText('home_product_fallback')),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyMedium.override(
                    font: GoogleFonts.inter(
                      fontWeight: FontWeight.w500,
                      fontStyle: theme.bodyMedium.fontStyle,
                    ),
                    color: theme.primaryText,
                    fontSize: 12,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w500,
                    fontStyle: theme.bodyMedium.fontStyle,
                    lineHeight: 1.25,
                  ),
                ),
                _pbDescription(record, color: theme.secondaryText),
                SizedBox(height: 4),

                // ─── PRICE ROW ───
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        valueOrDefault<String>(
                          formatNumber(
                            record.inventoryPrice,
                            formatType: FormatType.decimal,
                            decimalType: DecimalType.automatic,
                            currency: 'TZS ',
                          ),
                          'TZS 0',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodyMedium.override(
                          font: GoogleFonts.baiJamjuree(
                            fontWeight: FontWeight.w900,
                            fontStyle: theme.bodyMedium.fontStyle,
                          ),
                          color: Color(0xFFDC0F0F),
                          fontSize: 14,
                          letterSpacing: 0.0,
                          fontWeight: FontWeight.w900,
                          fontStyle: theme.bodyMedium.fontStyle,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 2),

                // ─── SELLER / TRUST ROW ───
                _pbBottomRow(record),
              ],
            ),
          ),
        ),
      );

      return card;
    }

    if (width == null && height == null) {
      return buildCard(grid: true);
    }
    return buildCard();
  }

  Widget _badgeFire(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 6,
          ),
        ],
      ),
      child: Icon(
        Icons.local_fire_department_rounded,
        color: Color(0xFFE31B23),
        size: 18,
      ),
    );
  }

  Widget _badgeNew(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Color(0xFFDC0F0F),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        FFLocalizations.of(context).getText('home_badge_new'),
        style: TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, String message) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(vertical: 30),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            color: theme.secondaryText,
            size: 40,
          ),
          SizedBox(height: 8),
          Text(
            message,
            style: theme.bodyMedium.override(
              font: GoogleFonts.inter(
                fontWeight: FontWeight.w500,
                fontStyle: theme.bodyMedium.fontStyle,
              ),
              color: theme.secondaryText,
              fontSize: 13,
              letterSpacing: 0.0,
              fontWeight: FontWeight.w500,
              fontStyle: theme.bodyMedium.fontStyle,
            ),
          ),
        ],
      ),
    );
  }

  // ── product description (2 lines + trailing "...") ──
  Widget _pbDescription(InventoryRecord r,
      {required Color color, double size = 10.5}) {
    String desc = '';
    try {
      final data = (r as dynamic).snapshotData;
      if (data is Map) {
        desc = (data['inventory_description'] ??
                data['description'] ??
                data['inventoryDescription'] ??
                '')
            .toString()
            .trim();
      }
    } catch (_) {}
    if (desc.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        '$desc...',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: size,
          height: 1.2,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }

  // ── rotating bottom row ──
  Widget _pbBottomRow(InventoryRecord r) {
    DateTime? created;
    try {
      final data = (r as dynamic).snapshotData;
      if (data is Map) {
        final v =
            data['created_at'] ?? data['created_time'] ?? data['createdAt'];
        if (v is DateTime)
          created = v;
        else if (v is String)
          created = DateTime.tryParse(v);
        else if (v is int)
          created = DateTime.fromMillisecondsSinceEpoch(v);
        else if (v != null && v.runtimeType.toString().contains('Timestamp')) {
          try {
            created = (v as dynamic).toDate();
          } catch (_) {}
        }
      }
    } catch (_) {}
    String ship = '';
    try {
      final data = (r as dynamic).snapshotData;
      if (data is Map) {
        ship = (data['shipping_days'] ?? data['delivery_time'] ?? '')
            .toString()
            .trim();
      }
    } catch (_) {}
    return ProductBottomInfo(
      sellerName: r.sellerName,
      shippingDays: ship,
      createdAt: created,
    );
  }

  // ── seeded shuffle: stable within a build, fresh on refresh ──
  int _shuffleSeed = 0;
  void _reshuffle() {
    if (mounted) setState(() => _shuffleSeed++);
  }

  List<T> _shuffleList<T>(List<T> items, {int keepTop = 0}) {
    if (items.length <= keepTop + 1) return items;
    final head = items.take(keepTop).toList();
    final tail = items.skip(keepTop).toList();
    tail.shuffle(Random(_shuffleSeed));
    return <T>[...head, ...tail];
  }
}

class _BannerItem {
  final String title;
  final String imageUrl;
  final List<Color> gradientColors;
  final String routeName;
  const _BannerItem({
    required this.title,
    required this.imageUrl,
    required this.gradientColors,
    required this.routeName,
  });
}
