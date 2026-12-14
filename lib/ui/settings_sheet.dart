import 'package:flutter/material.dart';

import '../content.dart';
import '../settings.dart';
import '../strings.dart';

Future<void> showSettingsSheet(BuildContext context, Settings settings) {
  final s = S.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => ListenableBuilder(
      listenable: settings,
      builder: (ctx, _) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
          Text(s.t('settings'), style: Theme.of(ctx).textTheme.titleLarge),
          ListTile(
            title: Text(s.t('script')),
            trailing: SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: true, label: Text(s.t('simplified'))),
                ButtonSegment(value: false, label: Text(s.t('traditional'))),
              ],
              selected: {settings.simplified},
              onSelectionChanged: (v) => settings.update((x) => x.simplified = v.first),
            ),
          ),
          SwitchListTile(
            title: Text(s.t('pinyin')),
            value: settings.showPinyin,
            onChanged: (v) => settings.update((x) => x.showPinyin = v),
          ),
          SwitchListTile(
            title: Text(s.t('speakDef')),
            value: settings.speakDefinition,
            onChanged: (v) => settings.update((x) => x.speakDefinition = v),
          ),
          ListTile(
            title: Text(s.t('defLang')),
            trailing: DropdownButton<String>(
              value: settings.defLang,
              items: [
                for (final l in defLangs)
                  DropdownMenuItem(value: l, child: Text(defLangNames[l]!)),
              ],
              onChanged: (v) => settings.update((x) => x.defLang = v ?? 'en'),
            ),
          ),
          ListTile(
            title: Text('${s.t('speed')} ${(settings.rate / 0.4).toStringAsFixed(1)}x'),
            subtitle: Slider(
              min: 0.2,
              max: 0.7,
              divisions: 10,
              value: settings.rate,
              onChanged: (v) => settings.update((x) => x.rate = v),
            ),
          ),
          ListTile(
            title: Text(s.t('repeat')),
            trailing: DropdownButton<int>(
              value: settings.repeat,
              items: [for (final n in [1, 2, 3]) DropdownMenuItem(value: n, child: Text('$n'))],
              onChanged: (v) => settings.update((x) => x.repeat = v ?? 2),
            ),
          ),
        ]),
      ),
    ),
  );
}
