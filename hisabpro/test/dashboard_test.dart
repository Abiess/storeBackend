import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabpro/dashboard.dart';
import 'package:hisabpro/archive.dart';

void main() {
  testWidgets('Dashboard totals and status changes use local snapshots', (tester) async {
    final entries = Future.value(<Entry>[
      {'id':'a','customer':'Amine','createdAt':'2026-10-12','cents':12050},
      {'id':'b','customer':'Sara','createdAt':'2026-10-11','cents':2500},
    ]);
    final statuses = {'b':'accepted'};
    await tester.pumpWidget(MaterialApp(home: Scaffold(body:
      StatefulBuilder(builder: (_, rebuild) => Dashboard(
        ar: false, entries: entries, clients: const [], draft: null,
        compose: () {}, retry: () {}, editClient: (_) {}, statuses: statuses,
        update: (id, status) => rebuild(() => statuses[id] = status),
      )))));
    await tester.pumpAndSettle();
    expect(find.text('145.50 MAD'), findsOneWidget);
    expect(find.text('Nouveau devis'), findsOneWidget);
    await tester.tap(find.byTooltip('Modifier le statut').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'Accepté'));
    await tester.pumpAndSettle();
    expect(statuses['a'], 'accepted');
    await tester.tap(find.text('Brouillon'));
    await tester.pumpAndSettle();
    expect(find.text('Aucun devis avec ce statut'), findsOneWidget);
  });
}
