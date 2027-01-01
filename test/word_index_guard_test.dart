import 'dart:convert';

import 'package:chineseaudio/data/repositories/progress_repository.dart';
import 'package:chineseaudio/data/repositories/stats_repository.dart';
import 'package:chineseaudio/data/repositories/word_index_guard.dart';
import 'package:chineseaudio/domain/models/word_item.dart';
import 'package:chineseaudio/domain/services/spaced_review.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

WordDataset ds(String id, List<int> nos, {bool builtIn = true}) => WordDataset(
      id: id,
      name: id,
      shortName: id,
      builtIn: builtIn,
      items: [
        for (final n in nos)
          WordItem(
              id: '${id}_${n.toString().padLeft(4, '0')}',
              word: '字$n',
              translations: const {'en': 'x'})
      ],
    );

/// 封閉測試版本 24（0.2.0）寫在手機上的鍵與格式。這裡改了＝舊使用者更新後紀錄會不見。
Map<String, Object> v24() => {
      'settings_v1': jsonEncode({'speechRate': 0.4, 'simplified': false}),
      'starred_v1_tbcl_l1': ['0', '3', '9'],
      'starred_v1_my': ['1'],
      'progress_v1_tbcl_l1':
          jsonEncode({'playlist': [9, 3, 0, 5], 'currentStep': 2, 'cycleCount': 4}),
      'stats_all_learned_v1': ['tbcl_l1:0', 'tbcl_l1:3', 'my:1', 'tbcl_l1:9'],
      'stats_today_seen_v1': ['tbcl_l1:3'],
      'stats_streak_days_v1': 6,
      'stats_streak_last_v1': '2027-01-01',
      'srs_cards_v1': jsonEncode({
        'tbcl_l1:3': [2, 20000, 3, 1],
        'my:1': [0, 20001, 1, 0],
      }),
    };

void main() {
  final old = ds('tbcl_l1', [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
  final my = ds('my', [1, 2, 3], builtIn: false);

  test('update from version 24, same word list: every record stays as it was', () async {
    SharedPreferences.setMockInitialValues(v24());
    expect(await WordIndexGuard.run([old, my]), isEmpty);

    final progress = ProgressRepository();
    expect(await progress.loadStarred('tbcl_l1'), {0, 3, 9});
    expect(await progress.loadStarred('my'), {1});
    final p = await progress.loadProgress('tbcl_l1');
    expect(p.playlist, [9, 3, 0, 5]);
    expect(p.currentStep, 2);
    expect(p.cycleCount, 4);
    final settings = await progress.loadSettings();
    expect(settings.speechRate, 0.4);
    expect(settings.simplified, isFalse);
    final stats = await StatsRepository().loadStats();
    expect(stats.totalLearned, 4);
    expect(stats.streakDays, 6);
    final review = ReviewStore();
    await review.load();
    expect(review.cards['tbcl_l1:3']!.toJson(), [2, 20000, 3, 1]);
  });

  test('word list changed later: records follow the word, not the position', () async {
    SharedPreferences.setMockInitialValues(v24());
    await WordIndexGuard.run([old, my]); // 記下順序
    // 新版：最前面插入 11、拿掉 10、4 移到最後
    final now = ds('tbcl_l1', [11, 1, 2, 3, 5, 6, 7, 8, 9, 4]);
    String? ops;
    final changed = await WordIndexGuard.run([now, my],
        readWidgetOps: () async => jsonEncode([
              {'d': 'tbcl_l1', 'i': 3, 'a': 0, 'q': 5},
              {'d': 'tbcl_l1', 'i': 9, 'a': 1, 'q': 6},
              {'d': 'my', 'i': 2, 'a': 1, 'q': 7},
            ]),
        writeWidgetOps: (s) async => ops = s);
    expect(changed, {'tbcl_l1'});

    final progress = ProgressRepository();
    final starred = await progress.loadStarred('tbcl_l1');
    expect(starred.map((i) => now.items[i].word).toSet(), {'字1', '字4'}); // 字10 已拿掉
    expect(await progress.loadStarred('my'), {1});
    final p = await progress.loadProgress('tbcl_l1');
    expect(p.playlist.map((i) => now.items[i].word), ['字4', '字1', '字6']);
    expect(now.items[p.playlist[p.currentStep]].word, '字1'); // 停在同一個字
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('stats_all_learned_v1'),
        ['tbcl_l1:1', 'tbcl_l1:9', 'my:1']);
    expect(prefs.getStringList('stats_today_seen_v1'), ['tbcl_l1:9']);
    final review = ReviewStore();
    await review.load();
    expect(review.cards.keys.toSet(), {'tbcl_l1:9', 'my:1'});
    expect(jsonDecode(ops!), [
      {'d': 'tbcl_l1', 'i': 9, 'a': 0, 'q': 5},
      {'d': 'my', 'i': 2, 'a': 1, 'q': 7},
    ]);
    expect(prefs.containsKey(WordIndexGuard.pendingKey), isFalse);

    // 再開一次：沒有變動，不會再換算
    expect(await WordIndexGuard.run([now, my]), isEmpty);
    expect(await progress.loadStarred('tbcl_l1'), starred);
  });

  test('app killed half way: next start finishes the same remap once', () async {
    SharedPreferences.setMockInitialValues(v24());
    await WordIndexGuard.run([old, my]);
    final now = ds('tbcl_l1', [11, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    var prefs = await SharedPreferences.getInstance();
    final ids = prefs.getString('${WordIndexGuard.idsPrefix}tbcl_l1')!;
    String? pending;
    await WordIndexGuard.run([now, my],
        writeWidgetOps: (_) async =>
            pending = prefs.getString(WordIndexGuard.pendingKey));
    // 回到「結果寫好了、★ 剛套用、其他還沒」就被關掉的狀態
    SharedPreferences.setMockInitialValues({
      ...v24(),
      '${WordIndexGuard.idsPrefix}tbcl_l1': ids,
      'starred_v1_tbcl_l1': ['1', '4', '10'],
      WordIndexGuard.pendingKey: pending!,
    });
    expect(await WordIndexGuard.run([now, my]), isEmpty);
    expect(await ProgressRepository().loadStarred('tbcl_l1'), {1, 4, 10});
    expect((await StatsRepository().loadStats()).totalLearned, 4);
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('stats_all_learned_v1'),
        ['tbcl_l1:1', 'tbcl_l1:4', 'my:1', 'tbcl_l1:10']);
    expect(prefs.containsKey(WordIndexGuard.pendingKey), isFalse);
  });
}
