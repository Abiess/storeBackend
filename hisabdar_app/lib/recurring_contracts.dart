import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'api.dart';
import 'attachments.dart';
import 'editor.dart';
import 'strings.dart';

const recurringPath = '/api/construction/recurring-contracts';

const _copy = <String, (String, String, String)>{
  'contracts': ('Meine Verträge', 'Mes contrats', 'عقودي'),
  'add': ('Vertrag hinzufügen', 'Ajouter un contrat', 'إضافة عقد'),
  'edit': ('Vertrag bearbeiten', 'Modifier le contrat', 'تعديل العقد'),
  'empty': ('Noch keine Verträge', 'Aucun contrat', 'لا توجد عقود بعد'),
  'due': ('Diesen Monat fällig', 'À payer ce mois-ci', 'المستحق هذا الشهر'),
  'average': ('Pro Monat im Schnitt', 'Moyenne mensuelle', 'المتوسط الشهري'),
  'noDue': ('Diesen Monat nichts fällig', 'Aucun paiement ce mois-ci', 'لا دفعات هذا الشهر'),
  'billing': ('Zahlungsrhythmus', 'Fréquence de paiement', 'وتيرة الدفع'),
  'monthly': ('Monatlich', 'Mensuel', 'شهري'),
  'quarterly': ('Vierteljährlich', 'Trimestriel', 'ربع سنوي'),
  'semiannual': ('Halbjährlich', 'Semestriel', 'نصف سنوي'),
  'yearly': ('Jährlich', 'Annuel', 'سنوي'),
  'insurance': ('Versicherung', 'Assurance', 'التأمين'),
  'internet': ('Internet & Mobilfunk', 'Internet et mobile', 'الإنترنت والهاتف'),
  'utilities': ('Strom & Wasser', 'Énergie et eau', 'الطاقة والماء'),
  'bank': ('Bank', 'Banque', 'البنك'),
  'other': ('Sonstiges', 'Autre', 'أخرى'),
  'category': ('Kategorie', 'Catégorie', 'الفئة'),
  'firstDue': ('Erste Fälligkeit', 'Première échéance', 'أول استحقاق'),
  'nextDue': ('Nächste Abbuchung', 'Prochain prélèvement', 'الخصم القادم'),
  'term': ('Laufzeit', 'Durée du contrat', 'مدة العقد'),
  'startsOn': ('Gültig ab', 'Valable à partir du', 'صالح ابتداءً من'),
  'endsOn': ('Gültig bis', 'Valable jusqu’au', 'صالح إلى'),
  'cancelBy': ('Kündigen bis', 'Date limite de résiliation', 'آخر موعد للإلغاء'),
  'reference': ('Vertragsnummer', 'Numéro de contrat', 'رقم العقد'),
  'renewal': ('Verlängerung', 'Renouvellement', 'التجديد'),
  'documents': ('Dokumente', 'Documents', 'المستندات'),
  'noDocs': ('Noch keine Dokumente', 'Aucun document', 'لا توجد مستندات بعد'),
  'addDocument': ('Dokument hinzufügen', 'Ajouter un document', 'إضافة مستند'),
  'invalidDate': ('Bitte ein gültiges Datum eingeben.', 'Saisissez une date valide.', 'أدخل تاريخًا صالحًا.'),
  'prev': ('Vorheriger Monat', 'Mois précédent', 'الشهر السابق'),
  'next': ('Nächster Monat', 'Mois suivant', 'الشهر التالي'),
  'deadlineSoon': ('Kündigungsfrist in den nächsten 30 Tagen', 'Résiliation dans les 30 prochains jours', 'مهلة الإلغاء خلال 30 يومًا'),
};

String recurringText(BuildContext context, String key) {
  final entry = _copy[key]!;
  return switch (context.language) {
    'fr' => entry.$2,
    'ar' => entry.$3,
    _ => entry.$1,
  };
}

