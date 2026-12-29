import 'package:flutter_test/flutter_test.dart';
import 'package:chineseaudio/data/sources/word_widget_service.dart';
import 'package:chineseaudio/domain/models/playback_settings.dart';

void main() {
  test('widgetSpeakOnNext 預設關、JSON 來回保留', () {
    expect(const PlaybackSettings().widgetSpeakOnNext, isFalse);
    final s = const PlaybackSettings().copyWith(widgetSpeakOnNext: true);
    expect(PlaybackSettings.fromJson(s.toJson()).widgetSpeakOnNext, isTrue);
    expect(PlaybackSettings.fromJson(const {}).widgetSpeakOnNext, isFalse);
  });

  test('WidgetWord JSON 省略空例句', () {
    const w = WidgetWord(word: 'cruise', meaning: '巡航', wordLocale: 'en-US');
    expect(w.toJson(), {'w': 'cruise', 'm': '巡航', 'l': 'en-US'});
  });
}
