import '/services/app_language.dart';
import '/services/local_notifications.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'auth/firebase_auth/auth_util.dart';

import '/flutter_flow/flutter_flow_theme.dart';
import 'flutter_flow/flutter_flow_util.dart';
import 'flutter_flow/internationalization.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'flutter_flow/nav/nav.dart';
import 'index.dart';
import 'cart/cart_widget.dart';

import 'services/push_service.dart';

/// Detect password reset params in the URL on web.
/// Example: ?mode=resetPassword&oobCode=XXX&apiKey=YYY
String? _detectResetCode() {
  if (!kIsWeb) return null;
  try {
    final uri = Uri.base;
    final mode = uri.queryParameters['mode'];
    final oobCode = uri.queryParameters['oobCode'];
    if (mode == 'resetPassword' && oobCode != null && oobCode.isNotEmpty) {
      return oobCode;
    }
  } catch (_) {}
  return null;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoRouter.optionURLReflectsImperativeAPIs = true;
  usePathUrlStrategy();

  // ─── Push notifications (Postgres-backed) ─────────────
  await LocalNotifications.init();
  unawaited(PushService.instance.init());

  await FlutterFlowTheme.initialize();

  await FFLocalizations.initialize();

  final appState = FFAppState();
  await appState.initializePersistedState();


  // 🔐 Check for password reset link in URL (web)
  final resetCode = _detectResetCode();

  runApp(ChangeNotifierProvider(
    create: (context) => appState,
    child: resetCode != null
        ? _ResetRouter(oobCode: resetCode)
        : MyApp(),
  ));
}

/// Minimal MaterialApp that shows only ResetPasswordWidget.
/// Used when the app is opened via a password reset email link.
class _ResetRouter extends StatelessWidget {
  const _ResetRouter({required this.oobCode});
  final String oobCode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ZanNext',
      debugShowCheckedModeBanner: false,
      home: ResetPasswordWidget(oobCode: oobCode),
    );
  }
}



class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();

  static _MyAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_MyAppState>()!;
}

class MyAppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
      };
}

class _MyAppState extends State<MyApp> {
  Locale? _locale = FFLocalizations.getStoredLocale();

  ThemeMode _themeMode = FlutterFlowTheme.themeMode;

  late AppStateNotifier _appStateNotifier;
  late GoRouter _router;
  String getRoute([RouteMatch? routeMatch]) {
    final RouteMatch lastMatch =
        routeMatch ?? _router.routerDelegate.currentConfiguration.last;
    final RouteMatchList matchList = lastMatch is ImperativeRouteMatch
        ? lastMatch.matches
        : _router.routerDelegate.currentConfiguration;
    return matchList.uri.path;
  }

  List<String> getRouteStack() =>
      _router.routerDelegate.currentConfiguration.matches
          .map((e) => getRoute(e))
          .toList();
  late Stream<BaseAuthUser> userStream;

  final authUserSub = authenticatedUserStream.listen((_) {});

  @override
  void initState() {

    // Keep MaterialApp in sync with the global language notifier
    AppLanguage.locale.addListener(_onLanguageChanged);
    // Seed from stored locale
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final stored = FFLocalizations.getStoredLocale();
      if (stored != null && stored.languageCode != AppLanguage.locale.value) {
        AppLanguage.locale.value = stored.languageCode;
      }
    });

    super.initState();

    _appStateNotifier = AppStateNotifier.instance;
    _router = createRouter(_appStateNotifier);
    userStream = apiUserStream
      ..listen((user) {
        _appStateNotifier.update(user);
      });
    // Resolve the initial API-backed auth state after subscribing. Without
    // this, AppStateNotifier.user remains null and the global splash overlay
    // never releases for logged-out visitors.
    unawaited(restoreSession());
    jwtTokenStream.listen((_) {});
    // Splash timing is handled by the Dart splash widget itself.
    // No artificial delay here — removes double-wait on cold start.
    _appStateNotifier.stopShowingSplashImage();
  }

  @override
  void dispose() {
    AppLanguage.locale.removeListener(_onLanguageChanged);
    authUserSub.cancel();
    super.dispose();
  }

  void _onLanguageChanged() {
    final code = AppLanguage.locale.value;
    if (_locale?.languageCode == code) return;
    debugPrint('🌐 MaterialApp rebuilding with locale: $code');
    setLocale(code);
  }

  void setLocale(String language) {
    safeSetState(() => _locale = createLocale(language));
    FFLocalizations.storeLocale(language);
  }

  void setThemeMode(ThemeMode mode) => safeSetState(() {
        _themeMode = mode;
        FlutterFlowTheme.saveThemeMode(mode);
      });

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'ZanNext',
      scrollBehavior: MyAppScrollBehavior(),
      localizationsDelegates: [
        FFLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        FallbackMaterialLocalizationDelegate(),
        FallbackCupertinoLocalizationDelegate(),
      ],
      locale: _locale,
      supportedLocales: const [
        Locale('en'),
        Locale('sw'),
      ],
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: false,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: false,
      ),
      themeMode: _themeMode,
      routerConfig: _router,
    );
  }
}

