// French, Arabic and billing unit. Prices belong to each business.
const catalog = [
  ['Fil 1,5 mm²', 'سلك 1.5 مم²', 'm'],
  ['Fil 2,5 mm²', 'سلك 2.5 مم²', 'm'],
  ['Fil 4 mm²', 'سلك 4 مم²', 'm'],
  ['Fil 6 mm²', 'سلك 6 مم²', 'm'],
  ['Fil 10 mm²', 'سلك 10 مم²', 'm'],
  ['Câble 3G1,5', 'كابل 3G1.5', 'm'],
  ['Câble 3G2,5', 'كابل 3G2.5', 'm'],
  ['Câble réseau Cat 6', 'كابل شبكة فئة 6', 'm'],
  ['Câble coaxial', 'كابل محوري', 'm'],
  ['Gaine 16 mm', 'أنبوب مرن 16 مم', 'm'],
  ['Gaine 20 mm', 'أنبوب مرن 20 مم', 'm'],
  ['Gaine 25 mm', 'أنبوب مرن 25 مم', 'm'],
  ['Goulotte PVC', 'قناة بلاستيكية', 'm'],
  ['Boîte simple', 'علبة مفردة', 'u'],
  ['Boîte double', 'علبة مزدوجة', 'u'],
  ['Boîte de dérivation', 'علبة توصيل', 'u'],
  ['Prise 2P+T', 'مقبس مع تأريض', 'u'],
  ['Prise double', 'مقبس مزدوج', 'u'],
  ['Prise étanche', 'مقبس مقاوم للماء', 'u'],
  ['Prise TV', 'مقبس تلفاز', 'u'],
  ['Prise RJ45', 'مقبس شبكة', 'u'],
  ['Interrupteur simple', 'مفتاح مفرد', 'u'],
  ['Interrupteur double', 'مفتاح مزدوج', 'u'],
  ['Va-et-vient', 'مفتاح تبادلي', 'u'],
  ['Bouton poussoir', 'زر ضاغط', 'u'],
  ['Tableau 12 modules', 'لوحة 12 وحدة', 'u'],
  ['Tableau 24 modules', 'لوحة 24 وحدة', 'u'],
  ['Disjoncteur 10 A', 'قاطع 10 أمبير', 'u'],
  ['Disjoncteur 16 A', 'قاطع 16 أمبير', 'u'],
  ['Disjoncteur 20 A', 'قاطع 20 أمبير', 'u'],
  ['Disjoncteur 32 A', 'قاطع 32 أمبير', 'u'],
  ['Interrupteur différentiel', 'مفتاح تفاضلي', 'u'],
  ['Parafoudre', 'مانع صواعق', 'u'],
  ['Piquet de terre', 'وتد تأريض', 'u'],
  ['Spot LED', 'سبوت ليد', 'u'],
  ['Plafonnier', 'مصباح سقف', 'u'],
  ['Applique', 'مصباح حائط', 'u'],
  ['Ruban LED', 'شريط ليد', 'm'],
  ['Détecteur de mouvement', 'حساس حركة', 'u'],
  ['Sonnette', 'جرس', 'u'],
  ['Pose de prise', 'تركيب مقبس', 'u'],
  ['Pose d’interrupteur', 'تركيب مفتاح', 'u'],
  ['Pose de luminaire', 'تركيب مصباح', 'u'],
  ['Pose de tableau', 'تركيب لوحة', 'u'],
  ['Tirage de câble', 'سحب الكابل', 'm'],
  ['Saignée', 'حفر مجرى', 'm'],
  ['Pose de gaine', 'تركيب أنبوب', 'm'],
  ['Diagnostic', 'تشخيص', 'u'],
  ['Déplacement', 'تنقل', 'u'],
  ['Main-d’œuvre', 'يد عاملة', 'h'],
];

int? hundredths(String input) {
  var s = input.trim().replaceAll(',', '.').replaceAll('٫', '.');
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i');
  }
  if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(s)) return null;
  final parts = s.split('.');
  return int.parse(parts.first) * 100 +
      (parts.length == 1 ? 0 : int.parse(parts.last.padRight(2, '0')));
}

int amount(int qty, int price) => (qty * price + 50) ~/ 100;
String decimal(int n) => '${n ~/ 100}.${(n % 100).toString().padLeft(2, '0')}';
