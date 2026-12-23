#!/usr/bin/env python3
"""Generates the pages, logos and fonts in public/, which Vercel serves as they are (see vercel.json in the root).

Run it after a change of PRIVACY.md, of the logo or of the templates:

    pip install markdown pillow cairosvg fonttools brotli
    4d2d/website/build.py
"""
import importlib.util
import sys
import re
from pathlib import Path
import markdown
from fontTools import subset

SITE = Path(__file__).resolve().parent
PUBLIC, ROOT = SITE / "public", SITE.parents[1]
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("assets", ROOT / "scripts/4d2d/generate-assets.py")
A = importlib.util.module_from_spec(spec)
spec.loader.exec_module(A)


def bubble(ident, colors, dots, transform, dot_fill):
    top, bottom = colors
    circles = "".join(f'<circle class="d" cx="{x}" cy="239" r="{r}" fill="{dot_fill}"/>' for x, r in dots)
    return (f'<defs><linearGradient id="{ident}" x1="0" y1="0" x2="0" y2="1"><stop stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient></defs>'
            f'<g transform="{transform}"><path fill="url(#{ident})" fill-rule="evenodd" d="{A.D}"/>{circles}</g>')


FOUR_DOTS = [(531, 16.5), (577, 16.5), (622, 16.5), (667.5, 16.5)]
TWO_DOTS = [(1186 - A.D2, 25.5), (1260 - A.D2, 25.5)]
HERO = ('<svg viewBox="0 0 600 600" role="img" aria-label="The two letters D of the logo, drawn as speech bubbles">'
        + bubble("b1", A.BLUE, FOUR_DOTS, "translate(-528 -84) scale(1.2)", "#fff")
        + bubble("b2", A.BRIGHT, TWO_DOTS, "translate(-190 208) scale(.97)", "#a9b8ee") + "</svg>")


def step(body):
    return f'<svg viewBox="0 0 96 96" aria-hidden="true" fill="none" stroke="#2f3e70" stroke-width="6" stroke-linecap="round" stroke-linejoin="round">{body}</svg>'


STEPS = {
    "step1": step('<circle cx="48" cy="32" r="18"/><path d="M12 86C14 64 30 58 48 58S82 64 84 86Z"/>'),
    "step2": step('<rect x="10" y="10" width="30" height="30" rx="4"/><rect x="56" y="10" width="30" height="30" rx="4"/><rect x="10" y="56" width="30" height="30" rx="4"/><path d="M57 57H66M84 57V68M57 72V85H68M80 85H85"/>'),
    "step3": ('<svg viewBox="440 76 325 326" aria-hidden="true">'
              f'<path fill="#2f3e70" fill-rule="evenodd" d="{A.D}"/><path fill="#a0a0a3" d="{A.DOTS2}"/></svg>'),
}


def page(name, **values):
    s = (SITE / f"{name}.template.html").read_text()
    for k, v in values.items():
        s = s.replace("{{" + k + "}}", v)
    assert "{{" not in s
    (PUBLIC / f"{name}.html").write_text(s)


page("index", hero=HERO, **STEPS)
policy = re.sub(r"^---\n.*?\n---\n", "", (ROOT / "PRIVACY.md").read_text(), flags=re.S)
policy = policy.replace("](./LICENSE)", "](https://www.gnu.org/licenses/agpl-3.0.html)")
page("privacy", content=markdown.markdown(policy))
(PUBLIC / "logo-dark.svg").write_text(A.wordmark(A.DARK_MODE))
A.png(A.tile("#FFFFFF", A.LIGHT_MODE, 0.68, "rounded"), 192, 192).save(PUBLIC / "icon.png", optimize=True)
for name, weight in (("Regular", 400), ("Bold", 700)):
    subset.main([str(ROOT / f"apps/multiplatform/common/src/commonMain/moko-resources/fonts/Inter-{name}.ttf"), "--unicodes=U+20-17F,U+2010-2026",
                 "--layout-features=kern,liga", "--flavor=woff2", f"--output-file={PUBLIC}/fonts/inter-{weight}.woff2"])
