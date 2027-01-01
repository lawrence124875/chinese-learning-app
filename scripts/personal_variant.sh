#!/usr/bin/env bash
# 自用版（全解鎖）：套件名改 com.lclab.chineseaudio.personal、桌面名稱前加「私人」，
# 才能和 Play 版、舊自用版同時裝在手機上。只在 CI 改建置資料夾，不入庫。
# google-services.json 複製一份 client 給新套件名（只在建置時改，不動 Firebase 後台）。
set -euo pipefail
python3 <<'PY'
import glob, json, os, re
NEW = "com.lclab.chineseaudio.personal"
g = "android/app/google-services.json"
if os.path.exists(g):
    d = json.load(open(g, encoding="utf-8"))
    src = next(c for c in d["client"] if c["client_info"]["android_client_info"]["package_name"] == "com.lclab.chineseaudio")
    dup = json.loads(json.dumps(src))
    dup["client_info"]["android_client_info"]["package_name"] = NEW
    d["client"].append(dup)
    json.dump(d, open(g, "w", encoding="utf-8"), indent=2)
n = 0
for p in ("android/app/build.gradle.kts", "android/app/build.gradle"):
    if os.path.exists(p):
        s = open(p, encoding="utf-8").read()
        s, k = re.subn(r'applicationId\s*=?\s*"[^"]+"', f'applicationId = "{NEW}"', s)
        n += k
        open(p, "w", encoding="utf-8").write(s)
assert n == 1, f"applicationId 改了 {n} 處"
for p in glob.glob("lib/l10n/app_*.arb"):
    s = open(p, encoding="utf-8").read()
    s, k = re.subn(r'("appTitle": ")(?!私人)', r'\1私人 ', s, count=1)
    assert k == 1, p
    open(p, "w", encoding="utf-8").write(s)
PY
bash scripts/patch_android_label.sh
