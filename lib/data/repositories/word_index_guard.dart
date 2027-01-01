import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/word_item.dart';

/// 更新 App 後學習紀錄不對錯字、不清零。
///
/// ★、聽過、複習、播放位置存的是「單字在教材裡的位置」（沿用 v1 的鍵與格式）。
/// 詞表只要插入、刪除或重排，位置就會指到別的字，所以每份內建教材另外記下
/// 當時的單字 id 順序（[idsPrefix]）。啟動時順序不同，就先把所有位置換成新的，
/// App 其他部分才開始讀。
///
/// - 沒有記錄過順序（版本 24 以前升級上來）：那些版本的詞表和加入本檢查時相同，直接記下目前順序。
/// - 先把整批結果寫進 [pendingKey] 再套用；中途被關掉，下次啟動會照同一份結果補完，不會換算兩次。
/// - 單字已從詞表拿掉的紀錄才會略過。
class WordIndexGuard {
  WordIndexGuard._();

  static const idsPrefix = 'word_ids_v1_';
  static const pendingKey = 'word_remap_pending_v1';

  static const _starredPrefix = 'starred_v1_';
  static const _progressPrefix = 'progress_v1_';
  static const _keyLists = ['stats_all_learned_v1', 'stats_today_seen_v1'];
  static const _cardsKey = 'srs_cards_v1';

  /// 回傳這次換算過位置的教材 id。
  /// [readWidgetOps]／[writeWidgetOps]：小工具上按過、App 還沒套用的 ★（也是用位置記）。
  static Future<Set<String>> run(
    List<WordDataset> datasets, {
    Future<String?> Function()? readWidgetOps,
    Future<void> Function(String ops)? writeWidgetOps,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final unfinished = prefs.getString(pendingKey);
    if (unfinished != null) {
      await _apply(prefs, unfinished, writeWidgetOps);
    }

    final maps = <String, List<int>>{}; // 教材 id → 舊位置 → 新位置（-1＝已拿掉）
    final snapshots = <String, String>{};
    for (final d in datasets) {
      if (!d.builtIn || d.items.isEmpty) continue;
      final now = encodeIds(d);
      final old = prefs.getString('$idsPrefix${d.id}');
      if (old == now) continue;
      snapshots['$idsPrefix${d.id}'] = now;
      if (old == null) continue;
      final at = <String, int>{};
      final ids = now.split(',');
      for (var i = 0; i < ids.length; i++) {
        at[ids[i]] = i;
      }
      maps[d.id] = [for (final id in old.split(',')) at[id] ?? -1];
    }
    if (snapshots.isEmpty) return const {};
    if (maps.isEmpty) {
      for (final e in snapshots.entries) {
        await prefs.setString(e.key, e.value);
      }
      return const {};
    }

    final strings = <String, String>{...snapshots};
    final lists = <String, List<String>>{};
    int? to(String ds, int? i) {
      final m = maps[ds];
      if (m == null || i == null || i < 0 || i >= m.length || m[i] < 0) {
        return null;
      }
      return m[i];
    }

    /// `教材id:位置` → 新的 key；別份教材原樣留下，拿掉的字回傳 null。
    String? key(String k) {
      final p = k.lastIndexOf(':');
      if (p <= 0) return k;
      final ds = k.substring(0, p);
      if (!maps.containsKey(ds)) return k;
      final n = to(ds, int.tryParse(k.substring(p + 1)));
      return n == null ? null : '$ds:$n';
    }

    for (final ds in maps.keys) {
      final star = prefs.getStringList('$_starredPrefix$ds');
      if (star != null) {
        lists['$_starredPrefix$ds'] = [
          for (final s in star) to(ds, int.tryParse(s))
        ].whereType<int>().map((i) => '$i').toList();
      }
      final progress = prefs.getString('$_progressPrefix$ds');
      if (progress != null) {
        try {
          final m = (jsonDecode(progress) as Map).cast<String, Object?>();
          final playlist = (m['playlist'] as List? ?? const []);
          final step = m['currentStep'] as int? ?? 0;
          final out = <int>[];
          var newStep = 0;
          for (var i = 0; i < playlist.length; i++) {
            if (i == step) newStep = out.length;
            final n = to(ds, playlist[i] as int?);
            if (n != null) out.add(n);
          }
          m['playlist'] = out;
          m['currentStep'] =
              out.isEmpty ? 0 : newStep.clamp(0, out.length - 1);
          strings['$_progressPrefix$ds'] = jsonEncode(m);
        } catch (_) {} // 讀不懂的播放位置：App 本來就會重建清單
      }
    }
    for (final k in _keyLists) {
      final list = prefs.getStringList(k);
      if (list != null) {
        lists[k] = list.map(key).whereType<String>().toList();
      }
    }
    final cards = prefs.getString(_cardsKey);
    if (cards != null) {
      try {
        final out = <String, Object?>{};
        (jsonDecode(cards) as Map).forEach((k, v) {
          final n = key('$k');
          if (n != null) out[n] = v;
        });
        strings[_cardsKey] = jsonEncode(out);
      } catch (_) {}
    }
    String? widget;
    try {
      final raw = await readWidgetOps?.call();
      if (raw != null) {
        widget = jsonEncode([
          for (final o in jsonDecode(raw) as List)
            if (o is Map)
              if (!maps.containsKey(o['d']))
                o
              else if (to('${o['d']}', o['i'] as int?) case final int n)
                {...o, 'i': n}
        ]);
      }
    } catch (_) {}

    final pending = jsonEncode(
        {'s': strings, 'l': lists, if (writeWidgetOps != null) 'w': widget ?? '[]'});
    await prefs.setString(pendingKey, pending);
    await _apply(prefs, pending, writeWidgetOps);
    debugPrint('詞表順序有變，已換算學習紀錄：${maps.keys.join(', ')}');
    return maps.keys.toSet();
  }

  static Future<void> _apply(SharedPreferences prefs, String pending,
      Future<void> Function(String ops)? writeWidgetOps) async {
    final m = jsonDecode(pending) as Map<String, dynamic>;
    for (final e in (m['s'] as Map).entries) {
      await prefs.setString(e.key as String, e.value as String);
    }
    for (final e in (m['l'] as Map).entries) {
      await prefs.setStringList(
          e.key as String, (e.value as List).cast<String>());
    }
    if (m['w'] is String && writeWidgetOps != null) {
      // 小工具寫失敗也算完成：留著 pending 的話，下次啟動會蓋掉這次之後新加的紀錄。
      try {
        await writeWidgetOps(m['w'] as String);
      } catch (e) {
        debugPrint('小工具 ★ 紀錄換算失敗（不影響 App）：$e');
      }
    }
    await prefs.remove(pendingKey);
  }

  /// 單字 id 依順序串起來；去掉共同的「教材id_」省空間。
  static String encodeIds(WordDataset d) {
    final prefix = '${d.id}_';
    return [
      for (final w in d.items)
        w.id.startsWith(prefix) ? w.id.substring(prefix.length) : w.id
    ].join(',');
  }
}
