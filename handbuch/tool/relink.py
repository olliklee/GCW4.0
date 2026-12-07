#!/usr/bin/env python3
"""Handbuch: nav.json neu erzeugen und kaputte relative .md-Links reparieren.

Aufruf (aus refactoring/arc): python handbuch/tool/relink.py [--write] [--nav-only]
Ohne --write: Trockenlauf (nur Zaehlung und Listen).
"""
import json, re, sys
from collections import Counter
from pathlib import Path

HB = Path(__file__).resolve().parent.parent
SRC = HB / 'src'
ARC = HB.parent
UI_SPEC = ARC.parent / 'ui' / 'doc' / 'spec'
WRITE = '--write' in sys.argv

# Gruppen nach Nummernbereich (obere Grenze inklusive)
GROUPS = [(4, 'Einstieg'), (9, 'UI/UX: was man sieht'), (19, 'Architektur-Grundlagen'),
          (29, 'HowTos und Erweiterungen'), (54, 'Querschnittskonzepte'),
          (59, 'UI-Technik: wie es gebaut ist'), (69, 'Qualität und Betrieb'),
          (89, 'Varianten, Abhängigkeiten, Spezialfälle'), (999, 'Referenz')]

# alter Slug -> neuer Slug (nur wo sich der Name aenderte; sonst Slug gleich)
SLUG_OVERRIDE = {
    'konzepte': 'konzepte', 'ui-und-architektur': 'ui-und-architektur', 'ui': 'ui',
    'spezial': 'spezial', 'architektur-qualitaet': 'architektur-qualitaet',
}
# alte Nummer+Slug (aus altem nav.json) -> neu, wo Slug allein nicht reicht: keine noetig, Slug ist eindeutig.

# alte UI-Spec-Namen (Stichwort im alten Namen) -> neue Datei
UI_MAP = [
    ('plan', '00-plan-und-entscheidungen.md'), ('grundlagen', '01-grundlagen.md'),
    ('framework', '02-framework.md'), ('objektkatalog', '03-objektkatalog.md'),
    ('tool-abdeckung', '04-tool-abdeckung.md'), ('zustand', '05-zustand-und-verlauf.md'),
    ('fehler', '06-fehlerbehandlung.md'), ('gui-test', '07-gui-tests.md'),
    ('app-stub', '08-app-stub.md'), ('pruefbericht', '09-pruefbericht.md'),
    ('vertragsabgleich', '10-vertragsabgleich.md'),
]

# alte UI-Spec-Dateien (inhaltlich zugeordnet, Heuristik; Anker koennen ins Leere zeigen)
UI_EXACT = {
    'README.md': '00-plan-und-entscheidungen.md', '01-architektur.md': '02-framework.md',
    '02-theme-schrift-sprache.md': '01-grundlagen.md', '04-ui-kit.md': '03-objektkatalog.md',
    '05-app-rahmen.md': '02-framework.md', '08-web-und-plattform.md': '01-grundlagen.md',
    '09-tools.md': '04-tool-abdeckung.md', '09b-familien-und-gruppen.md': '04-tool-abdeckung.md',
    '10-tests.md': '07-gui-tests.md', 'ai/ENTSCHEIDUNGEN.md': '00-plan-und-entscheidungen.md',
}

LINK = re.compile(r'(\]\()([^)\s#]+\.md)(#[^)\s]*)?(\))')


def slug(name):
    return re.sub(r'^\d+-', '', name)[:-3] if name.endswith('.md') else name


def h1(p):
    with open(p, encoding='utf-8', newline='') as f:
        first = f.readline().strip()
    t = first.lstrip('# ').strip()
    return re.sub(r'^\d+\s*[·\u00b7]\s*', '', t)


def main():
    files = sorted(p.name for p in SRC.glob('*.md'))
    by_slug = {}
    for n in files:
        by_slug.setdefault(slug(n), []).append(n)

    # (a) nav.json
    nav, cur = [], None
    for n in files:
        num = int(n[:2])
        g = next(t for lim, t in GROUPS if num <= lim)
        e = {'file': n, 'title': f"{n[:2]} · {h1(SRC / n)}"}
        if g != cur:
            e = {'group': g, **e}
            cur = g
        nav.append(e)
    if WRITE:
        with open(HB / 'nav.json', 'w', encoding='utf-8', newline='\n') as f:
            f.write('[\n' + ',\n'.join('  ' + json.dumps(e, ensure_ascii=False) for e in nav) + '\n]\n')
    print('nav.json:', len(nav), 'Eintraege,', len({e.get('group') for e in nav} - {None}), 'Gruppen')

    # (b) Links
    broken_before = fixed = 0
    unresolved, ambiguous = Counter(), Counter()
    for p in sorted(SRC.glob('*.md')):
        with open(p, encoding='utf-8', newline='') as f:
            txt = f.read()

        def rep(m):
            nonlocal broken_before, fixed
            tgt = m.group(2)
            if re.match(r'^[a-z]+:', tgt):
                return m.group(0)
            if (p.parent / tgt).resolve().exists():
                return m.group(0)
            broken_before += 1
            d, base = tgt.rsplit('/', 1) if '/' in tgt else ('', tgt)
            new = None
            if '/ui/doc/spec/' in tgt or tgt.startswith('../../../ui/'):
                if 'ui/doc/spec/' in tgt:
                    ex = tgt.split('ui/doc/spec/', 1)[1]
                    cands = [UI_EXACT[ex]] if ex in UI_EXACT else []
                    cands = cands or [v for k, v in UI_MAP if False]
                    cands = cands or [v for k, v in UI_MAP if k in base]
                    if False: cands = [v for k, v in UI_MAP if k in base]
                    if len(cands) == 1 and (UI_SPEC / cands[0]).exists():
                        new = '../../../ui/doc/spec/' + cands[0]
                    elif len(cands) > 1:
                        # laengster Treffer gewinnt, wenn eindeutig
                        best = max(UI_MAP, key=lambda kv: len(kv[0]) if kv[0] in base else -1)
                        new = '../../../ui/doc/spec/' + best[1]
            elif d in ('', '.'):
                c = by_slug.get(slug(base), [])
                if len(c) == 1:
                    new = c[0]
            elif d.endswith('src') or d == '../src':
                c = by_slug.get(slug(base), [])
                if len(c) == 1:
                    new = d + '/' + c[0]
            if new and (p.parent / new).resolve().exists():
                fixed += 1
                return m.group(1) + new + (m.group(3) or '') + m.group(4)
            unresolved[(p.name, tgt)] += 1
            return m.group(0)

        out = LINK.sub(rep, txt)
        if WRITE and out != txt:
            with open(p, 'w', encoding='utf-8', newline='') as f:
                f.write(out)
    print(f'kaputte Links vorher: {broken_before}, repariert: {fixed}, offen: {sum(unresolved.values())}')
    for (f, t), c in sorted(unresolved.items()):
        print(f'  OFFEN {f}: {t} x{c}')


main()
