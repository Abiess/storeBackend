import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';

import 'api.dart';
import 'strings.dart';

class AttachmentsPage extends StatefulWidget {
  const AttachmentsPage({
    super.key,
    required this.api,
    required this.path,
    required this.paymentId,
    required this.canEdit,
    required this.expire,
    this.title,
    this.addOnOpen = false,
  });

  final ConstructionApi api;
  final String path;
  final int? paymentId;
  final bool canEdit;
  final VoidCallback expire;
  final String? title;
  final bool addOnOpen;

  @override
  State<AttachmentsPage> createState() => _AttachmentsPageState();
}

class _AttachmentsPageState extends State<AttachmentsPage> {
  late Future<List<Json>> _files = _load();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.addOnOpen && widget.canEdit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showAddOptions();
      });
    }
  }

  String _path([int? id]) => Uri(
    path: id == null ? widget.path : '${widget.path}/$id',
    queryParameters: widget.paymentId == null
        ? null
        : {'paymentId': widget.paymentId.toString()},
  ).toString();

  Future<List<Json>> _load() async {
    try {
      return await widget.api.list(_path());
    } on ApiException catch (error) {
      if (mounted && error.status == 401) widget.expire();
      rethrow;
    }
  }

  Future<void> _refresh() async {
    final files = _load();
    setState(() => _files = files);
    try {
      await files;
    } catch (_) {
      // The list shows the error and offers a retry.
    }
  }

  Future<void> _perform(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.status == 401) {
        widget.expire();
        return;
      }
      final message = switch (error) {
        ApiException(status: 413) => 'attachmentTooLarge',
        ApiException(status: 415) => 'attachmentFormat',
        _ => 'attachmentError',
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.t(message))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() => _perform(() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (!mounted || result == null) return;
    final picked = result.files.single;
    final path = picked.path;
    if (path == null) {
      throw const FileSystemException('Unable to read attachment');
    }
    final file = File(path);
    if (await file.length() > ConstructionApi.maxAttachmentBytes) {
      throw const ApiException(413);
    }
    await widget.api.uploadAttachment(
      _path(),
      picked.name,
      await file.readAsBytes(),
    );
    if (mounted) await _refresh();
  });

  Future<void> _takePhoto() => _perform(() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
      maxWidth: 1600,
      requestFullMetadata: false,
    );
    if (!mounted || photo == null) return;
    if (await photo.length() > ConstructionApi.maxAttachmentBytes) {
      throw const ApiException(413);
    }
    final timestamp = DateTime.now().toUtc().toIso8601String().replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    await widget.api.uploadAttachment(
      _path(),
      'Beleg-$timestamp.jpg',
      await photo.readAsBytes(),
    );
    if (mounted) await _refresh();
  });

  Future<void> _showAddOptions() async {
    final option = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(context.t('takeReceiptPhoto')),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.attach_file),
              title: Text(context.t('chooseAttachment')),
              onTap: () => Navigator.pop(context, 'file'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (option == 'camera') await _takePhoto();
    if (option == 'file') await _add();
  }

  Future<void> _open(Json file) => _perform(() async {
    final bytes = await widget.api.downloadAttachment(_path(file['id'] as int));
    if (!mounted) return;
    final mediaType = file['mediaType'] as String;
    if (mediaType.startsWith('image/')) {
      await showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          child: InteractiveViewer(
            child: Image.memory(bytes, fit: BoxFit.contain),
          ),
        ),
      );
      return;
    }
    final directory = await Directory.systemTemp.createTemp('hisabdar-');
    final document = await File(
      '${directory.path}/document.pdf',
    ).writeAsBytes(bytes);
    final result = await OpenFilex.open(document.path, type: 'application/pdf');
    if (result.type != ResultType.done) {
      await directory.delete(recursive: true);
      throw const FileSystemException('Unable to open attachment');
    }
  });

  Future<void> _delete(Json file) => _perform(() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('deleteAttachment')),
        content: Text(file['name'] as String),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.api.delete(_path(file['id'] as int));
    if (mounted) await _refresh();
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.title ?? context.t(
          widget.paymentId == null
              ? 'contractAttachments'
              : 'paymentAttachments',
        ),
      ),
    ),
    body: Column(
      children: [
        if (_busy) const LinearProgressIndicator(),
        Expanded(
          child: FutureBuilder<List<Json>>(
            future: _files,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: _refresh,
                    child: Text(context.t('retry')),
                  ),
                );
              }
              final files = snapshot.data;
              if (files == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  children: [
                    if (files.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          context.t('noAttachments'),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    for (final file in files)
                      ListTile(
                        leading: const Icon(Icons.attach_file),
                        title: Text(file['name'] as String),
                        onTap: _busy ? null : () => _open(file),
                        trailing: widget.canEdit
                            ? IconButton(
                                tooltip: context.t('delete'),
                                icon: const Icon(Icons.delete_outline),
                                onPressed: _busy ? null : () => _delete(file),
                              )
                            : null,
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    ),
    floatingActionButton: widget.canEdit
        ? FloatingActionButton.extended(
            onPressed: _busy ? null : _showAddOptions,
            icon: const Icon(Icons.add),
            label: Text(context.t('addReceipt')),
          )
        : null,
  );
}
