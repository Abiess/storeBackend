import 'package:flutter/material.dart';

/// Demo only: no SMS, storage, network calls or publication.
class ArtisanRegistration extends StatefulWidget {
  const ArtisanRegistration({super.key, required this.ar});
  final bool ar;

  @override
  State<ArtisanRegistration> createState() => _ArtisanRegistrationState();
}

class _ArtisanRegistrationState extends State<ArtisanRegistration> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final area = TextEditingController();
  final services = TextEditingController();
  bool company = false;
  bool phoneSimulated = false;
  bool submitted = false;

  String t(String fr, String ar) => widget.ar ? ar : fr;

  @override
  void dispose() {
    name.dispose();
    area.dispose();
    services.dispose();
    super.dispose();
  }

  Widget field(String id, TextEditingController controller, String label, int limit) =>
    Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(
      key: ValueKey(id), controller: controller, maxLength: limit,
      decoration: InputDecoration(labelText: label, counterText: ''),
      validator: (v) => (v?.trim().isEmpty ?? true)
        ? t('Champ obligatoire', 'هذا الحقل مطلوب') : null,
    ));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t('Je suis artisan', 'أنا حرفي'))),
    body: Form(key: form, child: ListView(padding: const EdgeInsets.all(16), children: [
      Text(t('Casablanca · Inscription démo', 'الدار البيضاء، تسجيل تجريبي'),
        style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Text(t('Utilisez des données fictives. Aucun SMS, aucun envoi et aucune publication.',
        'استخدم بيانات خيالية. لا تُرسل رسائل أو طلبات ولا يُنشر الملف.')),
      const SizedBox(height: 16),
      if (submitted) ...[
        Text(t('Simulation terminée', 'انتهت المحاكاة'),
          style: Theme.of(context).textTheme.titleMedium),
        Text(t('Dans le parcours réel, le profil serait examiné avant publication. Aucun dossier n’a été envoyé.',
          'في التسجيل الفعلي، ستتم مراجعة الملف قبل نشره. لم يُرسل أي ملف.')),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: () => Navigator.pop(context),
          child: Text(t('Retour à la recherche', 'العودة إلى البحث'))),
      ] else ...[
        OutlinedButton.icon(
          key: const ValueKey('simulate-phone'),
          onPressed: phoneSimulated ? null : () => setState(() => phoneSimulated = true),
          icon: Icon(phoneSimulated ? Icons.check : Icons.phone_outlined),
          label: Text(phoneSimulated
            ? t('Vérification simulée', 'تمت محاكاة التحقق')
            : t('Simuler la vérification du téléphone', 'محاكاة التحقق من الهاتف')),
        ),
        const SizedBox(height: 16),
        field('artisan-name', name, t('Nom professionnel', 'الاسم المهني'), 80),
        DropdownButtonFormField<bool>(
          initialValue: company, isExpanded: true,
          decoration: InputDecoration(labelText: t('Type de profil', 'نوع الملف')),
          items: [
            DropdownMenuItem(value: false, child: Text(t('Indépendant', 'حرفي مستقل'))),
            DropdownMenuItem(value: true, child: Text(t('Entreprise', 'شركة'))),
          ],
          onChanged: (v) { if (v != null) setState(() => company = v); },
        ),
        const SizedBox(height: 12),
        ListTile(contentPadding: EdgeInsets.zero, title: Text(t('Métier : électricien', 'المهنة: كهربائي')),
          subtitle: Text(t('Pilote limité à Casablanca', 'التجربة تقتصر على الدار البيضاء'))),
        field('artisan-area', area, t('Quartiers desservis', 'الأحياء التي تعمل فيها'), 120),
        field('artisan-services', services, t('Prestations proposées', 'الخدمات المقدمة'), 200),
        const SizedBox(height: 8),
        FilledButton(key: const ValueKey('simulate-submit'),
          onPressed: !phoneSimulated ? null : () {
            if (form.currentState!.validate()) setState(() => submitted = true);
          }, child: Text(t('Simuler la demande', 'محاكاة الطلب'))),
      ],
    ])),
  );
}
