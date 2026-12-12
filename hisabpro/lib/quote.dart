import 'catalog.dart';

bool labour(Map line) => line['labour'] ?? (line['id'] >= 40);
int lineTotal(Map line) => amount(line['qty'], line['price']);

class Totals {
  final int materials, services, discount, tax;
  int get subtotal => materials + services;
  int get total => subtotal - discount + tax;

  Totals._(this.materials, this.services, this.discount, this.tax);

  factory Totals(List lines, int rebate, int vat) {
    if (rebate < 0 || rebate > 10000 || vat < 0 || vat > 10000) {
      throw RangeError('Percentage outside 0–100');
    }
    int group(bool service) => lines.where((l) => labour(l) == service)
        .fold<int>(0, (a, l) => a + lineTotal(l));
    int percent(int cents, int rate) =>
        (cents ~/ 10000) * rate + (cents % 10000 * rate + 5000) ~/ 10000;
    final m = group(false), s = group(true);
    final d = percent(m + s, rebate);
    return Totals._(m, s, d, percent(m + s - d, vat));
  }
}

String day(DateTime date) => date.toIso8601String().substring(0, 10);

void identify(Map data, DateTime now) {
  if (data['number'] != null) return;
  final key = 'sequence-${now.year}';
  final next = (data[key] ?? 0) + 1;
  data[key] = next;
  data['number'] = 'DEV-${now.year}-${next.toString().padLeft(3, '0')}';
  data['issued'] = day(now);
  data['until'] ??= day(DateTime(now.year, now.month, now.day + 30));
}

const quoteFields = ['number', 'issued', 'until', 'rebate', 'vat', 'lines', 'client'];

void clearQuote(Map data) {
  for (final k in quoteFields) {
    data.remove(k);
  }
}

List<Map<String,dynamic>> latestVersions(List<Map<String,dynamic>> newestFirst) {
  final seen = <String>{};
  return newestFirst.where((r) => seen.add(r['snapshot']?['number'] ?? r['id'])).toList();
}
