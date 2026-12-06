import 'package:flutter_test/flutter_test.dart';
import 'package:hisabdar/main.dart';
void main() {
 testWidgets('Home opens and navigation works', (tester) async {
  await tester.pumpWidget(const HisabDar());
  await tester.pumpAndSettle();
  expect(find.text('HisabDar'), findsOneWidget);
  await tester.tap(find.text('Zahlungen').last);
  await tester.pumpAndSettle();
  expect(find.text('Noch keine Daten geladen'), findsOneWidget);
 });
}
