"""Quita el canal de transparencia de los íconos de iPhone.

La App Store rechaza íconos con canal alfa, aunque sean opacos. Lo usa
`npm run app:icons` después de tools/app-icons.cjs.
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
FILES = list((ROOT / "apps/mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset").glob("*.png"))
FILES += [ROOT / "docs/marca/icono-1024.png", ROOT / "docs/marca/icono-512.png"]

for path in FILES:
    image = Image.open(path)
    if image.mode != "RGB":
        image.convert("RGB").save(path, optimize=True)
print(f"{len(FILES)} íconos sin canal alfa")
