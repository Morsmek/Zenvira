#!/usr/bin/env python3
"""Generates all 4D2D icons and logos, in place of upstream ones.

logo.png in this directory is the original artwork. The light logo is this image; everything else is drawn from the
outlines below, which follow it, as icons need other proportions, sizes and colors.
Every image keeps the pixel size of the file it replaces, so no resource references change.

    pip install pillow cairosvg
    scripts/4d2d/generate-assets.py
"""
import io
from pathlib import Path
import cairosvg
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
MP = ROOT / "apps/multiplatform"
IMAGES = MP / "common/src/commonMain/moko-resources/images"
RES = MP / "android/src/main/res"
XC = ROOT / "apps/ios/Shared/Assets.xcassets"
LOGO = Path(__file__).resolve().with_name("logo.png")

# (top, bottom) of the vertical gradients of letters D and of digits
NAVY, SILVER = ("#34405F", "#1C2446"), ("#A0A0A3", "#BBBAB6")
# navy cannot be seen on dark backgrounds
BLUE, BRIGHT = ("#A9B8EE", "#7488CF"), ("#F0F1F4", "#BFC2CA")
WHITE = ("#FFFFFF", "#FFFFFF")
NIGHT = "#141A33"
LIGHT_MODE, DARK_MODE = (NAVY, SILVER), (BLUE, BRIGHT)

# Outlines in coordinates of logo.png. All letters are between BASE_TOP and BASE_BOTTOM, the second D is the first one moved by D2
BASE_TOP, BASE_BOTTOM, D2 = 76, 402, 622
FOUR = "M313 76H378V277H414V339H378V402H311V339H124V277ZM311 172L208 277H311Z"
D = "M440 76H603A162 163 0 0 1 603 402H440ZM503 139V297L458 379L541 339H603A101 100 0 0 0 603 139Z"
TWO = (
    "M897 75.5C888.8 75.8 880.7 76.8 870.3 78.7C863.8 79.7 856.5 81.8 851 84.2C849.5 84.8 847.7 85.7 846.7 86C839 88.8 827.7 95.2 821.7 100C820.8 100.7 "
    "819.2 102 818 103C815.2 105.3 808.8 111.5 805.8 115C804.7 116.5 803 118.3 802.2 119.2C795.2 127.2 789.5 137 785.7 148.5C783.2 155.7 781.5 161.7 780.7 "
    "166.3C780.5 167.2 780.2 168.3 780 169C777.5 179.2 778 183.5 781.7 184.5C784.2 185.2 790.8 185.7 812.2 186.2C815.7 186.3 819.2 186.3 820 186.3C823.8 "
    "186.7 841 186.5 842 186.3C845 185.5 846.7 183.3 848.3 178.2C848.7 177.3 849.2 175.7 849.7 174.7C850.2 173.5 851 171.5 851.3 170.2C851.8 168.7 852.7 "
    "166.8 853 166C853.5 165.2 854 163.7 854.5 162.8C856.5 158 861.2 153 869.8 146.5C875 142.7 881.7 140.3 893 138.2L895.7 137.7L903.5 137.8C938.3 137.8 "
    "958.2 157.3 953.2 186.5C951 199.2 942.3 211.3 924 227.3C922.8 228.5 920.8 230.2 919.8 231.2C914.3 236 908 241.3 900.2 248C898.3 249.5 895.7 251.8 "
    "894.2 253C891.8 255 885.8 260 880 264.8C878.8 265.7 877.3 267 876.7 267.5C876 268 874.8 269 874.3 269.5C873.7 270 871.3 272 869.3 273.7C867.2 275.3 "
    "864.5 277.5 863.5 278.5C862.3 279.3 860.5 280.8 859.3 281.8C858 282.7 856 284.2 854.8 285.3C853.5 286.3 851.7 287.7 850.7 288.5C843.5 294 840.3 296.7 "
    "836.5 299.8C834.8 301.3 832.5 303.2 831.5 303.8C830.5 304.7 829 306 828.2 306.5C827.3 307.2 825.7 308.7 824.3 309.7C823 310.8 821.2 312.3 820.2 "
    "313.2C819 314.2 817.3 315.5 816.3 316.3C815.2 317.2 812.8 319.2 811 320.7C809.2 322 807 323.7 806.3 324.3C804.8 325.3 800.2 329 797.7 331C796.8 331.7 "
    "795.2 333 793.8 334C787.5 338.8 782.8 343.3 781.7 345.8C780.5 348.7 780.2 354.5 780 373.8C779.8 401.3 779.8 401.2 786.5 402C789.8 402.5 1012.3 402.7 "
    "1020.3 402.2C1029.2 401.7 1029.8 400.8 1029 390.3C1028.8 387 1028.8 378.2 1029.2 374.8C1029.3 373.2 1029.3 372.2 1029.2 370.2C1028.8 365.5 1028.8 "
    "364.2 1029 361.8C1029.3 359.2 1029.3 355.8 1029.2 353.2C1029 352 1028.8 349.8 1028.8 348.5C1028.8 341.7 1027.8 340 1023 339.3C1022 339.2 1006.2 339.2 "
    "962.8 339C892.2 339 896.7 339.2 896.7 336.8C896.7 335.7 902.3 330.2 908.3 325.8C911.3 323.3 913.8 321.5 916.8 318.7C918.2 317.5 920.5 315.5 922 "
    "314.3C923.3 313.2 925.3 311.7 926.2 311C926.8 310.3 928.7 308.8 930 307.7C931.3 306.7 933.3 304.8 934.5 303.8C936.5 301.8 940.5 298.5 944.7 "
    "295.2C946.8 293.5 954.5 286.8 960.3 281.5C961.7 280.3 964.5 277.7 966.8 275.7C991.7 253.2 1006.2 236 1012.7 221.2C1013 220.3 1013.8 218.5 1014.5 "
    "217C1017.8 209.8 1020.2 201.3 1021.5 190.3C1021.7 188.8 1022 186.8 1022.2 185.8C1022.5 183.2 1022.5 170 1022.2 167.7C1022 166.8 1021.7 165.3 1021.5 "
    "164.2C1018.5 139.2 1010.3 122.7 992.7 105.8C983.7 97.3 973.8 90.8 961 85.2C954.5 82.3 946 79.8 938.8 78.5C937 78.3 934.3 77.8 933 77.7C924 76 906.8 75 "
    "897 75.5Z "
)


