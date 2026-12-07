# ADR-0016: Formelrechner

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: C   Datum: 2026-12-01
Betrifft: U7, Q3

## Entscheidung

Der Formelrechner wird in vier Teile getrennt:
1. **Parser/AST** (reines Dart): Formel → Syntaxbaum, Fehler typisiert.
2. **Evaluator/Interpolation** (reines Dart): Werte, Variablen, Koordinaten, Rundung.
3. **Renderer** (`ui_kit`): Formelbild, Hervorhebung, Farben.
4. **Editor/Persistenz** (App): Gruppen, Formeln, Werte, Verlauf; typisierte Records (ADR-0004).

Die bestehenden Parser-/Painter-Tests bleiben das Sicherheitsnetz und werden auf die neuen
Schnittstellen portiert. `math_expressions` wird nur noch hinter einem Wrapper genutzt; entfällt,
wenn der eigene Parser den Bestand abdeckt.

## Kontext

`formula_parser.dart` (29 KB) und `formula_painter.dart` (30 KB) sind die einzigen größeren Logiken
mit brauchbaren Tests; das Widget (`formula_solver_formulas.dart`, 33 KB) ist ein `part` der
Gruppen-Datei und mischt UI, Parsing, Koordinatenerkennung und Persistenz. U7 verlangt eine massive
Refaktorierung mit den bestehenden Tests als Netz.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. In-place-Refactoring im Widget | U7 teilweise | bleibt vermischt | `math_expressions` | gering | unverändert |
| 2. **Parser/Evaluator/Renderer/Editor trennen** | U7, Q3, P2 | testbar, serverfähig | keine (oder Wrapper) | Tests portieren | gleich |
| 3. Neu schreiben | U7 | Risiko für Formelsprache | keine | hoch | unklar |

## Begründung

Option 2 nutzt das vorhandene Sicherheitsnetz und macht die Formel-Logik serverfähig (Text rein,
Ergebnis raus). Option 1 lässt die Kopplung; Option 3 würde eine gewachsene, kryptische Syntax ohne
Not neu erfinden.

## Konsequenzen und Risiken

- **Kompatibilität**: Alte Formeln (gespeicherte JSONs) müssen weiter parsen; ein Korpus aus
  Bestandsformeln wird zum Test.
- **Renderer** bleibt UI; das Bild ist kein Server-Ergebnis (Server liefert Werte/Text).
- **Persistenz**: Gruppen/Formeln/Werte werden typisiert (ADR-0004), inklusive Migration.
- **`math_expressions`**: Wenn der eigene Parser reicht, entfällt eine Abhängigkeit; sonst Wrapper.
- **Performance**: Große Formelsätze und Interpolationen sind zeitaufwendig; es gibt keine Größenlimits (ADR-0043), nur das Zeitlimit der Jobs (ADR-0034).

## Umkehrbarkeit / Überprüfen, wenn

Mittel: Parser/AST sind Kern-API; ein Wechsel der Formelsprache bräuchte Migration. Überprüfen, wenn
der Bestand Formeln nutzt, die der neue Parser nicht abbildet (Korpus-Test).

## Annahmen

Q3 (Bestandstests migrierbar), Q-08 (Prototyp zeigt keinen Formelrechner). Keine neuen Annahmen.
