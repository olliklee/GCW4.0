#!/usr/bin/env python3
"""Baut das HTML-Handbuch aus `handbuch/src/*.md`.

Warum ein eigenes Skript? Keine zusätzliche Dart-/Python-Abhängigkeit; der
Markdown-Umfang ist klein und kontrolliert (Überschriften, Listen, Tabellen,
Code, Zitate, Mermaid). Die Navigation kommt aus `handbuch/nav.json`.

Aufruf:
    python handbuch/tool/build.py            # baut handbuch/html
    python handbuch/tool/build.py --no-mermaid   # ohne SVG-Neuerzeugung

Mermaid wird einmalig lokal über `npx @mermaid-js/mermaid-cli` gerendert
(ADR-0035). Fehlt der Renderer, bleibt der Quellblock sichtbar.
"""

from __future__ import annotations

import argparse
import hashlib
import html
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

TOOL = Path(__file__).resolve().parent
HANDBUCH = TOOL.parent
ARC = HANDBUCH.parent
SRC = HANDBUCH / "src"
OUT = HANDBUCH / "html"
DIAGRAMS = OUT / "diagrams"
UI_DOC = ARC.parent / "ui" / "doc"
UI_HANDBUCH = UI_DOC / "handbuch"

ROOT_DOCS = ["anforderungen.md", "zielbild.md", "offene-fragen.md", "bestand.md", "stand-der-technik.md", "ui-abgleich.md"]


def esc(text: str) -> str:
    return html.escape(text, quote=False)


MERMAID_CLI = "@mermaid-js/mermaid-cli@12.2.0"  # gepinnt, damit Builds reproduzierbar sind


def gh_slug(text: str) -> str:
    """GitHub-Anker (Markdown-Links): Umlaute bleiben, Punkte entfallen. Zusatzanker neben slug()."""
    text = re.sub(r"[`*]", "", text.strip().lower())
    return re.sub(r"[^\w\- ]", "", text).replace(" ", "-")


def slug(text: str) -> str:
    text = text.lower()
    text = text.replace("ä", "ae").replace("ö", "oe").replace("ü", "ue").replace("ß", "ss")
    text = re.sub(r"[^a-z0-9]+", "-", text).strip("-")
    return text


def inline(text: str) -> str:
    """Inline-Markdown auf bereits escaptem Text."""
    text = esc(text)
    # Farbfeld `{{sw:#RRGGBB}}` (R6-Punkt 23). Die Zeichen `{ } : #` bleiben beim
    # Escapen unverändert, der Marker ist hier also noch vollständig da.
    text = re.sub(
        r"\{\{sw:(#[0-9A-Fa-f]{6})\}\}",
        lambda m: (f'<span class="sw" style="background:{m.group(1)}" '
                   f'role="img" aria-label="Farbe {m.group(1)}"></span>'),
        text,
    )
    # Code zuerst, damit ** darin nicht als Fett gilt.
    text = re.sub(r"`([^`]+)`", lambda m: f"<code>{m.group(1)}</code>", text)
    text = re.sub(r"!\[([^\]]*)\]\(([^)]+)\)", lambda m: f'<img alt="{m.group(1)}" src="{m.group(2)}">', text)
    text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", lambda m: f'<a href="{m.group(2)}">{m.group(1)}</a>', text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<!\*)\*([^*\n]+)\*(?!\*)", r"<em>\1</em>", text)
    return text


PYGMENTS_LANG = {"sh": "bash", "shell": "bash", "ps1": "powershell", "pwsh": "powershell", "yml": "yaml", "md": "markdown"}


def code_hint(code: str) -> str:
    """Erste Zeile, wenn sie ein Kommentar ist; sonst keine Beschreibung."""
    for line in code.splitlines():
        s = line.strip()
        if not s:
            continue
        if not re.match(r"^(//|#|--|/\*|<!--)", s):
            return ""
        s = re.sub(r"^(//+|#+|--|/\*+|<!--)\s*", "", s)
        s = re.sub(r"\s*(\*/|-->)$", "", s)
        return s[:90] + ("." if len(s) > 90 else "")
    return ""