def circle(x, r, y=239):
    return f"M{x - r} {y}A{r} {r} 0 1 1 {x + r} {y}A{r} {r} 0 1 1 {x - r} {y}Z"


DOTS4 = "".join(circle(x, 16.5) for x in (531, 577, 622, 667.5))
DOTS2 = "".join(circle(x - D2, 25.5) for x in (1186, 1260))


def letters(colors, parts):
    """parts: (outline, whether it has the color of digits, dx, dy)"""
    def path(outline, digit, dx, dy):
        top, bottom = colors[1 if digit else 0]
        fill = top if top == bottom else f"url(#{'s' if digit else 'n'})"
        return f'<path fill-rule="evenodd" fill="{fill}" d="{outline}" transform="translate({dx} {dy})"/>'
    return "".join(path(*p) for p in parts)


def fit(body, box, scale, w=100.0, h=100.0):
    """box: x, y, width and height of the drawing, it is centered, and takes scale of the height or of the width"""
    x, y, bw, bh = box
    k = scale * min(w / bw, h / bh)
    return f'<g transform="translate({w / 2:g} {h / 2:g}) scale({k:.5f}) translate({-x - bw / 2:g} {-y - bh / 2:g})">{body}</g>'


def mark(colors=LIGHT_MODE, scale=0.94):
    """Letter D with the speech bubble, for the smallest icons"""
    return fit(letters(colors, [(D, False, 0, 0), (DOTS2, True, 0, 0)]), (440, 76, 325, 326), scale)


