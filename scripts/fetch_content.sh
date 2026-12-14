#!/usr/bin/env bash
# 把私人 repo 的 App 內容（_content/app）複製到 assets/content/。沒有內容時只警告（仍可建置，App 顯示「沒有詞表」）。
set -euo pipefail
if [ -d _content/app ] && [ -f _content/app/manifest.json ]; then
  cp -r _content/app/. assets/content/
  echo "::notice title=App 內容::$(python3 -c "import json;m=json.load(open('assets/content/manifest.json'));print('、'.join(f\"{l['level']}級 {l['count']}詞\" for l in m['levels']) or '無')")"
else
  echo "::warning title=App 內容::沒有取得私人 repo 內容（Secret BUILDS_REPO_TOKEN 未設定或無權限），本次建置不含詞表"
fi
rm -rf _content
