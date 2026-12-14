import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content.dart';

/// 使用者設定（存在本機）。
class Settings extends ChangeNotifier {
  late SharedPreferences _p;

  bool simplified = true; // 預設簡體（大陸用字為主）
  bool showPinyin = true;
  bool speakDefinition = true;
  String defLang = 'en';
  double rate = 0.4; // flutter_tts 語速（Android 0.5＝正常；0.4 稍慢，適合學習）
  int repeat = 2; // 每個詞念幾次中文
  int level = 1;

  Future<void> load(String deviceLang) async {
    _p = await SharedPreferences.getInstance();
    simplified = _p.getBool('simplified') ?? true;
    showPinyin = _p.getBool('showPinyin') ?? true;
    speakDefinition = _p.getBool('speakDefinition') ?? true;
    defLang = _p.getString('defLang') ?? _guessLang(deviceLang);
    rate = _p.getDouble('rate') ?? 0.4;
    repeat = _p.getInt('repeat') ?? 2;
    level = _p.getInt('level') ?? 1;
  }

  static String _guessLang(String device) {
    if (device.startsWith('pt')) return 'pt-BR';
    final base = device.split(RegExp('[-_]')).first;
    return defLangs.contains(base) ? base : 'en';
  }

  void update(void Function(Settings s) change) {
    change(this);
    _p.setBool('simplified', simplified);
    _p.setBool('showPinyin', showPinyin);
    _p.setBool('speakDefinition', speakDefinition);
    _p.setString('defLang', defLang);
    _p.setDouble('rate', rate);
    _p.setInt('repeat', repeat);
    _p.setInt('level', level);
    notifyListeners();
  }
}
