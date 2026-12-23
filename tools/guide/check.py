#!/usr/bin/env python3
"""Checks the manual in docs/GUIDE.md and docs/guide/.

Fails if a file in lib/, a text on screen, a saved value or a decision has no
lesson in docs/guide/coverage.md, or if a link or picture is broken. Needs
only Python. Run it after changing the app or the manual.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GUIDE = ROOT / "docs/guide"
PAGES = [ROOT / "docs/GUIDE.md", *sorted(GUIDE.glob("*.md"))]
problems = []

coverage = (GUIDE / "coverage.md").read_text()
listed = set(re.findall(r"`([^`]+)`", coverage))
lib = ROOT / "lib"

files = {
    str(p.relative_to(lib))
    for p in lib.rglob("*.dart")
    if "l10n" not in p.relative_to(lib).parts[:-1]
}
texts = {
    k
    for k in json.loads((lib / "l10n/app_en.arb").read_text())
    if not k.startswith("@")
}
state = (lib / "state/app_state.dart").read_text()
saved = set(re.findall(r"_k[A-Z]\w* =\s*'(\w+)'", state))
saved |= {"wheel_seen_full", "wheel_seen_wisdom"}
for kind, items in (("file", files), ("text", texts), ("saved value", saved)):
    problems += [f"no lesson for {kind} {i}" for i in sorted(items - listed)]

decisions = set(
    re.findall(r"^### (D\d+)\.", (ROOT / "docs/DECISIONS.md").read_text(), re.M)
)
covered = set(re.findall(r"^\| (D\d+)\.", coverage, re.M))
problems += [f"no lesson for decision {d}" for d in sorted(decisions - covered)]

used = set()
for page in PAGES:
    text = page.read_text()
    targets = re.findall(r"\]\(([^)]+)\)", text)
    targets += re.findall(r'<img src="([^"]+)"', text)
    for t in targets:
        if t.startswith(("http", "#")):
            continue
        path = (page.parent / t.split("#")[0]).resolve()
        used.add(path)
        if not path.exists():
            problems.append(f"{page.name}: broken link {t}")
    if "\u2014" in text:
        problems.append(f"{page.name}: em dash")
problems += [
    f"picture not used: {p.name}"
    for p in sorted((GUIDE / "img").glob("*.jpg"))
    if p.resolve() not in used
]
problems += [
    f"page not linked: {p.name}" for p in PAGES[1:] if p.resolve() not in used
]

print("\n".join(problems) or "The manual covers everything; links and pictures work.")
print(
    f"{len(files)} files, {len(texts)} texts, {len(saved)} saved values, "
    f"{len(decisions)} decisions, {len(PAGES)} pages"
)
sys.exit(bool(problems))
