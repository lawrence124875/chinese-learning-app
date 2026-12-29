import '../models/word_item.dart';

/// v40 搜尋單字：中文（繁體、簡體、臺灣說法）、拼音或目前翻譯語言（16 語）都能搜。
///
/// 拼音不分聲調、空格與隔音符號（`aihao`、`ài hào`、`ai4hao4` 都找得到「愛好」），
/// ü 可以打成 v 或 u。
///
/// 比對前先 [normalize]：小寫、去重音（越法德西葡波土義印尼）、土耳其 ı/İ、
/// 德文 ß、全形英數轉半形、片假名轉平假名、阿拉伯文去母音符號與統一
/// alef／ya／ta marbuta。中日韓泰阿等文字用「包含」比對，所以輸入一部分也找得到。
class WordSearch {
  static const maxResults = 60;

  static const Map<String, String> _fold = {
    'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ā': 'a',
    'ă': 'a', 'ą': 'a', 'ạ': 'a', 'ả': 'a', 'ấ': 'a', 'ầ': 'a', 'ẩ': 'a',
    'ẫ': 'a', 'ậ': 'a', 'ắ': 'a', 'ằ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ặ': 'a',
    'æ': 'ae', 'ç': 'c', 'ć': 'c', 'č': 'c', 'ď': 'd', 'đ': 'd',
    'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e', 'ę': 'e', 'ě': 'e',
    'ẹ': 'e', 'ẻ': 'e', 'ẽ': 'e', 'ế': 'e', 'ề': 'e', 'ể': 'e', 'ễ': 'e',
    'ệ': 'e', 'ğ': 'g', 'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i',
    'ı': 'i', 'ỉ': 'i', 'ị': 'i', 'ĩ': 'i', 'ł': 'l', 'ñ': 'n', 'ń': 'n',
    'ň': 'n', 'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o',
    'ō': 'o', 'ơ': 'o', 'ọ': 'o', 'ỏ': 'o', 'ố': 'o', 'ồ': 'o', 'ổ': 'o',
    'ỗ': 'o', 'ộ': 'o', 'ớ': 'o', 'ờ': 'o', 'ở': 'o', 'ỡ': 'o', 'ợ': 'o',
    'œ': 'oe', 'ř': 'r', 'ś': 's', 'š': 's', 'ş': 's', 'ß': 'ss',
    'ť': 't', 'ţ': 't', 'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ū': 'u',
    'ů': 'u', 'ư': 'u', 'ụ': 'u', 'ủ': 'u', 'ũ': 'u', 'ứ': 'u', 'ừ': 'u',
    'ử': 'u', 'ữ': 'u', 'ự': 'u', 'ý': 'y', 'ÿ': 'y', 'ỳ': 'y', 'ỷ': 'y',
    'ỹ': 'y', 'ỵ': 'y', 'ź': 'z', 'ż': 'z', 'ž': 'z',
    // 拼音第三聲與 ü 的四個聲調（其他聲調上面已有）
    'ǎ': 'a', 'ǐ': 'i', 'ǒ': 'o', 'ǔ': 'u', 'ǖ': 'u', 'ǘ': 'u', 'ǚ': 'u',
    'ǜ': 'u', 'ǹ': 'n', 'ḿ': 'm',
    // 阿拉伯文：alef 變體、alef maqsura、ta marbuta
    'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ٱ': 'ا', 'ى': 'ي', 'ة': 'ه',
    '’': "'", '‘': "'", '`': "'",
  };

  /// 比對用的正規化字串。
  static String normalize(String input) {
    // 土耳其大寫 İ 的 toLowerCase 會多出組合點，先換掉。
    final lower = input.replaceAll('İ', 'i').toLowerCase();
    final out = StringBuffer();
    var lastSpace = true;
    for (final rune in lower.runes) {
      var c = rune;
      // 組合用重音符號（NFD 輸入）、阿拉伯文母音符號、tatweel：略過。
      if ((c >= 0x0300 && c <= 0x036F) ||
          (c >= 0x064B && c <= 0x065F) ||
          c == 0x0670 ||
          c == 0x0640) {
        continue;
      }
      // 全形 ASCII → 半形
      if (c >= 0xFF01 && c <= 0xFF5E) c -= 0xFEE0;
      if (c == 0x3000) c = 0x20;
      // 片假名 → 平假名
      if (c >= 0x30A1 && c <= 0x30F6) c -= 0x60;
      var s = String.fromCharCode(c);
      if (c >= 0x41 && c <= 0x5A) s = s.toLowerCase();
      s = _fold[s] ?? s;
      if (s.trim().isEmpty) {
        if (!lastSpace) out.write(' ');
        lastSpace = true;
        continue;
      }
      out.write(s);
      lastSpace = false;
    }
    return out.toString().trim();
  }

