import 'package:flutter/material.dart';

import '../content.dart';
import '../player.dart';
import '../reports.dart';
import '../settings.dart';
import '../strings.dart';
import 'about_screen.dart';
import 'settings_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.settings,
    required this.player,
    required this.manifest,
  });

  final Settings settings;
  final Player player;
  final ContentManifest manifest;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  LevelInfo? _level;

  @override
  void initState() {
    super.initState();
    final levels = widget.manifest.levels;
    if (levels.isNotEmpty) {
      _selectLevel(levels.firstWhere(
        (l) => l.level == widget.settings.level,
        orElse: () => levels.first,
      ));
    }
  }

  Future<void> _selectLevel(LevelInfo info) async {
    final words = await ContentRepository().loadLevel(info);
    if (!mounted) return;
    setState(() => _level = info);
    widget.settings.update((s) => s.level = info.level);
    widget.player.setWords(words);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([widget.settings, widget.player]),
      builder: (context, _) {
        final p = widget.player;
        final w = p.current;
        return Scaffold(
          appBar: AppBar(
            title: Text(s.t('app')),
            actions: [
              IconButton(
                icon: const Icon(Icons.tune),
                tooltip: s.t('settings'),
                onPressed: () => showSettingsSheet(context, widget.settings),
              ),
              IconButton(
                icon: const Icon(Icons.info_outline),
                tooltip: s.t('about'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => AboutScreen(manifest: widget.manifest),
                )),
              ),
            ],
          ),
          body: widget.manifest.levels.isEmpty
              ? Center(child: Text(s.t('noContent')))
              : Column(
                  children: [
                    _levelBar(s),
                    Expanded(child: w == null ? const SizedBox() : _wordCard(s, w)),
                    _controls(p),
                    const SizedBox(height: 8),
                  ],
                ),
        );
      },
    );
  }

  Widget _levelBar(S s) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(children: [
          for (final l in widget.manifest.levels)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${s.t('level')} ${l.level} · ${l.count} ${s.t('words')}'),
                selected: _level?.level == l.level,
                onSelected: (_) => _selectLevel(l),
              ),
            ),
        ]),
      );

  Widget _wordCard(S s, Word w) {
    final set = widget.settings;
    final theme = Theme.of(context);
    final def = w.defIn(set.defLang);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            child: Text(w.text(set.simplified),
                style: theme.textTheme.displayLarge?.copyWith(fontWeight: FontWeight.w600)),
          ),
          if (set.showPinyin)
            Text(w.pinyin, style: theme.textTheme.headlineSmall),
          if (w.alts.isNotEmpty)
            Text(w.alts.map((a) => set.simplified ? a.hans : a.hant).join(' / '),
                style: theme.textTheme.titleMedium),
          const SizedBox(height: 16),
          Text(def,
              textAlign: TextAlign.center,
              textDirection: set.defLang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
              style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          if (w.twWord != null)
            Text('${s.t('twWord')}：${w.twWord}', style: theme.textTheme.bodyMedium),
          if (w.pinyinTw != null)
            Text('${s.t('twReading')}：${w.pinyinTw}', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          TextButton.icon(
            icon: const Icon(Icons.flag_outlined, size: 18),
            label: Text(s.t('report')),
            onPressed: () => _report(s, w, def),
          ),
        ],
      ),
    );
  }

  Widget _controls(Player p) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(iconSize: 36, icon: const Icon(Icons.skip_previous), onPressed: p.previous),
          const SizedBox(width: 16),
          FloatingActionButton.large(
            onPressed: p.playing ? p.pause : p.play,
            child: Icon(p.playing ? Icons.pause : Icons.play_arrow, size: 48),
          ),
          const SizedBox(width: 16),
          IconButton(iconSize: 36, icon: const Icon(Icons.skip_next), onPressed: p.next),
        ],
      );

  Future<void> _report(S s, Word w, String def) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('report')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${w.hans} · ${w.pinyin}\n${defLangNames[widget.settings.defLang]}: $def'),
          TextField(controller: ctrl, decoration: InputDecoration(hintText: s.t('reportHint'))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('send'))),
        ],
      ),
    );
    if (ok != true) return;
    await ReportStore.add(
        wordId: w.id, lang: widget.settings.defLang, gloss: def, note: ctrl.text.trim());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('saved'))));
    }
  }
}
