import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabdar/api.dart';
import 'package:hisabdar/main.dart';

class StoreDemoApi extends ConstructionApi {
  @override
  Future<bool> login(String username, String password) async => false;

  @override
  Future<List<Json>> list(String path) async {
    if (path == ConstructionApi.projects) {
      return [
        {'id': 1, 'name': 'Maison Mharza', 'currency': 'MAD'},
        {'id': 2, 'name': 'Rénovation cuisine', 'currency': 'MAD'},
        {'id': 3, 'name': 'Terrasse familiale', 'currency': 'MAD'},
      ];
    }
    if (path.endsWith('/contractors')) {
      return [
        {'id': 4, 'name': 'Khaled', 'trade': 'Menuiserie'},
        {'id': 5, 'name': 'Samir', 'trade': 'Électricité'},
      ];
    }
    if (path.endsWith('/payments')) {
      return [
        {'id': 6, 'amount': 7000, 'paidOn': '2026-11-12', 'method': 'CASH', 'note': 'Premier acompte'},
        {'id': 7, 'amount': 5000, 'paidOn': '2026-12-03', 'method': 'TRANSFER', 'note': 'Deuxième acompte'},
      ];
    }
    if (path.endsWith('/contracts')) {
      return [
        {
          'id': 8,
          'contractorId': 4,
          'title': 'Portes intérieures',
          'balance': {'agreed': 30000, 'paid': 12000, 'remaining': 18000},
        },
        {
          'id': 9,
          'contractorId': 5,
          'title': 'Installation électrique',
          'balance': {'agreed': 18000, 'paid': 8000, 'remaining': 10000},
        },
      ];
    }
    return [];
  }
}

void main() {
  testWidgets('Export genuine app screens with sample projects', (tester) async {
    final flutterBinary = Process.runSync('which', ['flutter']).stdout.toString().trim();
    final flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
        File(flutterBinary).resolveSymbolicLinksSync().replaceFirst(RegExp(r'/bin/flutter
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      HisabDar(api: StoreDemoApi(), initialLocale: const Locale('fr')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'demo');
    await tester.enterText(find.byType(TextFormField).at(1), 'TestPassword123');
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/01-projets-fr.png'),
    );

    await tester.tap(find.text('Maison Mharza'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/02-contrats-fr.png'),
    );

    await tester.tap(find.text('Portes intérieures'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/03-acomptes-fr.png'),
    );
  });
}
), '');
    final fontRoot = '$flutterRoot/bin/cache/artifacts/material_fonts';
    for (final (family, filename) in [
      ('Roboto', 'Roboto-Regular.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
    ]) {
      final fontBytes = await File('$fontRoot/$filename').readAsBytes();
      await (FontLoader(family)
            ..addFont(Future.value(ByteData.sublistView(fontBytes))))
          .load();
    }

    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      HisabDar(api: StoreDemoApi(), initialLocale: const Locale('fr')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'demo');
    await tester.enterText(find.byType(TextFormField).at(1), 'TestPassword123');
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/01-projets-fr.png'),
    );

    await tester.tap(find.text('Maison Mharza'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/02-contrats-fr.png'),
    );

    await tester.tap(find.text('Portes intérieures'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/03-acomptes-fr.png'),
    );
  });
}