const _cycles = {1: 'monthly', 3: 'quarterly', 6: 'semiannual', 12: 'yearly'};
const _categories = ['insurance', 'internet', 'utilities', 'bank', 'other'];
const _currencies = ['EUR', 'MAD'];

DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);
int _monthNumber(DateTime date) => date.year * 12 + date.month;
DateTime? _date(Json item, String key) {
  final value = item[key] as String?;
  return value == null ? null : DateTime.parse(value);
}

DateTime? recurringDueInMonth(Json item, DateTime month) {
  final first = _date(item, 'firstDue')!;
  final offset = _monthNumber(month) - _monthNumber(first);
  if (offset < 0 || offset % (item['intervalMonths'] as int) != 0) return null;
  final lastDay = DateTime(month.year, month.month + 1, 0).day;
  final due = DateTime(month.year, month.month,
      first.day > lastDay ? lastDay : first.day);
  final end = _date(item, 'endsOn');
  if (end != null && due.isAfter(end)) return null;
  return due;
}

DateTime? _nextDue(Json item, DateTime now) {
  final first = _date(item, 'firstDue')!;
  final start = first.isAfter(now) ? first : now;
  final month = DateTime(start.year, start.month);
  for (var i = 0; i <= 12; i++) {
    final due = recurringDueInMonth(item, DateTime(month.year, month.month + i));
    if (due != null && !due.isBefore(now)) return due;
  }
  return null;
}

BigInt _amount(Json item) {
  final parts = (item['amountDecimal'] as String).split('.');
  return BigInt.parse(parts[0] + (parts.length > 1 ? parts[1] : '').padRight(2, '0'));
}

BigInt recurringMonthlyAverage(Iterable<Json> items, DateTime month) {
  final first = DateTime(month.year, month.month);
  final last = DateTime(month.year, month.month + 1, 0);
  final yearly = items.fold<BigInt>(BigInt.zero, (total, item) {
    final start = _date(item, 'startsOn') ?? _date(item, 'firstDue')!;
    final end = _date(item, 'endsOn');
    if (start.isAfter(last) || (end != null && end.isBefore(first))) return total;
    return total + _amount(item) * BigInt.from(12 ~/ (item['intervalMonths'] as int));
  });
  return (yearly + BigInt.from(6)) ~/ BigInt.from(12);
}

