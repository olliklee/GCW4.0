# Autoren-Brief für Handbuchkapitel (Runde R4)
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Arbeitsdokument · Datum: 2026-12-02 · Betrifft: alle

Pflichtlektüre vor dem Schreiben: `refactoring/arc/handbuch/anforderungen-handbuch.md` (HB-01 … HB-41).

## 1. Harte Regeln

- Schreiben **nur** in die zugewiesenen Dateien unter `refactoring/arc/handbuch/src/`. Nichts anderes ändern,
  keine Builds, keine `flutter`/`dart`-Befehle, keine Dateien löschen. Lesen nur innerhalb `C:\workspace\GCWizard`.
- Nichts erfinden. Namen, Pfade, Befehle, Regel-IDs am Code bzw. an der Spezifikation prüfen.
- **Keine Längenbegrenzung (HB-05):** Erkläre jedes Konzept so ausführlich, wie es zum Verstehen nötig ist.
  Erklärender Fließtext schlägt Stichwortlisten. Nur unnötiger Text ist verboten.
- Eine Zieldatei kann einen unvollständigen Entwurf aus einem abgebrochenen Lauf enthalten: prüfen,
  Brauchbares übernehmen, fertigstellen.
- Sprache Deutsch, Code-Bezeichner Englisch. Keine Füllsätze, keine Marketingsprache, keine Em-Dash-Ketten.

## 2. Kapitelkopf (genau so)

```text
# NN · Titel
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: <R-IDs>
Verbindlich: [`spec/02-tool.md`](../spec/02-tool.md) (TOOL-…), [ADR-0042](../adr/ADR-0042-feldmodell-tool-arten.md), …
```

Danach: ein Absatz „Worum es geht und was du danach kannst“, dann nummerierte `##`-Abschnitte.

## 3. Syntax, die der Builder versteht

| Element | Schreibweise |
|---|---|
| Code mit Highlighting | Fence mit Sprache: ```` ```dart ````, ```` ```powershell ````, ```` ```json ````, ```` ```yaml ```` |
| Diagramm | ```` ```mermaid ```` und als erste Zeile darin `%% caption: <Bildunterschrift>`; breite Abläufe `flowchart TB`; ≤ 15 Knoten; konservative Syntax (keine Sonderzeichen in Knoten-IDs, Beschriftungen in `["…"]`) |
| Ein Bild | `!shot[proto](proto-rot13-result "Bildunterschrift")` |
| Zwei Bilder nebeneinander | `!shots[proto](proto-a "…"; proto-b "…")` |
| Breites Bild | `!wide[proto](proto-start-expanded "…")` |
| UI-Zielbild | `!shot[ui](tabs-handy "…")` (Namen siehe unten) |
| Hinweis-Kasten | Zeilen mit `> ` |
| Tabellen | GitHub-Markdown |

Bildunterschriften: kein `?` zwischen Buchstaben, keine doppelten Anführungszeichen `"` im Text
(typografische „…“ sind erlaubt). Jedes Bild existiert hell und dunkel; nur den Basisnamen angeben.

## 4. Links

