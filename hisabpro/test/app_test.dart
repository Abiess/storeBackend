import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hisabpro/main.dart';
import 'package:hisabpro/catalog.dart';

void main() {
  test('Fifty bilingual entries', () {
    expect(catalog.length, 50);
    for (final entry in catalog) {
      expect(entry.length, 3);
      expect(entry.every((s) => s.isNotEmpty), true);
    }
  });
  test('Decimals and half-up rounding per line', () {
    expect(hundredths('١٢٫٥'), 1250);
    expect(hundredths('1,25'), 125);
    expect(hundredths('-2'), isNull);
    expect(hundredths('1.001'), isNull);
    expect(amount(125, 102), 128);
    expect(decimal(amount(50, 1)), '0.01');
  });
  testWidgets('Quote and RTL switch', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(HisabPro(prefs, readHistory: () async => []));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.bolt));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '12,50');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.description_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Total  12.50 MAD'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reprendre · 12.50 MAD'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(find.text('Devis Atlas'))), TextDirection.rtl);
    expect(find.text('المجموع  12.50 MAD'), findsOneWidget);
  });
}
