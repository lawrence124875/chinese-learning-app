import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../../domain/models/word_item.dart';

/// 教材資料的統一存取介面。
abstract class WordRepository {
  Future<List<WordDataset>> loadAllDatasets();
}

/// 中文版內建教材：國教院 TBCL 華語文詞表 1–7 級（每級一份教材）。
///
/// 內容在建置時由私人 repo chinese-app-builds 的 `app/` 複製到
/// `assets/content/`（manifest.json＋levels/l<N>.json）。沒有內容時
/// （例如沒有權杖的建置）回傳空清單。
///
/// 教材 id `tbcl_l<N>`，項目 id `tbcl_l<N>_<序號四位>`（序號＝在該級的位置，
/// 與英文版 `ngsl_2809_0000` 相同規則；例句 wordIds 也用這個）。
class TbclWordRepository implements WordRepository {
  static const base = 'assets/content/';

  static String datasetId(int level) => 'tbcl_l$level';

  static String itemId(int level, int index) =>
      'tbcl_l${level}_${index.toString().padLeft(4, '0')}';

  /// 從 `tbcl_l3` 取出級數；不是 TBCL 教材回傳 null。
  static int? levelOf(String datasetId) {
    final m = RegExp(r'^tbcl_l(\d+)$').firstMatch(datasetId);
    return m == null ? null : int.parse(m.group(1)!);
  }

  @override
  Future<List<WordDataset>> loadAllDatasets() async {
    final Map<String, dynamic> manifest;
    try {
      manifest = jsonDecode(await rootBundle.loadString('${base}manifest.json'))
          as Map<String, dynamic>;
    } catch (_) {
      return <WordDataset>[];
    }
    final results = <WordDataset>[];
    for (final l in (manifest['levels'] as List? ?? const [])) {
      final level = l['level'] as int;
      try {
        final raw = await rootBundle.loadString('$base${l['file']}');
        results.add(parseLevel(level, raw));
      } catch (_) {}
    }
    return results;
  }

  static WordDataset parseLevel(int level, String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final items = <WordItem>[];
    var i = 0;
    for (final e in (j['items'] as List)) {
      final m = e as Map<String, dynamic>;
      items.add(WordItem(
        id: itemId(level, i++),
        word: m['t'] as String,
        hans: m['s'] as String?,
        pinyin: m['p'] as String? ?? '',
        pinyinTw: m['pt'] as String?,
        twWord: m['tw'] as String?,
        level: level,
        translations: {
          for (final d in ((m['d'] as Map?) ?? const {}).entries)
            d.key as String: d.value as String
        },
      ));
    }
    return WordDataset(
      id: datasetId(level),
      name: 'TBCL $level',
      shortName: 'L$level',
      items: items,
      primaryLocale: 'en',
      builtIn: true,
      wordLocale: 'zh-CN',
    );
  }
}
