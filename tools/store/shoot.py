#!/usr/bin/env python3
"""在 Android 模擬器裡拍 App 真實畫面（.github/workflows/store_screenshots.yml 用）。

  python3 tools/store/shoot.py <apk> <輸出資料夾> [語言,語言…]
用 _unlocked 版 APK（沒有廣告），模擬器斷網，不會送出統計或廣告請求。
先寫入示範用的本機資料（進度、統計、複習），再依介面文字點選，每種語言拍 8 張原始畫面。"""
import datetime, html, json, pathlib, re, subprocess, sys, time

PKG = 'com.lclab.chineseaudio.personal'  # _unlocked＝自用版（0.2.2 起獨立套件名）
ACT = f'{PKG}/com.lclab.chineseaudio.MainActivity'
ROOT = pathlib.Path(__file__).resolve().parents[2]
apk, out = sys.argv[1], pathlib.Path(sys.argv[2])
LANGS = {  # 輸出資料夾: (系統語言, arb, 介面是否預設繁體)
    'zh-Hant': ('zh-Hant-TW', 'zh', False), 'zh-Hans': ('zh-Hans-CN', 'zh_Hans', True),
    'en': ('en-US', 'en', True), 'ja': ('ja-JP', 'ja', True), 'ko': ('ko-KR', 'ko', True),
    'vi': ('vi-VN', 'vi', True), 'id': ('id-ID', 'id', True), 'es': ('es-US', 'es', True),
    'pt-BR': ('pt-BR', 'pt', True), 'th': ('th-TH', 'th', True), 'ar': ('ar-EG', 'ar', True),
    'fr': ('fr-FR', 'fr', True), 'it': ('it-IT', 'it', True), 'de': ('de-DE', 'de', True),
    'tr': ('tr-TR', 'tr', True), 'pl': ('pl-PL', 'pl', True),
}
want = [x for x in (sys.argv[3] if len(sys.argv) > 3 else '').split(',') if x] or list(LANGS)
SIZE = (1080, 2160)
LIST_PREFIX = 'VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu!'


def adb(*a, check=False, binary=False):
    r = subprocess.run(['adb', *a], capture_output=True, timeout=120)
    if check and r.returncode:
        raise SystemExit(f'adb {a}: {r.stderr.decode()[:300]}')
    return r.stdout if binary else r.stdout.decode('utf-8', 'replace')


def sh(cmd): return adb('shell', cmd)


def wait_boot():
    adb('wait-for-device')
    for _ in range(120):
        if sh('getprop sys.boot_completed').strip() == '1' and 'package:' in sh('pm path android'):
            break
        time.sleep(1)
    time.sleep(4)


def ui_ready():
    """重啟後的顯示設定（示範狀態列、沒有動畫）。"""
    sh('settings put global sysui_demo_allowed 1')
    for k in ('window_animation_scale', 'transition_animation_scale', 'animator_duration_scale'):
        sh(f'settings put global {k} 0')
    sh('locksettings set-disabled false'); sh('svc wifi disable; svc data disable; dumpsys battery unplug; dumpsys battery set level 100')
    sh('input keyevent 224; wm dismiss-keyguard')


def demo():
    b = 'am broadcast -a com.android.systemui.demo -e command '
    for c in ('enter', 'clock -e hhmm 0941', 'battery -e level 100 -e plugged false',
              'network -e airplane hide', 'network -e wifi show -e level 4 -e fully true',
              'network -e mobile show -e datatype none -e level 4', 'notifications -e visible false'):
        sh(b + c)


