import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// 釋義語言（Lawrence 的 16 語扣掉繁中、簡中）。順序與私人 repo tools/content/langs.py 相同。
const defLangs = [
  'en', 'ja', 'ko', 'vi', 'id', 'es', 'pt-BR', 'th', 'ar', 'fr', 'it', 'de', 'tr', 'pl'
];

/// 釋義語言的名稱（用該語言本身寫）。
const defLangNames = {
  'en': 'English',
  'ja': '日本語',
  'ko': '한국어',
  'vi': 'Tiếng Việt',
  'id': 'Bahasa Indonesia',
  'es': 'Español',
  'pt-BR': 'Português (Brasil)',
  'th': 'ไทย',
  'ar': 'العربية',
  'fr': 'Français',
  'it': 'Italiano',
  'de': 'Deutsch',
  'tr': 'Türkçe',
  'pl': 'Polski',
};

/// 一個詞（TBCL 一筆）。
class Word {
  Word({
    required this.id,
    required this.hant,
    required this.hans,
    required this.pinyin,
    this.pinyinTw,
    this.twWord,
    this.alts = const [],
    this.star = false,
    this.defs = const {},
  });

  final int id;
  final String hant; // 繁體（大陸說法的繁體字形，或 TBCL 原詞）
  final String hans; // 簡體（大陸說法）
  final String pinyin; // 大陸讀音
  final String? pinyinTw; // 臺灣讀音（不同時才有）
  final String? twWord; // 臺灣說法（用詞不同時才有）
  final List<({String hant, String hans})> alts; // 其他說法（如 爸 之於 爸爸）
  final bool star;
  final Map<String, String> defs;

  String text(bool simplified) => simplified ? hans : hant;

  String defIn(String lang) => defs[lang] ?? defs['en'] ?? '';

  factory Word.fromJson(Map<String, dynamic> j) => Word(
        id: j['id'] as int,
        hant: j['t'] as String,
        hans: j['s'] as String,
        pinyin: j['p'] as String,
        pinyinTw: j['pt'] as String?,
        twWord: j['tw'] as String?,
        alts: [
          for (final a in (j['alt'] as List? ?? const []))
            (hant: a['t'] as String, hans: a['s'] as String)
        ],
        star: j['star'] == 1,
        defs: {
          for (final e in ((j['d'] as Map?) ?? const {}).entries)
            e.key as String: e.value as String
        },
      );
}

class LevelInfo {
  LevelInfo(this.level, this.count, this.file);
  final int level;
  final int count;
  final String file;
}

class ContentManifest {
  ContentManifest(this.levels, this.attribution);
  final List<LevelInfo> levels;
  final Map<String, String> attribution;

  static ContentManifest empty() => ContentManifest(const [], const {});

  factory ContentManifest.fromJson(Map<String, dynamic> j) => ContentManifest(
        [
          for (final l in (j['levels'] as List? ?? const []))
            LevelInfo(l['level'] as int, l['count'] as int, l['file'] as String)
        ],
        {
          for (final e in ((j['attribution'] as Map?) ?? const {}).entries)
            e.key as String: e.value as String
        },
      );
}

/// 從 assets/content/ 讀內容。建置時沒有內容（例如還沒設定權杖）就回傳空的。
class ContentRepository {
  static const _base = 'assets/content/';

  Future<ContentManifest> loadManifest() async {
    try {
      final raw = await rootBundle.loadString('${_base}manifest.json');
      return ContentManifest.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return ContentManifest.empty();
    }
  }

  Future<List<Word>> loadLevel(LevelInfo info) async {
    final raw = await rootBundle.loadString('$_base${info.file}');
    return parseLevel(raw);
  }

  static List<Word> parseLevel(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return [
      for (final w in (j['items'] as List)) Word.fromJson(w as Map<String, dynamic>)
    ];
  }
}