def stacked(colors=LIGHT_MODE, scale=0.6):
    """4D above 2D, for square icons"""
    row = BASE_BOTTOM - BASE_TOP + 40
    parts = [(FOUR, True, 0, 0), (D, False, 0, 0), (DOTS4, True, 0, 0), (TWO, True, 4 - D2, row), (D, False, 0, row), (DOTS2, True, 0, row)]
    return fit(letters(colors, parts), (124, BASE_TOP, 641, 2 * row - 40), scale)


def svg(body, colors=LIGHT_MODE, w=100.0, h=100.0, size=120):
    defs = "".join(
        f'<linearGradient id="{i}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>'
        for i, (top, bottom) in zip("ns", colors) if f"url(#{i})" in body)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size * h / w:g}" viewBox="0 0 {w:g} {h:g}">{f"<defs>{defs}</defs>" if defs else ""}{body}</svg>'


def png(s, w, h):
    return Image.open(io.BytesIO(cairosvg.svg2png(s.encode(), output_width=w, output_height=h))).convert("RGBA")


def wordmark(colors):
    """The logo without its shadow, in a box with the same proportions as upstream logo (768x189)"""
    parts = [(FOUR, True, 0, 0), (D, False, 0, 0), (DOTS4, True, 0, 0), (TWO, True, 0, 0), (D, False, D2, 0), (DOTS2, True, D2, 0)]
    return svg(fit(letters(colors, parts), (124, 76, 1264, 326), 0.89, 768, 189), colors, 768, 189, 768)


