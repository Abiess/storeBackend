import 'dart:convert';
import 'package:flutter/material.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'quote.dart';
import 'document.dart';
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'catalog.dart';
import 'catalog_items.dart';
import 'archive.dart';
import 'dashboard.dart';
import 'electrician_search.dart';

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

  Future<bool> save() async {
    setState(() {});
    try {
      if (await widget.prefs.setString('workspace1', jsonEncode(data))) return true;
    } catch (_) {}
    alert(t('Échec de sauvegarde', 'تعذر الحفظ'));
    return false;
  }

  Future<List<String>?> form(BuildContext ctx, String title,
      List<String> labels, List<String> values, {bool numbers = false, bool percent = false}) {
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
                if (n == null || (percent && n > 10000) || (!percent && i == 0 && labels.length == 2 && n == 0)) {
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

  Totals get amounts => Totals(lines, data['rebate'] ?? 0, data['vat'] ?? 0);
  String get total => '${decimal(amounts.total)} MAD';
  String get quote => t('Devis','عرض السعر');
  String get totalLabel => t('Total','المجموع');
  String get clientLabel => t('Client','الزبون');
  String get materials => t('Matériel','المواد');
  String get services => t('Main-d’œuvre','اليد العاملة');
  String get discount => t('Remise','الخصم');
  String get vat => t('TVA','الضريبة على القيمة المضافة');
  bool busy = false;

  Future<void> restore(BuildContext ctx, Entry row, bool edit) async {
    if (busy) return;
    if (lines.isNotEmpty) {
      final ok = await showDialog<bool>(context: ctx, builder: (d) => AlertDialog(
        title: Text(t('Remplacer le brouillon actuel ?', 'استبدال المسودة الحالية؟')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: Text(t('Annuler','إلغاء'))),
          FilledButton(onPressed: () => Navigator.pop(d,true), child: Text(t('Remplacer','استبدال'))),
        ]));
      if (ok != true || !mounted) return;
    }
    final copy = jsonDecode(jsonEncode(row['snapshot'])) as Entry;
    clearQuote(data);
    data.addAll(copy);
    if (!edit) {
      for (final k in ['number','issued','until']) { data.remove(k); }
    }
    identify(data,DateTime.now());
    page = 0;
    await save();
  }

  Future<void> custom(BuildContext ctx, [int? index]) async {
    final old = index == null ? null : lines[index];
    final type = await showDialog<bool>(context: ctx, builder: (d) => SimpleDialog(
      title: Text(t('Type de ligne','نوع البند')),
      children: [for (final service in [false,true]) SimpleDialogOption(
        onPressed: () => Navigator.pop(d,service), child: Text(service ? services : materials))]));
    if (type == null || !ctx.mounted) return;
    final fields = await form(ctx, type ? services : materials,
      [t('Désignation','البيان'),t('Unité','الوحدة')], [old?['name'] ?? '',old?['unit'] ?? '']);
    if (fields == null || !ctx.mounted) return;
    final v = await form(ctx,fields.first,[t('Quantité','الكمية'),priceLabel],
      [old == null ? '1' : decimal(old['qty']), old == null ? '' : decimal(old['price'])],numbers:true);
    if (v == null || !mounted) return;
    final line = {'name':fields.first,'unit':fields.last,'labour':type,
      'qty':hundredths(v.first)!, 'price':hundredths(v.last)!};
    if (index == null) { lines.add(line); } else { lines[index] = line; }
    await save();
  }

  Future<void> rates(BuildContext ctx) async {
    final v = await form(ctx,t('Remise et TVA','الخصم والضريبة'),['$discount %','$vat %'],
      [decimal(data['rebate'] ?? 0),decimal(data['vat'] ?? 0)],numbers:true,percent:true);
    if (v == null || !mounted) return;
    data['rebate'] = hundredths(v.first);
    data['vat'] = hundredths(v.last);
    await save();
  }

  DateTime get issued => DateTime.tryParse(data['issued'] ?? '') ?? DateUtils.dateOnly(DateTime.now());
  DateTime get until => DateTime.tryParse(data['until'] ?? '') ??
      DateTime(issued.year,issued.month,issued.day+30);

  Future<void> validity(BuildContext ctx) async {
    final v = await showDatePicker(context:ctx, firstDate:issued,
      initialDate:until.isBefore(issued) ? issued : until, lastDate:DateTime(issued.year+10));
    if (v == null || !mounted) return;
    data['until'] = day(v);
    await save();
  }

  Future<void> share({bool archive = false}) async {
    if (busy) return;
    if (until.isBefore(issued)) {
      alert(t('Vérifiez la validité','تحقق من الصلاحية'));
      return;
    }
    busy = true;
    try {
      identify(data, DateTime.now());
      final snapshot = jsonDecode(jsonEncode({
        for (final k in quoteFields) if (data.containsKey(k)) k:data[k],
      })) as Entry;
      final doc = {...snapshot,'company':data['company'],'customer':clients[data['client']],
        'logo':data['logo'],'ar':ar};
      final cents = amounts.total;
      if (!await save()) return;
      final bytes = await renderQuote(doc);
      if (archive) {
        await (await LocalArchive.open()).save(doc['customer'][0], cents, bytes, snapshot:snapshot);
        if (!mounted) return;
        setState(() => history = null);
        alert(t('PDF enregistré dans l’historique', 'تم حفظ الملف في السجل'));
      } else {
        await Printing.sharePdf(bytes: bytes, filename: '${doc["number"]}.pdf');
      }
    } catch (_) {
      alert(t('Erreur PDF','خطأ في الملف'));
    } finally {
      if (mounted) setState(() => busy = false);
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

  Map get ownItems => data.putIfAbsent('catalogItems', () => {});
  List get favorites => data.putIfAbsent('favorites', () => []);
  int filter = -1;
  final query = TextEditingController();

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> editItem(BuildContext ctx, [String? id]) async {
    final item = await itemDialog(ctx,ar,old:ownItems[id],initialGroup:filter >= 0 ? filter : null);
    if (item == null || !mounted) return;
    final key = id ?? 'own-${DateTime.now().microsecondsSinceEpoch}';
    ownItems[key] = item;
    query.clear();
    search = '';
    filter = -3;
    await save();
  }

  Future<void> removeItem(BuildContext ctx, String id) async {
    final ok = await showDialog<bool>(context:ctx,builder:(d) => AlertDialog(
      title:Text(t('Retirer du catalogue ?','حذف من الدليل؟')),
      content:Text(ownItems[id]['name']),
      actions:[
        TextButton(onPressed:() => Navigator.pop(d),child:Text(t('Annuler','إلغاء'))),
        FilledButton(onPressed:() => Navigator.pop(d,true),child:Text(t('Retirer','حذف'))),
      ]));
    if (ok != true || !mounted) return;
    favorites.remove(id);
    ownItems.remove(id);
    await save();
  }

  Future<void> addOwn(BuildContext ctx, Map item) async {
    final v = await form(ctx,item['name'],[t('Quantité','الكمية') + ' (${item["unit"]})',priceLabel],
      ['1',decimal(item['price'])],numbers:true);
    if (v == null || !mounted) return;
    lines.add(copyToQuote(item,hundredths(v.first)!,hundredths(v.last)!));
    alert(t('Ajouté au devis','تمت الإضافة إلى عرض السعر'));
    await save();
  }

  Widget catalogue(BuildContext ctx) {
    final filters = {
      -1:t('Tous','الكل'), -2:t('Favoris','المفضلة'), -3:t('Mes articles','عناصري'),
      for (var i = 0; i < groups.length; i++) i:groups[i][ar ? 1 : 0],
    };
    final keys = <String>[...ownItems.keys.cast<String>().toList().reversed,
      for (var i = 0; i < catalog.length; i++) '$i'].where((key) {
        final i = int.tryParse(key);
        if (filter == -2 && !favorites.contains(key)) return false;
        if (filter == -3 && i != null) return false;
        final item = ownItems[key];
        if (filter >= 0 && (i == null ? item['group'] : categoryOf(i)) != filter) return false;
        final searchable = i == null ? '${item["name"]} ${item["unit"]}' : catalog[i].join(' ');
        return searchable.toLowerCase().contains(search);
      }).toList();
    return ListView.builder(padding:const EdgeInsets.all(14),
      itemCount: keys.length + 1,itemBuilder:(context,index) {
        if (index == 0) return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          FilledButton.icon(onPressed:() => editItem(ctx),icon:const Icon(Icons.add),
            label:Text(t('Ajouter au catalogue','إضافة إلى الدليل'))),
          const SizedBox(height:10),
          TextField(controller:query,decoration: InputDecoration(prefixIcon:const Icon(Icons.search),
            hintText:t('Rechercher','بحث'),suffixIcon:search.isEmpty ? null : IconButton(
              onPressed:(){query.clear();setState(() => search = '');},icon:const Icon(Icons.clear))),
            onChanged:(v) => setState(() => search = v.trim().toLowerCase())),
          SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
            for (final entry in filters.entries)
              Padding(padding:const EdgeInsetsDirectional.only(end:6),
                child:ChoiceChip(label:Text(entry.value),selected:filter == entry.key,
                  onSelected:(_) => setState(() => filter = entry.key))),
          ])),
          if (keys.isEmpty) Padding(padding:const EdgeInsets.all(18),
            child:Text(filter == -2 && favorites.isEmpty
              ? t('Touchez une étoile pour ajouter un favori.','اضغط على النجمة لإضافة عنصر إلى المفضلة.')
              : t('Aucun résultat','لا توجد نتائج'))),
        ]);
        final key = keys[index - 1];
        final i = int.tryParse(key);
        final own = ownItems[key];
        final favorite = favorites.contains(key);
        final price = i == null ? own['price'] : prices[key];
        final measure = i == null ? own['unit'] : unit(i);
        return Card(child:ListTile(
          contentPadding:EdgeInsets.zero,horizontalTitleGap:4,
          leading:IconButton(tooltip:t('Favori','مفضل'),
            icon:Icon(favorite ? Icons.star : Icons.star_border,
              color:favorite ? const Color(0xffa65e00) : navy),
            onPressed:(){
              if (favorite) { favorites.remove(key); } else { favorites.add(key); }
              save();
            }),
          title:Text(i == null ? own['name'] : name(i)),
          subtitle:Text(price == null ? t('Définir le prix','تحديد الثمن') : '${decimal(price)} MAD / $measure'),
          onTap:() async {
            if (i == null) { await editItem(ctx,key); return; }
            final v = await form(ctx,name(i),[priceLabel],[price == null ? '' : decimal(price)],numbers:true);
            if (v != null && mounted) { prices[key] = hundredths(v.first); save(); }
          },
          trailing:Row(mainAxisSize:MainAxisSize.min,children:[
            if (i == null) IconButton(tooltip:t('Retirer','حذف'),icon:const Icon(Icons.delete_outline),
              onPressed:() => removeItem(ctx,key)),
            IconButton(tooltip:t('Ajouter au devis','إضافة للعرض'),
              icon:const Icon(Icons.add_circle_outline),
              onPressed:() => i == null ? addOwn(ctx,own) : editLine(ctx,i)),
          ]),
        ));
      });
  }

  Widget body(BuildContext ctx) {
    if (page == 1) return catalogue(ctx);
    if (page == -1) {
      return Dashboard(ar: ar, entries: history ??= widget.readHistory?.call() ?? loadHistory(),
        statuses: statuses, clients: clients, draft: lines.isEmpty ? null : total,
        compose: () => setState(() => page = 0),
        restore: (row, edit) => restore(ctx,row,edit),
        retry: () => setState(() => history = null),
        editClient: (i) => contact(ctx, index: i),
        update: (id, status) { statuses[id] = status; save(); });
    }
    final company = data['company'];
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (page == 0) ...[
        Padding(padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text('$totalLabel  $total', style: Theme.of(ctx).textTheme.headlineSmall)),
        if (data['number'] != null) Text(data['number'],style: Theme.of(ctx).textTheme.titleLarge),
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
          Card(child: ListTile(title: Text(description(lines[j],ar)),
            subtitle: Text('${decimal(lines[j]['qty'])} ${measure(lines[j],ar)} × ${decimal(lines[j]['price'])}\n${decimal(lineTotal(lines[j]))} MAD'),
            onTap: () => lines[j]['id'] == null ? custom(ctx,j) : editLine(ctx, lines[j]['id'], j),
            trailing: IconButton(icon: const Icon(Icons.close), onPressed: () { lines.removeAt(j); save(); }))),
        OutlinedButton.icon(onPressed: () => setState(() => page = 1),
          icon: const Icon(Icons.add), label: Text(t('Ajouter une ligne','إضافة بند'))),
        TextButton.icon(onPressed: () => custom(ctx),icon: const Icon(Icons.edit_note),
          label: Text(t('Ligne personnalisée','بند مخصص'))),
        ListTile(leading: const Icon(Icons.calendar_today_outlined),
          title: Text(t('Valable jusqu’au','صالح إلى')),trailing: Text(day(until)),
          onTap: () => validity(ctx)),
        OutlinedButton(onPressed: () => rates(ctx),child: Text(t('Remise et TVA','الخصم والضريبة'))),
        if (lines.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(14),
          child: Column(children: [
            for (final item in [(materials,amounts.materials),(services,amounts.services),
              if ((data['rebate'] ?? 0)>0) ('$discount ${decimal(data["rebate"])} %',-amounts.discount),
              if ((data['vat'] ?? 0)>0) ('$vat ${decimal(data["vat"])} %',amounts.tax)])
              Row(children: [Expanded(child:Text(item.$1)),
                Text('${item.$2 < 0 ? "-" : ""}${decimal(item.$2.abs())} MAD',textDirection:TextDirection.ltr)]),
          ]))),
        if (company == null) TextButton(onPressed: () => contact(ctx, company: true),
          child: Text(t('Compléter le profil entreprise','أكمل بيانات الشركة'))),
        FilledButton.icon(onPressed: !busy && company != null && data['client'] != null && lines.isNotEmpty ? share : null,
          icon: const Icon(Icons.share), label: Text(t('Partager le PDF','مشاركة PDF'))),
        OutlinedButton.icon(
          onPressed: !busy && company != null && data['client'] != null && lines.isNotEmpty
              ? () => share(archive: true) : null,
          icon: const Icon(Icons.save_outlined), label: Text(t('Archiver le PDF','حفظ في السجل'))),
        if (lines.isNotEmpty || data['number'] != null) TextButton(onPressed: () async {
          final ok = await showDialog<bool>(context: ctx, builder: (d) => AlertDialog(
            title: Text(t('Effacer le devis actuel ?','مسح عرض السعر الحالي؟')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d), child: Text(t('Annuler','إلغاء'))),
              TextButton(onPressed: () => Navigator.pop(d,true), child: Text(t('Effacer','مسح'))),
            ]));
          if (ok == true && mounted) { clearQuote(data); save(); }
        }, child: Text(t('Nouveau devis','عرض سعر جديد'))),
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
    title: 'Devis Atlas',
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
    home: Scaffold(appBar: AppBar(title: const Text('Devis Atlas'),
      leading: Builder(builder: (ctx) => IconButton(
        icon: const Icon(Icons.person_search_outlined),
        tooltip: t('Trouver un électricien', 'البحث عن كهربائي'),
        onPressed: () => Navigator.push(ctx, MaterialPageRoute<void>(
          builder: (_) => ElectricianSearch(ar: ar))),
      )), actions: [
      Builder(builder: (ctx) => IconButton(icon: const Icon(Icons.history),
        tooltip: t('Historique','السجل'),
        onPressed: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => ArchivePage(ar))))),
      TextButton(style: TextButton.styleFrom(foregroundColor: Colors.white), onPressed: () { data['ar'] = !ar; save(); }, child: Text(ar ? 'FR' : 'العربية')),
    ]), body: Builder(builder: body),
    bottomNavigationBar: NavigationBar(selectedIndex: page + 1,
      onDestinationSelected: (i) => setState(() { if (page != i - 1) { search = ''; query.clear(); } page = i - 1; }),
      destinations: [
        NavigationDestination(icon: const Icon(Icons.home_outlined), label: t('Accueil','الرئيسية')),
        NavigationDestination(icon: const Icon(Icons.description_outlined), label: quote),
        NavigationDestination(icon: const Icon(Icons.bolt), label: t('Catalogue','الدليل')),
        NavigationDestination(icon: const Icon(Icons.people_outline), label: t('Clients','الزبائن')),
        NavigationDestination(icon: const Icon(Icons.business), label: t('Profil','الشركة')),
      ])));
}
