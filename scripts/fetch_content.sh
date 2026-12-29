#!/usr/bin/env bash
# 把私人 repo 的 App 內容（_content/app）複製到 assets/content/，並由例句產生 pe_core.json（實用中文句庫）。
# 沒有內容時只警告（仍可建置，App 沒有詞表）。
set -euo pipefail
mkdir -p assets/content/levels
if [ -d _content/app ] && [ -f _content/app/manifest.json ]; then
  cp -r _content/app/. assets/content/
  python3 scripts/build_pe_core.py assets/content
  echo "::notice title=App 內容::$(python3 -c "import json;m=json.load(open('assets/content/manifest.json'));print('、'.join(f\"{l['level']}級 {l['count']}詞\" for l in m['levels']) or '無')")"
else
  echo "::warning title=App 內容::沒有取得私人 repo 內容（Secret BUILDS_REPO_TOKEN 未設定或無權限），本次建置不含詞表"
fi
rm -rf _content
