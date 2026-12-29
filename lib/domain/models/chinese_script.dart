/// 中文字形與拼音的全域顯示設定（中文版新增）。
///
/// 由 [PlaybackSettings] 載入時設定；[WordItem.word] 與
/// [Sentence.displayText] 依這裡決定顯示繁體或簡體。
/// 朗讀一律用簡體＋大陸讀音（zh-CN）。
class ChineseScript {
  ChineseScript._();

  /// true＝簡體（預設，大陸用字為主）；false＝繁體。
  static bool simplified = true;

  /// 是否顯示拼音。
  static bool showPinyin = true;

  /// 這個詞要顯示的拼音；設定關掉或沒有拼音時為 null。
  static String? pinyinOrNull(String pinyin) =>
      showPinyin && pinyin.isNotEmpty ? pinyin : null;

  /// 詞表朗讀語言（大陸普通話）。
  static const ttsLocale = 'zh-CN';
}
