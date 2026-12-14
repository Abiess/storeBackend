import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabpro/electrician_search.dart';

void main() {
  testWidgets('demo registration simulates phone and submits fictional data', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ElectricianSearch(ar: false)));
    await tester.tap(find.text('Je suis artisan'));
    await tester.pumpAndSettle();
    final submit = find.byKey(const ValueKey('simulate-submit'));
    const name = ValueKey('artisan-name');
    const area = ValueKey('artisan-area');
    const services = ValueKey('artisan-services');
    await tester.ensureVisible(submit);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    final phone = find.byKey(const ValueKey('simulate-phone'));
    await tester.ensureVisible(phone);
    await tester.tap(phone);
    await tester.pumpAndSettle();
    for (final (key, value) in [(name,'Artisan Démo'),(area,'Maarif'),(services,'Rénovation')]) {
      final field = find.byKey(key);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Simulation terminée'), findsOneWidget);
    await tester.tap(find.text('Retour à la recherche'));
    await tester.pumpAndSettle();
    expect(find.text('Artisan Démo'), findsNothing);
  });

  testWidgets('registration respects Arabic direction and labels', (tester) async {
    await tester.pumpWidget(MaterialApp(
      builder: (_, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const ElectricianSearch(ar: true)));
    await tester.tap(find.text('أنا حرفي'));
    await tester.pumpAndSettle();
    final title = find.text('الدار البيضاء، تسجيل تجريبي');
    expect(title, findsOneWidget);
    expect(Directionality.of(tester.element(title)), TextDirection.rtl);
  });
}
