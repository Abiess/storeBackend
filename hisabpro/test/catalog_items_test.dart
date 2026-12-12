import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabpro/main.dart';
import 'package:hisabpro/catalog.dart';
import 'package:hisabpro/catalog_items.dart';
import 'package:hisabpro/quote.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Every category has presets and agrees with billing type', () {
    final ids = List.generate(catalog.length, categoryOf);
    expect(ids.toSet().length, groups.length);
    for (var i = 0; i < ids.length; i++) {
      expect(ids[i] == 6, labour({'id':i}));
    }
    final item = {'name':'Pose','group':6,'unit':'h','price':5000};
    final line = copyToQuote(item,150,4500);
    item['price'] = 5500;
    item['name'] = 'Test';
    expect(line['name'],'Pose');
    expect(Totals([line],0,0).services,6750);
  });

  testWidgets('Custom price and favorite survive restart and filter', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    Future<void> open() async {
      await tester.pumpWidget(HisabPro(prefs,readHistory:() async => []));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.bolt));
      await tester.pumpAndSettle();
    }
    await open();
    await tester.tap(find.text('Ajouter au catalogue'));
    await tester.pumpAndSettle();
    for (final pair in ['Prise USB','pièce','45,50'].asMap().entries) {
      await tester.enterText(find.byType(TextFormField).at(pair.key),pair.value);
    }
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('45.50 MAD / pièce'),findsOneWidget);
    await tester.tap(find.byIcon(Icons.star_border));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await open();
    await tester.tap(find.text('Favoris'));
    await tester.pumpAndSettle();
    expect(find.text('Prise USB'),findsOneWidget);
    expect(find.byIcon(Icons.star),findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last,'40');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    final data = jsonDecode(prefs.getString('workspace1')!);
    expect(data['lines'].single['price'],4000);
    expect(data['catalogItems'].values.single['price'],4550);
  });
}