  static final _segmentSplit = RegExp(r'[;；,，、/／|｜()（）\[\]【】「」]');

  /// 0＝完全相同、1＝開頭相同、2＝包含；不符合回傳 null。
  static int? _score(String haystack, String q, {required bool segments}) {
    if (haystack.isEmpty) return null;
    if (haystack == q) return 0;
    if (segments) {
      for (final seg in haystack.split(_segmentSplit)) {
        final t = seg.trim();
        if (t == q) return 0;
        if (t.startsWith(q)) return 1;
      }
    } else if (haystack.startsWith(q)) {
      return 1;
    }
    return haystack.contains(q) ? 2 : null;
  }

  /// 每個詞的比對字串只算一次（一萬三千多詞，每打一個字都要比對）。
  static final _keys = Expando<_WordKeys>();

  static final _pinyinNoise = RegExp(r"[\s'·\-0-9]");
  static final _latin = RegExp(r'^[a-z]+$');

  /// 拼音比對用：去聲調、空格、隔音符號與聲調數字，ü／v 都當成 u。
  static String compactPinyin(String input) =>
      normalize(input).replaceAll(_pinyinNoise, '').replaceAll('v', 'u');

  /// 搜尋 [datasets]：中文欄位（繁、簡、臺灣說法）、拼音，以及 [meaningOf] 給的
  /// 翻譯（目前翻譯語言）。中文字比拼音、翻譯優先；分數相同時短的字優先，再依教材順序。
  /// [preferred]（例如：在免費範圍內）為 true 的排在同分的前面。
  static List<WordSearchHit> search(
    List<WordDataset> datasets,
    String query, {
    required String Function(WordDataset ds, WordItem item) meaningOf,
    bool Function(WordDataset ds, int index)? preferred,
    int limit = maxResults,
  }) {
    final q = normalize(query);
    if (q.isEmpty) return const [];
    final compact = compactPinyin(query);
    final py = _latin.hasMatch(compact) ? compact : null;
    final hits = <WordSearchHit>[];
    final seenWords = <String>{};
    for (var d = 0; d < datasets.length; d++) {
      final ds = datasets[d];
      for (var i = 0; i < ds.items.length; i++) {
        final item = ds.items[i];
        int? ws;
        final keys = _keys[item] ??= _WordKeys(item);
        for (final form in keys.forms) {
          final s = _score(form, q, segments: false);
          if (s != null && (ws == null || s < ws)) ws = s;
        }
        int? other;
        if (ws == null) {
          other = _score(normalize(meaningOf(ds, item)), q, segments: true);
          if (py != null) {
            for (final p in keys.pinyins) {
              final s = _score(p, py, segments: false);
              if (s != null && (other == null || s < other)) other = s;
            }
          }
        }
        final score = ws ?? (other == null ? null : other + 3);
        if (score == null) continue;
        final pref = preferred == null || preferred(ds, i);
        hits.add(WordSearchHit(ds, i, score, pref ? d : d + 1000));
      }
    }
    hits.sort((a, b) {
      final c = a.score.compareTo(b.score);
      if (c != 0) return c;
      final o = a.datasetOrder.compareTo(b.datasetOrder);
      final l = a.item.word.length.compareTo(b.item.word.length);
      if (l != 0) return l;
      return o != 0 ? o : a.index.compareTo(b.index);
    });
    // 同一個字（字形與讀音都相同）出現在多份教材時只留第一筆（排序最前的）；
    // 同形異音字（長 cháng／zhǎng）分開列。
    final out = <WordSearchHit>[];
    for (final h in hits) {
      if (!seenWords.add('${normalize(h.item.word)}|${h.item.pinyin}')) {
        continue;
      }
      out.add(h);
      if (out.length >= limit) break;
    }
    return out;
  }
}

class _WordKeys {
  final Set<String> forms;
  final Set<String> pinyins;
  _WordKeys(WordItem item)
      : forms = {
          for (final f in [item.hant, item.hans, item.twWord ?? ''])
            WordSearch.normalize(f)
        },
        pinyins = {
          for (final p in [item.pinyin, item.pinyinTw ?? ''])
            WordSearch.compactPinyin(p)
        };
}

class WordSearchHit {
  final WordDataset dataset;
  final int index;
  final int score;
  final int datasetOrder;
  const WordSearchHit(this.dataset, this.index, this.score, this.datasetOrder);
  WordItem get item => dataset.items[index];
}
