#!/usr/bin/env python3
"""把模擬器原始畫面合成商店圖（標題＋手機外框）與主題圖片。用 Chrome 排版（泰文、阿拉伯文連寫都正確）。

  python3 tools/store/compose.py <原始畫面資料夾> <store 資料夾：listing/captions/icon> <輸出資料夾> [語言,…]"""
import concurrent.futures as cf, html, json, pathlib, subprocess, sys

raw, store, out = map(pathlib.Path, sys.argv[1:4])
want = [x for x in (sys.argv[4] if len(sys.argv) > 4 else '').split(',') if x]
CAP = json.loads((store / 'captions.json').read_text(encoding='utf-8'))
LST = json.loads((store / 'listing.json').read_text(encoding='utf-8'))
SRC = {'1_listen': 'playing', '2_lock': 'lock', '3_levels': 'levels', '4_sentences': 'sentences',
       '5_script': 'dark', '6_review': 'review', '7_quiz': 'quiz', '8_stats': 'stats'}
FONT = {'zh-Hant': 'Noto Sans CJK TC', 'zh-Hans': 'Noto Sans CJK SC', 'ja': 'Noto Sans CJK JP', 'ko': 'Noto Sans CJK KR',
        'th': 'Noto Sans Thai', 'ar': 'Noto Sans Arabic'}
# 主題圖片名稱的斷行（避免斷在詞中間）
BREAK = {'ja': '中国語<br>リスニング・クルーズ', 'ko': '중국어<br>리스닝 크루즈', 'th': 'คำศัพท์ภาษาจีน<br>ฝึกฟัง'}
CSS = '''*{margin:0;box-sizing:border-box}body{overflow:hidden;color:#2b2140;font-family:"%s","Noto Sans","Noto Sans CJK TC";
background:linear-gradient(160deg,#ffc83d,#f79f2b)}'''


def chrome(page, png, w, h):
    p = png.with_suffix('.html'); p.write_text(page, encoding='utf-8')
    subprocess.run(['google-chrome', '--headless=new', '--no-sandbox', '--hide-scrollbars', '--allow-file-access-from-files',
                    f'--user-data-dir=/tmp/chr_{png.parent.name}_{png.stem}', '--force-device-scale-factor=1',
                    f'--window-size={w},{h}', f'--screenshot={png}', p.as_uri()], check=True, capture_output=True, timeout=90)
    p.unlink()


def wrap(lang, body, css, w, h):
    d = 'rtl' if lang == 'ar' else 'ltr'
    return (f'<!doctype html><html lang="{lang}" dir="{d}"><meta charset="utf-8"><style>{CSS % FONT.get(lang, "Noto Sans")}'
            f'body{{width:{w}px;height:{h}px}}{css}</style><body>{body}</body></html>')


def shot(lang, key):
    # 阿拉伯文播放中會出現例句，中文標點目前跑到左邊，先用沒播放的首頁（App 修好後可拿掉）
    src = raw / lang / f"{'home' if (lang, key) == ('ar', '1_listen') else SRC[key]}.png"
    if not src.exists(): return f'{lang}/{key} 沒有原始畫面'
    d = out / lang; d.mkdir(parents=True, exist_ok=True)
    t = CAP[lang][key]
    body = f'<h1>{html.escape(t)}</h1><div class="p"><div class="s"><img src="{src.resolve().as_uri()}"></div></div>'
    cut = 68 if key == '2_lock' else 0  # 鎖屏狀態列有模擬器的電信商名稱，裁掉
    css = ('body{display:flex;flex-direction:column;align-items:center}'
           'h1{flex:none;height:340px;width:980px;display:flex;align-items:center;justify-content:center;text-align:center;word-break:auto-phrase;'
           f'font-size:{76 if len(t) < 26 else 68}px;line-height:1.22;font-weight:800;text-wrap:balance}}'
           '.p{flex:none;width:786px;padding:18px;background:#2b2140;border-radius:78px;box-shadow:0 30px 70px #7a430055}'
           '.s{border-radius:62px;overflow:hidden}'
           f'img{{width:750px;display:block;margin-top:-{cut}px}}')
    chrome(wrap(lang, body, css, 1080, 1920), d / f'{key}.png', 1080, 1920)


def feature(lang):
    d = out / lang; d.mkdir(parents=True, exist_ok=True)
    t = BREAK.get(lang, html.escape(LST[lang]['title']))
    sep = '・' if '・' in CAP[lang]['feature'] else ' · '
    items = CAP[lang]['feature'].split(sep)
    sub = ' '.join(f'<span>{html.escape(x)}{sep.rstrip() if i < len(items) - 1 else ""}</span>' for i, x in enumerate(items))
    body = f'<img src="{(store / "icon_fg.png").resolve().as_uri()}"><div><h1>{t}</h1><p>{sub}</p></div>'
    css = ('body{display:flex;align-items:center;gap:52px;padding:0 48px 0 64px}img{width:300px;flex:none}span{white-space:nowrap}'
           f'h1{{font-size:{52 if lang == "ja" else 62}px;line-height:1.18;font-weight:800;text-wrap:balance}}p{{font-size:31px;line-height:1.4;margin-top:20px;font-weight:600}}')
    chrome(wrap(lang, body, css, 1024, 500), d / '0_feature.png', 1024, 500)


langs = want or list(CAP)
with cf.ThreadPoolExecutor(4) as ex:
    jobs = [ex.submit(shot, l, k) for l in langs for k in SRC] + [ex.submit(feature, l) for l in langs]
    bad = [r for r in (j.result() for j in jobs) if r]
print('\n'.join(bad) or 'ok')
sys.exit(1 if bad else 0)
