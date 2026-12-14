import 'package:flutter/material.dart';

import 'artisan_registration.dart';

enum ElectricalJob { newBuild, renovation, repair }

typedef DemoElectrician = ({
  String name,
  String area,
  Set<ElectricalJob> jobs,
  bool thisWeek,
  bool company,
  bool similarProjects,
});

const demoElectricians = <DemoElectrician>[
  (name: 'Atlas Élec Démo', area: 'Maarif', jobs: {ElectricalJob.newBuild, ElectricalJob.renovation}, thisWeek: true, company: true, similarProjects: true),
  (name: 'Casa Dépannage Démo', area: 'Hay Hassani', jobs: {ElectricalJob.repair}, thisWeek: true, company: false, similarProjects: false),
  (name: 'Anfa Installations Démo', area: 'Anfa', jobs: {ElectricalJob.newBuild}, thisWeek: false, company: true, similarProjects: true),
  (name: 'Nour Électricité Démo', area: 'Sidi Moumen', jobs: {ElectricalJob.renovation, ElectricalJob.repair}, thisWeek: true, company: false, similarProjects: true),
  (name: 'Aïn Sebaâ Élec Démo', area: 'Aïn Sebaâ', jobs: {ElectricalJob.renovation, ElectricalJob.newBuild}, thisWeek: false, company: true, similarProjects: false),
];

List<DemoElectrician> matchDemoElectricians({
  required ElectricalJob job,
  String? area,
  bool thisWeek = false,
  bool companiesOnly = false,
  bool similarProjects = false,
}) => demoElectricians.where((p) =>
  p.jobs.contains(job) &&
  (area == null || p.area == area) &&
  (!thisWeek || p.thisWeek) &&
  (!companiesOnly || p.company) &&
  (!similarProjects || p.similarProjects)
).take(3).toList();

class ElectricianSearch extends StatefulWidget {
  const ElectricianSearch({super.key, required this.ar});
  final bool ar;

  @override
  State<ElectricianSearch> createState() => _ElectricianSearchState();
}

class _ElectricianSearchState extends State<ElectricianSearch> {
  ElectricalJob job = ElectricalJob.newBuild;
  String? area;
  bool thisWeek = false, companiesOnly = false, similarProjects = false;

  String t(String fr, String ar) => widget.ar ? ar : fr;
  String jobName(ElectricalJob j) => switch (j) {
    ElectricalJob.newBuild => t('Construction neuve', 'بناء جديد'),
    ElectricalJob.renovation => t('Rénovation', 'تجديد'),
    ElectricalJob.repair => t('Dépannage', 'إصلاح عطل'),
  };

  @override
  Widget build(BuildContext context) {
    final results = matchDemoElectricians(job: job, area: area, thisWeek: thisWeek,
      companiesOnly: companiesOnly, similarProjects: similarProjects);
    return Scaffold(
      appBar: AppBar(title: Text(t('Trouver un électricien', 'البحث عن كهربائي'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(t('Casablanca · Mode démo', 'الدار البيضاء · وضع تجريبي'),
          style: Theme.of(context).textTheme.titleLarge),
        Text(t('Les profils et disponibilités sont fictifs. Aucun contact ni envoi de demande.',
          'الملفات والمواعيد خيالية. لا يمكن التواصل أو إرسال طلب.')),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute<void>(
            builder: (_) => ArtisanRegistration(ar: widget.ar))),
          icon: const Icon(Icons.person_add_outlined),
          label: Text(t('Je suis artisan', 'أنا حرفي')),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<ElectricalJob>(
          initialValue: job, isExpanded: true,
          decoration: InputDecoration(labelText: t('Type de travaux', 'نوع الأشغال')),
          items: [for (final j in ElectricalJob.values)
            DropdownMenuItem(value: j, child: Text(jobName(j)))],
          onChanged: (v) { if (v != null) setState(() => job = v); },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: area ?? '', isExpanded: true,
          decoration: InputDecoration(labelText: t('Quartier', 'الحي')),
          items: [
            DropdownMenuItem(value: '', child: Text(t('Toute la ville', 'كل المدينة'))),
            for (final p in demoElectricians)
              DropdownMenuItem(value: p.area, child: Text(p.area)),
          ],
          onChanged: (v) => setState(() => area = v == '' ? null : v),
        ),
        SwitchListTile(contentPadding: EdgeInsets.zero, value: thisWeek,
          title: Text(t('Disponible cette semaine', 'متاح هذا الأسبوع')),
          onChanged: (v) => setState(() => thisWeek = v)),
        SwitchListTile(contentPadding: EdgeInsets.zero, value: companiesOnly,
          title: Text(t('Entreprises uniquement', 'الشركات فقط')),
          onChanged: (v) => setState(() => companiesOnly = v)),
        SwitchListTile(contentPadding: EdgeInsets.zero, value: similarProjects,
          title: Text(t('Expérience sur des chantiers similaires', 'خبرة في مشاريع مماثلة')),
          onChanged: (v) => setState(() => similarProjects = v)),
        const SizedBox(height: 12),
        if (results.isEmpty)
          Text(t('Aucun profil démo ne correspond. Essayez un autre quartier ou ajustez les filtres.',
            'لا توجد نتائج تجريبية. جرّب حيًا آخر أو عدّل الفلاتر.')),
        for (final p in results) Card(child: ListTile(
          leading: Icon(p.company ? Icons.business_outlined : Icons.person_outline),
          title: Text(p.name),
          subtitle: Text([
            p.area,
            p.company ? t('Entreprise fictive', 'شركة خيالية') : t('Indépendant fictif', 'حرفي مستقل خيالي'),
            if (p.thisWeek) t('Disponible cette semaine (démo)', 'متاح هذا الأسبوع (تجريبي)'),
          ].join(' · ')),
        )),
      ]),
    );
  }
}
