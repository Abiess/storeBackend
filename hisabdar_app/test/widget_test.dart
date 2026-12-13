import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabdar/api.dart';
import 'package:hisabdar/attachments.dart';
import 'package:hisabdar/editor.dart';
import 'package:hisabdar/main.dart';
import 'package:hisabdar/strings.dart';

class FakeConstructionApi extends ConstructionApi {
  String? user;
  final projects = <Json>[
    {'id': 1, 'name': 'Haus', 'currency': 'MAD'},
  ];
  final payments = <Json>[];
  Json? newAccount;

  @override
  Future<bool> login(String username, String password) async {
    user = username;
    return username.contains('@');
  }

  @override
  Future<List<Json>> list(String path) async {
    if (path == ConstructionApi.projects) return projects;
    if (path.endsWith('/contractors')) {
      return [
        {'id': 4, 'name': 'Samir', 'trade': 'Elektrik'},
      ];
    }
    if (path.endsWith('/payments')) return payments;
    final paid = payments.isEmpty ? 0 : 250.50;
    return [
      {
        'id': 2,
        'contractorId': 4,
        'title': 'Elektrik',
        'balance': {'agreed': 1000, 'paid': paid, 'remaining': 1000 - paid},
      },
    ];
  }

  @override
  Future<void> save(String path, Json body, {bool update = false}) async {
    if (path.endsWith('/payments')) {
      expect(body['amount'], '250.50');
      payments.add({
        'amount': 250.50,
        'paidOn': body['paidOn'],
        'method': body['method'],
        'note': body['note'],
      });
    }
  }

  @override
  Future<void> createAccount(Json body) async => newAccount = body;
}

Future<void> login(
  WidgetTester tester,
  FakeConstructionApi api,
  String username,
) async {
  await tester.pumpWidget(
    HisabDar(api: api, initialLocale: const Locale('de')),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).at(0), username);
  await tester.enterText(find.byType(TextFormField).at(1), 'TestPassword123');
  await tester.tap(find.text('Anmelden'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('First launch is French even on a German device', (tester) async {
    tester.binding.platformDispatcher.localeTestValue = const Locale('de');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    Locale? saved;
    await tester.pumpWidget(
      HisabDar(
        api: FakeConstructionApi(),
        saveLocale: (locale) async {
          saved = locale;
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Se connecter'), findsOneWidget);
    await tester.tap(find.byTooltip('Langue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();

    expect(find.text('Anmelden'), findsOneWidget);
    expect(saved, const Locale('de'));
  });

  test('French project actions use natural labels', () {
    expect(translated('addProjectEntry', 'fr'), 'Ajouter');
    expect(translated('projectEntry', 'fr'), 'Nouveau projet');
  });

  testWidgets('Expense provider supports existing custom and preset names', (
    tester,
  ) async {
    Json? saved;
    Future<void> openEditor(Object? current) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => edit(
                  context,
                  title: 'expenseProvider',
                  fields: [
                    Field('name', value: current, max: 200, providerPicker: true),
                  ],
                  save: (value) async {
                    saved = value;
                  },
                  expire: () {},
                ),
                child: const Text('Editor'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Editor'));
      await tester.pumpAndSettle();
    }

    await openEditor('Agence locale');
    expect(find.text('Agence locale'), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget);
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(saved?['name'], 'Agence locale');

    await openEditor('ING');
    expect(find.text('ING'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(saved?['name'], 'ING');
  });

  testWidgets('Compact overview groups projects with regular-weight titles', (
    tester,
  ) async {
    final api = FakeConstructionApi();
    api.projects.add({
      'id': 5,
      'name': 'Versicherung',
      'currency': 'EUR',
      'kind': 'EXPENSE',
      'access': 'VIEW',
    });
    await login(tester, api, 'bauleiter');

    expect(find.text('Bauprojekte'), findsOneWidget);
    expect(find.text('Ausgabenprojekte'), findsOneWidget);
    final projectTitle = tester.widget<Text>(find.text('Versicherung'));
    expect(projectTitle.style?.fontWeight, FontWeight.w400);
    expect(find.byIcon(Icons.arrow_forward_ios), findsOneWidget);
    expect(find.byTooltip('Bearbeiten'), findsOneWidget);
  });

  testWidgets('A payment updates the contract balance', (tester) async {
    final api = FakeConstructionApi();
    await login(tester, api, 'bauleiter');
    expect(api.user, 'bauleiter');
    await tester.tap(find.text('Haus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elektrik').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hinzufügen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '250,50');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(api.payments, hasLength(1));
    expect(find.textContaining('749,50'), findsOneWidget);
    expect(find.textContaining('250,50'), findsNWidgets(2));
  });

  testWidgets('A payment can be recorded from the contract card', (
    tester,
  ) async {
    final api = FakeConstructionApi();
    await login(tester, api, 'bauleiter');
    await tester.tap(find.text('Haus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zahlung hinzufügen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '250,50');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(api.payments, hasLength(1));
    expect(find.text('Haus'), findsOneWidget);
    expect(find.textContaining('749,50'), findsNWidgets(2));
    expect(find.textContaining('250,50'), findsNWidgets(2));
  });

  testWidgets('View access cannot add a payment from a contract card', (
    tester,
  ) async {
    final api = FakeConstructionApi();
    api.projects.single['access'] = 'VIEW';
    await login(tester, api, 'bauleiter');
    await tester.tap(find.text('Haus'));
    await tester.pumpAndSettle();

    expect(find.text('Elektrik'), findsOneWidget);
    expect(find.text('Zahlung hinzufügen'), findsNothing);
  });

  testWidgets('Receipt actions offer camera and file only to editors', (
    tester,
  ) async {
    Future<void> showReceipts(bool canEdit) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AttachmentsPage(
            api: _EmptyAttachmentApi(),
            path: '/api/construction/contracts/2/attachments',
            paymentId: null,
            canEdit: canEdit,
            expire: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await showReceipts(true);
    await tester.tap(find.text('Beleg hinzufügen'));
    await tester.pumpAndSettle();
    expect(find.text('Foto aufnehmen'), findsOneWidget);
    expect(find.text('Datei auswählen'), findsOneWidget);

    Navigator.of(tester.element(find.text('Foto aufnehmen'))).pop();
    await tester.pumpAndSettle();
    await showReceipts(false);
    expect(find.text('Beleg hinzufügen'), findsNothing);
    expect(find.text('Foto aufnehmen'), findsNothing);
  });

  testWidgets('Admin can provision an account', (tester) async {
    final api = FakeConstructionApi();
    await login(tester, api, 'admin@example.org');
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Benutzer anlegen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'bauleiter');
    await tester.enterText(find.byType(TextFormField).at(1), 'TestPassword123');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(api.newAccount?['username'], 'bauleiter');
    expect(find.text('Benutzer wurde angelegt.'), findsOneWidget);
  });

  testWidgets('Arabic uses right-to-left layout', (tester) async {
    await tester.pumpWidget(
      HisabDar(api: FakeConstructionApi(), initialLocale: const Locale('ar')),
    );
    await tester.pumpAndSettle();
    final button = find.text('تسجيل الدخول');
    expect(button, findsOneWidget);
    expect(Directionality.of(tester.element(button)), TextDirection.rtl);
  });

  test('Normalizes Arabic and European decimal inputs', () {
    expect(decimalInput('٢٥٠٫٥٠'), '250.50');
    expect(decimalInput('۲۵۰,۵۰'), '250.50');
  });
}

class _EmptyAttachmentApi extends ConstructionApi {
  @override
  Future<List<Json>> list(String path) async => [];
}
