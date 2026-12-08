import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabdar/api.dart';
import 'package:hisabdar/editor.dart';
import 'package:hisabdar/strings.dart';
import 'package:hisabdar/trades.dart';

void main() {
  testWidgets('A selected trade follows the app language', (tester) async {
    for (final (language, expected) in [
      ('de', 'Elektriker'),
      ('fr', 'Électricien'),
      ('ar', 'كهربائي'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          supportedLocales: locales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Builder(
            builder: (context) =>
                Text(tradeLabel(context, tradeCode('electrician'))),
          ),
        ),
      );
      expect(find.text(expected), findsOneWidget);
    }
    expect(selectedTrade('Électricien'), tradeCode('electrician'));
    expect(selectedTrade('Elektrik'), 'other');
  });

  testWidgets('A custom trade can still be saved', (tester) async {
    Json? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => edit(
                context,
                title: 'contractor',
                fields: const [Field('trade', max: 100, optional: true)],
                save: (value) async => saved = value,
                expire: () {},
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sonstiges – selbst eingeben'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Sonstiges – selbst eingeben').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Lehmbauer');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(saved?['trade'], 'Lehmbauer');
  });
}
