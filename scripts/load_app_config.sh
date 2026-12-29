#!/usr/bin/env bash
# 從私人 repo 取得的 _content/config/ 讀廣告 ID 與 Firebase 設定（要在 fetch_content.sh 刪除 _content 之前跑）。
# - app_config.json 的 ID 寫進 GITHUB_ENV（CFG_<名稱>）；workflow 內同名 Secret 有值時以 Secret 為準。
# - google-services.json 複製到 RUNNER_TEMP，路徑放 CFG_GOOGLE_SERVICES_FILE。
# ⚠️ 公開 repo 的日誌任何人都看得到：值一律 add-mask，只印有沒有。
set -euo pipefail
dir="${1:-_content/config}"
if [ ! -f "$dir/app_config.json" ]; then
  echo "::warning title=App 設定::沒有 config/app_config.json，廣告使用 Google 測試 ID"
  exit 0
fi
python3 - "$dir/app_config.json" << 'PYEOF'
import json, os, re, sys
cfg = json.load(open(sys.argv[1], encoding="utf-8"))
names = ["ADMOB_APP_ID", "ADMOB_BANNER_AD_UNIT_ID", "ADMOB_INTERSTITIAL_AD_UNIT_ID",
         "ADMOB_REWARDED_AD_UNIT_ID", "ADMOB_APP_OPEN_AD_UNIT_ID"]
missing = []
with open(os.environ["GITHUB_ENV"], "a", encoding="utf-8") as out:
    for n in names:
        v = str(cfg.get(n, ""))
        sep = "~" if n == "ADMOB_APP_ID" else "/"
        if not re.fullmatch(r"ca-app-pub-\d{16}" + sep + r"\d{10}", v):
            missing.append(n)
            continue
        print(f"::add-mask::{v}")
        out.write(f"CFG_{n}={v}\n")
if missing:
    print("::error title=App 設定::缺少或格式不對：" + "、".join(missing))
    sys.exit(1)
print("廣告 ID：5 個都有")
PYEOF
if [ -f "$dir/google-services.json" ]; then
  python3 - "$dir/google-services.json" << 'PYEOF'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
pk = [c["client_info"]["android_client_info"]["package_name"] for c in d["client"]]
if "com.lclab.chineseaudio" not in pk:
    print("::error title=Firebase::google-services.json 沒有 com.lclab.chineseaudio"); sys.exit(1)
for c in d["client"]:
    for k in c.get("api_key", []):
        print(f"::add-mask::{k['current_key']}")
PYEOF
  cp "$dir/google-services.json" "$RUNNER_TEMP/google-services.json"
  echo "CFG_GOOGLE_SERVICES_FILE=$RUNNER_TEMP/google-services.json" >> "$GITHUB_ENV"
  echo "Firebase 設定：有"
fi
