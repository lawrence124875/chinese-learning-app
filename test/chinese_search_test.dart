import 'package:chineseaudio/domain/models/chinese_script.dart';
import 'package:chineseaudio/domain/models/playback_settings.dart';
import 'package:chineseaudio/domain/models/word_item.dart';
import 'package:chineseaudio/domain/services/word_search.dart';
import 'package:chineseaudio/presentation/widgets/ltr_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

WordItem w(String id, String hant, String hans, String pinyin, String en,
        {String? tw, String? pinyinTw}) =>
    WordItem(
        id: id,
        word: hant,
        hans: hans,
        pinyin: pinyin,
        pinyinTw: pinyinTw,
        twWord: tw,
        translations: {'en': en});

void main() {
  final ds = WordDataset(
      id: 'tbcl_l1',
      name: 'TBCL 1',
      shortName: 'L1',
      builtIn: true,
      items: [
        w('1', '愛好', '爱好', 'àihào', 'hobby'),
        w('2', '女兒', '女儿', 'nǚ’ér', 'daughter'),
        w('3', '你好', '你好', 'nǐ hǎo', 'hello'),
        w('4', '長', '长', 'cháng', 'long'),
        w('5', '長', '长', 'zhǎng', 'to grow'),
        w('6', '垃圾', '垃圾', 'lājī', 'garbage', pinyinTw: 'lèsè'),
        w('7', '出租車', '出租车', 'chūzūchē', 'taxi', tw: '計程車'),
      ]);
  List<String> search(String q) => WordSearch.search([ds], q,
          meaningOf: (d, i) => i.translations['en'] ?? '')
      .map((h) => h.item.id)
      .toList();

  tearDown(() => ChineseScript.simplified = true);

  test('拼音：不分聲調、空格、隔音符號、聲調數字', () {
    expect(search('aihao'), ['1']);
    expect(search('ài hào'), ['1']);
    expect(search('ai4hao4'), ['1']);
    expect(search('NiHao'), ['3']);
    expect(search('nihǎo'), ['3']);
  });

  test('拼音 ü 可打 v、u 或 ü', () {
    expect(search('nver'), ['2']);
    expect(search('nuer'), ['2']);
    expect(search('nüer'), ['2']);
  });

  test('繁體、簡體都找得到，不受目前顯示字形影響', () {
    for (final simplified in [true, false]) {
      ChineseScript.simplified = simplified;
      expect(search('愛好'), ['1']);
      expect(search('爱好'), ['1']);
    }
  });

  test('臺灣說法與臺灣讀音', () {
    expect(search('計程車'), ['7']);
    expect(search('lese'), ['6']);
  });

  test('同形異音字分開列；意思仍可搜', () {
    expect(search('长').toSet(), {'4', '5'});
    expect(search('zhang'), ['5']);
    expect(search('taxi'), ['7']);
  });

  test('分享使用統計：預設開、JSON 來回保留', () {
    expect(const PlaybackSettings().shareUsage, isTrue);
    expect(PlaybackSettings.fromJson(const {}).shareUsage, isTrue);
    final off = const PlaybackSettings().copyWith(shareUsage: false);
    expect(PlaybackSettings.fromJson(off.toJson()).shareUsage, isFalse);
  });

  testWidgets('阿拉伯文介面：中文例句由左到右、靠右對齊', (tester) async {
    await tester.pumpWidget(const Directionality(
        textDirection: TextDirection.rtl, child: LtrText('妈妈很爱我们。')));
    final t = tester.widget<Text>(find.byType(Text));
    expect(t.textDirection, TextDirection.ltr);
    expect(t.textAlign, TextAlign.right);
  });
}