def seed(simplified, dark=False, step=90, example=True):
    now = datetime.datetime.strptime(sh('date +%Y-%m-%d').strip(), '%Y-%m-%d')
    day = (now - datetime.datetime(1970, 1, 1)).days
    learned = [f'tbcl_l1:{i}' for i in range(0, 246)] + [f'tbcl_l2:{i}' for i in range(0, 58)]
    starred = [44, 60, 77, 333]
    cards = {f'tbcl_l1:{i}': [2, day - 1, 3, 0] for i in (230, 200, 360, 300, 260, 180)}
    s = dict(scopeMode=1, readMode=1, repeatCount=2, speakOnManualNavigate=False, showTranslation=True,
             intervalSeconds=1.5, speechRate=0.4, voiceId=None, settingsPanelExpanded=False, wordSize=2,
             appearance=2 if dark else 1, speakExample=example, speakExampleTranslation=True,
             widgetSpeakOnNext=False, widgetHideMeaning=False, simplified=simplified, showPinyin=True)
    vals = {
        'onboarding_seen_v1': True, 'widget_prompt_shown_v1': True, 'notif_permission_asked_v1': True,
        'onboard_trial_shown_v1': True, 'analytics_first_play_v1': True, 'app_schema_version': 2,
        'last_seen_whats_new_version': 'pe_2_0', 'settings_v1': json.dumps(s),
        'progress_v1_tbcl_l1': json.dumps(dict(playlist=list(range(400)), currentStep=step, cycleCount=1)),
        'stats_all_learned_v1': learned, 'stats_today_date_v1': f'{now.year}-{now.month}-{now.day}',
        'stats_today_count_v1': 24, 'stats_streak_days_v1': 12, 'stats_streak_last_v1': now.strftime('%Y-%m-%d'),
        'starred_v1_tbcl_l1': [str(i) for i in starred], 'srs_cards_v1': json.dumps(cards),
        'srs_daily_v1': json.dumps(dict(d=day, r=0, n=10)), 'reminder_enabled_v1': True,
        'reminder_hour_v1': 20, 'reminder_minute_v1': 0,
    }
    x = ["<?xml version='1.0' encoding='utf-8' standalone='yes' ?>", '<map>']
    for k, v in vals.items():
        n = f'flutter.{k}'
        if isinstance(v, bool): x.append(f'<boolean name="{n}" value="{str(v).lower()}" />')
        elif isinstance(v, int): x.append(f'<long name="{n}" value="{v}" />')
        else:
            t = LIST_PREFIX + json.dumps(v) if isinstance(v, list) else v
            x.append(f'<string name="{n}">{html.escape(t)}</string>')
    x.append('</map>')
    p = pathlib.Path('/tmp/prefs.xml'); p.write_text('\n'.join(x), encoding='utf-8')
    sh(f'am force-stop {PKG}')
    d = f'/data/data/{PKG}/shared_prefs'
    uid = sh(f'stat -c %u /data/data/{PKG}').strip()
    sh(f'mkdir -p {d}'); adb('push', str(p), f'{d}/FlutterSharedPreferences.xml', check=True)
    sh(f'chown -R {uid}:{uid} {d}; chmod 771 {d}; chmod 660 {d}/*.xml; restorecon -R {d}')


def launch():
    for _ in range(5):  # 有些語言重啟後鎖屏還在，先確定解開
        sh('input keyevent 224; wm dismiss-keyguard'); time.sleep(1)
        if 'mDreamingLockscreen=true' not in sh('dumpsys window | grep mDreamingLockscreen'): break
        sh('input swipe 540 1700 540 300 200'); time.sleep(1)
    sh(f'am start -W -n {ACT}'); time.sleep(3); demo()


def nodes():
    for _ in range(4):
        sh('uiautomator dump /sdcard/u.xml')
        t = adb('exec-out', 'cat', '/sdcard/u.xml')
        if '<node' in t: break
        time.sleep(1)
    r = []
    for m in re.finditer(r'<node [^>]*>', t):
        n = m.group(0)
        g = lambda k: html.unescape((re.search(rf' {k}="([^"]*)"', n) or [0, ''])[1])
        b = [int(v) for v in re.findall(r'\d+', g('bounds'))]
        if len(b) == 4: r.append((g('content-desc') or g('text') or g('hint'), b, g('class')))
    return r


def find(text, exact=False, tries=6):
    for _ in range(tries):
        hits = [n for n in nodes() if (n[0].strip() == text if exact else text in n[0])]
        if hits: return min(hits, key=lambda n: (n[1][2] - n[1][0]) * (n[1][3] - n[1][1]))
        time.sleep(1)
    raise RuntimeError(f'找不到「{text}」；畫面有：{[n[0][:30] for n in nodes() if n[0]][:25]}')


