import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'catalog.dart';
import 'quote.dart';

String description(Map l, bool ar) => l['name'] ?? catalog[l['id']][ar ? 1 : 0];
String measure(Map l, bool ar) {
  if (l['unit'] != null) return l['unit'];
  final u = catalog[l['id']][2];
  return ar ? const {'u':'وحدة','m':'م','h':'ساعة'}[u]! : u;
}

Future<Uint8List> renderQuote(Map q) async {
  final ar = q['ar'] == true;
  String t(String fr, String arabic) => ar ? arabic : fr;
  final font = pw.Font.ttf(await rootBundle.load('assets/DejaVuSans.ttf'));
  final pdf = pw.Document();
  final navy = PdfColor.fromInt(0xff061535);
  final pale = PdfColor.fromInt(0xffedf2fa);
  final totals = Totals(q['lines'], q['rebate'] ?? 0, q['vat'] ?? 0);
  String details(List c) => c.where((v) => v != '').join('\n');
  pw.Widget txt(String s, {double size = 10, bool latin = false, bool white = false}) =>
      pw.Text(s, textDirection: latin || !ar ? pw.TextDirection.ltr : pw.TextDirection.rtl,
        style: pw.TextStyle(fontSize: size, color: white ? PdfColors.white : navy));
  pw.Widget pair(String label, String value, {bool highlight = false}) => pw.Container(
    color: highlight ? navy : pale, padding: const pw.EdgeInsets.all(7),
    child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      txt(label, white: highlight), txt(value, latin: true, white: highlight),
    ]));
  pw.TableRow row(List<String> cells, {bool header = false}) => pw.TableRow(
    repeat: header, decoration: pw.BoxDecoration(color: header ? navy : PdfColors.white),
    children: [
      for (final i in (ar ? [3,2,1,0] : [0,1,2,3]))
        pw.Padding(padding: const pw.EdgeInsets.all(5),
          child: txt(cells[i], white: header, latin: !header && i > 1)),
    ]);
  pdf.addPage(pw.MultiPage(
    theme: pw.ThemeData.withFont(base: font),
    textDirection: ar ? pw.TextDirection.rtl : pw.TextDirection.ltr,
    margin: const pw.EdgeInsets.all(32),
    header: (_) => pair(t('DEVIS','عرض سعر'), q['number'], highlight: true),
    footer: (ctx) => txt('${q["number"]}     ${ctx.pageNumber} / ${ctx.pagesCount}', latin: true),
    build: (_) => [
      pw.SizedBox(height: 12),
      if (q['logo'] != null) pw.Image(pw.MemoryImage(base64Decode(q['logo'])), height: 46, width: 110),
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Expanded(child: txt(details(q['company']), size: 12)),
        pw.SizedBox(width: 14),
        pw.Expanded(child: txt('${t("Client","الزبون")}\n${details(q["customer"])}')),
      ]),
      pw.SizedBox(height: 12),
      pair(t('Date','التاريخ'), q['issued']),
      pair(t('Valable jusqu’au','صالح إلى'), q['until']),
      pw.SizedBox(height: 12),
      for (final service in [false,true])
        if ((q['lines'] as List).any((l) => labour(l) == service)) ...[
          pw.Table(columnWidths: {(ar ? 3 : 0): const pw.FlexColumnWidth(2.4)},
            defaultColumnWidth: const pw.FlexColumnWidth(), children: [
            row([service ? t('Main-d’œuvre','اليد العاملة') : t('Matériel','المواد'),
              t('Qté','الكمية'),t('Prix unit.','ثمن الوحدة'),t('Total','المجموع')],header:true),
            for (final l in q['lines']) if (labour(l) == service)
              row([description(l,ar), '${decimal(l["qty"])} ${measure(l,ar)}',
                decimal(l['price']), decimal(lineTotal(l))]),
          ]),
          pair(t('Sous-total','المجموع الفرعي'), '${decimal(service ? totals.services : totals.materials)} MAD'),
          pw.SizedBox(height: 12),
        ],
      pw.Column(children: [
        if ((q['rebate'] ?? 0) > 0) pair(t('Remise','الخصم'),
          '${decimal(q["rebate"])} %    -${decimal(totals.discount)} MAD'),
        if ((q['vat'] ?? 0) > 0) ...[
          pair(t('Base HT','قبل الضريبة'), '${decimal(totals.subtotal - totals.discount)} MAD'),
          pair(t('TVA','الضريبة على القيمة المضافة'), '${decimal(q["vat"])} %    ${decimal(totals.tax)} MAD'),
        ],
        pair(t('Total','المجموع'), '${decimal(totals.total)} MAD',highlight:true),
        pw.SizedBox(height: 18),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          txt(t('Signature de l’entreprise','توقيع الشركة')),
          txt(t('Bon pour accord · Signature du client','موافقة وتوقيع الزبون')),
        ]),
        pw.SizedBox(height: 46),
      ]),
    ]));
  return pdf.save();
}