// ============================================================
// NAV BAR PAGE
// ============================================================

class NavBarPage extends StatefulWidget {
  NavBarPage({
    Key? key,
    this.initialPage,
    this.page,
    this.disableResizeToAvoidBottomInset = false,
  }) : super(key: key);

  final String? initialPage;
  final Widget? page;
  final bool disableResizeToAvoidBottomInset;

  @override
  _NavBarPageState createState() => _NavBarPageState();
}

class _NavBarPageState extends State<NavBarPage> {
  String _currentPageName = 'Home';
  late Widget? _currentPage;

  @override
  void initState() {
    super.initState();
    _currentPageName = widget.initialPage ?? _currentPageName;
    _currentPage = widget.page;
  }

  @override
  Widget build(BuildContext context) {
    final tabs = {
      'Home': HomeWidget(),
      'Save': WishlistWidget(),
      'Cart': CartWidget(
        onContinueShopping: () => safeSetState(() {
          _currentPage = null;
          _currentPageName = 'Home';
        }),
      ),
      'Add': SelectAdWidget(),
      'Messages': MessagelistWidget(),
      'Profile': ProfileWidget(),
    };
    final currentIndex = tabs.keys.toList().indexOf(_currentPageName);

    final body = _currentPage ?? tabs[_currentPageName];
    final width = MediaQuery.sizeOf(context).width;
    final showDesktopRail = width >= 768;
    final extendedRail = width >= 1024;
    final selectedIndex = currentIndex < 0 ? 0 : currentIndex;

    void onTabTap(int index) {
      final key = tabs.keys.toList()[index];
      // Creating an ad is a route so it retains a back action.
      if (key == 'Add') {
        context.pushNamed(SelectAdWidget.routeName);
        return;
      }
      safeSetState(() {
        _currentPage = null;
        _currentPageName = key;
      });
    }

    final pageSwitcher = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.02),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.topCenter,
        children: <Widget>[
          ...previousChildren,
          if (currentChild != null) currentChild,
        ],
      ),
      child: KeyedSubtree(
        key: ValueKey<String>(_currentPageName),
        child: body ?? const SizedBox.shrink(),
      ),
    );

    return Scaffold(
      resizeToAvoidBottomInset: !widget.disableResizeToAvoidBottomInset,
      body: Row(
        children: [
          if (showDesktopRail) ...[
            _DesktopNavigationRail(
              currentIndex: selectedIndex,
              extended: extendedRail,
              onTap: onTabTap,
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              color: FlutterFlowTheme.of(context).alternate.withOpacity(0.45),
            ),
          ],
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1440),
                child: SizedBox.expand(child: pageSwitcher),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _BottomNavBar(
        currentIndex: selectedIndex,
        onTap: onTabTap,
      ),
    );
  }
}

// ============================================================
// DESKTOP / TABLET NAVIGATION RAIL
// ============================================================

class _DesktopNavigationRail extends StatelessWidget {
  const _DesktopNavigationRail({
    required this.currentIndex,
    required this.extended,
    required this.onTap,
  });

