import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:zan_next/main.dart';
import 'package:zan_next/setting_add_pyment/setting_add_pyment_widget.dart';
import 'package:zan_next/setting_payment/setting_payment_widget.dart';
import 'package:zan_next/flutter_flow/flutter_flow_theme.dart';
import 'package:zan_next/flutter_flow/internationalization.dart';
import 'package:zan_next/flutter_flow/flutter_flow_util.dart';
import 'package:zan_next/services/tz_locations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await FlutterFlowTheme.initialize();
    await FFLocalizations.initialize();
  });

  test('all localization entries contain English and Swahili text', () {
    for (final entry in kTranslationsMap.entries) {
      expect(entry.value['en'], isNotNull,
          reason: '${entry.key} is missing English');
      expect(entry.value['sw'], isNotNull,
          reason: '${entry.key} is missing Swahili');
      expect(entry.value['en']!.trim(), isNotEmpty,
          reason: '${entry.key} has empty English text');
      expect(entry.value['sw']!.trim(), isNotEmpty,
          reason: '${entry.key} has empty Swahili text');
    }
  });

  test('Zanzibar launch covers five regions and all eleven districts', () {
    expect(kZanzibarLocations.keys.toSet(), {
      'Mjini Magharibi',
      'Kaskazini Unguja',
      'Kusini Unguja',
      'Kaskazini Pemba',
      'Kusini Pemba',
    });
    final districts =
        kZanzibarLocations.values.expand((region) => region).toSet();
    expect(districts, {
      'Mjini',
      'Magharibi A',
      'Magharibi B',
      'Kaskazini A',
      'Kaskazini B',
      'Kati',
      'Kusini',
      'Micheweni',
      'Wete',
      'Chake Chake',
      'Mkoani',
    });
    expect(kTanzaniaMainlandExpansionRegions, contains('Dar es Salaam'));
    expect(kTanzaniaMainlandExpansionRegions, hasLength(26));
  });

  testWidgets('ZanNext app root builds with initialized persisted state',
      (WidgetTester tester) async {
    final appState = FFAppState();
    await appState.initializePersistedState();

    await tester.pumpWidget(
      ChangeNotifierProvider<FFAppState>.value(
        value: appState,
        child: MyApp(),
      ),
    );
    // Advance the fake clock past the splash delay and entrance animations.
    // This keeps startup timers from leaking out of the widget test.
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop layout shows the persistent navigation rail',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          FFLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          FallbackMaterialLocalizationDelegate(),
          FallbackCupertinoLocalizationDelegate(),
        ],
        supportedLocales: const [Locale('en'), Locale('sw')],
        home: MediaQuery(
          data: const MediaQueryData(size: Size(1440, 900)),
          child: NavBarPage(
            initialPage: 'Home',
            page: const Center(child: Text('Desktop content')),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('ZanNext'), findsOneWidget);
    expect(find.text('Cart'), findsOneWidget);
    expect(find.text('Post ad'), findsOneWidget);
    expect(find.text('Desktop content'), findsOneWidget);
  });

  testWidgets('mobile bottom navigation includes the cart tab',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          FFLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          FallbackMaterialLocalizationDelegate(),
          FallbackCupertinoLocalizationDelegate(),
        ],
        supportedLocales: const [Locale('en'), Locale('sw')],
        home: MediaQuery(
          data: const MediaQueryData(size: Size(390, 844)),
          child: NavBarPage(
            initialPage: 'Home',
            page: const Center(child: Text('Mobile content')),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Cart'), findsOneWidget);
    expect(find.text('Mobile content'), findsOneWidget);
  });

  testWidgets('desktop navigation labels are translated into Swahili',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('sw'),
        localizationsDelegates: const [
          FFLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          FallbackMaterialLocalizationDelegate(),
          FallbackCupertinoLocalizationDelegate(),
        ],
        supportedLocales: const [Locale('en'), Locale('sw')],
        home: MediaQuery(
          data: const MediaQueryData(size: Size(1440, 900)),
          child: NavBarPage(
            initialPage: 'Home',
            page: const Center(child: Text('Maudhui ya ZanNext')),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Nyumbani'), findsOneWidget);
    expect(find.text('Zilizohifadhiwa'), findsOneWidget);
    expect(find.text('Kikapu'), findsOneWidget);
    expect(find.text('Tangaza bidhaa'), findsOneWidget);
    expect(find.text('Ujumbe'), findsOneWidget);
    expect(find.text('Wasifu'), findsOneWidget);
  });

  testWidgets('mobile navigation labels are translated into Swahili',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('sw'),
        localizationsDelegates: const [
          FFLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          FallbackMaterialLocalizationDelegate(),
          FallbackCupertinoLocalizationDelegate(),
        ],
        supportedLocales: const [Locale('en'), Locale('sw')],
        home: MediaQuery(
          data: const MediaQueryData(size: Size(390, 844)),
          child: NavBarPage(
            initialPage: 'Home',
            page: const Center(child: Text('Maudhui ya ZanNext')),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Nyumbani'), findsOneWidget);
    expect(find.text('Hifadhi'), findsOneWidget);
    expect(find.text('Kikapu'), findsOneWidget);
    expect(find.text('Ujumbe'), findsOneWidget);
    expect(find.text('Wasifu'), findsOneWidget);
  });

  testWidgets('tablet navigation renders without overflow in Swahili',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('sw'),
        localizationsDelegates: const [
          FFLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          FallbackMaterialLocalizationDelegate(),
          FallbackCupertinoLocalizationDelegate(),
        ],
        supportedLocales: const [Locale('en'), Locale('sw')],
        home: MediaQuery(
          data: const MediaQueryData(size: Size(800, 900)),
          child: NavBarPage(
            initialPage: 'Home',
            page: const Center(child: Text('Maudhui ya ZanNext')),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('payment screens do not collect card details before integration',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingPaymentWidget()));
    expect(find.text('Cash on delivery'), findsOneWidget);
    expect(find.text('Card payments are not available yet'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.pumpWidget(const MaterialApp(home: SettingAddPymentWidget()));
    expect(find.text('Card payments are not enabled yet'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });
}
