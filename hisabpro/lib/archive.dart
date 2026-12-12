import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'catalog.dart';

typedef Entry = Map<String, dynamic>;

class LocalArchive {
  final Directory root;
  LocalArchive(this.root);

  static Future<LocalArchive> open() async {
    final docs = await getApplicationDocumentsDirectory();
    return LocalArchive(Directory('${docs.path}/quotes'));
  }

  Future<void> save(String customer, int cents, Uint8List pdf, {Entry? snapshot}) async {
    await root.create(recursive: true);
    final now = DateTime.now().toUtc();
    final id = now.microsecondsSinceEpoch.toString();
    final temp = File('${root.path}/$id.tmp');
    await temp.writeAsString(jsonEncode({
      if (snapshot != null) 'snapshot': snapshot,
      'id': id, 'customer': customer, 'cents': cents,
      'createdAt': now.toIso8601String(), 'pdf': base64Encode(pdf),
    }), flush: true);
    await temp.rename('${root.path}/$id.json');
  }

  Future<List<Entry>> list() async {
    final rows = <Entry>[];
    if (await root.exists()) {
      await for (final file in root.list()) {
        if (file is File && file.path.endsWith('.json')) {
          final row = jsonDecode(await file.readAsString()) as Entry;
          row.remove('pdf');
          rows.add(row);
        }
      }
    }
    rows.sort((a,b) => (b['createdAt'] as String).compareTo(a['createdAt']));
    return rows;
  }

  Future<Uint8List> read(String id) async {
    final raw = await File('${root.path}/$id.json').readAsString();
    return base64Decode(jsonDecode(raw)['pdf']);
  }
}

class CloudArchive {
  static const path = '/api/hisabpro/quotes';
  String? _token;
  bool get connected => _token != null;
  void logout() => _token = null;

  Future<Uint8List> _send(String route, {Uint8List? bytes, Map<String,String>? query}) async {
    final uri = Uri.https(const String.fromEnvironment('HISABPRO_HOST',
        defaultValue: 'api.markt.ma'), route, query);
    const timeout = Duration(seconds: 30);
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final req = await client.openUrl(bytes == null ? 'GET' : 'POST', uri);
      req.followRedirects = false;
      if (_token != null) req.headers.set('Authorization', 'Bearer $_token');
      if (bytes != null) {
        req.headers.contentType = route == path ? ContentType('application','pdf') : ContentType.json;
        req.contentLength = bytes.length;
        req.add(bytes);
      }
      final res = await req.close().timeout(timeout);
      if (res.statusCode == 401) logout();
      if (res.statusCode ~/ 100 != 2) throw HttpException('HTTP ${res.statusCode}');
      final output = BytesBuilder();
      await for (final chunk in res.timeout(timeout)) {
        if (output.length + chunk.length > 5242880) throw const FormatException();
        output.add(chunk);
      }
      return output.takeBytes();
    } finally {
      client.close(force: true);
    }
  }

  Future<void> login(String email, String password) async {
    logout();
    final result = await _send('/api/auth/login', bytes: utf8.encode(
        jsonEncode({'email': email.trim(), 'password': password})));
    final token = jsonDecode(utf8.decode(result))['token'] as String;
    if (token.isEmpty) throw const FormatException();
    _token = token;
  }

  Future<List<Entry>> list(int page) async {
    final raw = await _send(path, query: {'page':'$page'});
    return (jsonDecode(utf8.decode(raw)) as List).cast<Entry>();
  }

  Future<void> upload(Entry row, Uint8List bytes) async {
    await _send(path, bytes: bytes, query: {
      'customer': row['customer'], 'cents': row['cents'].toString(),
    });
  }

  Future<Uint8List> read(String id) => _send('$path/$id');
}

class ArchivePage extends StatefulWidget {
  final bool ar;
  const ArchivePage(this.ar, {super.key});
  @override
  State<ArchivePage> createState() => _ArchivePageState();
}