def highlight_code(code: str, lang: str) -> str:
    """Pygments-Klassen (Theme-Farben in handbuch.css); ohne Paket bleibt Text."""
    if not lang or lang in ("text", "plain", "txt"):
        return esc(code)
    try:
        from pygments import highlight
        from pygments.formatters import HtmlFormatter
        from pygments.lexers import get_lexer_by_name

        lexer = get_lexer_by_name(PYGMENTS_LANG.get(lang, lang))
        return highlight(code, lexer, HtmlFormatter(nowrap=True)).rstrip("\n")
    except Exception:
        return esc(code)


def rewrite_link(url: str, prefix: str) -> str:
    if url.startswith(("http://", "https://", "#", "mailto:")):
        return url
    target = (SRC / url).resolve() if False else None
    return url


def rewrite_links_in_html(fragment: str, prefix: str, source: Path) -> str:
    def repl(m: re.Match) -> str:
        url = m.group(2)
        if url.startswith(("http://", "https://", "#", "mailto:", "$")):
            return m.group(0)
        url, hash_mark, fragment = url.partition("#")
        anchor = f"#{fragment}" if hash_mark else ""
        target = (source.parent / url).resolve()
        if target.exists() and target.suffix != ".md":
            # Quelltext, Bilder, JSON: auf die echte Datei zeigen (relativ zur Ausgabeseite).
            real = os.path.relpath(target, OUT).replace(os.sep, "/")
            return f'{m.group(1)}{prefix}{real}{anchor}{m.group(3)}'
        if not target.exists():
            # Roh-HTML (z. B. Screenshot) verweist bereits auf die Ausgabe.
            if prefix and url.startswith(prefix):
                return m.group(0)  # Präfix schon gesetzt (Diagramme in Unterordnern)
            return f'{m.group(1)}{prefix}{url}{m.group(3)}'
        try:
            rel = target.relative_to(ARC)
        except ValueError:
            # UI-Spezifikation liegt außerhalb von arc/ (nicht im Repo): auf die
            # eingebettete Kopie html/ui/spec-<name>.html zeigen, sonst bliebe
            # ein lokaler Pfad (C:/workspace/...) stehen.
            spec_dir = UI_DOC / "spec"
            if target.suffix == ".md" and spec_dir in target.parents:
                name = "spec-" + "-".join(target.relative_to(spec_dir).with_suffix("").parts)
                for candidate in (f"{name}.html", f"{name.lower()}.html"):
                    if (OUT / "ui" / candidate).exists():
                        return f'{m.group(1)}{prefix}ui/{candidate}{anchor}{m.group(3)}'
            return m.group(0)
        parts = rel.parts
        if len(parts) > 2 and parts[0] == "handbuch" and parts[1] == "src":
            rel = Path(*parts[2:])
        suffix = ".html" if target.suffix == ".md" else target.suffix
        return f'{m.group(1)}{prefix}{rel.with_suffix(suffix).as_posix()}{anchor}{m.group(3)}'

    return re.sub(r'(href=")([^"]+)(")', repl, fragment)


