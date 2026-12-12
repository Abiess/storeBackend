import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabpro/archive.dart';

void main() {
  test('Archived PDF survives reopen and incomplete writes are ignored', () async {
    final dir = await Directory.systemTemp.createTemp('hisabpro');
    addTearDown(() => dir.delete(recursive: true));
    final bytes = Uint8List.fromList([37,80,68,70,45,255]);
    await LocalArchive(dir).save('زبون', 1250, bytes);
    await File('${dir.path}/partial.tmp').writeAsString('{');
    final archive = LocalArchive(dir);
    final row = (await archive.list()).single;
    expect(row['customer'], 'زبون');
    expect(row['cents'], 1250);
    expect(row.containsKey('pdf'), false);
    expect(await archive.read(row['id']), bytes);
  });
}