String _shortDate(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatCompactDate(date);

Future<bool> _editContract(BuildContext context, ConstructionApi api,
    VoidCallback expire, [Json? item]) {
  final today = DateTime.now();
  return edit(
    context,
    title: item == null ? 'rcAdd' : 'rcEdit',
    expire: expire,
    fields: [
      Field('title', value: item?['title'], max: 200),
      Field('provider', value: item?['provider'], max: 200, providerPicker: true),
      Field('category', label: 'rcCategory', value: item?['category'] ?? 'insurance',
        options: {for (final key in _categories) key: recurringText(context, key)}),
      Field('currency', value: item?['currency'] ?? 'EUR',
        options: {for (final currency in _currencies) currency: currency}),
      amountField('amount', value: item?['amountDecimal'], positive: true),
      Field('intervalMonths', label: 'rcBilling', value: item?['intervalMonths'] ?? 1,
        options: {for (final cycle in _cycles.entries) cycle.key: recurringText(context, cycle.value)}),
      for (final (key, label) in [
        ('firstDue', 'rcFirstDue'), ('startsOn', 'rcStartsOn'),
        ('endsOn', 'rcEndsOn'), ('cancelBy', 'rcCancelBy'),
      ])
        Field(key, label: label,
          value: item?[key] ?? (key == 'firstDue' && item == null ? today.toIso8601String().split('T').first : null),
          optional: key != 'firstDue', max: 10,
          keyboard: TextInputType.text,
          validate: (text) {
            if (text.isEmpty) return null;
            final date = DateTime.tryParse(text);
            return date != null && date.toIso8601String().split('T').first == text
                ? null : 'rcInvalidDate';
          }),
      Field('reference', label: 'rcReference', value: item?['reference'], max: 100, optional: true),
      Field('renewal', label: 'rcRenewal', value: item?['renewal'], max: 100, optional: true),
    ],
    save: (input) async {
      input['amount'] = decimalInput(input['amount'] as String);
      for (final key in ['startsOn', 'endsOn', 'cancelBy', 'reference', 'renewal']) {
        if (input[key] == '') input[key] = null;
      }
      await api.save(item == null ? recurringPath : '$recurringPath/${item['id']}',
        input, update: item != null);
    },
  );
}

class RecurringContractsPage extends StatefulWidget {
  const RecurringContractsPage({super.key, required this.api, required this.expire});
  final ConstructionApi api;
  final VoidCallback expire;

  @override
  State<RecurringContractsPage> createState() => _RecurringContractsPageState();
}

class _RecurringContractsPageState extends State<RecurringContractsPage> {
  late Future<List<Json>> _data = _load();
  DateTime _month = _day(DateTime.now());

  Future<List<Json>> _load() async {
    try {
      return await widget.api.list(recurringPath);
    } on ApiException catch (error) {
      if (mounted && error.status == 401) widget.expire();
      rethrow;
    }
  }

  Future<void> _reload() async {
    final result = _load();
    setState(() => _data = result);
    try { await result; } catch (_) { /* Shown in FutureBuilder. */ }
  }

  void _shift(int value) => setState(() =>
      _month = DateTime(_month.year, _month.month + value));

  Future<void> _open(Json item) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _RecurringDetails(item, widget.api, widget.expire),
    ));
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(recurringText(context, 'contracts'))),
    floatingActionButton: FloatingActionButton.extended(
      icon: const Icon(Icons.add),
      label: Text(recurringText(context, 'add')),
      onPressed: () async {
        if (await _editContract(context, widget.api, widget.expire) && mounted) {
          await _reload();
        }
      },
    ),
    body: FutureBuilder<List<Json>>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: TextButton(onPressed: _reload, child: Text(context.t('retry'))));
        }
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final items = snapshot.data!;
        final currencies = _currencies.where((c) => items.any((i) => i['currency'] == c));
        final due = items.where((i) => recurringDueInMonth(i, _month) != null).toList()
          ..sort((a, b) => recurringDueInMonth(a, _month)!.compareTo(recurringDueInMonth(b, _month)!));
        final others = items.where((i) => recurringDueInMonth(i, _month) == null);
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
            children: [
              Row(children: [
                IconButton(icon: const Icon(Icons.chevron_left), tooltip: recurringText(context, 'prev'), onPressed: () => _shift(-1)),
                Expanded(child: Text(DateFormat.yMMMM(context.language).format(_month), textAlign: TextAlign.center)),
                IconButton(icon: const Icon(Icons.chevron_right), tooltip: recurringText(context, 'next'), onPressed: () => _shift(1)),
              ]),
              for (final c in currencies)
                _Summary(
                  amount: context.money(due.where((i) => i['currency'] == c).fold<BigInt>(BigInt.zero, (sum, i) => sum + _amount(i)), c),
                  label: recurringText(context, 'due'),
                  secondary: '${context.money(recurringMonthlyAverage(items.where((i) => i['currency'] == c), _month), c)} · ${recurringText(context, 'average')}',
                ),
              if (items.isEmpty) Center(child: Text(recurringText(context, 'empty'))),
              if (items.isNotEmpty && due.isEmpty)
                ListTile(title: Text(recurringText(context, 'noDue'))),
              for (final item in [...due, ...others])
                Card(child: ListTile(
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: Text(item['title'] as String),
                  subtitle: Text([
                    item['provider'] as String,
                    if (recurringDueInMonth(item, _month) case final date?) _shortDate(context, date),
                  ].join(' · ')),
                  trailing: Text(recurringDueInMonth(item, _month) != null
                      ? context.money(_amount(item), item['currency'] as String) : '—'),
                  onTap: () => _open(item),
                )),
            ],
          ),
        );
      },
    ),
  );
}

