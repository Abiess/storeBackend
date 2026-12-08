import 'package:flutter/material.dart';

import 'strings.dart';

const tradeKeys = <String>[
  'mason',
  'electrician',
  'plumber',
  'tiler',
  'painter',
  'carpenter',
  'aluminium',
  'glazier',
  'plasterer',
  'drywall',
  'roofer',
  'metalworker',
  'airConditioning',
  'kitchenInstaller',
  'landscaper',
  'stoneworker',
  'waterproofing',
  'shutterInstaller',
];

String tradeCode(String key) => 'trade:$key';

String? selectedTrade(String? stored) {
  if (stored == null || stored.trim().isEmpty) return null;
  for (final key in tradeKeys) {
    final code = tradeCode(key);
    if (stored == code ||
        const ['de', 'fr', 'ar'].any(
          (language) =>
              stored.trim().toLowerCase() ==
              translated('trade_$key', language).toLowerCase(),
        )) {
      return code;
    }
  }
  return 'other';
}

String tradeLabel(BuildContext context, String? stored) {
  if (stored == null || stored.isEmpty) return '';
  final selection = selectedTrade(stored);
  return selection != null && selection != 'other'
      ? context.t('trade_${selection.substring(6)}')
      : stored;
}
