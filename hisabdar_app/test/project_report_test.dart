import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hisabdar/project_report.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Arabic project report with many contracts is a valid PDF', () async {
    final pdf = await buildProjectReport(
      projectName: 'المنزل',
      locale: 'ar',
      generatedAt: DateTime(2026, 12, 7),
      labels: const {
        'projectReport': 'ملخص المشروع',
        'reportDate': 'بتاريخ',
        'contracts': 'العقود',
        'emptyContracts': 'لا توجد عقود',
        'agreed': 'المبلغ المتفق عليه',
        'paid': 'المدفوع',
        'remaining': 'المتبقي',
      },
      totals: const {
        'agreed': '30.000,00 MAD',
        'paid': '10.000,00 MAD',
        'remaining': '20.000,00 MAD',
      },
      contracts: List.generate(
        60,
        (i) => const ReportContract(
          title: 'أبواب',
          contractor: 'Khaled',
          agreed: '30.000,00 MAD',
          paid: '10.000,00 MAD',
          remaining: '20.000,00 MAD',
        ),
      ),
    );

    expect(utf8.decode(pdf.take(4).toList()), '%PDF');
    expect(pdf.length, greaterThan(1000));
  });
}
