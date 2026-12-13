"""Builds the status-bar icon, ic_stat_islami, from the launcher's mosque.

Android draws a notification's small icon from its alpha channel alone, in
white (or the accent colour), so the icon is the mosque's silhouette: white
on transparent. The source is assets/icon/ic_launcher_foreground.png; its
alpha already is that silhouette, apart from a faint soft edge, which is cut.

Writes android/app/src/main/res/drawable-<density>/ic_stat_islami.png at the
five densities (24 dp: 24, 36, 48, 72 and 96 px), the shape filling 22 of
the 24 dp as Android's icon grid asks. Deterministic: run it again and the
files come out byte for byte the same.

    python tool/notification_icon/make_notification_icon.py
    python tool/notification_icon/make_notification_icon.py --check

--check writes nothing: it fails unless every file on disk is exactly what
this script makes, and is white on transparent (what the tests run).
"""
import io
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'assets' / 'icon' / 'ic_launcher_foreground.png'
RES = ROOT / 'android' / 'app' / 'src' / 'main' / 'res'
NAME = 'ic_stat_islami.png'
DENSITIES = {'mdpi': 24, 'hdpi': 36, 'xhdpi': 48, 'xxhdpi': 72, 'xxxhdpi': 96}

# Alpha below LOW is the soft glow around the artwork: dropped. Between LOW
# and HIGH it is the antialiased edge: stretched to the full range.
LOW, HIGH = 40, 215


def silhouette() -> Image.Image:
    alpha = Image.open(SOURCE).convert('RGBA').getchannel('A')
    alpha = alpha.point(
        lambda a: 0 if a <= LOW else 255 if a >= HIGH
        else round((a - LOW) * 255 / (HIGH - LOW)))
    alpha = alpha.crop(alpha.getbbox())
    # Square, centred.
    side = max(alpha.size)
    square = Image.new('L', (side, side), 0)
    square.paste(alpha, ((side - alpha.width) // 2, (side - alpha.height) // 2))
    return square


def icons() -> dict[str, bytes]:
    shape = silhouette()
    files = {}
    for density, px in DENSITIES.items():
        inner = round(px * 22 / 24)
        alpha = shape.resize((inner, inner), Image.LANCZOS)
        canvas = Image.new('L', (px, px), 0)
        offset = (px - inner) // 2
        canvas.paste(alpha, (offset, offset))
        icon = Image.new('RGBA', (px, px), (255, 255, 255, 0))
        icon.putalpha(canvas)
        buffer = io.BytesIO()
        icon.save(buffer, format='PNG', optimize=True)
        files[density] = buffer.getvalue()
    return files


def check(files: dict[str, bytes]) -> list[str]:
    problems = []
    for density, data in files.items():
        out = RES / f'drawable-{density}' / NAME
        if not out.exists() or out.read_bytes() != data:
            problems.append(f'{out.relative_to(ROOT)}: not what this script makes')
            continue
        icon = Image.open(out).convert('RGBA')
        px = DENSITIES[density]
        if icon.size != (px, px):
            problems.append(f'{out.name} {density}: {icon.size}, want {px}x{px}')
        raw = icon.tobytes()
        pixels = [tuple(raw[i:i + 4]) for i in range(0, len(raw), 4)]
        if any(a and (r, g, b) != (255, 255, 255) for r, g, b, a in pixels):
            problems.append(f'{density}: a pixel that is not white')
        opaque = sum(1 for *_, a in pixels if a > 127) / len(pixels)
        if not 0.25 < opaque < 0.75:
            problems.append(f'{density}: {opaque:.0%} opaque, not a silhouette')
        if any(icon.getpixel(c)[3] for c in
               [(0, 0), (px - 1, 0), (0, px - 1), (px - 1, px - 1)]):
            problems.append(f'{density}: corners are not transparent')
    return problems


def main() -> None:
    files = icons()
    if '--check' in sys.argv:
        problems = check(files)
        for problem in problems:
            print('FAIL', problem)
        if problems:
            sys.exit(1)
        print(f'OK: ic_stat_islami at {len(files)} densities, white on transparent')
        return
    for density, data in files.items():
        out = RES / f'drawable-{density}' / NAME
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(data)
        print(f'{out.relative_to(ROOT)}  {DENSITIES[density]}px')


if __name__ == '__main__':
    main()
