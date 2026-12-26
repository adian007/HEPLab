"""Draw the HEPLab mark and write every raster and vector copy the apps use.

The mark is two tracks of opposite charge bending away from one vertex. Read
together they make an H. Run from the repository root:  python tools/build_logo.py
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CANVAS = 1024
INK = "#111620"
NEGATIVE = "#4c8dff"
POSITIVE = "#ff5c62"
VERTEX = "#f5f7fa"
STROKE = 104
# Quadratic Bezier control points of the two tracks, on a 1024 px canvas.
LEFT = ((300, 212), (548, 512), (300, 812))
RIGHT = ((724, 212), (476, 512), (724, 812))
BAR = ((424, 512), (600, 512))
DOT_RADIUS = 78


def bezier(points: tuple[tuple[int, int], ...], steps: int = 600) -> list[tuple[float, float]]:
    (ax, ay), (bx, by), (cx, cy) = points
    out = []
    for index in range(steps + 1):
        t = index / steps
        u = 1 - t
        out.append(
            (u * u * ax + 2 * u * t * bx + t * t * cx, u * u * ay + 2 * u * t * by + t * t * cy)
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

    def place(x: float, y: float) -> tuple[float, float]:
        return ((512 + (x - 512) * scale) * unit, (512 + (y - 512) * scale) * unit)

    def disc(x: float, y: float, radius: float, colour: str) -> None:
        px, py = place(x, y)
        r = radius * scale * unit
        draw.ellipse((px - r, py - r, px + r, py + r), fill=colour)

    draw.line([place(*BAR[0]), place(*BAR[1])], fill=VERTEX, width=round(58 * scale * unit))
    for points, colour in ((LEFT, NEGATIVE), (RIGHT, POSITIVE)):
        for x, y in bezier(points):
            disc(x, y, STROKE / 2, colour)
    disc(512, 512, DOT_RADIUS, INK)
    disc(512, 512, DOT_RADIUS - 24, VERTEX)
    return image.resize((size, size), Image.Resampling.LANCZOS)


def svg() -> str:
    def path(points: tuple[tuple[int, int], ...]) -> str:
        a, b, c = points
        return f"M{a[0]} {a[1]} Q{b[0]} {b[1]} {c[0]} {c[1]}"

    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {CANVAS} {CANVAS}" '
        'role="img" aria-label="HEPLab">\n'
        f'  <rect width="{CANVAS}" height="{CANVAS}" rx="200" fill="{INK}"/>\n'
        f'  <path d="M{BAR[0][0]} 512 H{BAR[1][0]}" stroke="{VERTEX}" stroke-width="58"/>\n'
        f'  <g fill="none" stroke-width="{STROKE}" stroke-linecap="round">\n'
        f'    <path d="{path(LEFT)}" stroke="{NEGATIVE}"/>\n'
        f'    <path d="{path(RIGHT)}" stroke="{POSITIVE}"/>\n'
        "  </g>\n"
        f'  <circle cx="512" cy="512" r="{DOT_RADIUS}" fill="{INK}"/>\n'
        f'  <circle cx="512" cy="512" r="{DOT_RADIUS - 24}" fill="{VERTEX}"/>\n'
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
