#!/usr/bin/env python3
"""Zusatzprüfung für Quellen und gebautes HTML (Schritt 8c). Aufruf: python handbuch/tool/check_html.py

(a) relative href/src/data-dark existieren, #id-Anker im Zielseiten-HTML vorhanden
(b) Markdown-Tabellen: Trennzeile, gleiche Spaltenzahl; verwaiste Tabellenzeilen ohne führendes |
    HTML: keine Zeile/kein Absatz beginnt mit |
(c) keine Mermaid-Quelle im HTML   (d) <img>-Dateien existieren (hell und .dark)
(e) keine rohen Marker {{sw:, !shot[, <!-- SHOT; Farbfelder erscheinen als class="sw"
"""
from __future__ import annotations
import re
import sys
from pathlib import Path

TOOL = Path(__file__).resolve().parent
HB = TOOL.parent
ARC = HB.parent
OUT = HB / "html"
problems: list[str] = []


def md_sources() -> list[Path]:
    files = sorted((HB / "src").glob("*.md")) + sorted((ARC / "spec").rglob("*.md")) + sorted((ARC / "adr").glob("*.md"))
    files += [p for p in ARC.glob("*.md")] + [ARC / "prototype" / "README.md", ARC / "prototype" / "HOWTO.md"]
    return [p for p in files if p.exists()]


def cells(line: str) -> list[str]:
    return line.strip().strip("|").replace("\\|", "\x00").split("|")


def check_tables() -> None:
    for p in md_sources():
        raw = p.read_text(encoding="utf-8")
        if len(re.findall(r"(?m)^\s*```", raw)) % 2:
            problems.append(f"{p.relative_to(ARC)}: ungerade Zahl Code-Fences")
        lines = raw.split("\n")
        fence = False
        i = 0
        while i < len(lines):
            ln = lines[i]
            if re.match(r"^\s*```", ln):
                fence = not fence
            if fence or not ln.lstrip().startswith("|"):
                if not fence and re.match(r"^\s+\S.* \| .*\|\s*$", ln) and ln.count("|") >= 3 \
                        and not ln.lstrip().startswith(("-", "*", ">", "//", "#")):
                    problems.append(f"{p.relative_to(ARC)}:{i+1}: Tabellenzeile ohne führendes |")
                i += 1
                continue
            j = i
            while j < len(lines) and lines[j].lstrip().startswith("|"):
                j += 1
            block = [x.strip() for x in lines[i:j]]
            if len(block) < 2 or not re.match(r"^\|?[\s:|-]+\|?$", block[1].strip()) or "-" not in block[1]:
                problems.append(f"{p.relative_to(ARC)}:{i+1}: Tabelle ohne Trennzeile")
            else:
                n = len(cells(block[0]))
                for k, row in enumerate(block):
                    if len(cells(row)) != n:
                        problems.append(f"{p.relative_to(ARC)}:{i+k+1}: {len(cells(row))} statt {n} Spalten")
            i = j


IDS: dict[Path, set[str]] = {}


def ids_of(page: Path) -> set[str]:
    if page not in IDS:
        IDS[page] = set(re.findall(r'\bid="([^"]+)"', page.read_text(encoding="utf-8", errors="ignore")))
    return IDS[page]


def check_html() -> tuple[int, int]:
    pages = [p for p in OUT.rglob("*.html") if p.relative_to(OUT).parts[0] != "ui"]
    sw_md = sw_html = 0
    for page in pages:
        rel = page.relative_to(OUT)
        text = page.read_text(encoding="utf-8", errors="ignore")
        for m in re.finditer(r'(?:href|src|data-dark)="([^"]+)"', text):
            url = m.group(1)
            if url.startswith(("http", "mailto:", "javascript:", "$", "data:")):
                continue
            path, _, frag = url.partition("#")
            path = path.split("?", 1)[0]
            target = (page.parent / path).resolve() if path else page
            if not target.exists():
                problems.append(f"{rel}: Ziel fehlt {url}")
            elif frag and target.suffix == ".html" and frag not in ids_of(target):
                problems.append(f"{rel}: Anker fehlt {url}")
        if "mermaid-src" in text:
            problems.append(f"{rel}: Mermaid-Quelle nicht gerendert")
        if re.search(r"(?m)^\|", re.sub(r"(?s)<pre.*?</pre>", "", text)) or re.search(r"<p>\s*\|", text):
            problems.append(f"{rel}: nicht gerenderte Tabellenzeile (| am Zeilenanfang)")
        for pat in ("{{sw:", "!shot[", "!shots[", "!wide[", "<!-- SHOT"):
            if pat in text:
                problems.append(f"{rel}: roher Marker {pat}")
        for m in re.finditer(r'<img class="img-light" src="([^"]+)"', text):
            dark = m.group(1).replace(".png", ".dark.png")
            if not (page.parent / dark).exists():
                problems.append(f"{rel}: dunkles Bild fehlt {dark}")
        sw_html += text.count('class="sw"')
    for p in sorted((HB / "src").glob("*.md")):
        t = re.sub(r"(?s)```.*?```", "", p.read_text(encoding="utf-8"))
        sw_md += len(re.findall(r"\{\{sw:#", t))
    return sw_md, sw_html


if __name__ == "__main__":
    check_tables()
    swm, swh = check_html()
    if swm and swh < swm:
        problems.append(f"Farbfelder: {swm} Marker in Quellen, nur {swh} class=\"sw\" im HTML")
    if problems:
        print(f"{len(problems)} Befunde:", file=sys.stderr)
        for pr in problems[:80]:
            print("  -", pr, file=sys.stderr)
        sys.exit(1)
    print(f"check_html ok (Farbfelder {swm}/{swh}).")
