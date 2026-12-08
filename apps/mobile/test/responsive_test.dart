import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zan_next/utils/responsive.dart';

void main() {
  Future<int> columnsForWidth(WidgetTester tester, double width) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: Size(width, 900)),
          child: Builder(
            builder: (context) => Scaffold(
              body: Center(child: Text('${Responsive.productCols(context)}')),
            ),
          ),
        ),
      ),
    );
    return int.parse(tester.widget<Text>(find.byType(Text)).data!);
  }

  testWidgets('product grids use two columns on phones', (tester) async {
    expect(await columnsForWidth(tester, 390), 2);
  });

  testWidgets('product grids use three columns on tablets', (tester) async {
    expect(await columnsForWidth(tester, 800), 3);
  });

  testWidgets('product grids use four columns on desktop', (tester) async {
    expect(await columnsForWidth(tester, 1440), 4);
  });
}