| Ziel | Link aus `src/*.md` |
|---|---|
| anderes Kapitel | `[Kapitel 31](31-tool-modell.md)` |
| Spezifikation | `[TOOL-024](../../spec/02-tool.md)` |
| ADR | `[ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)` |
| Anforderung | `[T1](../../anforderungen.md)` |
| Prototyp-Datei | `` [`run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/math/divide/run.dart) `` |
| UI-Handbuch (eingebettet) | `[UI-Handbuch: Konzepte](ui/10-konzepte.html)`; Kapitel: 00-start, 10-konzepte, 11-konzepte-rahmen, 12-tool-modell, 20-design, 30-flutter-grundlagen, 40-objektkatalog, 41-katalog-eingabe … 49-katalog-abloese, 50-bildschirme, 60-tools-bauen, 61-ausnahmen-liste, 70-testen, 80-mit-ai-arbeiten, 90-referenz |
| UI-Spezifikation | `[05-app-rahmen.md](../../../ui/doc/spec/05-app-rahmen.md)` (Pfad relativ: `../../../ui/doc/spec/…`) |

## 5. Screenshots

**Prototyp** (`proto-…`, je hell/dunkel): start-compact (Startseite Handy mit 4 Zielen unten), start-expanded
(breit: Seitenleiste, Liste, Spalte „Offene Tools“ mit 2 Tabs), start-de (Startseite deutsch), tool-medium
(ROT-13 in 900 dp, zweispaltig), rot13-result, base64-decode, divide-error (Fehler am Feld „Denominator“ und im
Ergebnis), divide-error-de, family-members (Mitgliederliste Zahlenfolgen), family-result (Fibonacci n=10 → 55),
sequence-find (Primzahlen „Find value“ 11 → 4), sequence-error (Position 1.5 → „Please enter a whole number.“ am
Feld), coord-dmm (DMM-Teilfelder vorbefüllt, Standardformat aus Einstellungen), coord-gk (Gauß-Krüger mit
Untertyp), multitool, job-progress (Fortschrittsbalken + Cancel), unit-converter (100 °C → 212 °F), constants
(c = 299792458 m/s), alphabet-values (GRÜSSE, deutsches Alphabet), nav-tools (Tools-Seite mit Gruppen), favorites,
tabs-page (Tabs-Seite mit 2 Tabs, Schließen-Knöpfen), tabs-compact (geöffneter Tab auf dem Handy, Zurück-Pfeil,
Stern, Schließen), tabs-expanded (Seitenleiste mit „OPEN TOOLS“, aktiver Tab markiert), settings, history.

**UI-Zielbild** (`ui`): einstellungen-sheet-handy, favoriten-handy, liste-alle-handy, liste-alle-web,
liste-favoriten-chip-handy, liste-haeufig-handy, liste-optionen-sheet-handy, liste-suche-handy, liste-zuletzt-handy,
menue-erfahren-handy, menue-neu-handy, nav-handy-leiste, nav-web-seitenleiste, sheet-info-handy, sheet-mehr-handy,
sheet-teilen-link-handy, sheet-teilen-qr-handy, sheet-verlauf-handy, start-anpassen-sheet-handy,
start-erfahren-handy, start-erfahren-web, start-neu-handy, start-neu-web, suche-leer-handy, suche-treffer-handy,
suche-treffer-stichwort-handy, symboltabellen-raster-handy, tabs-handy, tabs-leer-handy,
tool-caesar-einstellungen-handy, tool-caesar-handy, tool-caesar-web, tool-neu-handy, tools-wurzel-handy,
willkommen-handy, zwischenablage-editor-handy, zwischenablage-sheet-handy.

## 6. Architektur-Stand (Kurzfassung, Details im Code)

Prototyp: `refactoring/arc/prototype/` (pub workspace) mit `packages/gcw_core` (reines Dart), `gcw_app`
(Flutter, `package:material_ui`), `gcw_server` (nur `dart:io`). 11 Tools: rotation_rot13, base64 (Codec),
divide, flag_lookup (Asset), coordinate_format, multi_tool, number_sequences (Familie), slow_counter (Job),
unit_converter, constants, alphabet_values. Tests: Kern 76, Server 20, App 58.

- **Feldmodell** (`gcw_core/lib/src/fields.dart`, ADR-0042): `FieldSpec(id, labelKey, kind, {sensitive, defaultValue})`;
  `sealed class FieldKind` mit `TextFieldKind(multiline)`, `IntegerFieldKind(min,max)`, `DecimalFieldKind`,
  `FlagFieldKind`, `ChoiceFieldKind(List<Choice>)`, `MultiFieldKind(List<Choice>)`, `CoordinateFieldKind`,
  `UnitFieldKind(category | categoryField)`, `AlphabetFieldKind`. `Choice(id, labelKey)`. `validateValues` prüft
  zentral und liefert `FieldValues` (Getter `text`, `integer`, `decimal`, `flag`, `choice`, `choices`, `unit`,
  `alphabet`, `member`, `mode`, `format`, `subtype`) oder genau einen Fehler: `error_field_missing`, `_type`,
  `_integer`, `_range`, `_unknown`, `error_choice_unknown`, `error_member_unknown`, `error_coordinate_format`.
  Reservierte Schlüssel `member`, `mode`, `format`, `subtype`.
- **Tool-Vertrag** (`src/tool.dart`): `ToolDefinition` (nur Daten: id, titleKey, category, body, codec,
  longRunning, server, keywords, groups, order; Getter `acceptedKeys`); `ToolBody` sealed: `FormBody(fields)`,
  `FamilyBody(members, fields)`. `sealed class Tool<M>` mit `create(FieldValues) → M`; Arten `CalcTool`
  (`run(model, ctx) → FutureOr<Result<ToolOutput>>`), `CodecTool` (`encode`, `decode`), `JobTool`
  (`runJob → Stream<JobEvent>`). `ToolEntry(tool).runValues(values, ctx)`: prüfen → `create` → `switch` über die Art.
  `createEntry()` top-level in jedem `run.dart`.
- **Generator** `gcw_core/tool/gen.dart` (nur `dart:io`): `tool_summaries.g.dart` (`toolDefinitions` +
  `loadTool` mit `deferred`-Import je Tool), `tool_entries.g.dart` (alle Tools sofort; Server/Tests),
  `texts.g.dart`/`texts_<locale>.g.dart` (`englishTexts`, `supportedLocales`, `loadTexts`), je Erweiterungspunkt
  `<punkt>_registry.g.dart`: `coordinateFormats`, `unitCategories`, `constants`, `alphabets` aus
  `tools/**/contrib/<punkt>.dart` (Liste `<camelCase(punkt)>Contributions`). `--check` vergleicht.
- **Familien**: `members_data.dart` (`const List<Choice>`) + `members.dart` (`Map<String, Funktion>`);
  Zahlenfolgen-Abfragen `query` nth/find, `findInSequence` in `src/sequence_family.dart`.
- **Einheiten/Konstanten/Alphabete**: `src/units.dart` (`UnitCategory`, `UnitInfo(factor, offset)`, `convertUnit`),
  `src/constants.dart` (`ConstantInfo`), `src/alphabets.dart` (`AlphabetInfo.valueOf`).
- **Gruppen** `src/groups.dart` `toolGroups` (order, dann id); Gruppen-ID = Textschlüssel `group.<name>`.
- **App** (`gcw_app/lib`): `main.dart` (Fehler-Hooks `installErrorHandlers`, `showErrorDialog` mit Sperre und
  `scheduleFrame`, `errorPlaceholder`; `PrototypeApp` hält Sprache/Theme/Schriftstufe), `tab_host.dart`
  (Rahmen: `AppDestination` start/tools/favorites/tabs, `NavigationBar` compact, `_Sidebar` 248 dp mit
  „Open tools“ und „Menu“, `IndexedStack`, Deeplink), `src/tool_page.dart` (setzt `ToolForm`, `buildField`,
  `JobController`, `GcwResultView` zusammen), `src/tool_form.dart` (`ChangeNotifier`, Startwerte, `values()`,
  `snapshot()`), `src/fields/field_renderer.dart` (`switch` über `FieldKind`), `coordinate_field.dart`,
  `multi_select_field.dart`, `src/tabs_controller.dart` (Vorschau, Tabs per ID, `closeTab`, `leaveTool`),
  `src/favorites.dart` (`v1/favorites`), `src/history.dart`, `src/usage.dart`, `src/l10n.dart`
  (`tr(locale, key)`, `ensureLocale`), `src/services.dart` (Composition Root `AppServices`),
  `src/destination_pages.dart` (Tools-, Favoriten-, Tabs-Seite), `src/home_page.dart` (Start + Suche),
  `src/result_view.dart` (`formatNumber`), `src/deeplink.dart` (`parseToolLink`), `src/settings_page.dart`.
- **Server** (`gcw_server/lib`): `server.dart` (`startServer`, `GcwApi.handle` mit Pattern-`switch` über
  Methode+Pfad), `src/config.dart` (`ServerConfig.fromEnvironment`), `src/jobs.dart` (`JobRegistry`),
  `src/json.dart` (`outputJson`, `statusFor`, `problemJson`), `src/openapi.dart` (`inputSchema`, `fieldSchema`).
- **Tests**: Kern `test/support/run_tool.dart` (`runOk`, `runErr`), `fields_test.dart`, `family_coords_test.dart`,
  `registry_coverage_test.dart`, `members_consistency_test.dart`, `architecture_test.dart`; App
  `test/support/pump.dart` (`pumpTool`, `pumpApp`, `enter`, `run`, `choose`), `field_renderer_test.dart`
  (generisch je Tool + fachlich), `tool_form_test.dart`, `app_test.dart`, `tabs_controller_test.dart`.
- Neue Spec-Regeln R4: TOOL-043/044, UI-025/026, EXT-038–041, STATE-034/035, BUILD-027, ERR-020/021, DELTA-032/033.
