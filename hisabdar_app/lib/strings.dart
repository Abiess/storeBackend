import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const locales = [Locale('de'), Locale('fr'), Locale('ar')];

const _messages = <String, (String, String, String)>{
  'projectEntry': ('Neuer Eintrag', 'Nouveau projet', 'مشروع جديد'),
  'addProjectEntry': ('Hinzufügen', 'Ajouter', 'إضافة'),
  'providerBanks': ('Banken', 'Banques', 'البنوك'),
  'providerInternet': ('Internet und Mobilfunk', 'Internet et téléphonie', 'الإنترنت والاتصالات'),
  'providerInsurance': ('Versicherungen', 'Assurances', 'التأمين'),
  'providerUtilities': ('Strom und Wasser', 'Eau et électricité', 'الماء والكهرباء'),
  'providerOther': ('Eigener Anbieter', 'Autre fournisseur', 'مزود آخر'),
  'kind': ('Typ', 'Type', 'النوع'),
  'expenseProject': ('Ausgabenprojekt', 'Projet de dépenses', 'مشروع مصاريف'),
  'expenseProjects': ('Ausgabenprojekte', 'Projets de dépenses', 'مشاريع المصاريف'),
  'emptyExpenseProjects': ('Noch keine Ausgabenprojekte', 'Aucun projet de dépenses', 'لا توجد مشاريع مصاريف بعد'),
  'expenseItem': ('Ausgabe', 'Dépense', 'مصروف'),
  'expenseItems': ('Ausgaben', 'Dépenses', 'المصاريف'),
  'emptyExpenseItems': ('Noch keine Ausgaben', 'Aucune dépense', 'لا توجد مصاريف بعد'),
  'expenseProvider': ('Anbieter', 'Fournisseur', 'مزود الخدمة'),
  'expenseProviders': ('Anbieter', 'Fournisseurs', 'مزودو الخدمات'),
  'emptyExpenseProviders': ('Noch keine Anbieter', 'Aucun fournisseur', 'لا يوجد مزودو خدمات بعد'),
  'needExpenseProvider': ('Lege zuerst einen Anbieter an.', 'Ajoutez d’abord un fournisseur.', 'أضف مزود الخدمة أولاً.'),
  'rcAdd': ('Vertrag hinzufügen', 'Ajouter un contrat', 'إضافة عقد'),
  'rcEdit': ('Vertrag bearbeiten', 'Modifier le contrat', 'تعديل العقد'),
  'rcCategory': ('Kategorie', 'Catégorie', 'الفئة'),
  'rcBilling': ('Zahlungsrhythmus', 'Fréquence de paiement', 'وتيرة الدفع'),
  'rcFirstDue': ('Erste Fälligkeit (JJJJ-MM-TT)', 'Première échéance (AAAA-MM-JJ)', 'أول استحقاق (سنة-شهر-يوم)'),
  'rcStartsOn': ('Gültig ab (JJJJ-MM-TT)', 'Valable à partir du (AAAA-MM-JJ)', 'صالح ابتداءً من (سنة-شهر-يوم)'),
  'rcEndsOn': ('Gültig bis (JJJJ-MM-TT)', 'Valable jusqu’au (AAAA-MM-JJ)', 'صالح إلى (سنة-شهر-يوم)'),
  'rcCancelBy': ('Kündigen bis (JJJJ-MM-TT)', 'Résilier avant le (AAAA-MM-JJ)', 'آخر موعد للإلغاء (سنة-شهر-يوم)'),
  'rcReference': ('Vertragsnummer', 'Numéro de contrat', 'رقم العقد'),
  'rcRenewal': ('Verlängerung', 'Renouvellement', 'التجديد'),
  'rcInvalidDate': ('Bitte ein gültiges Datum eingeben.', 'Saisissez une date valide.', 'أدخل تاريخًا صالحًا.'),
  'projects': ('Bauprojekte', 'Projets de construction', 'مشاريع البناء'),
  'emptyProjects': (
    'Noch keine Bauprojekte',
    'Aucun projet',
    'لا توجد مشاريع بعد',
  ),
  'project': ('Bauprojekt', 'Projet', 'مشروع'),
  'shareProjectPdf': (
    'Projekt als PDF teilen',
    'Partager le projet en PDF',
    'مشاركة المشروع بصيغة PDF',
  ),
  'projectReport': (
    'Projektübersicht',
    'Récapitulatif du projet',
    'ملخص المشروع',
  ),
  'reportDate': ('Stand', 'État au', 'بتاريخ'),
  'reportExportError': (
    'PDF konnte nicht erstellt werden. Bitte erneut versuchen.',
    'Impossible de créer le PDF. Réessayez.',
    'تعذر إنشاء ملف PDF. حاول مرة أخرى.',
  ),
  'contractors': ('Handwerker', 'Artisans', 'الحرفيون'),
  'contractor': ('Handwerker', 'Artisan', 'حرفي'),
  'emptyContractors': (
    'Noch keine Handwerker',
    'Aucun artisan',
    'لا يوجد حرفيون بعد',
  ),
  'contracts': ('Verträge', 'Contrats', 'العقود'),
  'contract': ('Vertrag', 'Contrat', 'عقد'),
  'emptyContracts': (
    'Noch keine Verträge',
    'Aucun contrat',
    'لا توجد عقود بعد',
  ),
  'needContractor': (
    'Lege zuerst einen Handwerker an.',
    'Ajoutez d’abord un artisan.',
    'أضف حرفيًا أولًا.',
  ),
  'attachments': ('Belege', 'Pièces jointes', 'المرفقات'),
  'contractAttachments': (
    'Vertragsbelege',
    'Pièces du contrat',
    'مرفقات العقد',
  ),
  'paymentAttachments': (
    'Zahlungsbelege',
    'Justificatifs de paiement',
    'إيصالات الدفع',
  ),
  'addAttachment': ('Datei hinzufügen', 'Ajouter un fichier', 'إضافة ملف'),
  'takeReceiptPhoto': ('Foto aufnehmen', 'Prendre une photo', 'التقاط صورة'),
  'chooseAttachment': ('Datei auswählen', 'Choisir un fichier', 'اختيار ملف'),
  'addReceipt': ('Beleg hinzufügen', 'Ajouter un justificatif', 'إضافة إيصال'),
  'noAttachments': (
    'Noch keine Belege',
    'Aucune pièce jointe',
    'لا توجد مرفقات',
  ),
  'deleteAttachment': (
    'Beleg löschen?',
    'Supprimer la pièce jointe ?',
    'حذف المرفق؟',
  ),
  'attachmentTooLarge': (
    'Die Datei darf höchstens 5 MB groß sein.',
    'La taille maximale est de 5 Mo.',
    'الحد الأقصى لحجم الملف هو 5 ميغابايت.',
  ),
  'attachmentFormat': (
    'Wähle ein PDF, JPG oder PNG.',
    'Choisissez un PDF, JPG ou PNG.',
    'اختر ملف PDF أو صورة JPG أو PNG.',
  ),
  'attachmentError': (
    'Datei konnte nicht verarbeitet werden.',
    'Le fichier n’a pas pu être traité.',
    'تعذرت معالجة الملف.',
  ),
  'payments': ('Teilzahlungen', 'Acomptes', 'الدفعات'),
  'addPayment': ('Zahlung hinzufügen', 'Ajouter un paiement', 'إضافة دفعة'),
  'emptyPayments': (
    'Noch keine Zahlungen',
    'Aucun paiement',
    'لا توجد دفعات بعد',
  ),
  'add': ('Hinzufügen', 'Ajouter', 'إضافة'),
  'edit': ('Bearbeiten', 'Modifier', 'تعديل'),
  'shareProject': ('Projekt freigeben', 'Partager le projet', 'مشاركة المشروع'),
  'access': ('Zugriff', 'Accès', 'صلاحية الوصول'),
  'accessView': ('Ansehen', 'Consulter', 'عرض'),
  'accessEdit': ('Bearbeiten', 'Modifier', 'تعديل'),
  'accessRemove': ('Zugriff entziehen', 'Retirer l’accès', 'إلغاء الوصول'),
  'noShares': ('Noch keine Freigaben', 'Aucun partage', 'لا توجد مشاركات'),
  'delete': ('Löschen', 'Supprimer', 'حذف'),
  'deleteContractTitle': (
    'Vertrag löschen?',
    'Supprimer le contrat ?',
    'حذف العقد؟',
  ),
  'deletePaymentTitle': (
    'Teilzahlung löschen?',
    'Supprimer l’acompte ?',
    'حذف الدفعة؟',
  ),
  'deleteContractMessage': (
    'Der Vertrag wird endgültig gelöscht. Teilzahlungen und Belege müssen vorher gelöscht werden.',
    'Le contrat sera supprimé définitivement. Supprimez d’abord les acomptes et les pièces jointes.',
    'سيُحذف العقد نهائيًا. احذف الدفعات والمرفقات أولًا.',
  ),
  'deletePaymentMessage': (
    'Die Teilzahlung wird endgültig gelöscht. Der offene Betrag wird neu berechnet.',
    'L’acompte sera supprimé définitivement. Le solde restant sera recalculé.',
    'ستُحذف الدفعة نهائيًا ويُعاد حساب المبلغ المتبقي.',
  ),
  'deleteBlocked': (
    'Bitte zuerst die Teilzahlungen und Belege dieses Vertrags löschen.',
    'Supprimez d’abord les acomptes et les pièces jointes de ce contrat.',
    'احذف دفعات هذا العقد ومرفقاته أولًا.',
  ),
  'deletePaymentBlocked': (
    'Bitte zuerst die Belege dieser Zahlung löschen.',
    'Supprimez d’abord les justificatifs de ce paiement.',
    'احذف مرفقات هذه الدفعة أولًا.',
  ),
  'deleteError': (
    'Löschen fehlgeschlagen. Bitte aktualisieren und erneut prüfen.',
    'La suppression a échoué. Actualisez et vérifiez.',
    'تعذر الحذف. حدّث القائمة وتحقق مجددًا.',
  ),
  'save': ('Speichern', 'Enregistrer', 'حفظ'),
  'cancel': ('Abbrechen', 'Annuler', 'إلغاء'),
  'retry': ('Erneut versuchen', 'Réessayer', 'إعادة المحاولة'),
  'refresh': ('Aktualisieren', 'Actualiser', 'تحديث'),
  'login': ('Anmelden', 'Se connecter', 'تسجيل الدخول'),
  'logout': ('Abmelden', 'Se déconnecter', 'تسجيل الخروج'),
  'requestAccountDeletion': (
    'Konto und Daten löschen lassen',
    'Demander la suppression du compte et des données',
    'طلب حذف الحساب والبيانات',
  ),
  'privacyPolicy': (
    'Datenschutzerklärung',
    'Politique de confidentialité',
    'سياسة الخصوصية',
  ),
  'deletionPageError': (
    'Die Löschseite konnte nicht geöffnet werden. Bitte versuche es erneut.',
    'Impossible d’ouvrir la page de suppression. Réessayez.',
    'تعذر فتح صفحة الحذف. حاول مرة أخرى.',
  ),
  'username': ('Benutzername', 'Nom d’utilisateur', 'اسم المستخدم'),
  'loginName': (
    'Benutzername oder Admin-E-Mail',
    'Nom d’utilisateur ou e-mail admin',
    'اسم المستخدم أو بريد المسؤول',
  ),
  'password': ('Passwort', 'Mot de passe', 'كلمة المرور'),
  'language': ('Sprache', 'Langue', 'اللغة'),
  'account': ('Benutzer anlegen', 'Créer un utilisateur', 'إنشاء مستخدم'),
  'accountCreated': (
    'Benutzer wurde angelegt.',
    'Utilisateur créé.',
    'تم إنشاء المستخدم.',
  ),
  'usernameRule': (
    '3–40 Zeichen (A–Z, 0–9, Punkt, Unterstrich, Bindestrich)',
    '3 à 40 caractères (A–Z, 0–9, point, tirets)',
    'من 3 إلى 40 حرفًا لاتينيًا أو رقمًا أو نقطة أو شرطة',
  ),
  'passwordRule': (
    'Mindestens 12 Zeichen und höchstens 72 UTF-8-Bytes',
    'Au moins 12 caractères et 72 octets UTF-8 au maximum',
    '12 حرفًا على الأقل و72 بايت UTF-8 على الأكثر',
  ),
  'required': ('Bitte ausfüllen', 'Champ requis', 'هذا الحقل مطلوب'),
  'name': ('Name', 'Nom', 'الاسم'),
  'title': ('Titel', 'Intitulé', 'العنوان'),
  'phone': ('Telefon', 'Téléphone', 'الهاتف'),
  'trade': ('Gewerk', 'Métier', 'المهنة'),
  'tradeOther': (
    'Sonstiges – selbst eingeben',
    'Autre – saisir',
    'أخرى – أدخل المهنة',
  ),
  'trade_mason': ('Maurer', 'Maçon', 'بنّاء'),
  'trade_electrician': ('Elektriker', 'Électricien', 'كهربائي'),
  'trade_plumber': ('Installateur / Klempner', 'Plombier', 'سبّاك'),
  'trade_tiler': ('Fliesenleger', 'Carreleur', 'مبلّط'),
  'trade_painter': ('Maler', 'Peintre', 'صبّاغ'),
  'trade_carpenter': ('Schreiner / Tischler', 'Menuisier', 'نجّار'),
  'trade_aluminium': (
    'Aluminiumfensterbauer',
    'Menuisier aluminium',
    'صانع نوافذ الألمنيوم',
  ),
  'trade_glazier': ('Glaser', 'Vitrier', 'زجّاج'),
  'trade_plasterer': ('Gipser / Verputzer', 'Plâtrier', 'جبّاص'),
  'trade_drywall': ('Trockenbauer', 'Plaquiste', 'مركّب الجبس بورد'),
  'trade_roofer': ('Dachdecker', 'Couvreur', 'عامل الأسقف'),
  'trade_metalworker': (
    'Schweißer / Schlosser',
    'Soudeur / métallier',
    'حدّاد',
  ),
  'trade_airConditioning': (
    'Klimaanlagentechniker',
    'Technicien de climatisation',
    'تقني التكييف',
  ),
  'trade_kitchenInstaller': (
    'Küchenbauer',
    'Installateur de cuisines',
    'مركّب المطابخ',
  ),
  'trade_landscaper': ('Gartenbauer', 'Paysagiste', 'منسّق حدائق'),
  'trade_stoneworker': (
    'Marmor- / Steinleger',
    'Marbrier / tailleur de pierre',
    'رخّام',
  ),
  'trade_waterproofing': ('Abdichter', 'Étancheur', 'عامل العزل المائي'),
  'trade_shutterInstaller': (
    'Rollladenbauer',
    'Installateur de volets roulants',
    'مركّب الستائر الدوارة',
  ),
  'currency': ('Währung', 'Devise', 'العملة'),
  'agreed': ('Vereinbart', 'Convenus', 'المبلغ المتفق عليه'),
  'paid': ('Bezahlt', 'Payés', 'المدفوع'),
  'remaining': ('Offen', 'Restants', 'المتبقي'),
  'amount': ('Betrag', 'Montant', 'المبلغ'),
  'amountInvalid': (
    'Gültigen Betrag mit bis zu zwei Nachkommastellen eingeben',
    'Saisissez un montant valide avec deux décimales au maximum',
    'أدخل مبلغًا صالحًا بمنزلتين عشريتين كحد أقصى',
  ),
  'date': ('Zahlungsdatum', 'Date du paiement', 'تاريخ الدفع'),
  'method': ('Zahlungsart', 'Mode de paiement', 'طريقة الدفع'),
  'note': ('Notiz', 'Note', 'ملاحظة'),
  'CASH': ('Bar', 'Espèces', 'نقدًا'),
  'TRANSFER': ('Überweisung', 'Virement', 'تحويل بنكي'),
  'OTHER': ('Sonstiges', 'Autre', 'أخرى'),
  'error': (
    'Verbindung fehlgeschlagen. Bitte erneut versuchen.',
    'Connexion impossible. Réessayez.',
    'تعذر الاتصال. حاول مرة أخرى.',
  ),
  'saveError': (
    'Speicherstatus unklar. Prüfe die Liste, bevor du den Eintrag erneut speicherst.',
    'Enregistrement incertain. Vérifiez la liste avant de réessayer.',
    'حالة الحفظ غير مؤكدة. تحقق من القائمة قبل إعادة المحاولة.',
  ),
  'loginError': (
    'Anmeldung fehlgeschlagen. Prüfe deine Zugangsdaten.',
    'Connexion refusée. Vérifiez vos identifiants.',
    'تعذر تسجيل الدخول. تحقق من بيانات الدخول.',
  ),
  'expired': (
    'Sitzung abgelaufen. Bitte erneut anmelden.',
    'Session expirée. Reconnectez-vous.',
    'انتهت الجلسة. سجّل الدخول مجددًا.',
  ),
  'rateLimit': (
    'Zu viele Versuche. Bitte warte kurz.',
    'Trop de tentatives. Patientez un instant.',
    'محاولات كثيرة. انتظر قليلًا.',
  ),
  'invalid': (
    'Bitte prüfe deine Eingaben.',
    'Vérifiez les données saisies.',
    'تحقق من البيانات المدخلة.',
  ),
  'forbidden': ('Kein Zugriff.', 'Accès refusé.', 'الوصول مرفوض.'),
  'conflict': (
    'Der Betrag passt nicht zu den erfassten Zahlungen.',
    'Le montant est incompatible avec les paiements enregistrés.',
    'المبلغ لا يتوافق مع الدفعات المسجلة.',
  ),
  'accountConflict': (
    'Der Benutzername ist bereits vergeben.',
    'Ce nom d’utilisateur est déjà utilisé.',
    'اسم المستخدم مستخدم بالفعل.',
  ),
};

