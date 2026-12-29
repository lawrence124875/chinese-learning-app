#!/usr/bin/env python3
"""錄「前景服務（媒體播放）」示範影片：按播放→回主畫面→通知列控制→鎖屏繼續→解鎖回 App 暫停。
  python3 tools/store/demo_video.py <apk> <輸出資料夾>     （沿用 shoot.py 的操作函式，英文介面）"""
import json, subprocess, sys, time
sys.argv = [sys.argv[0], sys.argv[1], sys.argv[2], 'none']
import shoot as s  # noqa: E402  語言 none＝只安裝，不拍照

L = json.loads((s.ROOT / 'lib/l10n/app_en.arb').read_text(encoding='utf-8'))
s.sh('svc wifi enable; svc data enable'); time.sleep(8)  # 中文語音走網路，單字才會往下念
s.seed(True, example=False); s.launch()
_, b, _ = s.find(L['playShortStart'], True)
rec = subprocess.Popen(['adb', 'shell', 'screenrecord --size 720x1440 --bit-rate 4000000 --time-limit 60 /sdcard/d.mp4'])
time.sleep(3)
s.sh(f'input tap {(b[0] + b[2]) // 2} {(b[1] + b[3]) // 2}'); time.sleep(10)
s.sh('input keyevent 3'); time.sleep(5)
s.sh('cmd statusbar expand-notifications'); time.sleep(6); s.sh('cmd statusbar collapse'); time.sleep(1)
s.sh('input keyevent 223'); time.sleep(3); s.sh('input keyevent 224'); time.sleep(9)
s.sh('wm dismiss-keyguard'); time.sleep(2)
s.sh(f'am start -n {s.PKG}/.MainActivity'); time.sleep(4)
s.sh(f'input tap {(b[0] + b[2]) // 2} {(b[1] + b[3]) // 2}'); time.sleep(3)
s.sh('pkill -2 screenrecord'); rec.wait(20); time.sleep(2)
s.out.mkdir(parents=True, exist_ok=True)
s.adb('pull', '/sdcard/d.mp4', str(s.out / 'demo.mp4'), check=True)
