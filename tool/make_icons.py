"""Resizes tool/icon/*.png into every Android, iOS and web icon slot.

Run from the project root after changing the artwork: python3 tool/make_icons.py
"""
from pathlib import Path
from PIL import Image

full = Image.open("tool/icon/icon.png").convert("RGB")
fore = Image.open("tool/icon/icon_foreground.png").convert("RGBA")
res = Path("android/app/src/main/res")

for name, scale in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
    d = res / f"mipmap-{name}"
    full.resize((int(48 * scale),) * 2, Image.LANCZOS).save(d / "ic_launcher.png")
    fore.resize((int(108 * scale),) * 2, Image.LANCZOS).save(d / "ic_launcher_foreground.png")

slots = [*Path("ios/Runner/Assets.xcassets/AppIcon.appiconset").glob("*.png"),
         *Path("web/icons").glob("*.png"), Path("web/favicon.png")]
for f in slots:
    size = Image.open(f).size
    full.resize(size, Image.LANCZOS).save(f)

for f, n in {"LaunchImage": 1, "LaunchImage@2x": 2, "LaunchImage@3x": 3}.items():
    fore.resize((160 * n,) * 2, Image.LANCZOS).save(
        f"ios/Runner/Assets.xcassets/LaunchImage.imageset/{f}.png")
