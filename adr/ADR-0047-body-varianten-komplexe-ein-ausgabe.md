# ADR-0047: Body-Varianten für komplexe Eingabe/Ausgabe und Symboltabellen

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: C   Datum: 2026-12-07   [R6-S3]
Betrifft: T1, T4, T6, U1, U7, P2, P5
Erweitert: ADR-0033 (Body-Familie; die Grenze „≤ 15“ entfällt als Regel), ADR-0025 (Symboltabellen). Review R6 Punkte 4 und 11.

## Entscheidung

1. **Wo eine komplexe View beschrieben wird:** `CustomBody` mit einer View in `gcw_app`, registriert **über die Tool-ID** (generierte, deferred `custom_views.g.dart`, NAV-016).
   Der Autor schreibt `tools/<id>/view.dart` (gespiegelter Pfad, bis V5 gemessen ist, ADR-0045) und implementiert `ToolViewBuilder`.
2. **Klare Trennung dreier Arten** (`CustomBody.kind`):

   | Art | Beispiel | Eigene Eingabe | Eigene Ausgabe |
   |---|---|---|---|
   | `input` | Enigma-Walzenstellung: eigene Eingabe, trotzdem Codec mit Standard-Ausgabe | ja | nein (`ToolOutput` Standard) |
   | `output` | Türme von Hanoi: Standard-Felder, Visualisierung + Zugliste | nein | ja (`CustomOutput`, ADR-0046) |
   | `full` | Karte, Formelrechner, Wherigo-Analyzer, Spielfelder | ja | ja |

3. **Was Standard bleibt, auch bei eigener View** (damit Tabs, Verlauf, Teilen gratis sind): Felder im Modell (`fields` = Snapshot, JSON-serialisierbar), der Lauf-Vertrag (ADR-0044),
   `ToolOutput` mit `copy`/`display` (ADR-0046), Tab-Vorschau (ADR-0049), Verlauf, Deeplink/Teilen, Fehlerdarstellung, Server-Schnittstelle (`run`, UI-019).
   Die View hält **keinen eigenen persistenten Zustand**: alles, was wiederherstellbar sein soll, steht in `values`.
4. **Schnittstelle `ToolViewBuilder`** (in `gcw_app`, schmal, ISP):

   ```dart
   abstract interface class ToolViewBuilder {
     Widget build(BuildContext context, ToolViewController c);                    // Eingabe (input/full)
     Widget? buildOutput(BuildContext context, ToolOutput out, ToolViewController c); // output/full
     TabPreview? previewOf(Map<String, Object?> values);                          // nur Text, ADR-0049
   }
   // ToolViewController: values (lesen), setValue(id, v), runState/output (nur lesen), start()/cancel(), openTool(OpenToolAction)
   ```
5. **Obergrenze „CustomBody ≤ 15“ (Q-11) entfällt als Regel.** Der Maintainer verlangt keine Größen-/Mengenlimits für Daten; hier ist es eine **Entwurfsrichtlinie (Richtwert, ANNAHME A-31)**:
   wenige Dutzend `CustomBody`-Tools sind ein Signal, nicht ein Fehler. TOOL-029/CHK-037 ENTFALLEN, ersetzt durch BODY-007 (SOLL).
6. **Neue Variante `SymbolTableBody` für die ~372 nahezu gleichen Symboltabellen** (daten­getrieben; Server: `omitted`, ADR-0030):
   `assetFolder`, `alphabet` (Symbolschlüssel → Bild), `config` (die heutigen Schlüssel: `case_sensitive`, `keep_case`, `ignore`, `translate`, `translation_prefix`, `special_mappings`;
   Beleg: `lib/tools/symbol_tables/_common/logic/symbol_table_data.dart` Z. 23–29). **Haken für die wenigen Ausnahmen**, benannt:
   (a) **Sonderverschlüsselung mit eigener Berechnung**: die heutigen 8 Ordner `special_encryption_painters/` (`colorhoney`, `colortokki`, `default`, `paint_data`, `puzzlecode`, `sizes`, `stipplecode`, `tenctonese`) liefern eine `encodeHook`-Funktion, die ein Bild statt Einzelsymbole malt;
   (b) **Sonderreihenfolge** (`sortHook`; heute `specialSortNoteNames`, `specialSortNoteValues`, `specialSortTrafficSignsGermany` in `symbol_table_data_specialsorts.dart`);
   (c) **Sonderkonfiguration** über `config` (z. B. `special_mappings`). Alle Haken sind Funktionen in `hooks.dart` des Tabellen-Ordners (kein `run.dart`, TOOL-037; nicht in der Definition, TOOL-023).
   `SymbolTableBody` ersetzt `body: SymbolTableView` (TOOL-037, TOOL-032 → BODY-009/010). Prototyp: kein Symboltabellen-Code vorhanden (`gcw_core/lib/src/symbols.dart` nur `SymbolEntry`; `flag_lookup` als `FormBody`): Schritt 4/5 baut höchstens einen Beispiel-Body.

## Kontext

ADR-0033 zählt 72 UI-Ausnahmen + 33 Karten-Tools (Voll-Review); nach den Body-Typen bleiben ~15 echte Ausnahmen (Schätzung, **unverifiziert**). R6 fragt, wo komplexe Ein-/Ausgabe
beschrieben wird und wie sie Tabs/Verlauf/Teilen behält. ADR-0025 beschreibt Symboltabellen als Ordner mit `config.file` (85 von 374 haben sie, `bestand.md`).

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A. alles `CustomBody` | T1 teils | 100+ Views | keine | 105+ Views | Bundle wächst |
| B. **Body-Familie + `CustomBody.kind` + `SymbolTableBody`** | T1, T6, U1, U7, P5 | wenige Views, 372 Tabellen als Daten | keine | mittel | deferred je View |
| C. View im Tool-Ordner (V5 für alle) | T1 | 1.600 Pakete, ungemessen | Workspace | hoch | unbekannt |

## Begründung

B ist die kleinste Erweiterung von ADR-0033: Es braucht nur `kind` und eine Schnittstelle, und es bewahrt für jedes Tool dieselben Standardleistungen. `SymbolTableBody` fasst 372 Fälle
in einen Daten-Body mit drei benannten Haken zusammen.

## Konsequenzen und Risiken

- `FormBody`/`FamilyBody` bleiben die einzigen Bodies im Prototyp; `CustomBody` und `SymbolTableBody` sind Zielbild (Schritt 5 baut ein Beispiel, ANNAHME).
- Test je `CustomBody`: Snapshot-Roundtrip (Werte → Tab → Neustart → Werte), Vorschau, Standard-Lauf (BODY-004).
- Risiko: Viele Haken machen `SymbolTableBody` zu einem zweiten `CustomBody`; Auslöser für neuen ADR: mehr als ca. 20 Tabellen mit Hook.

## Umkehrbarkeit / Überprüfen, wenn

Hoch. Überprüfen, wenn die Haken-Liste wächst oder V5 gemessen ist (ADR-0045).

## Annahmen (→ [`offene-fragen.md`](../offene-fragen.md))

A-31 `CustomBody`-Richtwert statt Grenze; A-41 Hook-Namen `encodeHook`/`sortHook` und die Zuordnung der heutigen Ausnahmen (Zählung aus dem Bestand, nicht je Tabelle geprüft).