def table_html(lines: list[str], source: Path) -> str:
    # `\|` ist ein maskierter senkrechter Strich (GFM): nicht als Zellgrenze werten.
    rows = [[c.strip().replace("\x00", "|") for c in ln.strip().strip("|").replace("\\|", "\x00").split("|")]
            for ln in lines]
    rows = [r for r in rows if not all(re.match(r"^:?-{2,}:?$", c) for c in r)]
    out = ['<div class="table-wrap"><table>', "<thead><tr>"]
    out += [f"<th>{inline(c)}</th>" for c in rows[0]]
    out.append("</tr></thead><tbody>")
    for row in rows[1:]:
        out.append("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in row) + "</tr>")
    out.append("</tbody></table></div>")
    return "".join(out)


def list_html(lines: list[str]) -> str:
    items: list[list] = []  # [text, [nested]]
    for ln in lines:
        indent = len(ln) - len(ln.lstrip(" "))
        body = re.sub(r"^([-*]|\d+\.)\s+", "", ln.strip())
        if indent >= 2 and items:
            items[-1][1].append(body)
        else:
            items.append([body, []])
    ordered = bool(re.match(r"^\d+\.\s", lines[0].strip()))

    def render(entries: list, tag: str) -> str:
        out = [f"<{tag}>"]
        for text, nested in entries:
            inner = inline(text)
            if nested:
                inner += render([[n, []] for n in nested], "ul")
            out.append(f"<li>{inner}</li>")
        out.append(f"</{tag}>")
        return "".join(out)

    return render(items, "ol" if ordered else "ul")


# Screenshot-Kurzschrift (Hell/Dunkel-Paar, anklickbar):
#   !shot[proto](name "Bildunterschrift")          ein Bild
#   !shots[proto](a "Text A"; b "Text B")         mehrere nebeneinander
#   !wide[ui](name "Bildunterschrift")             volle Breite (Web-Ansicht)
# `proto` = Flutter-Prototyp (assets/img/proto/), `ui` = UI-Zielbild (ui/img/screens/).
SHOT_RE = re.compile(r'^!(shot|shots|wide)\[(proto|ui|widget)\]\((.+)\)$')
SHOT_SOURCES = {
    "proto": ("assets/img/proto/", "Flutter-Prototyp"),
    "ui": ("ui/img/screens/", "Zielbild (UI-Prototyp)"),
    "widget": ("ui/img/widgets/", "Baustein (UI-Handbuch)"),
}


def shot_html(kind: str, source: str, spec: str) -> str:
    folder, label = SHOT_SOURCES[source]
    figures = []
    for part in spec.split(";"):
        m = re.match(r'\s*([\w.-]+)\s+"([^"]+)"\s*$', part)
        if not m:
            raise ValueError(f"Screenshot-Angabe unlesbar: {part!r}")
        name, caption = m.group(1), m.group(2)
        light = f"{{PREFIX}}{folder}{name}.png"
        dark = f"{{PREFIX}}{folder}{name}.dark.png"
        full = f"{label}: {caption}"
        cls = ' class="wide"' if kind == "wide" else ""
        figures.append(
            f'<figure{cls}><a class="zoom" href="{light}" data-dark="{dark}" data-caption="{esc(full)} (hell)">'
            f'<img class="img-light" src="{light}" alt="{esc(caption)} (hell)">'
            f'<img class="img-dark" src="{dark}" alt="{esc(caption)} (dunkel)"></a>'
            f"<figcaption>{esc(full)}</figcaption></figure>"
        )
    return '<div class="figures">' + "".join(figures) + "</div>"

def markdown_to_html(text: str, source: Path, chapter_key: str, use_mermaid: bool, prefix: str) -> str:
    # 1. Mermaid-Blöcke durch SVGs ersetzen.
    blocks: dict[str, str] = {}

    def block_repl(m: re.Match) -> str:
        code = m.group(1).strip()
        key = f"@@BLOCK{len(blocks)}@@"
        blocks[key] = render_mermaid(code, chapter_key, len(blocks) + 1, use_mermaid)
        return key

    text = re.sub(r"```mermaid\s*\n(.*?)```", block_repl, text, flags=re.S)

    lines = text.splitlines()
    out: list[str] = []
    i = 0
    paragraph: list[str] = []

    def flush_paragraph() -> None:
        if paragraph:
            joined = " ".join(s.strip() for s in paragraph)
            out.append(f"<p>{inline(joined)}</p>")
            paragraph.clear()

    while i < len(lines):
        line = lines[i]
        stripped = line.strip()

        if not stripped:
            flush_paragraph()
            i += 1
            continue

        if stripped in blocks:
            flush_paragraph()
            out.append(blocks[stripped])
            i += 1
            continue

        if stripped.startswith("<figure"):
            flush_paragraph()
            raw: list[str] = [line]
            while i < len(lines) and "</figure>" not in lines[i]:
                i += 1
                if i < len(lines):
                    raw.append(lines[i])
            i += 1
            block = "\n".join(raw)
            if "ui/img/" in block:
                block = block.replace('data-caption="', 'data-caption="Zielbild (UI-Prototyp): ')
                block = block.replace('<figcaption>', '<figcaption>Zielbild (UI-Prototyp): ')
            out.append(block)
            continue

        shot = SHOT_RE.match(stripped)
        if shot:
            flush_paragraph()
            out.append(shot_html(shot.group(1), shot.group(2), shot.group(3)))
            i += 1
            continue

        if stripped.startswith("```"):
            flush_paragraph()
            lang = stripped[3:].strip()
            i += 1
            code: list[str] = []
            while i < len(lines) and not lines[i].strip().startswith("```"):
                code.append(lines[i])
                i += 1
            i += 1
            code_text = "\n".join(code)
            label = f"Code ({lang})" if lang else "Code"
            hint = code_hint(code_text)
            summary = f'<span class="code-lang">{esc(label)}</span>'
            if hint:
                summary += (
                    ' <span class="code-sep">\u00b7</span> '
                    f'<span class="code-hint">{esc(hint)}</span>'
                )
            summary += '<button type="button" class="code-copy">Kopieren</button>'
            cls = f' class="language-{lang} hl"' if lang else ' class="hl"'
            body = (
                '<div class="code-body">'
                f"<pre><code{cls}>{highlight_code(code_text, lang)}</code></pre>"
                "</div>"
            )
            # Kurze Blöcke bleiben sichtbar; lange lassen sich aufklappen.
            folded = " open" if len(code) <= 14 else ""
            out.append(
                f'<details class="code"{folded}><summary>{summary}</summary>{body}</details>'
            )
            continue

        m = re.match(r"^(#{1,6})\s+(.*)$", stripped)
        if m:
            flush_paragraph()
            level = len(m.group(1))
            title = m.group(2).strip()
            gh = gh_slug(title)
            extra = f'<a id="{gh}"></a>' if gh and gh != slug(title) else ""
            out.append(f'<h{level} id="{slug(title)}">{extra}{inline(title)}</h{level}>')
            i += 1
            continue

        if stripped.startswith("|") and i + 1 < len(lines) and re.match(r"^\|?[\s:|-]+\|?$", lines[i + 1].strip()):
            flush_paragraph()
            table_lines = [line, lines[i + 1]]
            i += 2
            while i < len(lines) and lines[i].strip().startswith("|"):
                table_lines.append(lines[i])
                i += 1
            out.append(table_html(table_lines, source))
            continue

        if re.match(r"^[-*]\s+", stripped) or re.match(r"^\d+\.\s+", stripped):
            flush_paragraph()
            items: list[str] = []
            while i < len(lines):
                cur = lines[i]
                if re.match(r"^\s*[-*]\s+", cur) or re.match(r"^\s*\d+\.\s+", cur):
                    items.append(cur)
                elif items and re.match(r"^\s{2,}\S", cur) and not cur.strip().startswith(("```", "!")):
                    # Fortsetzungszeile eines Listenpunkts (eingerückt umbrochen).
                    items[-1] = items[-1].rstrip() + " " + cur.strip()
                else:
                    break
                i += 1
            out.append(list_html(items))
            continue

        if stripped.startswith(">"):
            flush_paragraph()
            quote: list[str] = []
            while i < len(lines) and lines[i].strip().startswith(">"):
                quote.append(lines[i].strip().lstrip(">").strip())
                i += 1
            out.append(f'<blockquote class="note">{inline(" ".join(quote))}</blockquote>')
            continue

        if stripped in ("---", "***"):
            flush_paragraph()
            out.append("<hr>")
            i += 1
            continue

        if stripped.startswith("Status:") and paragraph:
            # „Hinweis" und „Status" sind zwei Absätze, nicht einer.
            flush_paragraph()

        paragraph.append(line)
        i += 1

    flush_paragraph()
    fragment = "\n".join(out)
    fragment = fragment.replace("{PREFIX}", prefix)
    return rewrite_links_in_html(fragment, prefix, source)


def render_mermaid(code: str, chapter: str, number: int, use_mermaid: bool) -> str:
    caption = "Architekturdiagramm"
    for line in code.splitlines():
        if line.strip().startswith("%% caption:"):
            caption = line.split(":", 1)[1].strip()
            break
    digest = hashlib.sha256(code.encode("utf-8")).hexdigest()
    DIAGRAMS.mkdir(parents=True, exist_ok=True)
    svg = DIAGRAMS / f"{chapter}-{number}.svg"
    marker = f"<!-- mermaid-sha256: {digest} -->"
    if svg.exists() and marker in svg.read_text(encoding="utf-8", errors="ignore"):
        return figure(svg, caption)
    if not use_mermaid:
        return f'<pre class="mermaid-src"><code>{esc(code)}</code></pre>'
    try:
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "diagram.mmd"
            dst = Path(tmp) / "diagram.svg"
            src.write_text(code, encoding="utf-8")
            puppeteer = Path(tmp) / "puppeteer.json"
            pconf = {"args": ["--no-sandbox", "--disable-setuid-sandbox"]}
            if os.environ.get("PUPPETEER_EXECUTABLE_PATH"):
                pconf["executablePath"] = os.environ["PUPPETEER_EXECUTABLE_PATH"]
            puppeteer.write_text(json.dumps(pconf), encoding="utf-8")
            cmd = [
                "npx.cmd" if sys.platform == "win32" else "npx",
                "--yes",
                MERMAID_CLI,
                "-i",
                str(src),
                "-o",
                str(dst),
                "-t",
                "neutral",
                "-b",
                "transparent",
                "-p",
                str(puppeteer),
            ]
            subprocess.run(cmd, check=True, capture_output=True, text=True, timeout=180)
            svg.write_text(marker + "\n" + dst.read_text(encoding="utf-8"), encoding="utf-8")
        return figure(svg, caption)
    except Exception as exc:  # Renderer fehlt/Netz weg: Quelle sichtbar lassen.
        print(f"  ! Mermaid {chapter}-{number} nicht gerendert: {exc}", file=sys.stderr)
        return f'<pre class="mermaid-src"><code>{esc(code)}</code></pre>'


def figure(svg: Path, caption: str) -> str:
    rel = svg.relative_to(OUT).as_posix()
    return (
        f'<figure class="diagram"><a class="zoom" href="{{PREFIX}}{rel}" '
        f'data-caption="{esc(caption)}"><img src="{{PREFIX}}{rel}" alt="{esc(caption)}"></a>'
        f'<figcaption>{esc(caption)}</figcaption></figure>'
    )


def template(title: str, body: str, nav: list[dict], current: str, prefix: str, prev_next: str) -> str:
    items = []
    for entry in nav:
        target = entry["file"].replace(".md", ".html")
        cls = ' class="current"' if entry["file"] == current else ""
        if "group" in entry:  # Teil-Überschrift in der Seitenleiste (nav.json)
            items.append(f'<li class="nav-group">{esc(entry["group"])}</li>')
        items.append(f'<li{cls}><a href="{prefix}{target}">{esc(entry["title"])}</a></li>')
    sidebar = "".join(items)
    return f"""<!doctype html>
<html lang="de" data-theme="dark">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(title)} – GC Wizard 4.0</title>
<meta name="color-scheme" content="light dark">
<script>(function(){{var t='dark';try{{if(localStorage.getItem('gcw-handbuch-theme')==='light'){{t='light';}}}}catch(e){{}}document.documentElement.setAttribute('data-theme',t);}})();</script>
<link rel="stylesheet" href="{prefix}assets/handbuch.css">
<link rel="stylesheet" href="{prefix}assets/extra.css">
</head>
<body>
<a class="skip" href="#inhalt">Zum Inhalt</a>
<header class="topbar">
  <button type="button" class="menu-btn" id="menu-btn" aria-controls="sidebar" aria-expanded="false">Menü</button>
  <a class="brand" href="{prefix}index.html">GC Wizard 4.0 – Handbuch</a>
  <div class="theme" role="group" aria-label="Darstellung">
    <button type="button" data-theme-choice="light" aria-pressed="false">Hell</button>
    <button type="button" data-theme-choice="dark" aria-pressed="false">Dunkel</button>
  </div>
</header>
<div class="layout">
  <nav class="sidebar" id="sidebar" aria-label="Handbuch">
    <p class="nav-title">Handbuch</p>
    <ul class="pages">{sidebar}</ul>
    <p class="nav-title">Quellen</p>
    <ul class="pages">
      <li><a href="{prefix}spec/README.html">Spezifikation</a></li>
      <li><a href="{prefix}adr/README.html">ADR-Überblick</a></li>
      <li><a href="{prefix}adr/index.html">Alle ADRs</a></li>
      <li><a href="{prefix}zielbild.html">Zielbild</a></li>
      <li><a href="{prefix}anforderungen.html">Anforderungen</a></li>
      <li><a href="{prefix}ui-abgleich.html">UI-Abgleich</a></li>
      <li><a href="{prefix}spikes/index.html">Spikes</a></li>
      <li><a href="{prefix}prototype/HOWTO.html">Prototyp-HOWTO</a></li>
      <li><a href="{prefix}ui/00-start.html">UI-/UX-Handbuch</a></li>
    </ul>
  </nav>
  <main id="inhalt" class="content">
{body}
{prev_next}
  </main>
</div>
<dialog id="lightbox" aria-label="Bild groß"><button type="button" id="lightbox-close">Schließen</button><img alt=""><p></p></dialog>
<script src="{prefix}assets/handbuch.js"></script>
<script src="{prefix}assets/extra.js"></script>
</body>
</html>
"""


def pager(nav: list[dict], index: int) -> str:
    prev_link = ""
    next_link = ""
    if index > 0:
        e = nav[index - 1]
        prev_link = f'<a class="prev" href="{e["file"].replace(".md", ".html")}" rel="prev"><small>Zurück</small><span>{esc(e["title"])}</span></a>'
    if index + 1 < len(nav):
        e = nav[index + 1]
        next_link = f'<a class="next" href="{e["file"].replace(".md", ".html")}" rel="next"><small>Weiter</small><span>{esc(e["title"])}</span></a>'
    return f'<nav class="pager" aria-label="Seitenfolge">{prev_link}{next_link}</nav>'


def build_chapters(nav: list[dict], use_mermaid: bool) -> None:
    for idx, entry in enumerate(nav):
        source = SRC / entry["file"]
        chapter_key = entry["file"].removesuffix(".md")
        body = markdown_to_html(source.read_text(encoding="utf-8"), source, chapter_key, use_mermaid, "")
        page = template(entry["title"], body, nav, entry["file"], "", pager(nav, idx))
        (OUT / entry["file"].replace(".md", ".html")).write_text(page, encoding="utf-8")
        if idx == 0:
            (OUT / "index.html").write_text(page, encoding="utf-8")


def build_flat(sources: list[Path], out_dir: Path, nav: list[dict], use_mermaid: bool, prefix: str) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    for source in sources:
        body = markdown_to_html(source.read_text(encoding="utf-8"), source, source.stem, use_mermaid, prefix)
        page = template(source.stem, body, nav, "", prefix, "")
        (out_dir / source.with_suffix(".html").name).write_text(page, encoding="utf-8")


def write_index(title: str, entries: list[tuple[str, str]], target: Path, nav: list[dict], prefix: str) -> None:
    items = "".join(f'<li><a href="{href}">{esc(label)}</a></li>' for href, label in entries)
    body = f'<h1 id="{slug(title)}">{esc(title)}</h1><ul class="pages">{items}</ul>'
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(template(title, body, nav, "", prefix, ""), encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--no-mermaid", action="store_true")
    args = parser.parse_args()

    nav = json.loads((HANDBUCH / "nav.json").read_text(encoding="utf-8"))
    OUT.mkdir(parents=True, exist_ok=True)

    assets_src = UI_HANDBUCH / "assets"
    if assets_src.exists():
        shutil.copytree(assets_src, OUT / "assets", dirs_exist_ok=True)
    if (HANDBUCH / "assets").exists():
        shutil.copytree(HANDBUCH / "assets", OUT / "assets", dirs_exist_ok=True)
    if UI_HANDBUCH.exists():
        shutil.copytree(UI_HANDBUCH, OUT / "ui", dirs_exist_ok=True)

    build_chapters(nav, not args.no_mermaid)

    spec_files = sorted((ARC / "spec").rglob("*.md"))
    for source in spec_files:
        rel = source.relative_to(ARC / "spec").with_suffix(".html")
        prefix = "../" * len(rel.parts)
        body = markdown_to_html(source.read_text(encoding="utf-8"), source, source.stem, not args.no_mermaid, prefix)
        page = template(source.stem, body, nav, "", prefix, "")
        target = OUT / "spec" / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(page, encoding="utf-8")

    build_flat(sorted((ARC / "adr").glob("*.md")), OUT / "adr", nav, not args.no_mermaid, "../")
    build_flat([ARC / name for name in ROOT_DOCS if (ARC / name).exists()], OUT, nav, not args.no_mermaid, "")
    build_flat(
        [p for p in (ARC / "prototype" / "README.md", ARC / "prototype" / "HOWTO.md") if p.exists()],
        OUT / "prototype",
        nav,
        not args.no_mermaid,
        "../",
    )

    # Arbeitsdokumente des Handbuchs und Reviews, damit Verweise darauf auflösen.
    # Nur Dokumente ohne Syntaxbeispiele (Brief und README zeigen Kurzschrift wörtlich).
    build_flat([HANDBUCH / "anforderungen-handbuch.md"], OUT / "handbuch", nav, not args.no_mermaid, "../")
    reviews = [ARC / "review" / n for n in ("review-extern-r4.md", "opus-5.5-full-2026-12-01.md")]
    build_flat([p for p in reviews if p.exists()], OUT / "review", nav, not args.no_mermaid, "../")
    for source in sorted((ARC / "spikes").rglob("README.md")):
        rel = source.relative_to(ARC / "spikes").with_suffix(".html")
        prefix = "../" * len(rel.parts)
        body = markdown_to_html(source.read_text(encoding="utf-8"), source, source.parent.name, not args.no_mermaid, prefix)
        target = OUT / "spikes" / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(template(source.parent.name, body, nav, "", prefix, ""), encoding="utf-8")

    adr_files = sorted((ARC / "adr").glob("*.md"))
    write_index(
        "ADR-Index",
        [(f.name.replace(".md", ".html"), f.stem) for f in adr_files],
        OUT / "adr" / "index.html",
        nav,
        "../",
    )
    spikes = sorted(
        (p.parent.relative_to(ARC / "spikes") / "README.html").as_posix()
        for p in (ARC / "spikes").rglob("README.md")
    )
    write_index(
        "Spikes",
        [(href, href.rsplit("/", 1)[0] if "/" in href else "Übersicht") for href in spikes],
        OUT / "spikes" / "index.html",
        nav,
        "../",
    )

    proto_src = ARC.parent / "ui" / "prototyp"
    if proto_src.exists():
        shutil.copytree(proto_src, OUT / "ui" / "prototyp", dirs_exist_ok=True)
    # Kopie des UI-Handbuchs: Nummern „NN · “ vor Kapiteltiteln entfernen
    # (Seitenleiste, Titel, Überschriften), damit alle Kapitel gleich aussehen.
    # Die Quelle in refactoring/ui/ bleibt unverändert.
    for page in (OUT / "ui").glob("*.html"):
        text = page.read_text(encoding="utf-8", errors="ignore")
        cleaned = re.sub(r"(>|<title>)\d{2} · ", r"\1", text)
        if cleaned != text:
            page.write_text(cleaned, encoding="utf-8")

    print(f"HTML gebaut: {OUT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
