"""版本 24 → 新版覆蓋更新：寫入學習紀錄、覆蓋安裝、開 App，再讀回比對。"""
import base64, html, json, os, pathlib, re, subprocess, sys, time
old, new, label = sys.argv[1:4]
PKG, ACT = 'com.lclab.chineseaudio', 'com.lclab.chineseaudio/com.lclab.chineseaudio.MainActivity'
LP = 'VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu!'  # shared_preferences 的清單前綴（JSON 版）
def sh(c): return subprocess.run(['adb', 'shell', c], capture_output=True, text=True).stdout
def adb(*a): print(subprocess.run(['adb', *a], capture_output=True, text=True).stdout.strip()[-200:])
D = f'/data/data/{PKG}/shared_prefs/FlutterSharedPreferences.xml'
def read():
    x = sh(f'cat {D}'); out = {}
    for k, v in re.findall(r'<string name="flutter\.([^"]+)">(.*?)</string>', x, re.S): out[k] = html.unescape(v)
    for k, v in re.findall(r'<(?:long|boolean|int) name="flutter\.([^"]+)" value="([^"]+)"', x): out[k] = v
    return out
def lst(v):
    if v is None: return None
    i = v.find('[')
    return json.loads(v[i:]) if i >= 0 else v
adb('root'); time.sleep(4); adb('wait-for-device')
adb('install', old); sh(f'am start -W -n {ACT}'); time.sleep(25); sh(f'am force-stop {PKG}')
p = read(); print('v24 的鍵', sorted(p)[:40])
seed = {'starred_v1_tbcl_l1': ['0', '3', '19'], 'stats_all_learned_v1': ['tbcl_l1:0', 'tbcl_l1:3', 'tbcl_l1:7'],
        'srs_cards_v1': json.dumps({'tbcl_l1:3': [2, 20000, 3, 1]}), 'stats_streak_days_v1': 6, 'stats_streak_last_v1': '2099-01-01'}
x = sh(f'cat {D}')
for k, v in seed.items():
    x = re.sub(rf'\s*<(string|long)[^>]* name="flutter\.{k}".*?(/>|</string>)', '', x, flags=re.S)
    t = f'<long name="flutter.{k}" value="{v}" />' if isinstance(v, int) else f'<string name="flutter.{k}">{html.escape(LP + json.dumps(v) if isinstance(v, list) else v)}</string>'
    x = x.replace('</map>', f'    {t}\n</map>')
pathlib.Path('/tmp/p.xml').write_text(x, encoding='utf-8')
uid = sh(f'stat -c %u /data/data/{PKG}').strip()
adb('push', '/tmp/p.xml', D); sh(f'chown {uid}:{uid} {D}; chmod 660 {D}; restorecon {D}')
sh(f'am start -W -n {ACT}'); time.sleep(15); sh(f'am force-stop {PKG}')
a = read()
r = subprocess.run(['adb', 'install', '-r', new], capture_output=True, text=True); ok = 'Success' in r.stdout
sh(f'am start -W -n {ACT}'); time.sleep(25); sh(f'am force-stop {PKG}')
b = read(); ver = re.search(r'versionCode=(\d+)', sh(f'dumpsys package {PKG}')).group(1)
res = [f'覆蓋安裝 {"成功" if ok else r.stdout + r.stderr}，現在版本 {ver}']
bad = not ok
for k, v in seed.items():
    got = lst(b.get(k)) if isinstance(v, list) else b.get(k)
    want = v if isinstance(v, list) else str(v)
    same = (set(got or []) == set(want)) if isinstance(v, list) else (got == want)
    bad |= not same; res.append(f'{k} {"相同" if same else f"不同：{want} → {got}"}')
gone = sorted(set(a) - set(b)); res.append(f'更新後少掉的鍵：{gone or "無"}')
res.append('單字順序紀錄 ' + str(sum(k.startswith('word_ids_v1_') for k in b)) + ' 份')
print('\n'.join(res)); print(f'::{"error" if bad else "notice"} title=升級 {label}::' + '%0A'.join(res)); sys.exit(bad)