String translated(String key, String language) {
  final entry = _messages[key]!;
  return switch (language) {
    'fr' => entry.$2,
    'ar' => entry.$3,
    _ => entry.$1,
  };
}

extension AppStrings on BuildContext {
  String get language => Localizations.localeOf(this).languageCode;

  String t(String key) => translated(key, language);

  String money(BigInt cents, String currency) {
    final symbols = NumberFormat.decimalPattern(language).symbols;
    final digits = cents.abs().toString().padLeft(3, '0');
    final integer = digits.substring(0, digits.length - 2);
    final grouped = StringBuffer();
    for (var i = 0; i < integer.length; i++) {
      if (i > 0 && (integer.length - i) % 3 == 0) {
        grouped.write(symbols.GROUP_SEP);
      }
      grouped.write(integer[i]);
    }
    final amount =
        '$grouped${symbols.DECIMAL_SEP}${digits.substring(digits.length - 2)}';
    final zeroCode = symbols.ZERO_DIGIT.codeUnitAt(0);
    final localized = amount.replaceAllMapped(
      RegExp('[0-9]'),
      (match) => String.fromCharCode(zeroCode + int.parse(match[0]!)),
    );
    final sign = cents.isNegative ? symbols.MINUS_SIGN : '';
    return '$sign$localized $currency';
  }
}

class LanguageMenu extends StatelessWidget {
  const LanguageMenu(this.onSelected, {super.key});

  final ValueChanged<Locale> onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<Locale>(
    tooltip: context.t('language'),
    icon: const Icon(Icons.language),
    onSelected: onSelected,
    itemBuilder: (_) => const [
      PopupMenuItem(value: Locale('de'), child: Text('Deutsch')),
      PopupMenuItem(value: Locale('fr'), child: Text('Français')),
      PopupMenuItem(value: Locale('ar'), child: Text('العربية')),
    ],
  );
}
