import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'catalog.dart';
import 'archive.dart';
import 'dashboard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(HisabPro(prefs));
}

class HisabPro extends StatefulWidget {
  final SharedPreferences prefs;
  final Future<List<Entry>> Function()? readHistory;
  const HisabPro(this.prefs, {super.key, this.readHistory});
  @override
  State<HisabPro> createState() => _Home();
}

class _Home extends State<HisabPro> {
  late final Map<String, dynamic> data =
      jsonDecode(widget.prefs.getString('workspace1') ?? '{}');
  List get clients => data.putIfAbsent('clients', () => []);
  List get lines => data.putIfAbsent('lines', () => []);
  Map get prices => data.putIfAbsent('prices', () => {});
  bool get ar => data['ar'] == true;
  String t(String fr, String arabic) => ar ? arabic : fr;
  int page = -1;
  Future<List<Entry>>? history;
  Future<List<Entry>> loadHistory() async => (await LocalArchive.open()).list();
  Map get statuses => data.putIfAbsent('statuses', () => {});
  String search = '';
  final messenger = GlobalKey<ScaffoldMessengerState>();

  void alert(String message) {
    messenger.currentState?.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> save() async {
    setState(() {});
    try {
      if (await widget.prefs.setString('workspace1', jsonEncode(data))) return;
    } catch (_) {}
    alert(t('Échec de sauvegarde', 'تعذر الحفظ'));
  }

  Future<List<String>?> form(BuildContext ctx, String title,
      List<String> labels, List<String> values, {bool numbers = false}) {
    final key = GlobalKey<FormState>();
    return showDialog<List<String>>(context: ctx, builder: (dialog) =>
      AlertDialog(title: Text(title), content: SingleChildScrollView(
        child: Form(key: key, child: Column(mainAxisSize: MainAxisSize.min,
          children: List.generate(labels.length, (i) => TextFormField(
            initialValue: values[i],
            maxLength: numbers ? 10 : 80,
            keyboardType: numbers ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            decoration: InputDecoration(labelText: labels[i]),
            onChanged: (v) => values[i] = v.trim(),
            validator: (v) {
              if (numbers) {
                final n = hundredths(v ?? '');
                if (n == null || (i == 0 && labels.length == 2 && n == 0)) {
                  return t('Valeur incorrecte', 'قيمة غير صالحة');
                }
              } else if (i == 0 && (v ?? '').trim().isEmpty) {
                return t('Champ requis', 'حقل مطلوب');
              }
              return null;
            },
          ))))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: Text(t('Annuler','إلغاء'))),
          FilledButton(onPressed: () {
            if (key.currentState!.validate()) Navigator.pop(dialog, values);
          }, child: Text(t('Enregistrer','حفظ'))),
        ]));
  }

  Future<void> contact(BuildContext ctx, {bool company = false, int? index}) async {
    final old = company ? data['company'] : index == null ? null : clients[index];
    final v = await form(ctx, company ? t('Entreprise','الشركة') : t('Client','الزبون'),
      [t('Nom','الاسم'), t('Téléphone','الهاتف'), t('Adresse','العنوان')],
      old == null ? ['', '', ''] : List<String>.from(old));
    if (v == null || !mounted) return;
    if (company) {
      data['company'] = v;
    } else if (index == null) {
      clients.add(v);
      data['client'] = clients.length - 1;
    } else {
      clients[index] = v;
    }
    await save();
  }

  String get priceLabel => t('Prix unitaire (MAD)','ثمن الوحدة (MAD)');
  String name(int i) => catalog[i][ar ? 1 : 0];
  String unit(int i) => ar ? const {'u':'وحدة','m':'م','h':'ساعة'}[catalog[i][2]]! : catalog[i][2];

  Future<void> editLine(BuildContext ctx, int i, [int? index]) async {
    final old = index == null ? null : lines[index];
    final price = old?['price'] ?? prices['$i'];
    final v = await form(ctx, name(i), [t('Quantité','الكمية') + ' (${unit(i)})', priceLabel],
      [old == null ? '1' : decimal(old['qty']), price == null ? '' : decimal(price)], numbers: true);
    if (v == null || !mounted) return;
    final row = {'id': i, 'qty': hundredths(v.first)!, 'price': hundredths(v.last)!};
    if (index == null) {
      lines.add(row);
      prices.putIfAbsent('$i', () => row['price']);
      alert(t('Ajouté au devis','تمت الإضافة إلى عرض السعر'));
    } else {
      lines[index] = row;
    }
    await save();
  }

  int sum(Map row) => amount(row['qty'], row['price']);
  String get total => '${decimal(lines.fold<int>(0, (a, b) => a + sum(b)))} MAD';
  String get quote => t('Devis','عرض السعر');
  String get totalLabel => t('Total','المجموع');
  String get clientLabel => t('Client','الزبون');

