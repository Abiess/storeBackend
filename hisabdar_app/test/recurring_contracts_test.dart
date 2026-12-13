import 'package:flutter_test/flutter_test.dart';
import 'package:hisabdar/api.dart';
import 'package:hisabdar/recurring_contracts.dart';

void main() {
  test('monthly average differs from scheduled annual payment', () {
    final insurance = <String, dynamic>{
      'amountDecimal': '480.00', 'firstDue': '2027-01-15', 'intervalMonths': 12,
      'endsOn': '2027-12-31',
    };
    final internet = <String, dynamic>{
      'amountDecimal': '35.00', 'firstDue': '2027-01-05', 'intervalMonths': 1,
    };
    final power = <String, dynamic>{
      'amountDecimal': '30.00', 'firstDue': '2027-01-10', 'intervalMonths': 1,
    };
    final items = <Json>[insurance, internet, power];
    expect(recurringMonthlyAverage(items, DateTime(2027, 1)), BigInt.from(10500));
    expect(recurringDueInMonth(insurance, DateTime(2027, 1)), DateTime(2027, 1, 15));
    expect(recurringDueInMonth(insurance, DateTime(2027, 2)), isNull);
    expect(recurringDueInMonth(insurance, DateTime(2028, 1)), isNull);
    expect(recurringMonthlyAverage(items, DateTime(2028, 1)), BigInt.from(6500));
  });

  test('short months clamp the day without shifting later payments', () {
    final item = <String, dynamic>{'firstDue': '2027-01-31', 'intervalMonths': 1};
    expect(recurringDueInMonth(item, DateTime(2027, 2)), DateTime(2027, 2, 28));
    expect(recurringDueInMonth(item, DateTime(2027, 3)), DateTime(2027, 3, 31));
    expect(recurringDueInMonth(item, DateTime(2026, 12)), isNull);
  });
}