class _ArchivePageState extends State<ArchivePage> {
  final cloud = CloudArchive();
  final email = TextEditingController();
  final password = TextEditingController();
  List<Entry> rows = [];
  bool online = false;
  bool busy = false;
  int page = 0;
  String t(String fr, String ar) => widget.ar ? ar : fr;

  @override
  void initState() {
    super.initState();
    run(load);
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    cloud.logout();
    super.dispose();
  }

  void notify(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (_) {
      notify(t('Échec. Vérifiez la connexion et les identifiants.', 'تعذر إتمام العملية. تحقق من الاتصال وبيانات الدخول.'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load() async {
    rows = [];
    if (!online) {
      rows = await (await LocalArchive.open()).list();
    } else if (cloud.connected) {
      rows = await cloud.list(page);
    }
  }

  Future<void> upload(Entry row) async {
    final ok = await showDialog<bool>(context: context, builder: (d) => AlertDialog(
      title: Text(t('Envoyer ce devis au compte suivant ?', 'رفع العرض إلى هذا الحساب؟')),
      content: Text('${email.text}\n${row["customer"]}'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: Text(t('Annuler','إلغاء'))),
        FilledButton(onPressed: () => Navigator.pop(d,true), child: Text(t('Envoyer','رفع'))),
      ],
    ));
    if (ok != true || !mounted) return;
    await cloud.upload(row, await (await LocalArchive.open()).read(row['id']));
    notify(t('Copie sauvegardée','تم حفظ النسخة'));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t('Historique','السجل')), actions: [
      if (cloud.connected) IconButton(icon: const Icon(Icons.logout),
        onPressed: busy ? null : () => run(() async {
          cloud.logout();
          email.clear();
          await load();
        })),
    ]),
    body: AbsorbPointer(absorbing: busy, child: ListView(padding: const EdgeInsets.all(16), children: [
      SegmentedButton<bool>(segments: [
        ButtonSegment(value: false, label: Text(t('Téléphone','الهاتف'))),
        ButtonSegment(value: true, label: Text(t('Compte','الحساب'))),
      ], selected: {online}, onSelectionChanged: (v) => run(() async {
        online = v.first;
        page = 0;
        await load();
      })),
      if (busy) const LinearProgressIndicator(),
      if (online && !cloud.connected) ...[
        TextField(controller: email, keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'E-mail')),
        TextField(controller: password, obscureText: true,
          decoration: InputDecoration(labelText: t('Mot de passe','كلمة المرور'))),
        FilledButton(onPressed: () => run(() async {
          final secret = password.text;
          password.clear();
          await cloud.login(email.text, secret);
          try {
            await load();
          } catch (_) {
            cloud.logout();
            rethrow;
          }
        }), child: Text(t('Connexion','دخول'))),
      ] else ...[
        if (cloud.connected) Text(email.text),
        if (!online) Text(t('Les PDF locaux restent sur cet appareil après déconnexion.',
          'تبقى الملفات المحلية على هذا الهاتف بعد تسجيل الخروج.')),
        if (!busy && rows.isEmpty) Text(t('Aucun devis','لا توجد عروض')),
        for (final row in rows) ListTile(
          title: Text(row['customer']),
          subtitle: Text('${row["createdAt"].toString().substring(0,10)}  ·  ${decimal(row["cents"])} MAD'),
          leading: const Icon(Icons.picture_as_pdf_outlined),
          trailing: !online && cloud.connected ? IconButton(
            icon: const Icon(Icons.cloud_upload_outlined), onPressed: () => run(() => upload(row))) : null,
          onTap: () => run(() async {
            final bytes = online ? await cloud.read(row['id']) :
                await (await LocalArchive.open()).read(row['id']);
            await Printing.sharePdf(bytes: bytes, filename: 'Devis-${row["id"]}.pdf');
          }),
        ),
        if (online) Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          if (page > 0) TextButton(onPressed: () => run(() async { page--; await load(); }),
            child: Text(t('Précédent','السابق'))),
          if (rows.length == 40) TextButton(onPressed: () => run(() async { page++; await load(); }),
            child: Text(t('Suivant','التالي'))),
        ]),
      ],
    ])),
  );
}
