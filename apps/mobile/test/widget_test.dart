import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zan_next/main.dart';
import 'package:zan_next/setting_add_pyment/setting_add_pyment_widget.dart';
import 'package:zan_next/setting_payment/setting_payment_widget.dart';
import 'package:zan_next/flutter_flow/flutter_flow_theme.dart';
import 'package:zan_next/flutter_flow/internationalization.dart';
import 'package:zan_next/flutter_flow/flutter_flow_util.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await FlutterFlowTheme.initialize();
    await FFLocalizations.initialize();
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
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop layout shows the persistent navigation rail',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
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
