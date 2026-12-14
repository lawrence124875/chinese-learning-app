import 'package:flutter/widgets.dart';

/// 介面文字。試跑先做 英文／繁中／簡中，其他語言暫用英文（待補 16 語，見交接檔）。
class S {
  S(this._m);
  final Map<String, String> _m;

  static S of(BuildContext context) {
    final l = Localizations.localeOf(context);
    if (l.languageCode == 'zh') {
      final hant = l.scriptCode == 'Hant' || ['TW', 'HK', 'MO'].contains(l.countryCode);
      return S(hant ? _zhHant : _zhHans);
    }
    return S(_en);
  }

  String t(String k) => _m[k] ?? _en[k] ?? k;

  static const _en = {
    'app': 'Chinese Audio Cruise',
    'level': 'TBCL Level',
    'words': 'words',
    'noContent': 'No word list in this build yet.',
    'settings': 'Settings',
    'script': 'Characters',
    'simplified': 'Simplified',
    'traditional': 'Traditional',
    'pinyin': 'Show pinyin',
    'speakDef': 'Read the meaning aloud',
    'defLang': 'Meaning language',
    'speed': 'Speed',
    'repeat': 'Repeat Chinese',
    'report': 'Report a wrong meaning',
    'reportHint': 'What is wrong? (optional)',
    'send': 'Save report',
    'saved': 'Saved. Thank you!',
    'cancel': 'Cancel',
    'about': 'About & sources',
    'twWord': 'In Taiwan',
    'twReading': 'Taiwan reading',
    'list': 'Word list',
  };

  static const _zhHant = {
    'app': '中文背景朗讀',
    'level': 'TBCL 第幾級',
    'words': '詞',
    'noContent': '這個版本還沒有詞表。',
    'settings': '設定',
    'script': '字形',
    'simplified': '簡體',
    'traditional': '繁體',
    'pinyin': '顯示拼音',
    'speakDef': '朗讀釋義',
    'defLang': '釋義語言',
    'speed': '語速',
    'repeat': '中文重複次數',
    'report': '回報釋義錯誤',
    'reportHint': '哪裡有錯？（可不填）',
    'send': '儲存回報',
    'saved': '已儲存，謝謝！',
    'cancel': '取消',
    'about': '關於與資料來源',
    'twWord': '臺灣說法',
    'twReading': '臺灣讀音',
    'list': '詞表',
  };

  static const _zhHans = {
    'app': '中文背景朗读',
    'level': 'TBCL 第几级',
    'words': '词',
    'noContent': '这个版本还没有词表。',
    'settings': '设置',
    'script': '字形',
    'simplified': '简体',
    'traditional': '繁体',
    'pinyin': '显示拼音',
    'speakDef': '朗读释义',
    'defLang': '释义语言',
    'speed': '语速',
    'repeat': '中文重复次数',
    'report': '报告释义错误',
    'reportHint': '哪里有错？（可不填）',
    'send': '保存报告',
    'saved': '已保存，谢谢！',
    'cancel': '取消',
    'about': '关于与资料来源',
    'twWord': '台湾说法',
    'twReading': '台湾读音',
    'list': '词表',
  };
}
