import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'strings.dart';
import 'trades.dart';

String errorKey(
  Object error, {
  bool login = false,
  bool save = false,
  bool account = false,
}) {
  if (error is ApiException) {
    return switch (error.status) {
      400 || 422 => login ? 'loginError' : 'invalid',
      401 => login ? 'loginError' : 'expired',
      403 => login ? 'loginError' : 'forbidden',
      409 => account ? 'accountConflict' : 'conflict',
      429 => 'rateLimit',
      _ => save ? 'saveError' : 'error',
    };
  }
  return save ? 'saveError' : 'error';
}

// Brand names are stored exactly as selected, independent of the UI language.
const _providerGroups = <String, List<String>>{
  'providerBanks': [
    'Commerzbank', 'comdirect', 'Deutsche Bank', 'DKB', 'ING',
    'N26', 'Postbank', 'Santander', 'Sparkasse',
    'Volksbank / Raiffeisenbank',
  ],
  'providerInternet': [
    '1&1', 'congstar', 'Deutsche Glasfaser', 'o2', 'Telekom',
    'Vodafone',
  ],
  'providerInsurance': [
    'Allianz', 'AXA', 'Debeka', 'DEVK', 'ERGO', 'Gothaer',
    'HUK-COBURG', 'R+V', 'VHV', 'Zurich',
  ],
  'providerUtilities': [
    'E.ON', 'EnBW', 'N-ERGIE', 'Octopus Energy', 'Vattenfall', 'Yello',
    'Stadtwerke',
  ],
};

class Field {
  const Field(
    this.key, {
    this.label,
    this.value,
    this.optional = false,
    this.secret = false,
    this.max,
    this.keyboard,
    this.options,
    this.date = false,
    this.providerPicker = false,
    this.validate,
  });

  final String key;
  final String? label;
  final Object? value;
  final bool optional;
  final bool secret;
  final int? max;
  final TextInputType? keyboard;
  final Map<Object, String>? options;
  final bool date;
  final bool providerPicker;
  final String? Function(String)? validate;
}

Future<bool> edit(
  BuildContext context, {
  required String title,
  required List<Field> fields,
  required Future<void> Function(Json) save,
  required VoidCallback expire,
  bool account = false,
}) async {
  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _Editor(title, fields, save, expire, account),
    ),
  );
  return result ?? false;
}

class _Editor extends StatefulWidget {
  const _Editor(this.title, this.fields, this.save, this.expire, this.account);

