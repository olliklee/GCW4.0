# ADR-0042: Feldmodell, Tool-Arten und Daten-Erweiterungspunkte (Korrekturen R4)
Status: Vorschlag (Tool-Art `JobTool` ersetzt durch ADR-0044)   Klasse: C   Datum: 2026-12-02
Betrifft: T1, T3, T4, T5, U1, U2, U5, Q1, Q2, P2 · Ersetzt teilweise: ADR-0003 (Feldmodell), ADR-0028 (`parse`/Runner), ADR-0036 (Mitgliederdaten), ADR-0037 (App-Adapter)
Hinweis: KI-unterstützter Entwurf, nicht reviewt

## Entscheidung

1. **Feldmodell:** Eingaben sind Daten: `FieldSpec(id, labelKey, kind, {defaultValue})` mit einer
   `sealed class FieldKind` (Text, Integer, Decimal, Flag, Choice, Multi, Coordinate, Unit, Alphabet).
   Der Kern prüft Rohwerte **einmal zentral** (`validateValues`) und gibt dem Tool typisierte `FieldValues`.
2. **Tool-Arten als Typ:** `sealed class Tool<M>` mit genau drei Arten `CalcTool` (`run`), `CodecTool`
   (`encode`/`decode`) und `JobTool` (`runJob`). Ein Tool implementiert nur `create(FieldValues) → M`
   und seine Fachfunktion(en); kein `parse`, kein Modus-Parameter, kein `schema`-Platzhalter.
3. **Drei neue Daten-Erweiterungspunkte:** Einheiten (`contrib/unit_categories.dart`), Konstanten
   (`contrib/constants.dart`), Alphabete (`contrib/alphabets.dart`) – reine Datensätze, vom Generator
   gesammelt, über `UnitFieldKind`/`AlphabetFieldKind` in jedem Tool nutzbar.
4. **Aufgeräumt:** `ToolSummary` entfällt (App nutzt `toolDefinitions`), `codecModeField` wird zum festen
   Schlüssel `mode`, Familien- und Decoder-Daten sind `Choice`, Rahmen-Texte kommen aus `common_en.arb`,
   ein `SecretStore`-Adapter entfällt (ersetzt durch ADR-0043).

## Kontext

Review R4 ([`review/review-extern-r4.md`](../review/review-extern-r4.md)) fand zwei konkurrierende Tool-Modelle (Spezifikation:
`ToolField<T>`/`parse`; Prototyp: `parse` je Tool mit handgeschriebenen Typprüfungen), fehlende
Erweiterungspunkte für Einheiten, Konstanten und Alphabete (im Bestand 16 Einheitenkategorien in
`unit_converter/logic/`, `gcw_unit_input` in 11 Dateien, `alphabet_values/logic` in 7 Dateien, Messung in
[`bestand.md`](../bestand.md)), Rahmen-Texte im Dart-Code und einen ungenutzten Adapter. Die UI-Spezifikation schlägt
`ToolField<T> extends ValueNotifier` vor (FW-9, FW-11).

## Optionen (höchstens 3)

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| a) `FieldSpec` + sealed `FieldKind`, zentrale Prüfung im Kern | T1, T5, U2, Q1, P2 | hoch: ein Tool schreibt keine Prüfung | keine | Felder 1:1 aus Bestand ableitbar | Definitionen `const`, keine Logik im Start |
| b) `ToolField<T> extends ValueNotifier` (UI-Spec FW-11) | U2, Q1; **P2 verletzt** | mittel | Flutter im Kern | gleich | gleich |
| c) wie bisher `parse` je Tool | T1, P2; Q1 nur per Disziplin | niedrig: 800 × Typprüfung | keine | hoch | gleich |

## Begründung

- Option b bringt `ValueNotifier` (Flutter) in den Kern und bricht den Server (P2, ARC-001) – K.-o.
- Option c lässt jede Typprüfung bei 800 Tools von Hand schreiben; Fehlercodes driften (R4-Befund).
- Option a erfüllt FW-9/FW-11 sichtbar gleich (dieselben Widgets, siehe [`spec/05-ui.md`](../spec/05-ui.md) UI-023): Der
  reaktive Zustand liegt in der App (`ToolForm`, `ChangeNotifier`), der Kern kennt nur Beschreibung und Werte.
  Die Abweichung steht als DELTA-032 in [`spec/13-ui-delta.md`](../spec/13-ui-delta.md).
- Tool-Arten als Typ statt Schalter erfüllen T5 („sauber unterscheidbar“) und Liskov: App und Server
  rufen nur `ToolEntry.runValues`, der `switch` über die sealed Art ist vom Compiler vollständig geprüft.
- Einheiten/Konstanten/Alphabete als **Daten** (Faktor + Offset statt Funktion) dürfen in Definitionen
  stehen, ohne TOOL-023 zu verletzen, und sind im Server als Enum veröffentlicht.

## Konsequenzen und Risiken

| Konsequenz | Regel |
|---|---|
| Neue Feldart = neue Unterklasse + je ein Fall in Prüfung, Renderer, OpenAPI (Compiler erzwingt) | TOOL-004, UI-023 |
| Startwerte nur ausdrücklich (`defaultValue`), sonst Pflichtfeld (`required` im OpenAPI) | TOOL-043 |
| Fehlercodes der Prüfung sind fest: `error_field_missing/type/integer/range/unknown`, `error_choice_unknown`, `error_member_unknown`, `error_coordinate_format` | TOOL-039 |
| Gruppen-IDs sind statische Textschlüssel `group.<name>` | TOOL-012, L10N-002 |
| Abfragen einer Familie (n-te Zahl, Vorkommen) stehen einmal im Familienvertrag | TOOL-013 |
| Risiko: Feldarten, die der Bestand braucht und die noch fehlen (Datum, Farbe, Datei, Liste) | DELTA-032, A-24 |

## Umkehrbarkeit / Überprüfen, wenn:

Eine Bestandsgruppe von Tools sich nicht mit den neun Feldarten plus `CustomBody` abbilden lässt
(Pilotmigration). Dann neue Feldart ergänzen, nicht `parse` zurückholen.

## Annahmen (→ [`offene-fragen.md`](../offene-fragen.md))

A-24: Datum/Zeit, Farbe, Datei und Schlüssel-Wert-Listen (FW-9 `dateTime`, `keyValues`, `stringList`)
werden als weitere `FieldKind` ergänzt, sobald das erste migrierte Tool sie braucht.
