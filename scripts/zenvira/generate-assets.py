#!/usr/bin/env python3
"""Generates all Zenvira icons and logos, in place of upstream ones.

PLACEHOLDER ARTWORK: to use the final artwork, change MARK / wordmark() below and run again.
Every image keeps the pixel size of the file it replaces, so no resource references change.

    pip install pillow cairosvg fonttools
    scripts/zenvira/generate-assets.py
"""
import io
from pathlib import Path
import cairosvg
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
MP = ROOT / "apps/multiplatform"
IMAGES = MP / "common/src/commonMain/moko-resources/images"
RES = MP / "android/src/main/res"
XC = ROOT / "apps/ios/Shared/Assets.xcassets"
FONT = MP / "common/src/commonMain/moko-resources/fonts/Inter-Bold.ttf"

TOP, BOTTOM, INK, NIGHT = "#2CC5B0", "#0B7468", "#0F2A2E", "#0B2226"

# Speech bubble with "Z" cut out of it, in 100x100 box
BUBBLE = "M28 8H72A20 20 0 0 1 92 28V60A20 20 0 0 1 72 80H46L26 95V80A18 18 0 0 1 8 62V28A20 20 0 0 1 28 8Z"
Z = "M30 25H70V35.5L46.5 54H70V65H30V54.5L53.5 36H30Z"
MARK = f"{BUBBLE} {Z}"
GRADIENT = f'<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{TOP}"/><stop offset="1" stop-color="{BOTTOM}"/></linearGradient></defs>'


def mark(fill="url(#g)", scale=1.0, cx=50.0, cy=50.0):
    return f'<path fill-rule="evenodd" fill="{fill}" d="{MARK}" transform="translate({cx} {cy}) scale({scale}) translate(-50 -51.5)"/>'


def svg(body, w=100.0, h=100.0, size=120):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size * h / w:g}" viewBox="0 0 {w:g} {h:g}">{GRADIENT}{body}</svg>'


def png(s, w, h):
    return Image.open(io.BytesIO(cairosvg.svg2png(s.encode(), output_width=w, output_height=h))).convert("RGBA")


def wordmark(ink):
    """Mark followed by the product name as outlines, in a box with the same proportions as upstream logo (768x189)"""
    font = TTFont(FONT)
    glyphs, cmap, upm = font.getGlyphSet(), font.getBestCmap(), font["head"].unitsPerEm
    size, x, out = 122, 178.0, []
    for ch in "Zenvira":
        g, k = glyphs[cmap[ord(ch)]], size / upm
        pen = SVGPathPen(glyphs)
        g.draw(TransformPen(pen, (k, 0, 0, -k, x, 139)))
        out.append(pen.getCommands())
        x += g.width * k
    m = mark(scale=1.62, cx=84, cy=94.5)
    return svg(f'{m}<path fill="{ink}" d="{"".join(out)}"/>', 768, 189, 768)


def tile(bg, fill, scale, shape="square"):
    r = {"square": 0, "rounded": 22, "circle": 50}[shape]
    return svg(f'<rect width="100" height="100" rx="{r}" fill="{bg}"/>' + mark(fill, scale))


def replace(path, s, opaque=False):
    im = Image.open(path)
    out = png(s, *im.size)
    # App Store does not accept icons with alpha channel
    (out.convert("RGB") if opaque else out).save(path, optimize=True)


