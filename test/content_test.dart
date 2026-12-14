import 'package:chineseaudio/content.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseLevel 讀得到字形、拼音、臺灣備註與釋義', () {
    const raw = '{"level":1,"items":['
        '{"id":4,"t":"爸爸","s":"爸爸","p":"bàba","alt":[{"t":"爸","s":"爸"}],"d":{"en":"dad","ja":"お父さん"}},'
        '{"id":262,"t":"出租車","s":"出租车","p":"chūzūchē","tw":"計程車","star":1,"d":{"en":"taxi"}}'
        ']}';
    final words = ContentRepository.parseLevel(raw);
    expect(words, hasLength(2));
    expect(words[0].alts.single.hant, '爸');
    expect(words[0].defIn('ja'), 'お父さん');
    expect(words[0].defIn('fr'), 'dad'); // 缺語言時退回英文
    expect(words[1].text(true), '出租车');
    expect(words[1].twWord, '計程車');
    expect(words[1].star, isTrue);
  });

  test('釋義 14 語', () {
    expect(defLangs, hasLength(14));
    expect(defLangNames.keys.toSet(), defLangs.toSet());
  });
}
