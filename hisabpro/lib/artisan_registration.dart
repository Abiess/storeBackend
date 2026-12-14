import 'dart:convert';
import 'dart:io';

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
  static const pilot = bool.fromEnvironment('BAU_WHATSAPP_PILOT');
  static const pilotHost = String.fromEnvironment('BAU_WHATSAPP_PILOT_HOST');
  final phone = TextEditingController();
  final code = TextEditingController();
  String? challenge;
  String? error;
  bool busy = false;

  Future<void> verify({required bool send}) async {
    if (busy) return;
    if (pilotHost.isEmpty || pilotHost.toLowerCase() == 'api.markt.ma') {
      setState(() => error = t('Serveur de test non configuré.', 'خادم الاختبار غير مضبوط.'));
      return;
    }
    final input = send ? phone.text.trim() : code.text.trim();
    if (send ? input.isEmpty : input.length != 6 || input.contains(RegExp('[^0-9]'))) {
      setState(() => error = t('Vérifiez votre saisie.', 'تحقق من البيانات المدخلة.'));
      return;
    }
    setState(() { busy = true; error = null; });
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final action = send ? 'send' : 'check';
      final uri = Uri.https(pilotHost, '/api/public/bau/whatsapp-verification/$action');
      final req = await client.postUrl(uri);
      req.followRedirects = false;
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(send ? {'phone': input, 'language': widget.ar ? 'ar' : 'fr'}
        : {'challenge': challenge, 'code': input}));
      final res = await req.close().timeout(const Duration(seconds: 15));
      final body = await utf8.decoder.bind(res).join().timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (send && res.statusCode == 200) {
        final id = (jsonDecode(body) as Map)['challenge'] as String;
        setState(() { challenge = id; code.clear(); });
      } else if (!send && res.statusCode == 204) {
        setState(() { phoneSimulated = true; phone.clear(); code.clear(); });
      } else {
        setState(() => error = send
          ? t('Code non envoyé. Vérifiez le numéro de test ou réessayez plus tard.', 'لم يُرسل الرمز. تحقق من رقم الاختبار أو حاول لاحقًا.')
          : t('Code incorrect ou expiré.', 'الرمز غير صحيح أو منتهي الصلاحية.'));
      }
    } on Exception {
      if (mounted) setState(() => error = t('Connexion indisponible.', 'الاتصال غير متاح.'));
    } finally {
      client.close(force: true);
      if (mounted) setState(() => busy = false);
    }
  }

  bool company = false;
  bool phoneSimulated = false;
  bool submitted = false;

  String t(String fr, String ar) => widget.ar ? ar : fr;

  @override
  void dispose() {
    phone.dispose();
    code.dispose();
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
      if (pilot) Text(t('Test WhatsApp privé. Le profil reste une démo.', 'اختبار واتساب خاص. الملف تجريبي.'))
      else Text(t('Utilisez des données fictives. Aucun SMS, aucun envoi et aucune publication.',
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
        if (pilot) ...[
          if (!phoneSimulated) ...[
            TextField(controller: phone, enabled: !busy, keyboardType: TextInputType.phone,
              maxLength: 32, decoration: InputDecoration(labelText: t('Numéro WhatsApp (+212)', 'رقم واتساب (+212)'))),
            OutlinedButton(onPressed: busy ? null : () => verify(send: true),
              child: Text(t('Envoyer le code sur WhatsApp', 'إرسال الرمز عبر واتساب'))),
            if (challenge != null) ...[
              TextField(controller: code, enabled: !busy, keyboardType: TextInputType.number,
                maxLength: 6, decoration: InputDecoration(labelText: t('Code reçu', 'الرمز المستلَم'))),
              OutlinedButton(onPressed: busy ? null : () => verify(send: false),
                child: Text(t('Vérifier le code', 'التحقق من الرمز'))),
            ],
          ] else Text(t('Numéro confirmé pour le test', 'تم تأكيد الرقم للاختبار')),
          if (error != null) Text(error!),
        ] else OutlinedButton.icon(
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
).hasMatch(code.text.trim())) {
      setState(() => error = t('Vérifiez votre saisie.', 'تحقق من البيانات المدخلة.'));
      return;
    }
    setState(() { busy = true; error = null; });
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final uri = Uri.https(pilotHost, '/api/public/bau/whatsapp-verification/${send ? 'send' : 'check'}');
      final req = await client.postUrl(uri);
      req.followRedirects = false;
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(send ? {'phone': phone.text.trim(), 'language': widget.ar ? 'ar' : 'fr'}
        : {'challenge': challenge, 'code': code.text.trim()}));
      final res = await req.close().timeout(const Duration(seconds: 15));
      final body = await utf8.decoder.bind(res).join().timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (send && res.statusCode == 200) {
        final id = (jsonDecode(body) as Map)['challenge'] as String;
        setState(() { challenge = id; code.clear(); });
      } else if (!send && res.statusCode == 204) {
        setState(() { phoneSimulated = true; phone.clear(); code.clear(); });
      } else {
        setState(() => error = send
          ? t('Code non envoyé. Vérifiez le numéro de test ou réessayez plus tard.', 'لم يُرسل الرمز. تحقق من رقم الاختبار أو حاول لاحقًا.')
          : t('Code incorrect ou expiré.', 'الرمز غير صحيح أو منتهي الصلاحية.'));
      }
    } on Exception {
      if (mounted) setState(() => error = t('Connexion indisponible.', 'الاتصال غير متاح.'));
    } finally {
      client.close(force: true);
      if (mounted) setState(() => busy = false);
    }
  }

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
