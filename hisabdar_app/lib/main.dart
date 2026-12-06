import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() => runApp(const HisabDar());
class HisabDar extends StatelessWidget {
 const HisabDar({super.key});
 @override
 Widget build(BuildContext context) => MaterialApp(
  title: 'HisabDar',
  debugShowCheckedModeBanner: false,
  locale: const Locale('de'),
  supportedLocales: const [Locale('de'), Locale('fr'), Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  theme: ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xff087443), scaffoldBackgroundColor: Colors.white),
  home: const Home(),
 );
}
class Home extends StatefulWidget {
 const Home({super.key});
 @override
 State<Home> createState() => _HomeState();
}
class _HomeState extends State<Home> {
 int index = 0;
 static const titles = ['Start', 'Projekte', 'Zahlungen', 'Mehr'];
 void open(int tab) => setState(() => index = tab);
 @override
 Widget build(BuildContext context) => Scaffold(
  appBar: AppBar(title: Text(index == 0 ? 'HisabDar' : titles[index]), backgroundColor: const Color(0xff075b37), foregroundColor: Colors.white),
  body: index == 0 ? ListView(padding: const EdgeInsets.all(16), children: [
   const Text('Meine Bauprojekte', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
   const SizedBox(height: 16),
   Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Noch kein Projekt geladen', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    const SizedBox(height: 12),
    const Text('Vereinbart · Bezahlt · Offen'),
    const SizedBox(height: 12),
    const Text('Die Verbindung zum Backend folgt.'),
    TextButton(onPressed: () => open(1), child: const Text('Zu den Projekten')),
   ]))),
   ListTile(leading: const Icon(Icons.home_outlined), title: const Text('Projekte'), trailing: const Icon(Icons.chevron_right), onTap: () => open(1)),
   ListTile(leading: const Icon(Icons.account_balance_wallet_outlined), title: const Text('Zahlungen'), trailing: const Icon(Icons.chevron_right), onTap: () => open(2)),
  ]) : Center(child: Text(index == 3 ? 'Einstellungen folgen' : 'Noch keine Daten geladen')),
  bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: open, destinations: const [
   NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Start'),
   NavigationDestination(icon: Icon(Icons.folder_outlined), label: 'Projekte'),
   NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), label: 'Zahlungen'),
   NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Mehr'),
  ]),
 );
}
