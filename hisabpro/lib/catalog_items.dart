import 'package:flutter/material.dart';
import 'catalog.dart';

const groups = [
  ['Câbles', 'الأسلاك والكابلات'],
  ['Gaines et boîtes', 'الأنابيب والعلب'],
  ['Prises et interrupteurs', 'المقابس والمفاتيح'],
  ['Tableaux et protection', 'اللوحات والحماية'],
  ['Éclairage', 'الإنارة'],
  ['Autre matériel', 'مواد أخرى'],
  ['Main-d’œuvre', 'اليد العاملة'],
];

int categoryOf(int id) {
  if (id < 0 || id >= catalog.length) throw RangeError.index(id, catalog);
  return switch (id) {
    < 9 => 0, < 16 => 1, < 25 => 2, < 34 => 3,
    < 38 => 4, < 40 => 5, _ => 6,
  };
}

Map<String,dynamic> copyToQuote(Map item, int qty, int price) => {
  'name': item['name'], 'unit': item['unit'], 'labour': item['group'] == 6,
  'qty': qty, 'price': price,
};

Future<Map<String,dynamic>?> itemDialog(BuildContext context, bool ar,
    {Map? old, int? initialGroup}) {
  String t(String fr, String arabic) => ar ? arabic : fr;
  final key = GlobalKey<FormState>();
  int group = old?['group'] ?? initialGroup ?? 5;
  String name = old?['name'] ?? '';
  String unit = old?['unit'] ?? '';
  String price = old == null ? '' : decimal(old['price']);
  return showDialog<Map<String,dynamic>>(context: context, builder: (ctx) => AlertDialog(
    title: Text(old == null ? t('Ajouter au catalogue','إضافة إلى الدليل') :
      t('Modifier la fiche','تعديل العنصر')),
    content: SingleChildScrollView(child: Form(key:key, child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<int>(
          initialValue: group, isExpanded:true,
          decoration: InputDecoration(labelText:t('Catégorie','الفئة')),
          items:[for (var i = 0; i < groups.length; i++)
            DropdownMenuItem(value:i,child:Text(groups[i][ar ? 1 : 0],
              overflow: TextOverflow.ellipsis))],
          onChanged:(v) { if (v != null) group = v; }),
        const SizedBox(height:12),
        TextFormField(initialValue:name,maxLength:80,
          decoration:InputDecoration(labelText:t('Désignation','البيان')),
          validator:(s) => (s ?? '').trim().isEmpty ? t('Nom requis','الاسم مطلوب') : null,
          onChanged:(s) => name = s.trim()),
        TextFormField(initialValue:unit,maxLength:12,
          decoration:InputDecoration(labelText:t('Unité','الوحدة'), hintText:t('m, h, pièce','م، ساعة، قطعة')),
          validator:(s) => (s ?? '').trim().isEmpty ? t('Unité requise','الوحدة مطلوبة') : null,
          onChanged:(s) => unit = s.trim()),
        TextFormField(initialValue:price,maxLength:10,
          decoration:InputDecoration(labelText:t('Prix unitaire (MAD)','ثمن الوحدة (MAD)')),
          keyboardType: const TextInputType.numberWithOptions(decimal:true),
          validator:(s) => hundredths(s ?? '') == null ? t('Prix incorrect','ثمن غير صالح') : null,
          onChanged:(s) => price = s),
      ]))),
    actions:[
      TextButton(onPressed:() => Navigator.pop(ctx),child:Text(t('Annuler','إلغاء'))),
      FilledButton(onPressed:() {
        if (key.currentState!.validate()) {
          Navigator.pop(ctx,<String,dynamic>{'group':group,'name':name,'unit':unit,'price':hundredths(price)!});
        }
      },child:Text(t('Enregistrer','حفظ'))),
    ],
  ));
}
