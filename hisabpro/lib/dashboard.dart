import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'archive.dart';
import 'catalog.dart';
import 'quote.dart';

const navy = Color(0xff061535);
const stages = ['draft', 'sent', 'accepted', 'rejected'];

class Dashboard extends StatefulWidget {
  final void Function(Entry, bool)? restore;
  final bool ar;
  final Future<List<Entry>> entries;
  final Map statuses;
  final List clients;
  final String? draft;
  final VoidCallback compose;
  final VoidCallback retry;
  final void Function(int) editClient;
  final void Function(String, String) update;
  const Dashboard({super.key, required this.ar, required this.entries,
    required this.statuses, required this.clients, required this.draft,
    required this.compose, required this.retry, required this.editClient,
    required this.update, this.restore});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  String? filter;
  String t(String fr, String ar) => widget.ar ? ar : fr;
  String stage(Entry row) => widget.statuses[row['id']] ?? 'draft';
  String label(String s) => switch (s) {
    'sent' => t('Envoyé', 'مرسل'),
    'accepted' => t('Accepté', 'مقبول'),
    'rejected' => t('Refusé', 'مرفوض'),
    _ => t('Brouillon', 'مسودة'),
  };
  Color color(String s) => switch (s) {
    'sent' => const Color(0xff2054b6),
    'accepted' => const Color(0xff087353),
    'rejected' => const Color(0xffad293c),
    _ => const Color(0xff915000),
  };

  Future<void> share(Entry row) async {
    try {
      final bytes = await (await LocalArchive.open()).read(row['id']);
      await Printing.sharePdf(bytes: bytes, filename: 'Devis-${row["id"]}.pdf');
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t('PDF indisponible', 'الملف غير متاح'))));
    }
  }

  Widget heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700,
      fontSize: 18, color: navy)));

  Widget summary(List<Entry> rows) {
    final cents = rows.fold<int>(0, (v, row) => v + (row['cents'] as int));
    final accepted = rows.where((r) => stage(r) == 'accepted').length;
    final open = rows.where((r) => ['draft','sent'].contains(stage(r))).length;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(colors: [navy, Color(0xff153e82)],
          begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: DefaultTextStyle(style: const TextStyle(color: Colors.white, fontSize: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('Valeur des devis archivés', 'قيمة العروض المحفوظة')),
          const SizedBox(height: 8),
          FittedBox(fit: BoxFit.scaleDown, child: Text('${decimal(cents)} MAD',
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold))),
          const Divider(color: Colors.white30, height: 32),
          Wrap(spacing: 20, runSpacing: 12, children: [
            for (final item in [(rows.length,t('Total','الكل')),
              (open,t('En cours','قيد الانتظار')), (accepted,t('Acceptés','المقبولة'))])
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${item.$1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                Text(item.$2),
              ]),
          ]),
        ])),
    );
  }

  Widget quote(Entry row) {
    final status = stage(row);
    final date = DateTime.parse(row['createdAt']).toLocal();
    return Card(child: Column(children: [ListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 14, end: 4),
      onTap: () => share(row),
      title: Text(row['customer'], maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${decimal(row["cents"])} MAD', textDirection: TextDirection.ltr),
        if (row['snapshot'] != null) Text(row['snapshot']['number'], textDirection: TextDirection.ltr),
        Text(MaterialLocalizations.of(context).formatShortDate(date)),
      ]),
      trailing: PopupMenuButton<String>(
        tooltip: t('Modifier le statut', 'تغيير الحالة'),
        initialValue: status,
        onSelected: (s) => widget.update(row['id'], s),
        itemBuilder: (_) => [for (final s in stages)
          PopupMenuItem(value: s, child: Text(label(s), style: TextStyle(color: color(s))))],
        child: Container(padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label(status), style: TextStyle(color: color(status), fontWeight: FontWeight.w600)),
            Icon(Icons.expand_more, color: color(status), size: 18),
          ])),
      ),
    ),
    if (row['snapshot'] != null && widget.restore != null)
      Wrap(children: [
        TextButton.icon(onPressed: () => widget.restore!(row,true),
          icon: const Icon(Icons.edit_outlined),label: Text(t('Modifier','تعديل'))),
        TextButton.icon(onPressed: () => widget.restore!(row,false),
          icon: const Icon(Icons.copy),label: Text(t('Dupliquer','نسخ'))),
      ]),
    ]));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Entry>>(
    future: widget.entries,
    builder: (context, snap) {
      final rows = latestVersions(snap.data ?? <Entry>[]);
      final visible = rows.where((r) => filter == null || stage(r) == filter).toList();
      final top = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (snap.hasError)
          TextButton(onPressed: widget.retry, child: Text(t('Recharger les devis','إعادة تحميل العروض')))
        else if (snap.connectionState == ConnectionState.waiting)
          const LinearProgressIndicator()
        else summary(rows),
        const SizedBox(height: 14),
        FilledButton.icon(onPressed: widget.compose,
          icon: Icon(widget.draft == null ? Icons.add : Icons.edit_outlined),
          label: Text(widget.draft == null ? t('Nouveau devis','عرض سعر جديد') :
            '${t("Reprendre","متابعة")} · ${widget.draft}')),
        if (widget.clients.isNotEmpty) ...[
          heading(t('Derniers clients ajoutés','آخر الزبائن المضافين')),
          Card(child: Column(children: [
            for (var i = widget.clients.length - 1; i >= 0 && i >= widget.clients.length - 3; i--)
              ListTile(leading: const Icon(Icons.person_outline, color: navy),
                title: Text(widget.clients[i][0], maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.edit_outlined, size: 18),
                onTap: () => widget.editClient(i)),
          ])),
        ],
        heading(t('Devis sur ce téléphone','العروض على هذا الهاتف')),
        if (rows.isNotEmpty)
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            for (final s in <String?>[null,...stages])
              Padding(padding: const EdgeInsetsDirectional.only(end: 6),
                child: ChoiceChip(label: Text(s == null ? t('Tous','الكل') : label(s)),
                  selected: filter == s, onSelected: (_) => setState(() => filter = s))),
          ])),
        if (visible.isEmpty && snap.hasData)
          Card(child: Padding(padding: const EdgeInsets.all(20),
            child: Text(rows.isEmpty
              ? t('Enregistrez un devis avec « Archiver le PDF » pour le retrouver ici.',
                  'اختر «حفظ في السجل» ليظهر عرض السعر هنا.')
              : t('Aucun devis avec ce statut','لا يوجد عرض بهذه الحالة')))),
      ]);
      return ListView.builder(padding: const EdgeInsets.all(16),
        itemCount: visible.length + 1,
        itemBuilder: (_, i) => i == 0 ? top : quote(visible[i - 1]));
    });
}
