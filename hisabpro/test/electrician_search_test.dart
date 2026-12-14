import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabpro/electrician_search.dart';
import 'package:hisabpro/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('matches all filters, returns at most three results, handles no match', () {
    expect(demoElectricians, hasLength(5));
    expect(matchDemoElectricians(job: ElectricalJob.renovation), hasLength(3));
    expect(matchDemoElectricians(job: ElectricalJob.renovation, thisWeek: true,
      companiesOnly: true, similarProjects: true).single.area, 'Maarif');
    expect(matchDemoElectricians(job: ElectricalJob.repair, area: 'Anfa'), isEmpty);
  });

  testWidgets('open the demo finder from the app and adjust availability', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(HisabPro(prefs, readHistory: () async => []));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Trouver un électricien'));
    await tester.pumpAndSettle();
    expect(find.text('Casablanca · Mode démo'), findsOneWidget);
    expect(find.text('Atlas Élec Démo'), findsOneWidget);
    final available = find.widgetWithText(SwitchListTile, 'Disponible cette semaine');
    await tester.ensureVisible(available);
    await tester.tap(available);
    await tester.pumpAndSettle();
    expect(find.text('Atlas Élec Démo'), findsOneWidget);
    expect(find.text('Anfa Installations Démo'), findsNothing);
    expect(find.text('Aïn Sebaâ Élec Démo'), findsNothing);
  });
}