class _Summary extends StatelessWidget {
  const _Summary({required this.amount, required this.label, required this.secondary});
  final String amount;
  final String label;
  final String secondary;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.primaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(amount, style: Theme.of(context).textTheme.headlineSmall),
        Text(label),
        const Divider(),
        Text(secondary),
      ]),
    ),
  );
}

class _RecurringDetails extends StatefulWidget {
  const _RecurringDetails(this.item, this.api, this.expire);
  final Json item;
  final ConstructionApi api;
  final VoidCallback expire;

  @override
  State<_RecurringDetails> createState() => _RecurringDetailsState();
}

class _RecurringDetailsState extends State<_RecurringDetails> {
  String get _docPath => '$recurringPath/${widget.item['id']}/documents';
  late Future<List<Json>> _files = _loadFiles();

  Future<List<Json>> _loadFiles() async {
    try {
      return await widget.api.list(_docPath);
    } on ApiException catch (error) {
      if (mounted && error.status == 401) widget.expire();
      rethrow;
    }
  }

  Future<void> _openFiles({bool addOnOpen = false}) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AttachmentsPage(
        api: widget.api, path: _docPath, paymentId: null,
        canEdit: true, expire: widget.expire, title: recurringText(context, 'documents'),
        addOnOpen: addOnOpen,
      ),
    ));
    if (mounted) setState(() => _files = _loadFiles());
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final next = _nextDue(item, _day(DateTime.now()));
    final cycle = _cycles[item['intervalMonths'] as int]!;
    final today = _day(DateTime.now());
    final cancel = _date(item, 'cancelBy');
    final deadlineSoon = cancel != null && !cancel.isBefore(today) &&
        !cancel.isAfter(DateTime(today.year, today.month, today.day + 30));
    return Scaffold(
      appBar: AppBar(title: Text(item['title'] as String)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(item['provider'] as String, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _Summary(
            amount: context.money(_amount(item), item['currency'] as String),
            label: next == null ? recurringText(context, cycle) : '${recurringText(context, 'nextDue')}: ${_shortDate(context, next)}',
            secondary: '${recurringText(context, cycle)} · ${context.money(
              (_amount(item) + BigInt.from((item['intervalMonths'] as int) ~/ 2)) ~/ BigInt.from(item['intervalMonths'] as int),
              item['currency'] as String)} · ${recurringText(context, 'average')}',
          ),
          if (deadlineSoon)
            ListTile(
              leading: const Icon(Icons.notifications_none),
              title: Text(recurringText(context, 'deadlineSoon')),
            ),
          ListTile(title: Text(recurringText(context, 'term'))),
          for (final key in ['startsOn', 'endsOn', 'cancelBy'])
            if (_date(item, key) case final day?)
              ListTile(title: Text(recurringText(context, key)), trailing: Text(_shortDate(context, day))),
          for (final key in ['renewal', 'reference'])
            if (item[key] case final String value when value.isNotEmpty)
              ListTile(title: Text(recurringText(context, key)), subtitle: Text(value)),
          ListTile(title: Text(recurringText(context, 'documents'))),
          FutureBuilder<List<Json>>(
            future: _files,
            builder: (context, snapshot) => Column(children: [
              if (snapshot.data?.isEmpty == true)
                Text(recurringText(context, 'noDocs')),
              for (final file in snapshot.data ?? <Json>[])
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(file['name'] as String),
                  onTap: () => _openFiles(),
                ),
              TextButton.icon(
                onPressed: () => _openFiles(addOnOpen: true),
                icon: const Icon(Icons.add),
                label: Text(recurringText(context, 'addDocument')),
              ),
            ]),
          ),
          OutlinedButton(
            onPressed: () async {
              final changed = await _editContract(context, widget.api, widget.expire, item);
              if (changed && context.mounted) Navigator.of(context).pop();
            },
            child: Text(recurringText(context, 'edit')),
          ),
        ],
      ),
    );
  }
}
