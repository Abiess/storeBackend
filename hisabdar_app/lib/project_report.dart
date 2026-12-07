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
  pw.TextStyle style(double size, {PdfColor? color}) => pw.TextStyle(
    font: font,
    fontFallback: [fallback],
    fontSize: size,
    color: color ?? PdfColors.blueGrey900,
  );

  pw.Widget amountRow(String key, String amount) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 3),
    child: pw.Row(
      children: [
        pw.Expanded(child: pw.Text(labels[key]!, style: style(10))),
        pw.Text(amount, style: style(10)),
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
      footer: (context) => pw.Text(
        'HisabDar · ${context.pageNumber}',
        style: style(8, color: PdfColors.blueGrey500),
      ),
      build: (context) => [
        pw.Text('HisabDar', style: style(13, color: PdfColors.green700)),
        pw.SizedBox(height: 8),
        pw.Text(labels['projectReport']!, style: style(20)),
        pw.Text(projectName, style: style(16)),
        pw.SizedBox(height: 4),
        pw.Text(
          '${labels['reportDate']}: ${DateFormat.yMd(locale).format(generatedAt)}',
          style: style(9, color: PdfColors.blueGrey600),
        ),
        pw.SizedBox(height: 20),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColors.green50,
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
                pw.Text(contract.title, style: style(12)),
                pw.Text(
                  contract.contractor,
                  style: style(9, color: PdfColors.blueGrey600),
                ),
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