def tap(text, exact=False, wait=1.5):
    _, b, _ = find(text, exact)
    sh(f'input tap {(b[0] + b[2]) // 2} {(b[1] + b[3]) // 2}'); time.sleep(wait)


def shot(d, name):
    time.sleep(.6)
    (d / f'{name}.png').write_bytes(adb('exec-out', 'screencap', '-p', binary=True))


def back(): sh('input keyevent 4'); time.sleep(1.2)


def run(lang):
    tag, arb, simp = LANGS[lang]
    L = json.loads((ROOT / f'lib/l10n/app_{arb}.arb').read_text(encoding='utf-8'))
    d = out / lang; d.mkdir(parents=True, exist_ok=True)
    if sh('getprop persist.sys.locale').strip() != tag:
        sh(f'setprop persist.sys.locale {tag}; setprop sys.boot_completed 0; stop; sleep 2; start')
        wait_boot(); ui_ready()
    err = []

    def step(name, f):
        try: f()
        except Exception as e:  # noqa: BLE001 一張失敗不影響其他張
            err.append(f'{lang}/{name}: {e}'); shot(d, f'ERR_{name}')

    def home(): seed(simp); launch(); find(L['playShortStart'], True); shot(d, 'home')

    def levels(): tap(L['switchDatasetButton']); shot(d, 'levels'); back()

    def sentences(): tap(L['introTitle7'][:14], wait=3); find(L['peCoverageTitle']); tap(L['peModeAll'], True); shot(d, 'sentences'); back()

    def review():
        tap(L['reviewTitle'], wait=2.5); tap(L['reviewShowAnswer'], True); shot(d, 'review'); back()

    def quiz():
        tap(L['quizTitle'], wait=2); tap(L['quizStart'], True, 2)
        for _ in range(9):
            opts = [n for n in nodes() if n[0] and n[1][1] > SIZE[1] * .25 and n[2].endswith('Button')]
            b = opts[1][1]; sh(f'input tap {(b[0] + b[2]) // 2} {(b[1] + b[3]) // 2}'); time.sleep(1)
            if any(L['quizCorrect'] in n[0] for n in nodes()): break
            tap(L['quizNext'], True)
        shot(d, 'quiz'); back()

    def stats(): tap(L['statsTooltip'], True, 2); shot(d, 'stats'); back()

    def dark(): seed(not simp, dark=True, step=230); launch(); find(L['playShortStart'], True); shot(d, 'dark')

    def lock():
        seed(simp); launch(); tap(L['playShortStart'], True, 2)
        for _ in range(12):  # 等念到例句，首頁單字卡會多出例句
            if any(L['playShortPause'] == n[0].strip() for n in nodes()) and len([n for n in nodes() if re.search(r'[\u4e00-\u9fff]{3}.*[。？！]', n[0])]) > 0: break
            time.sleep(.5)
        shot(d, 'playing')
        sh('date $(date +%m%d)0941$(date +%Y)')
        sh('input keyevent 223'); time.sleep(2); sh('input keyevent 224'); time.sleep(2.5); demo(); time.sleep(1)
        shot(d, 'lock')
        sh('wm dismiss-keyguard'); sh(f'am force-stop {PKG}')

    for n, f in (('home', home), ('levels', levels), ('sentences', sentences), ('review', review),
                 ('quiz', quiz), ('stats', stats), ('dark', dark), ('lock', lock)):
        step(n, f)
    print(lang, len(list(d.glob('*.png'))), '張', err, flush=True)
    return err


adb('root'); time.sleep(3); wait_boot(); ui_ready()
sh('settings put global auto_time 0; settings put global auto_time_zone 0; setprop persist.sys.timezone Asia/Taipei')
sh(f'wm size {SIZE[0]}x{SIZE[1]}; wm density 420')
adb('install', '-r', '-g', apk, check=True)
sh(f'pm grant {PKG} android.permission.POST_NOTIFICATIONS')
errs = [e for l in want if l in LANGS for e in run(l)]
for e in errs[:10]: print(f'::warning title=截圖::{e[:600]}')
print(f'::notice title=截圖::{len(want)} 語，失敗 {len(errs)}')
