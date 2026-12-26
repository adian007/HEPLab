"""Draw the HEPLab mark and write every raster and vector copy the apps use.

The mark is a charged track losing energy in a magnetic field: a spiral that
tightens and thins toward its end, starting from the particle.
Run from the repository root:  python tools/build_logo.py
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CANVAS = 1024
INK = "#111620"
TRACK = "#4c8dff"
PARTICLE = "#f5f7fa"
TURNS = 2.35
OUTER_RADIUS = 350
SHRINK = 0.82  # fraction of the radius lost along the track
START_WIDTH, END_WIDTH = 92, 34
PARTICLE_RADIUS = 66


def spiral(steps: int) -> list[tuple[float, float, float]]:
    """Points (x, y, stroke width) from the particle inward, on a 1024 px canvas."""
    out = []
    for index in range(steps + 1):
        t = index / steps
        angle = math.pi * 0.75 + TURNS * 2 * math.pi * t
        radius = OUTER_RADIUS * (1 - SHRINK * t)
        out.append(
            (
                512 + radius * math.cos(angle),
                512 + radius * math.sin(angle),
                START_WIDTH + (END_WIDTH - START_WIDTH) * t,
            )
        )
    return out


def render(size: int, *, rounded: bool = True, scale: float = 1.0) -> Image.Image:
    """Render at four times the target size, then downsample for clean edges."""
    big = max(size * 4, CANVAS)
    unit = big / CANVAS
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    if rounded:
        draw.rounded_rectangle((0, 0, big - 1, big - 1), radius=200 * unit, fill=INK)
    else:
        draw.rectangle((0, 0, big, big), fill=INK)

    def disc(x: float, y: float, radius: float, colour: str) -> None:
        px = (512 + (x - 512) * scale) * unit
        py = (512 + (y - 512) * scale) * unit
        r = radius * scale * unit
        draw.ellipse((px - r, py - r, px + r, py + r), fill=colour)

    points = spiral(max(3000, big * 2))
    for x, y, width in points:
        disc(x, y, width / 2, TRACK)
    disc(points[0][0], points[0][1], PARTICLE_RADIUS, PARTICLE)
    return image.resize((size, size), Image.Resampling.LANCZOS)


def svg() -> str:
    # A tapering stroke has no SVG equivalent, so write its outline as a polygon.
    points = spiral(360)
    left, right = [], []
    for index, (x, y, width) in enumerate(points):
        ax, ay, _ = points[max(index - 1, 0)]
        bx, by, _ = points[min(index + 1, len(points) - 1)]
        length = math.hypot(bx - ax, by - ay)
        nx, ny = -(by - ay) / length * width / 2, (bx - ax) / length * width / 2
        left.append(f"{x + nx:.1f} {y + ny:.1f}")
        right.append(f"{x - nx:.1f} {y - ny:.1f}")
    outline = "M" + " L".join(left + right[::-1]) + " Z"
    (sx, sy, _), (ex, ey, end_width) = points[0], points[-1]
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {CANVAS} {CANVAS}" '
        'role="img" aria-label="HEPLab">\n'
        f'  <rect width="{CANVAS}" height="{CANVAS}" rx="200" fill="{INK}"/>\n'
        f'  <path d="{outline}" fill="{TRACK}"/>\n'
        f'  <circle cx="{ex:.1f}" cy="{ey:.1f}" r="{end_width / 2:.1f}" fill="{TRACK}"/>\n'
        f'  <circle cx="{sx:.1f}" cy="{sy:.1f}" r="{PARTICLE_RADIUS}" fill="{PARTICLE}"/>\n'
        "</svg>\n"
    )


def main() -> None:
    master = render(512)
    master.save(ROOT / "desktop/resources/heplab-logo.png")
    sizes = [16, 24, 32, 48, 64, 128, 256]
    for target in ("desktop/resources/heplab-logo.ico", "web/HEPLab.Web/wwwroot/favicon.ico"):
        frames = [render(n) for n in sizes]
        frames[-1].save(ROOT / target, sizes=[(n, n) for n in sizes], append_images=frames[:-1])
    (ROOT / "docs/assets/heplab-mark.svg").write_text(svg(), encoding="utf-8", newline="\n")

    android = ROOT / "mobile/android/app/src/main/res"
    for density, size in (
        ("mdpi", 48),
        ("hdpi", 72),
        ("xhdpi", 96),
        ("xxhdpi", 144),
        ("xxxhdpi", 192),
    ):
        render(size).save(android / f"mipmap-{density}/ic_launcher.png")

    # iOS applies its own mask and rejects transparency: square, opaque, inset.
    ios = ROOT / "mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset"
    for icon in sorted(ios.glob("*.png")):
        with Image.open(icon) as old:
            size = old.width
        render(size, rounded=False, scale=0.94).convert("RGB").save(icon)


if __name__ == "__main__":
    main()