# Line drawings in 100x100 boxes, for the tiles of chat wallpapers
MOTIFS = {
    "cats": [
        '<path d="M20 45V15L38 28H62L80 15V45C80 72 66 84 50 84S20 72 20 45Z"/><path d="M38 48V52M62 48V52M46 62H54L50 66ZM50 66V70M10 56L30 60M90 56L70 60"/>',
        '<ellipse cx="50" cy="64" rx="18" ry="15"/><circle cx="24" cy="46" r="8"/><circle cx="41" cy="30" r="8"/><circle cx="59" cy="30" r="8"/><circle cx="76" cy="46" r="8"/>',
        '<path d="M15 50C30 28 55 28 70 50C55 72 30 72 15 50ZM70 50L88 34V66ZM30 46V48"/>'],
    "flowers": [
        '<circle cx="50" cy="50" r="10"/>' + "".join(f'<ellipse cx="50" cy="25" rx="11" ry="15" transform="rotate({a} 50 50)"/>' for a in range(0, 360, 60)),
        '<path d="M50 90V45M50 70C35 70 28 60 28 52C42 52 50 60 50 70ZM50 62C65 62 72 52 72 44C58 44 50 52 50 62ZM36 15L50 26L64 15V32C64 42 58 46 50 46S36 42 36 32Z"/>',
        '<path d="M20 80C20 40 45 20 80 20C80 55 60 80 20 80ZM20 80L62 38"/>'],
    "hearts": [
        '<path d="M50 84C10 56 14 22 34 20C44 19 50 28 50 34C50 28 56 19 66 20C86 22 90 56 50 84Z"/>',
        '<path d="M50 68C28 52 30 34 41 33C47 33 50 38 50 41C50 38 53 33 59 33C70 34 72 52 50 68Z"/>'],
    "kids": [
        '<ellipse cx="50" cy="36" rx="22" ry="26"/><path d="M46 62H54M50 62C40 74 60 80 50 94"/>',
        '<path d="M50 12L61 38L89 40L67 58L74 86L50 71L26 86L33 58L11 40L39 38Z"/>',
        '<path d="M20 50H80L70 74H30ZM50 50V14L74 44H50"/>',
        '<rect x="18" y="48" width="32" height="32" rx="4"/><rect x="52" y="48" width="32" height="32" rx="4"/><rect x="35" y="14" width="32" height="32" rx="4"/>'],
    "school": [
        '<path d="M22 78L28 56L70 14L86 30L44 72ZM28 56L44 72M62 22L78 38"/>',
        '<path d="M50 26C40 18 24 18 12 22V76C24 72 40 72 50 80C60 72 76 72 88 76V22C76 18 60 18 50 26ZM50 26V80"/>',
        '<path d="M14 80V20L80 80ZM28 66V50L46 66Z"/>',
        '<ellipse cx="50" cy="50" rx="38" ry="14"/><ellipse cx="50" cy="50" rx="38" ry="14" transform="rotate(60 50 50)"/><ellipse cx="50" cy="50" rx="38" ry="14" transform="rotate(120 50 50)"/>'],
    "travel": [
        '<path d="M50 10C56 10 57 20 57 38L88 58V66L57 56V74L66 82V88L50 84L34 88V82L43 74V56L12 66V58L43 38C43 20 44 10 50 10Z"/>',
        '<path d="M8 80L38 26L54 56L64 42L92 80ZM28 44L38 50L46 42"/>',
        '<path d="M50 28V86M34 42H66M14 58C16 78 34 86 50 86S84 78 86 58"/><circle cx="50" cy="20" r="8"/>',
        '<rect x="16" y="32" width="68" height="50" rx="8"/><path d="M36 32V20H64V32M16 54H84"/>'],
}


def wallpaper(name, w, h):
    """Tile of a chat wallpaper: only its alpha channel is used, the apps add the colors"""
    motifs, cols, rows = MOTIFS[name], 4, 4
    cw, ch = w / cols, h / rows
    body = ""
    for r in range(rows):
        for c in range(cols):
            k = 0.62 * min(cw, ch) / 100 * (1 if (r + c) % 2 else 0.8)
            angle = ((r * 7 + c * 5) % 5 - 2) * 12
            body += f'<g transform="translate({(c + 0.5) * cw} {(r + 0.5) * ch}) rotate({angle}) scale({k}) translate(-50 -50)" stroke-width="{2.6 / k:.2f}">{motifs[(r * 2 + c) % len(motifs)]}</g>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}"><g fill="none" stroke="#000" stroke-linecap="round" stroke-linejoin="round">{body}</g></svg>'


