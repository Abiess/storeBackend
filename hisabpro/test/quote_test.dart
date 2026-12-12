import 'package:flutter_test/flutter_test.dart';
import 'package:hisabpro/quote.dart';
import 'package:hisabpro/document.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final lines = [
    {'id':0, 'qty':125, 'price':102},
    {'name':'Pose', 'labour':true, 'unit':'h','qty':200,'price':5000},
  ];
  test('Round lines, apply discount, then TVA', () {
    final t = Totals(lines,1000,2000);
    expect([t.materials,t.services,t.discount,t.tax,t.total],[128,10000,1013,1823,10938]);
    expect(Totals(lines,10000,2000).total,0);
    expect(() => Totals(lines,0,10001),throwsRangeError);
  });
  test('Stable numbering, calendar validity and latest revision', () {
    final data = <String,dynamic>{};
    final date = DateTime(2026,12,12);
    identify(data,date);
    identify(data,date);
    expect(data['number'],'DEV-2026-001');
    expect(data['until'],'2027-01-11');
    clearQuote(data);
    identify(data,date);
    expect(data['number'],'DEV-2026-002');
    expect(latestVersions([
      {'id':'new','snapshot':data},{'id':'old','snapshot':data},{'id':'legacy'},
    ]).map((e) => e['id']),['new','legacy']);
  });
  for (final ar in [false,true]) {
    test('Generate multi-page PDF ar=$ar', () async {
      final bytes = await renderQuote({'ar':ar,'company':['Electro'], 'customer':['زبون'],
        'issued':'2026-12-12','until':'2027-01-11','number':'DEV-2026-001',
        'rebate':1000,'vat':2000,'lines':[for (var i=0;i<36;i++) ...lines]});
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });
  }
}
