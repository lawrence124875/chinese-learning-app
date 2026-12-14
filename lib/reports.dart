import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 釋義錯誤回報。試跑先存在本機；之後接 Firestore（見交接檔待辦）。
class ReportStore {
  static const _key = 'gloss_reports_v1';

  static Future<void> add({
    required int wordId,
    required String lang,
    required String gloss,
    required String note,
  }) async {
    final p = await SharedPreferences.getInstance();
    final list = p.getStringList(_key) ?? <String>[];
    list.add(jsonEncode({
      'id': wordId,
      'lang': lang,
      'gloss': gloss,
      'note': note,
      'at': DateTime.now().toUtc().toIso8601String(),
    }));
    await p.setStringList(_key, list);
  }

  static Future<int> count() async =>
      ((await SharedPreferences.getInstance()).getStringList(_key) ?? const []).length;
}