def badge(top, bottom, glyph):
    """Badges of SimpleX network that contacts may have; Zenvira does not sell them"""
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="300" height="399" viewBox="0 0 300 399"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1">'
            f'<stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient></defs>'
            f'<path fill="url(#g)" d="M150 0L300 60V210C300 300 235 365 150 399C65 365 0 300 0 210V60Z"/><path fill="#FFFFFF" d="{glyph}"/></svg>')


BADGES = {
    "supporter": badge("#5FD0F5", "#2F6FE0", "M150 300C40 222 62 118 112 118C134 118 150 134 150 154C150 134 166 118 188 118C238 118 260 222 150 300Z"),
    "legend": badge("#F9C74F", "#E07A1F", "M150 95L178 160L249 166L195 212L212 281L150 244L88 281L105 212L51 166L122 160Z"),
    "investor": badge("#9B8CF2", "#5B3FC4", "M75 285V215H115V285ZM130 285V165H170V285ZM185 285V110H225V285Z"),
}

# Default pictures of profiles, in 100x100 box with a round background that the apps color
AVATARS = {
    "agent": "M50 0A50 50 0 1 0 50 100A50 50 0 1 0 50 0ZM50 18L58 42L82 50L58 58L50 82L42 58L18 50L42 42Z",
    "bot": "M50 0A50 50 0 1 0 50 100A50 50 0 1 0 50 0ZM47 20H53V32H70A8 8 0 0 1 78 40V68A8 8 0 0 1 70 76H30A8 8 0 0 1 22 68V40A8 8 0 0 1 30 32H47ZM34 46V56H42V46ZM58 46V56H66V46Z",
    "business": "M50 0A50 50 0 1 0 50 100A50 50 0 1 0 50 0ZM38 24H62A4 4 0 0 1 66 28V34H76A4 4 0 0 1 80 38V70A4 4 0 0 1 76 74H24A4 4 0 0 1 20 70V38A4 4 0 0 1 24 34H34V28A4 4 0 0 1 38 24ZM41 31V34H59V31Z",
    "channel": "M50 0A50 50 0 1 0 50 100A50 50 0 1 0 50 0ZM22 42H38L68 24V76L38 58H36V74H28V58H22ZM74 40C80 44 80 56 74 60Z",
    "folder": "M50 0A50 50 0 1 0 50 100A50 50 0 1 0 50 0ZM22 30H44L50 36H78V72H22Z",
}


