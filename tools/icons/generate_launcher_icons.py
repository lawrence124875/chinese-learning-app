"""中文版桌面圖示：「文」字小人戴耳機走路（Lawrence 2026-12-29 選定，LC Lab 原創向量圖）。
輸出 tools/icons/out/（Android 各密度＋自適應圖示、iOS 1024）與 assets/cover/cover_logo.png，
CI 由 scripts/patch_android_icons.sh 複製進專案。
執行：pip install pillow resvg-py && python3 tools/icons/generate_launcher_icons.py
"""
import io
import os

import resvg_py
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
COVER = os.path.join(HERE, "..", "..", "assets", "cover", "cover_logo.png")
INK, RED, TOP, BOTTOM = "#2A1F3D", "#C8322D", "#FFC94A", "#F59A23"


def stroke(path, color, width):
    return (f'<path d="{path}" fill="none" stroke="{color}" stroke-width="{width}" '
            'stroke-linecap="round" stroke-linejoin="round"/>')


# 108×108 自適應畫布；主圖都在中央直徑 66 的安全區內
BG = (f'<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{TOP}"/>'
      f'<stop offset="1" stop-color="{BOTTOM}"/></linearGradient></defs>'
      '<rect width="108" height="108" fill="url(#g)"/>')
FG = (f'<circle cx="54" cy="35.5" r="6.6" fill="{INK}"/>'
      + stroke("M44.2 36 A9.8 9.8 0 0 1 63.8 36", RED, 3)
      + f'<rect x="41.6" y="33.5" width="5" height="8" rx="2.4" fill="{RED}"/>'
      + f'<rect x="61.4" y="33.5" width="5" height="8" rx="2.4" fill="{RED}"/>'
      + stroke("M35.5 51 H72.5", INK, 6.6)
      + stroke("M63.5 51 C61 63 51 73 37 78", INK, 6.6)
      + stroke("M44.5 51 C47 63 57 73 71 78", INK, 6.6))
FULL = "18 18 72 72"  # 啟動器實際看得到的範圍，舊式圖示、iOS、商店圖示用


def render(body, size, view="0 0 108 108"):
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}">{body}</svg>'
    png = bytes(resvg_py.svg_to_bytes(svg_string=svg, width=size, height=size))
    return Image.open(io.BytesIO(png)).convert("RGBA")


def save(img, *path):
    p = os.path.join(OUT, *path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p, "PNG", optimize=True)


save(render(BG + FG, 1024, FULL).convert("RGB"), "ios", "icon_1024.png")
for d, m in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
    save(render(BG + FG, int(48 * m), FULL), "android", f"mipmap-{d}", "ic_launcher.png")
    n = int(108 * m)
    save(render(BG, n).convert("RGB"), "android", f"mipmap-{d}", "ic_launcher_background.png")
    save(render(FG, n), "android", f"mipmap-{d}", "ic_launcher_foreground.png")

xml = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
'''
p = os.path.join(OUT, "android", "mipmap-anydpi-v26", "ic_launcher.xml")
os.makedirs(os.path.dirname(p), exist_ok=True)
with open(p, "w") as f:
    f.write(xml)

# 小米系鎖屏封面：同色底、主圖留邊
render(BG + FG, 512).convert("RGB").save(COVER, "PNG", optimize=True)
print("done")