  final int currentIndex;
  final bool extended;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return SafeArea(
      child: NavigationRail(
        backgroundColor: theme.secondaryBackground,
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        extended: extended,
        minWidth: 76,
        minExtendedWidth: 224,
        groupAlignment: -1,
        labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
        indicatorColor: theme.primary.withOpacity(0.12),
        selectedIconTheme: IconThemeData(color: theme.primary, size: 23),
        unselectedIconTheme: IconThemeData(color: theme.secondaryText, size: 22),
        leading: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(extended ? 16 : 0, 20, extended ? 16 : 0, 28),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shopping_bag_rounded, color: theme.primary, size: 28),
              if (extended) ...[
                const SizedBox(width: 10),
                Text(
                  'ZanNext',
                  style: TextStyle(
                    color: theme.primaryText,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ],
          ),
        ),
        destinations: [
          NavigationRailDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: Text(FFLocalizations.of(context).getText('nav_home')),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: Text(FFLocalizations.of(context).getText('nav_saved')),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.shopping_cart_outlined),
            selectedIcon: Icon(Icons.shopping_cart_rounded),
            label: Text(FFLocalizations.of(context).getText('nav_cart')),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.add_circle_outline_rounded),
            selectedIcon: Icon(Icons.add_circle_rounded),
            label: Text(FFLocalizations.of(context).getText('nav_post_ad')),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: Text(FFLocalizations.of(context).getText('nav_messages')),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: Text(FFLocalizations.of(context).getText('nav_profile')),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CUSTOM BOTTOM NAV BAR
// ============================================================

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final primary = theme.primary;
    final muted = theme.secondaryText;
    final bg = theme.secondaryBackground;
    final activeBg = primary.withOpacity(0.12);

    return Visibility(
      visible: MediaQuery.sizeOf(context).width < 768,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(
                  context: context,
                  index: 0,
                  icon: Icons.home_rounded,
                  activeIcon: Icons.home_rounded,
                  label: FFLocalizations.of(context).getText('nav_home'),
                  isActive: currentIndex == 0,
                  primary: primary,
                  muted: muted,
                  activeBg: activeBg,
                ),
                _navItem(
                  context: context,
                  index: 1,
                  icon: Icons.bookmark_border_rounded,
                  activeIcon: Icons.bookmark_rounded,
                  label: FFLocalizations.of(context).getText('nav_saved_short'),
                  isActive: currentIndex == 1,
                  primary: primary,
                  muted: muted,
                  activeBg: activeBg,
                ),
                _navItem(
                  context: context,
                  index: 2,
                  icon: Icons.shopping_cart_outlined,
                  activeIcon: Icons.shopping_cart_rounded,
                  label: FFLocalizations.of(context).getText('nav_cart'),
                  isActive: currentIndex == 2,
                  primary: primary,
                  muted: muted,
                  activeBg: activeBg,
                ),
                _centerAddButton(
                  context: context,
                  onTap: () => onTap(3),
                  primary: primary,
                ),
                _navItem(
                  context: context,
                  index: 4,
                  icon: Icons.chat_bubble_outline_rounded,
                  activeIcon: Icons.chat_bubble_rounded,
                  label: FFLocalizations.of(context).getText('nav_messages'),
                  isActive: currentIndex == 4,
                  primary: primary,
                  muted: muted,
                  activeBg: activeBg,
                ),
                _navItem(
                  context: context,
                  index: 5,
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  label: FFLocalizations.of(context).getText('nav_profile'),
                  isActive: currentIndex == 5,
                  primary: primary,
                  muted: muted,
                  activeBg: activeBg,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required BuildContext context,
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isActive,
    required Color primary,
    required Color muted,
    required Color activeBg,
  }) {
    final color = isActive ? primary : muted;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        borderRadius: BorderRadius.circular(16),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: isActive ? activeBg : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isActive ? activeIcon : icon,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _centerAddButton({
    required BuildContext context,
    required VoidCallback onTap,
    required Color primary,
  }) {
    return Expanded(
      child: Center(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  primary,
                  Color.lerp(primary, Colors.white, 0.18) ?? primary,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: primary.withOpacity(0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
        ),
      ),
    );
  }
}