def main():
    light, dark = "#FFFFFF", NIGHT
    plain = svg(mark(scale=0.98))
    # adaptive icon foregrounds: only the inner 66/108 is never cropped
    foreground, foreground_dark = svg(mark(scale=0.5)), svg(mark(TOP, scale=0.5))

    # Android
    for d in RES.glob("mipmap-*dpi"):
        for name, bg, fill in (("icon", light, "url(#g)"), ("icon_dark_blue", dark, TOP)):
            replace(d / f"{name}.png", tile(bg, fill, 0.68, "rounded"))
            replace(d / f"{name}_round.png", tile(bg, fill, 0.6, "circle"))
        replace(d / "icon_foreground.png", foreground)
        replace(d / "icon_dark_blue_foreground.png", foreground_dark)
    for d in RES.glob("drawable-*dpi"):
        for name in ("ntf_icon.png", "ntf_service_icon.png"):
            replace(d / name, svg(mark("#FFFFFF", scale=0.98)))
    replace(RES / "drawable-hdpi/icon.png", plain)
    replace(MP / "common/src/androidMain/res/drawable/icon_foreground_android_common.png", foreground)
    (RES / "drawable-v24/ic_launcher_foreground.xml").write_text(
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n  android:width="108dp"\n  android:height="108dp"\n'
        '  android:viewportWidth="200"\n  android:viewportHeight="200">\n  <group android:translateX="50" android:translateY="48.5">\n'
        f'    <path\n      android:fillColor="{BOTTOM}"\n      android:fillType="evenOdd"\n      android:pathData="{MARK}" />\n  </group>\n</vector>\n')

    # shared
    for name, ink in (("logo", INK), ("logo_light", "#FFFFFF")):
        for f in (IMAGES / f"{name}@4x.png", RES / f"drawable/{name}.png"):
            replace(f, wordmark(ink))
    for f in IMAGES.glob("decentralized*.png"):
        replace(f, plain)
    for f in IMAGES.glob("vertical_logo@*.png"):
        replace(f, plain)
    replace(IMAGES / "ic_simplex_light@4x.png", tile(light, "url(#g)", 0.68))
    replace(IMAGES / "ic_simplex_dark@4x.png", tile(dark, TOP, 0.68))
    replace(IMAGES / "icon_foreground_common@4x.png", foreground)
    dot = '<circle cx="82" cy="82" r="18" fill="#F04438"/>'
    (IMAGES / "ic_simplex.svg").write_text(plain)
    (IMAGES / "ic_simplex_tray_light.svg").write_text(svg(mark(TOP, 0.98)))
    (IMAGES / "ic_simplex_tray_dot.svg").write_text(svg(mark(scale=0.98) + dot))
    (IMAGES / "ic_simplex_tray_dot_light.svg").write_text(svg(mark(TOP, 0.98) + dot))

    for name in MOTIFS:
        for f in (*IMAGES.glob(f"wallpaper_{name}@*.png"), *(XC / f"wallpaper_{name}.imageset").glob("*.png")):
            replace(f, wallpaper(name, *Image.open(IMAGES / f"wallpaper_{name}@4x.png").size))
    for name, s in BADGES.items():
        (IMAGES / f"badge_{name}.svg").write_text(s)
        for f in (XC / f"badge-{name}.imageset").glob("*.svg"):
            f.write_text(s)
    for name, d in AVATARS.items():
        (IMAGES / f"ic_avatar_{name}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 100 100"><path fill-rule="evenodd" d="{d}"/></svg>\n')
    agent = ROOT / "apps/ios/Shared/SharedAssets.xcassets/agent.imageset/agent.svg"
    agent.write_text((IMAGES / "ic_avatar_agent.svg").read_text())
    replace(MP / "android/src/main/icon-playstore.png", tile(light, "url(#g)", 0.68), opaque=True)
    replace(MP / "android/src/main/icon_dark_blue-playstore.png", tile(dark, TOP, 0.68), opaque=True)
    replace(ROOT / "fastlane/metadata/android/en-US/images/icon.png", tile(light, "url(#g)", 0.68), opaque=True)
    replace(ROOT / "tests/fixtures/logo-large-rgba.png", wordmark(INK))
    # tests check the size of this file, so it is padded with a JPEG comment
    jpg = io.BytesIO()
    Image.open(ROOT / "tests/fixtures/logo-large-rgba.png").convert("RGB").resize((200, 200)).save(jpg, "JPEG", quality=85)
    jpg = jpg.getvalue()
    pad = 32080 - len(jpg) - 4
    (ROOT / "tests/fixtures/logo.jpg").write_bytes(jpg[:2] + b"\xff\xfe" + (pad + 2).to_bytes(2, "big") + bytes(pad) + jpg[2:])

    # Desktop packages
    dist = MP / "desktop/src/jvmMain/resources/distribute"
    app = png(tile(light, "url(#g)", 0.68, "rounded"), 1024, 1024)
    app.resize((512, 512), Image.LANCZOS).save(dist / "zenvira.png", optimize=True)
    app.save(dist / "zenvira.ico", sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
    app.save(dist / "zenvira.icns")

    # iOS
    for f in (XC / "AppIcon.appiconset").glob("*.png"):
        replace(f, tile(light, "url(#g)", 0.68), opaque=True)
    for f in (XC / "DarkAppIcon.appiconset").glob("*.png"):
        replace(f, tile(dark, TOP, 0.68), opaque=True)
    for name, s in (
        ("icon-light", tile(light, "url(#g)", 0.68)), ("icon-dark", tile(dark, TOP, 0.68)), ("icon-transparent", plain),
        ("decentralized", plain), ("decentralized-light", plain), ("vertical_logo", plain),
        ("logo", wordmark(INK)), ("logo-light", wordmark("#FFFFFF"))):
        for f in (XC / f"{name}.imageset").glob("*.png"):
            replace(f, s)


if __name__ == "__main__":
    main()