  final String title;
  final List<Field> fields;
  final Future<void> Function(Json) save;
  final VoidCallback expire;
  final bool account;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final _form = GlobalKey<FormState>();
  late final Json _values = {
    for (final field in widget.fields) field.key: field.value,
  };
  bool _saving = false;
  String? _error;
  static const _customProvider = '__custom__';
  String? _providerSelection;
  bool _providerChanged = false;
  late String? _tradeSelection = selectedTrade(_values['trade'] as String?);

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    _form.currentState!.save();
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await widget.save(Map.of(_values));
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.status == 401) {
        widget.expire();
        return;
      }
      setState(() {
        _saving = false;
        _error = errorKey(error, save: true, account: widget.account);
      });
    }
  }

  Widget _field(Field field) {
    if (field.key == 'trade') {
      return Column(
        children: [
          DropdownButtonFormField<String>(
            initialValue: _tradeSelection,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.t('trade')),
            items: [
              for (final key in tradeKeys)
                DropdownMenuItem(
                  value: tradeCode(key),
                  child: Text(
                    context.t('trade_$key'),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              DropdownMenuItem(
                value: 'other',
                child: Text(context.t('tradeOther')),
              ),
            ],
            onChanged: _saving
                ? null
                : (value) => setState(() => _tradeSelection = value),
            onSaved: (value) {
              if (value != 'other') _values[field.key] = value;
            },
          ),
          if (_tradeSelection == 'other') ...[
            const SizedBox(height: 12),
            TextFormField(
              initialValue: selectedTrade(field.value as String?) == 'other'
                  ? field.value as String
                  : '',
              enabled: !_saving,
              maxLength: field.max,
              decoration: InputDecoration(labelText: context.t('trade')),
              onSaved: (text) => _values[field.key] = text?.trim(),
            ),
          ],
        ],
      );
    }
    if (field.providerPicker) {
      final original = field.value as String?;
      final known = _providerGroups.values.any(
        (names) => names.contains(original),
      );
      final selection = _providerChanged
          ? _providerSelection
          : (known ? original : (original == null ? null : _customProvider));
      return Column(
        children: [
          DropdownButtonFormField<String>(
            initialValue: selection,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.t('expenseProvider')),
            items: [
              for (final group in _providerGroups.entries) ...[
                DropdownMenuItem<String>(
                  enabled: false,
                  child: Text(context.t(group.key)),
                ),
                for (final name in group.value)
                  DropdownMenuItem<String>(
                    value: name,
                    child: Text(name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              DropdownMenuItem<String>(
                value: _customProvider,
                child: Text(context.t('providerOther')),
              ),
            ],
            onChanged: _saving ? null : (value) => setState(() {
              _providerChanged = true;
              _providerSelection = value;
            }),
            validator: (value) => value == null ? context.t('required') : null,
            onSaved: (value) {
              if (value != _customProvider) _values[field.key] = value;
            },
          ),
          if (selection == _customProvider) ...[
            const SizedBox(height: 12),
            TextFormField(
              initialValue: known ? '' : original,
              enabled: !_saving,
              maxLength: field.max,
              decoration: InputDecoration(labelText: context.t('name')),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? context.t('required') : null,
              onSaved: (value) => _values[field.key] = value?.trim(),
            ),
          ],
        ],
      );
    }
    if (field.date) {
      final current = _values[field.key] as DateTime;
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.calendar_today_outlined),
        title: Text(context.t('date')),
        subtitle: Text(
          MaterialLocalizations.of(context).formatMediumDate(current),
        ),
        onTap: _saving
            ? null
            : () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: current,
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now(),
                );
                if (mounted && date != null) {
                  setState(() => _values[field.key] = date);
                }
              },
      );
    }
    final decoration = InputDecoration(
      labelText: context.t(field.label ?? field.key),
    );
    if (field.options case final options?) {
      return DropdownButtonFormField<Object>(
        initialValue: _values[field.key] as Object?,
        isExpanded: true,
        decoration: decoration,
        items: [
          for (final option in options.entries)
            DropdownMenuItem(value: option.key, child: Text(option.value)),
        ],
        onChanged: _saving ? null : (value) => _values[field.key] = value,
        validator: (value) => value == null ? context.t('required') : null,
      );
    }
    return TextFormField(
      initialValue: field.value?.toString(),
      enabled: !_saving,
      decoration: decoration,
      keyboardType: field.keyboard,
      autofillHints: field.secret ? const [AutofillHints.newPassword] : null,
      obscureText: field.secret,
      enableSuggestions: !field.secret,
      autocorrect: !field.secret,
      inputFormatters: [
        if (field.max case final max?) LengthLimitingTextInputFormatter(max),
      ],
      validator: (text) {
        final value = field.secret ? (text ?? '') : (text ?? '').trim();
        if (value.trim().isEmpty && !field.optional) {
          return context.t('required');
        }
        final error = field.validate?.call(value);
        return error == null ? null : context.t(error);
      },
      onSaved: (text) =>
          _values[field.key] = field.secret ? text : text?.trim(),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: AppBar(title: Text(context.t(widget.title))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  for (final field in widget.fields)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _field(field),
                    ),
                  if (_error case final error?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        context.t(error),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(context.t('save')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

String? validateUsername(String value) =>
    RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9._-]{2,39}$').hasMatch(value)
    ? null
    : 'usernameRule';

String? validatePassword(String value) =>
    value.length >= 12 && utf8.encode(value).length <= 72
    ? null
    : 'passwordRule';

String decimalInput(String value) {
  const digits = '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹';
  return value
      .replaceAllMapped(
        RegExp('[$digits]'),
        (match) => '${digits.indexOf(match[0]!) % 10}',
      )
      .replaceAll('٫', '.')
      .replaceAll(',', '.');
}

Field amountField(
  String key, {
  String? label,
  Object? value,
  bool positive = false,
}) => Field(
  key,
  label: label,
  value: value,
  keyboard: const TextInputType.numberWithOptions(decimal: true),
  validate: (input) {
    final decimal = decimalInput(input);
    if (!RegExp(r'^\d{1,17}(\.\d{1,2})?$').hasMatch(decimal) ||
        (positive && !RegExp('[1-9]').hasMatch(decimal))) {
      return 'amountInvalid';
    }
    return null;
  },
);
