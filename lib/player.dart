import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'audio_handler.dart';
import 'content.dart';
import 'settings.dart';

/// 釋義語言 → TTS 語系。
const ttsLocale = {
  'en': 'en-US',
  'ja': 'ja-JP',
  'ko': 'ko-KR',
  'vi': 'vi-VN',
  'id': 'id-ID',
  'es': 'es-ES',
  'pt-BR': 'pt-BR',
  'th': 'th-TH',
  'ar': 'ar-SA',
  'fr': 'fr-FR',
  'it': 'it-IT',
  'de': 'de-DE',
  'tr': 'tr-TR',
  'pl': 'pl-PL',
};

/// 朗讀流程：中文（大陸讀音，念 repeat 次）→ 釋義 → 下一個詞，循環播放。
class Player extends ChangeNotifier {
  Player(this.settings, this.handler) {
    handler
      ..onPlay = play
      ..onPause = pause
      ..onNext = next
      ..onPrevious = previous;
  }

  final Settings settings;
  final CruiseAudioHandler handler;
  final FlutterTts _tts = FlutterTts();

  List<Word> words = const [];
  int index = 0;
  bool playing = false;
  int _session = 0; // 每次開始／停止都換號，舊的播放迴圈看到號碼不同就結束

  Word? get current => words.isEmpty ? null : words[index];

  Future<void> init() async {
    await _tts.awaitSpeakCompletion(true);
  }

  void setWords(List<Word> list) {
    pause();
    words = list;
    index = 0;
    _publish();
    notifyListeners();
  }

  Future<void> play() async {
    if (words.isEmpty || playing) return;
    playing = true;
    final session = ++_session;
    notifyListeners();
    _publish();
    unawaited(_loop(session));
  }

  Future<void> pause() async {
    if (!playing) return;
    playing = false;
    _session++;
    await _tts.stop();
    _publish();
    notifyListeners();
  }

  Future<void> next() => _jump(1);
  Future<void> previous() => _jump(-1);

  Future<void> jumpTo(int i) async {
    final wasPlaying = playing;
    await pause();
    index = i.clamp(0, words.length - 1);
    _publish();
    notifyListeners();
    if (wasPlaying) await play();
  }

  Future<void> _jump(int delta) async {
    if (words.isEmpty) return;
    await jumpTo((index + delta) % words.length);
  }

  Future<void> _loop(int session) async {
    while (playing && session == _session && words.isNotEmpty) {
      final w = words[index];
      _publish();
      notifyListeners();
      await _tts.setSpeechRate(settings.rate);
      await _tts.setLanguage('zh-CN');
      for (var i = 0; i < settings.repeat; i++) {
        if (session != _session) return;
        await _tts.speak(w.hans);
        await _gap(session, 600);
      }
      if (settings.speakDefinition) {
        final d = w.defIn(settings.defLang);
        if (d.isNotEmpty && session == _session) {
          await _tts.setLanguage(ttsLocale[settings.defLang] ?? 'en-US');
          await _tts.speak(d.replaceAll(';', ','));
        }
      }
      await _gap(session, 1200);
      if (session != _session) return;
      index = (index + 1) % words.length;
    }
  }

  Future<void> _gap(int session, int ms) async {
    if (session == _session) await Future<void>.delayed(Duration(milliseconds: ms));
  }

  void _publish() {
    final w = current;
    if (w == null) return;
    handler.show(
      title: '${w.text(settings.simplified)}  ${w.pinyin}',
      subtitle: w.defIn(settings.defLang),
      playing: playing,
      index: index + 1,
      total: words.length,
    );
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }
}
