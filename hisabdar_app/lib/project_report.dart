import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class ReportContract {
  const ReportContract({
    required this.title,
    required this.contractor,
    required this.agreed,
    required this.paid,
    required this.remaining,
  });

  final String title;
  final String contractor;
  final String agreed;
  final String paid;
  final String remaining;
}

Future<Uint8List> buildProjectReport({
  required String projectName,
  required String locale,
  required DateTime generatedAt,
  required Map<String, String> labels,
  required Map<String, String> totals,
  required List<ReportContract> contracts,
}) async {
  await initializeDateFormatting(locale);
  final latin = pw.Font.ttf(
    await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
  );
  final arabic = pw.Font.ttf(
    await rootBundle.load('assets/fonts/NotoSansArabic-Regular.ttf'),
  );
  final rtl = locale == 'ar';
  final font = rtl ? arabic : latin;
  final fallback = rtl ? latin : arabic;
  final direction = rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;
  final arabicCharacters = RegExp(r'[\u0600-\u06ff]');
  pw.TextStyle style(double size, {PdfColor? color}) => pw.TextStyle(
    font: font,
    fontFallback: [fallback],
    fontSize: size,
    color: color ?? PdfColors.blueGrey900,
  );

  pw.Widget nameText(String value, double size, {PdfColor? color}) {
    final isArabic = arabicCharacters.hasMatch(value);
    return pw.Text(
      value,
      textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      style: pw.TextStyle(
        font: isArabic ? arabic : latin,
        fontFallback: [isArabic ? latin : arabic],
        fontSize: size,
        color: color ?? PdfColors.blueGrey900,
      ),
    );
  }

  pw.Widget amountRow(String key, String amount) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 3),
    child: pw.Row(
      children: [
        pw.Expanded(child: pw.Text(labels[key]!, style: style(10))),
        nameText(amount, 10),
      ],
    ),
  );

  final report = pw.Document();
  report.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      textDirection: direction,
      maxPages: 200,
      footer: (context) => nameText(
        'HisabDar · ${context.pageNumber}',
        8,
        color: PdfColors.blueGrey500,
      ),
      build: (context) => [
        nameText('HisabDar', 13, color: PdfColors.blue700),
        pw.SizedBox(height: 8),
        pw.Text(labels['projectReport']!, style: style(20)),
        nameText(projectName, 16),
        pw.SizedBox(height: 4),
        pw.Row(
          children: [
            pw.Text(
              '${labels['reportDate']}:',
              style: style(9, color: PdfColors.blueGrey600),
            ),
            pw.SizedBox(width: 4),
            nameText(
              DateFormat.yMd(locale).format(generatedAt),
              9,
              color: PdfColors.blueGrey600,
            ),
          ],
        ),
        pw.SizedBox(height: 20),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColors.blue50,
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Column(
            children: [
              for (final key in ['agreed', 'paid', 'remaining'])
                amountRow(key, totals[key]!),
            ],
          ),
        ),
        pw.SizedBox(height: 22),
        pw.Text(labels['contracts']!, style: style(15)),
        pw.SizedBox(height: 8),
        if (contracts.isEmpty)
          pw.Text(labels['emptyContracts']!, style: style(10)),
        for (final contract in contracts)
          pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 10),
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.blueGrey100),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                nameText(contract.title, 12),
                nameText(contract.contractor, 9, color: PdfColors.blueGrey600),
                pw.SizedBox(height: 6),
                amountRow('agreed', contract.agreed),
                amountRow('paid', contract.paid),
                amountRow('remaining', contract.remaining),
              ],
            ),
          ),
      ],
    ),
  );
  return report.save();
}
