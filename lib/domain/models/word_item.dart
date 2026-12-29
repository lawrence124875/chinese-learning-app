import 'chinese_script.dart';

/// 單一教材項目（單字或片語）。
/// [translations] 是多語言 map，例如 {"zh-TW": "蘋果", "ja": "りんご"}。
/// 內建教材逐步補上 ja / ko / vi / id；還沒翻譯到的項目會退回 zh-TW。
class WordItem {
  final String id;

  /// 中文版：繁體字形（TBCL；自訂教材＝原文）。
  final String hant;

  /// 中文版：簡體字形（大陸說法；自訂教材＝原文）。
  final String hans;

  /// 大陸讀音拼音（自訂教材為空）。
  final String pinyin;

  /// 臺灣讀音（與大陸不同時才有）。
  final String? pinyinTw;

  /// 臺灣說法（用詞不同時才有）。
  final String? twWord;

  /// TBCL 級別（自訂教材為 null）。
  final int? level;
  final Map<String, String> translations;

  const WordItem({
    required this.id,
    required String word,
    required this.translations,
    String? hans,
    this.pinyin = '',
    this.pinyinTw,
    this.twWord,
    this.level,
  })  : hant = word,
        hans = hans ?? word;

  /// 畫面上顯示的字形（依 [ChineseScript.simplified]）。
  String get word => ChineseScript.simplified ? hans : hant;

  /// 朗讀用文字：一律簡體（大陸普通話語音念得最準）。
  String get ttsText => hans;

  /// 依照使用者目前的語言設定取得對應翻譯；找不到則退回英文。
  String meaningFor(String localeCode) {
    return translations[resolveLocale(localeCode)] ?? '';
  }

  /// 實際會用到的翻譯語言：優先用 [preferred]，沒有就退回 zh-TW。
  /// 朗讀翻譯時要用這個結果決定 TTS 語言，才不會發生
  /// 「顯示的是中文翻譯，卻用日文語音去念」的情況。
  String resolveLocale(String preferred) {
    if (translations.containsKey(preferred)) return preferred;
    if (translations.containsKey('en')) return 'en';
    if (translations.containsKey('zh-TW')) return 'zh-TW';
    return translations.isEmpty ? preferred : translations.keys.first;
  }

  factory WordItem.fromJson(Map<String, dynamic> json) {
    final rawM = json['m'];
    final Map<String, String> translations = {};
    if (rawM is Map) {
      rawM.forEach((k, v) {
        translations[k.toString()] = v.toString();
      });
    }
    return WordItem(
      id: json['id'] as String,
      word: json['w'] as String,
      hans: json['ws'] as String?,
      pinyin: json['p'] as String? ?? '',
      translations: translations,
    );
  }
}

/// 一整份教材（例如 NGSL 2809）。
class WordDataset {
  final String id;
  final String name;
  final String shortName;
  final List<WordItem> items;

  /// 這份教材主要使用的翻譯語言代碼（例如 "zh-TW"、"ja"）。
  /// 內建四份教材固定是 "zh-TW"；使用者自訂匯入的教材，
  /// 會依照匯入時選擇的語言設定這個欄位，畫面顯示跟朗讀翻譯時
  /// 都要照這個欄位選對應語言，不能整個 App 都寫死中文。
  final String primaryLocale;

  /// 是否為 App 內建教材。內建教材的翻譯語言跟著介面語言走；
  /// 自訂教材則固定使用匯入時選的 [primaryLocale]。
  final bool builtIn;

  /// 第一欄（要學的文字）的語言，也是朗讀第一欄用的 TTS 語言代碼。
  /// 內建教材一律 "en-US"；自訂教材在匯入時選擇（第 10 版新增，
  /// 舊的自訂教材沒有這個欄位，視為英文）。
  final String wordLocale;

  const WordDataset({
    required this.id,
    required this.name,
    required this.shortName,
    required this.items,
    this.primaryLocale = 'zh-TW',
    this.builtIn = false,
    this.wordLocale = 'zh-CN',
  });

  factory WordDataset.fromJson(Map<String, dynamic> json) {
    final itemsJson = json['items'] as List<dynamic>;
    return WordDataset(
      id: json['id'] as String,
      name: json['name'] as String,
      shortName: json['short'] as String,
      items: itemsJson
          .map((e) => WordItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      primaryLocale: json['primaryLocale'] as String? ?? 'zh-TW',
      builtIn: json['builtIn'] as bool? ?? false,
      wordLocale: json['wordLocale'] as String? ?? 'zh-CN',
    );
  }
}
