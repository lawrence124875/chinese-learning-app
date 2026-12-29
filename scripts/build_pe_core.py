#!/usr/bin/env python3
"""assets/content/levels/l<N>.json 的例句（ex 欄位）→ assets/content/pe_core.json。

格式比照英文版 assets/practical_english/pe_core.json（實用英文句庫）：
- 主要詞 wordIds＝例句的目標詞（tbcl_l<N>_<序號四位>，與 TbclWordRepository 相同）
- 次要詞 secondaryWordIds＝句中其他 TBCL 詞（最長比對），只用於「單字找例句」
- sentenceText＝簡體（朗讀用）；metadata.t＝繁體、metadata.p＝拼音
"""
import json, os, sys

base = sys.argv[1] if len(sys.argv) > 1 else 'assets/content'
man = json.load(open(os.path.join(base, 'manifest.json'), encoding='utf-8'))
levels, ref_of = [], {}
for l in man['levels']:
    items = json.load(open(os.path.join(base, l['file']), encoding='utf-8'))['items']
    levels.append((l['level'], items))
    for i, e in enumerate(items):
        ref_of.setdefault(e['t'], f"tbcl_l{l['level']}_{i:04d}")
maxlen = max(len(w) for w in ref_of)


def refs_in(text):
    out, i = [], 0
    while i < len(text):
        for n in range(min(maxlen, len(text) - i), 0, -1):
            r = ref_of.get(text[i:i + n])
            if r:
                out.append(r); i += n; break
        else:
            i += 1
    return out


sentences = []
for lv, items in levels:
    for i, e in enumerate(items):
        ex = e.get('ex')
        if not ex:
            continue
        ref = f'tbcl_l{lv}_{i:04d}'
        sec = [r for r in dict.fromkeys(refs_in(ex['t'])) if r != ref]
        sentences.append({
            'id': f'pe_core_l{lv}_{i:04d}', 'wordIds': [ref], 'secondaryWordIds': sec,
            'datasetId': 'pe_core', 'targetLanguage': 'zh-CN', 'sentenceText': ex['s'],
            'translations': ex['d'], 'level': f'L{lv}', 'category': None,
            'patternId': None, 'scenarioId': None, 'metadata': {'t': ex['t'], 'p': ex['p']},
        })
json.dump({'schema': 1, 'datasetId': 'pe_core', 'sentences': sentences},
          open(os.path.join(base, 'pe_core.json'), 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print(f'::notice title=例句::{len(sentences)} 句 → pe_core.json')