def original(path):
    """The logo as it was supplied"""
    w, h = Image.open(path).size
    logo = Image.open(LOGO).convert("RGBA")
    logo = logo.crop(logo.getbbox())
    k = min(w / logo.width, h / logo.height)
    logo = logo.resize((round(logo.width * k), round(logo.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", (w, h))
    out.paste(logo, ((w - logo.width) // 2, (h - logo.height) // 2))
    out.save(path, optimize=True)


def tile(bg, colors, scale, shape="square"):
    r = {"square": 0, "rounded": 22, "circle": 50}[shape]
    return svg(f'<rect width="100" height="100" rx="{r}" fill="{bg}"/>' + stacked(colors, scale), colors)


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
    """Badges of SimpleX network that contacts may have; 4D2D does not sell them"""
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
    plain = svg(mark())
    plain_dark = svg(mark(DARK_MODE), DARK_MODE)
    silhouette = svg(mark((WHITE, WHITE)))
    # adaptive icon foregrounds: only the inner circle, 66/108 wide, is never cropped
    foreground, foreground_dark = svg(stacked(scale=0.46)), svg(stacked(DARK_MODE, 0.46), DARK_MODE)

    # Android
    for d in RES.glob("mipmap-*dpi"):
        for name, bg, colors in (("icon", light, LIGHT_MODE), ("icon_dark_blue", dark, DARK_MODE)):
            replace(d / f"{name}.png", tile(bg, colors, 0.68, "rounded"))
            replace(d / f"{name}_round.png", tile(bg, colors, 0.6, "circle"))
        replace(d / "icon_foreground.png", foreground)
        replace(d / "icon_dark_blue_foreground.png", foreground_dark)
    for d in RES.glob("drawable-*dpi"):
        for name in ("ntf_icon.png", "ntf_service_icon.png"):
            replace(d / name, silhouette)
    replace(RES / "drawable-hdpi/icon.png", svg(stacked(scale=0.94)))
    replace(MP / "common/src/androidMain/res/drawable/icon_foreground_android_common.png", foreground)
    (RES / "drawable-v24/ic_launcher_foreground.xml").write_text(
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n  android:width="108dp"\n  android:height="108dp"\n'
        '  android:viewportWidth="750"\n  android:viewportHeight="750">\n  <group android:translateX="-227.5" android:translateY="136">\n'
        f'    <path\n      android:fillColor="{NAVY[1]}"\n      android:fillType="evenOdd"\n      android:pathData="{D}{DOTS2}" />\n  </group>\n</vector>\n')

    # shared
    for f in (IMAGES / "logo@4x.png", RES / "drawable/logo.png"):
        original(f)
    for f in (IMAGES / "logo_light@4x.png", RES / "drawable/logo_light.png"):
        replace(f, wordmark(DARK_MODE))
    for f in IMAGES.glob("decentralized@*.png"):
        replace(f, plain)
    for f in IMAGES.glob("decentralized_light@*.png"):
        replace(f, plain_dark)
    for f in IMAGES.glob("vertical_logo@*.png"):
        replace(f, plain)
    replace(IMAGES / "ic_simplex_light@4x.png", tile(light, LIGHT_MODE, 0.68))
    replace(IMAGES / "ic_simplex_dark@4x.png", tile(dark, DARK_MODE, 0.68))
    replace(IMAGES / "icon_foreground_common@4x.png", foreground)
    dot = '<circle cx="82" cy="82" r="18" fill="#F04438"/>'
    (IMAGES / "ic_simplex.svg").write_text(plain)
    (IMAGES / "ic_simplex_tray_light.svg").write_text(plain_dark)
    (IMAGES / "ic_simplex_tray_dot.svg").write_text(svg(mark() + dot))
    (IMAGES / "ic_simplex_tray_dot_light.svg").write_text(svg(mark(DARK_MODE) + dot, DARK_MODE))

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
    replace(MP / "android/src/main/icon-playstore.png", tile(light, LIGHT_MODE, 0.68), opaque=True)
    replace(MP / "android/src/main/icon_dark_blue-playstore.png", tile(dark, DARK_MODE, 0.68), opaque=True)
    replace(ROOT / "fastlane/metadata/android/en-US/images/icon.png", tile(light, LIGHT_MODE, 0.68), opaque=True)
    original(ROOT / "tests/fixtures/logo-large-rgba.png")
    # tests check the size of this file, so it is padded with a JPEG comment
    jpg = io.BytesIO()
    Image.open(ROOT / "tests/fixtures/logo-large-rgba.png").convert("RGB").resize((200, 200)).save(jpg, "JPEG", quality=85)
    jpg = jpg.getvalue()
    pad = 32080 - len(jpg) - 4
    (ROOT / "tests/fixtures/logo.jpg").write_bytes(jpg[:2] + b"\xff\xfe" + (pad + 2).to_bytes(2, "big") + bytes(pad) + jpg[2:])

    # Desktop packages
    dist = MP / "desktop/src/jvmMain/resources/distribute"
    app = png(tile(light, LIGHT_MODE, 0.68, "rounded"), 1024, 1024)
    app.resize((512, 512), Image.LANCZOS).save(dist / "4d2d.png", optimize=True)
    app.save(dist / "4d2d.ico", sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
    app.save(dist / "4d2d.icns")

    # iOS
    for f in (XC / "AppIcon.appiconset").glob("*.png"):
        replace(f, tile(light, LIGHT_MODE, 0.68), opaque=True)
    for f in (XC / "DarkAppIcon.appiconset").glob("*.png"):
        replace(f, tile(dark, DARK_MODE, 0.68), opaque=True)
    for name, s in (
        ("icon-light", tile(light, LIGHT_MODE, 0.68)), ("icon-dark", tile(dark, DARK_MODE, 0.68)), ("icon-transparent", plain),
        ("decentralized", plain), ("decentralized-light", plain_dark), ("vertical_logo", plain),
        ("logo-light", wordmark(DARK_MODE))):
        for f in (XC / f"{name}.imageset").glob("*.png"):
            replace(f, s)
    for f in (XC / "logo.imageset").glob("*.png"):
        original(f)


if __name__ == "__main__":
    main()
