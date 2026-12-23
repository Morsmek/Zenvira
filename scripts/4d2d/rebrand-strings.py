#!/usr/bin/env python3
"""Replaces upstream product name in user-visible strings of Android, desktop and iOS apps.

Idempotent: run it after merging a new upstream version. --check only reports the strings that would change.

Strings are NOT changed when they are statements about the upstream project, its audits, or the services it runs (KEEP):
renaming them would make false claims about 4D2D.
"""
import re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MOKO = ROOT / "apps/multiplatform/common/src/commonMain/moko-resources"
IOS = ROOT / "apps/ios"
BRAND_COLOR = "2F3E70"  # the same as BrandNavy in Color.kt

KEEP = re.compile(
    r"SimpleX (public )?names?\b|simplex\.domains|Trail of Bits|Flux|SimpleX Chat Ltd|open-source SimpleX Chat|SimpleX network\b|SimpleX Network\b(?! News)"
    r"|support(s|ed)? SimpleX|invest|Own a part|plans to earn|doubling every year|already bet|SimpleX Chat contributors|NSHumanReadableCopyright", re.I)
NAME = re.compile(r"(?<![\w./@#-])(SimpleX Chat|SimpleX|Simplex Chat|Simplex)(?![\w./]*[/@]|[A-Z_]|-(NSE|SE)\b|\.(?=\w))")
# Texts replaced with the texts in base/strings.xml in all languages, as old translations have a different meaning
ENGLISH_ONLY = {"onboarding_be_free", "onboarding_first_network", "onboarding_network_operators_app_will_use_for_routing", "why_built_heading", "why_built_tagline"} | {f"why_built_p{i}" for i in range(1, 8)}

check = "--check" in sys.argv
changed = []


def rename(s):
    return NAME.sub("4D2D", s)


def save(path, old, new):
    if new != old:
        changed.append(path.relative_to(ROOT))
        if not check:
            path.write_text(new, encoding="utf-8")


def android():
    entry = re.compile(r'([ \t]*<string name="([^"]+)"[^>]*>)(.*?)(</string>[ \t]*\n?)', re.S)
    base = (MOKO / "base/strings.xml").read_text(encoding="utf-8")
    # once renamed, the text of the base string no longer has the name, so it does not match KEEP by mistake
    keep = {m[2] for m in entry.finditer(base) if KEEP.search(m[3])}
    for f in sorted(MOKO.glob("*/strings.xml")):
        old = f.read_text(encoding="utf-8")

        def sub(m):
            if f.parent.name != "base" and m[2] in ENGLISH_ONLY:
                return ""
            text = m[3].replace("#0088ff", "#" + BRAND_COLOR)
            return m[1] + (text if m[2] in keep else rename(text)) + m[4]

        save(f, old, entry.sub(sub, old))


def ios():
    pair = re.compile(r'^("?)((?:[^"\\\n]|\\.)*?)\1(\s*=\s*")((?:[^"\\]|\\.)*)(";)', re.M)
    for f in sorted(IOS.glob("**/*.strings")):
        if ".xcloc" in str(f):
            continue
        old = f.read_text(encoding="utf-8")

        def sub(m):
            q, key, eq, value, end = m.groups()
            return m[0] if KEEP.search(key) else f"{q}{rename(key)}{q}{eq}{rename(value)}{end}"

        save(f, old, pair.sub(sub, old))
    # Text(verbatim: "SimpleX Chat") is the upstream project in the credits
    literal = re.compile(r'(?<!Text\(verbatim: )"((?:[^"\\\n]|\\.)*)"')
    for f in sorted(IOS.glob("**/*.swift")):
        old = f.read_text(encoding="utf-8")
        lines = [
            l if l.lstrip().startswith("//") else literal.sub(lambda m: m[0] if KEEP.search(m[1]) else f'"{rename(m[1])}"', l)
            for l in old.split("\n")]
        save(f, old, "\n".join(lines))


android()
ios()
print(f"{len(changed)} files {'to change' if check else 'changed'}")
sys.exit(1 if check and changed else 0)