  Future<void> share({bool archive = false}) async {
    try {
      final font = pw.Font.ttf(await rootBundle.load('assets/DejaVuSans.ttf'));
      final pdf = pw.Document();
      final logo = data['logo'];
      final client = clients[data['client']];
      final now = DateTime.now();
      final date = now.toIso8601String().substring(0, 10);
      String details(List c) => c.where((v) => v != '').join('\n');
      final rows = [
        [t('Désignation','البيان'),t('Quantité','الكمية'), 'MAD', totalLabel],
        for (final l in lines)
          [name(l['id']), '${decimal(l['qty'])} ${unit(l['id'])}', decimal(l['price']), decimal(sum(l))],
      ];
      pdf.addPage(pw.MultiPage(
        theme: pw.ThemeData.withFont(base: font, bold: font),
        textDirection: ar ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (_) => [
          if (logo != null) pw.Image(pw.MemoryImage(base64Decode(logo)), height: 54),
          pw.Text(details(data['company'])),
          pw.SizedBox(height: 16),
          pw.Text('$quote   $date', style: pw.TextStyle(fontSize: 22)),
          pw.Text('$clientLabel\n${details(client)}'),
          pw.SizedBox(height: 18),
          pw.Table(children: [
            for (final row in rows) pw.TableRow(repeat: row == rows.first, children: [
              for (final cell in (ar ? row.reversed : row))
                pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(cell)),
            ]),
          ]),
          pw.Divider(),
          pw.Text('$totalLabel   $total', style: pw.TextStyle(fontSize: 18)),
        ]));
      final bytes = await pdf.save();
      if (archive) {
        await (await LocalArchive.open()).save(client[0], lines.fold<int>(0, (a,b) => a + sum(b)), bytes);
        history = null;
        alert(t('PDF enregistré dans l’historique', 'تم حفظ الملف في السجل'));
      } else {
        await Printing.sharePdf(bytes: bytes, filename: 'Devis-$date.pdf');
      }
    } catch (_) {
      alert(t('Erreur PDF','خطأ في الملف'));
    }
  }

  Future<void> pickLogo() async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery,
          maxWidth: 480, maxHeight: 480, imageQuality: 85);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 700000 || !(bytes[0] == 137 || bytes[0] == 255)) {
        alert(t('Choisir un PNG ou JPEG de moins de 700 Ko','اختر صورة PNG أو JPEG أقل من 700 كيلوبايت'));
        return;
      }
      if (!mounted) return;
      data['logo'] = base64Encode(bytes);
      await save();
    } catch (_) {
      alert(t('Image indisponible','الصورة غير متاحة'));
    }
  }

  Widget body(BuildContext ctx) {
    if (page == -1) {
      return Dashboard(ar: ar, entries: history ??= widget.readHistory?.call() ?? loadHistory(),
        statuses: statuses, clients: clients, draft: lines.isEmpty ? null : total,
        compose: () => setState(() => page = 0),
        retry: () => setState(() => history = null),
        editClient: (i) => contact(ctx, index: i),
        update: (id, status) { statuses[id] = status; save(); });
    }
    final company = data['company'];
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (page == 0) ...[
        DropdownButtonFormField<int>(
          key: ValueKey(data['client']),
          initialValue: data['client'], isExpanded: true,
          decoration: InputDecoration(labelText: clientLabel),
          items: [for (var i = 0; i < clients.length; i++)
            DropdownMenuItem(value: i, child: Text(clients[i][0]))],
          onChanged: (i) { data['client'] = i; save(); }),
        TextButton.icon(onPressed: () => contact(ctx), icon: const Icon(Icons.person_add_alt),
          label: Text(t('Nouveau client','زبون جديد'))),
        for (var j = 0; j < lines.length; j++)
          Card(child: ListTile(title: Text(name(lines[j]['id'])),
            subtitle: Text('${decimal(lines[j]['qty'])} ${unit(lines[j]['id'])} × ${decimal(lines[j]['price'])}\n${decimal(sum(lines[j]))} MAD'),
            onTap: () => editLine(ctx, lines[j]['id'], j),
            trailing: IconButton(icon: const Icon(Icons.close), onPressed: () { lines.removeAt(j); save(); }))),
        OutlinedButton.icon(onPressed: () => setState(() => page = 1),
          icon: const Icon(Icons.add), label: Text(t('Ajouter une ligne','إضافة بند'))),
        Padding(padding: const EdgeInsets.symmetric(vertical: 22),
          child: Text('$totalLabel  $total', style: Theme.of(ctx).textTheme.headlineSmall)),
        if (company == null) TextButton(onPressed: () => contact(ctx, company: true),
          child: Text(t('Compléter le profil entreprise','أكمل بيانات الشركة'))),
        FilledButton.icon(onPressed: company != null && data['client'] != null && lines.isNotEmpty ? share : null,
          icon: const Icon(Icons.share), label: Text(t('Partager le PDF','مشاركة PDF'))),
        OutlinedButton.icon(
          onPressed: company != null && data['client'] != null && lines.isNotEmpty
              ? () => share(archive: true) : null,
          icon: const Icon(Icons.save_outlined), label: Text(t('Archiver le PDF','حفظ في السجل'))),
        if (lines.isNotEmpty) TextButton(onPressed: () async {
          final ok = await showDialog<bool>(context: ctx, builder: (d) => AlertDialog(
            title: Text(t('Effacer le devis actuel ?','مسح عرض السعر الحالي؟')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d), child: Text(t('Annuler','إلغاء'))),
              TextButton(onPressed: () => Navigator.pop(d,true), child: Text(t('Effacer','مسح'))),
            ]));
          if (ok == true && mounted) { lines.clear(); data.remove('client'); save(); }
        }, child: Text(t('Nouveau devis','عرض سعر جديد'))),
      ] else if (page == 1) ...[
        TextField(decoration: InputDecoration(prefixIcon: const Icon(Icons.search),
          hintText: t('Rechercher','بحث')), onChanged: (v) => setState(() => search = v.trim().toLowerCase())),
        for (var i = 0; i < catalog.length; i++)
          if (catalog[i].join(' ').toLowerCase().contains(search))
            ListTile(title: Text(name(i)), onTap: () async {
              final v = await form(ctx, name(i), [priceLabel],
                [prices['$i'] == null ? '' : decimal(prices['$i'])], numbers: true);
              if (v != null && mounted) { prices['$i'] = hundredths(v.first); save(); }
            }, subtitle: Text(prices['$i'] == null ? t('Définir le prix','تحديد الثمن') :
              '${decimal(prices['$i'])} MAD / ${unit(i)}'),
              trailing: IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => editLine(ctx,i))),
      ] else if (page == 2) ...[
        FilledButton(onPressed: () => contact(ctx), child: Text(t('Nouveau client','زبون جديد'))),
        for (var i = 0; i < clients.length; i++)
          ListTile(title: Text(clients[i][0]), subtitle: Text(clients[i][1]),
            trailing: const Icon(Icons.edit_outlined), onTap: () => contact(ctx,index:i)),
      ] else ...[
        if (data['logo'] != null) Image.memory(base64Decode(data['logo']),height:100),
        TextButton(onPressed: pickLogo, child: Text(t('Choisir le logo','اختيار الشعار'))),
        ListTile(title: Text(company?[0] ?? t('Entreprise','الشركة')),
          subtitle: Text(company == null ? '' : '${company[1]}\n${company[2]}'),
          trailing: const Icon(Icons.edit_outlined), onTap: () => contact(ctx,company:true)),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, scaffoldMessengerKey: messenger,
    locale: Locale(ar ? 'ar' : 'fr'),
    supportedLocales: const [Locale('fr'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white, indicatorColor: Color(0xffdce9ff),
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff061535),
        primary: const Color(0xff061535),
      ),
      scaffoldBackgroundColor: const Color(0xfff7f9fc),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xff061535),
        foregroundColor: Colors.white,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 21,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xffdce2e9)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    home: Scaffold(appBar: AppBar(title: const Text('HisabPro'), actions: [
      Builder(builder: (ctx) => IconButton(icon: const Icon(Icons.history),
        tooltip: t('Historique','السجل'),
        onPressed: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => ArchivePage(ar))))),
      TextButton(style: TextButton.styleFrom(foregroundColor: Colors.white), onPressed: () { data['ar'] = !ar; save(); }, child: Text(ar ? 'FR' : 'العربية')),
    ]), body: Builder(builder: body),
    bottomNavigationBar: NavigationBar(selectedIndex: page + 1,
      onDestinationSelected: (i) => setState(() { if (page != i - 1) search = ''; page = i - 1; }),
      destinations: [
        NavigationDestination(icon: const Icon(Icons.home_outlined), label: t('Accueil','الرئيسية')),
        NavigationDestination(icon: const Icon(Icons.description_outlined), label: quote),
        NavigationDestination(icon: const Icon(Icons.bolt), label: t('Catalogue','الدليل')),
        NavigationDestination(icon: const Icon(Icons.people_outline), label: t('Clients','الزبائن')),
        NavigationDestination(icon: const Icon(Icons.business), label: t('Profil','الشركة')),
      ])));
}
