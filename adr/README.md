# ADR-Index und Kernentscheidungen

Status: Arbeitsdokument · Datum: 2026-12-01 · Betrifft: alle

Die 43 ADRs sind ausführlich; dieser Index verdichtet sie auf die **tragenden Entscheidungen** und
zeigt, welche ADRs nur Korrekturen oder Zwischenstände sind. IDs bleiben stabil; nichts wird
gelöscht, höchstens als „ersetzt“ markiert (AGENTS 12.1).

## 1. Der Kern (was das Projekt trägt)

| Thema | Entscheidung | ADRs |
|---|---|---|
| Neubau statt Umbau | Rebuild, Bestand als Referenz, Migration in Wellen | 0001 |
| Pakete/Schichten | `gcw_core` flutterfrei, `gcw_app`, `gcw_server`; Ports/Adapter | 0002 |
| Tool-Modell | ein Ordner, Definition/Modell/Logik/Texte; Generator statt Registry; strenge Schlüssel | 0003, 0021, 0028, 0036, 0038, 0039, 0040, 0041, 0042 |
| Körper | Form/Familie/Map/Painter/Table/File/Editor, `CustomBody` als Ausnahme | 0033, 0025 |
| Zustand | Records je Schlüssel, Tabs/Verlauf/Nutzung getrennt, Tabs persistiert | 0004, 0038 |
| Navigation | Pfad-URLs, Deeplinks, Tabs als `_tab`, Web-Rewrite | 0005 |
| UI | Rahmen + Renderer, Breakpoints, Tokens, sofortige Sprach-/Theme-/Schriftwechsel | 0006, 0032 |
| Fehler | `Result`/`AppException`, UI entscheidet, globaler Fang, Opt-in-Bericht | 0007 |
| i18n | `en.arb` im Tool-Ordner, Crowdin, Katalog generiert, Fallback Englisch | 0019, 0032 |
| Tests | vier Ebenen, Harnisch, Falltabellen, Architekturtests | 0009 |
| Server | derselbe Kern, REST/Jobs, problem+json, keine Auth im Auftrag | 0010, 0030, 0034 |
| Abhängigkeiten | Bordmittel zuerst, Wrapper für Plugins, Lock/Pins | 0011, 0027 |
| Spezialkomponenten | Daten im Kern, Renderer im Ordner `ui_kit/` (kein Paket), Adapter in `platform/` | 0012–0018 |
| Varianten/Pipeline | Flavors, `appFlavor`, CI-Stages | 0022, 0023 |
| Erweiterungspunkte | Beiträge A–D im Tool-Ordner, Generator sammelt | 0036 |
| Vereinfachungen | keine Limits, keine vertraulichen Daten, Mapbox-Token öffentlich, Systemzwischenablage wird gespeichert | 0043 (ersetzt 0037) |

## 2. Korrektur- und Zwischenstände

| ADR | Verhältnis | Warum im Index |
|---|---|---|
| 0024 | ersetzt durch 0044 (R6) | Sink/Token-Vertrag; seit R6 ein einheitlicher Lauf-Vertrag |
| 0031 | ersetzt durch 0032 | „eine Sprache“ betraf die Logik, nicht die UI |
| 0039 | Phase 2 in 0039 selbst | Typ-Zusammenführung ersetzt die Fabrik, nicht die Regel |
| 0040 | ergänzt 0021 | generierte Dateien werden nicht mehr eingecheckt |
| 0038 | ergänzt 0004/0005 | Tabs-Vorschau + Persistenz konkretisiert |
| 0041 | ergänzt 0011/0036/0038/0039/0040 | Korrekturen aus Review R3: Tab-IDs, `members_data.dart`, strenge Eingaben, OpenAPI, `material_ui` |
| 0043 | ersetzt 0037; ändert 0004/0005/0014/0020/0030 | Maintainer-Review 2026-12-02: keine Limits, keine vertraulichen Daten, Systemzwischenablage wird gespeichert, Capabilities nur reale Unterschiede, Mapbox-Token öffentlich |
| 0042 | ersetzt teilweise 0003/0028/0036/0037 | Korrekturen aus Review R4: Feldmodell `FieldSpec`/`FieldKind`, Tool-Arten `CalcTool`/`CodecTool` (`JobTool` seit R6 durch 0044 ersetzt), Einheiten/Konstanten/Alphabete |
| 0034 | ersetzt durch 0044 (R6) | `JobTool`/`Stream<JobEvent>` entfallen; Server-Job-Endpunkte bleiben als Abbildung (RUN-028/029) |
| 0044 | ersetzt 0024, 0034, `JobTool` aus 0042 | R6 Schritt 3: ein Lauf-Vertrag `run` für jedes Tool, `RunController` je Tab, `checkpoint()`, `runMode`, Server `200`/`202` |
| 0045 | verfeinert 0002/0003/0026/0033 | Regelfall Ordner im Kern + GUI als Daten; V5 (`logic`/`ui`-Pakete) nur für Eigen-View, Spike S-14 offen |
| 0046 | verfeinert 0020/0030 | `ToolOutput`: exakter Kopierwert, getrennter Anzeigewert, `CustomOutput`, Server-JSON |
| 0047 | erweitert 0033, 0025 | `CustomBody.kind` (`input`/`output`/`full`), `ToolViewBuilder`, `SymbolTableBody`; „≤ 15“ nur Richtwert |
| 0048 | verfeinert 0005/0038/0004 | Navigationsstapel je Tab, `OpenToolAction`, Record `v2` |
| 0049 | verfeinert 0038/0005 | Tabs als Bottom-Sheet, Textvorschau, Menü-Experiment, QR nur wenn passend |
| 0050 | verfeinert 0004 | einheitlich `shared_preferences` (`WithCache`), Index im Speicher, `RecordStore` nur bei `QuotaExceededError` |
| 0051 | verfeinert 0045/0047/0021 | R6 Schritt 6b: `view.dart`/`painter.dart` im gespiegelten App-Ordner, generierte deferred `custom_views.g.dart`, Lazy Loading mit Platzhalter; Symboltabellen: Kern liefert Daten (`SymbolEntry.image`), Maler in der UI |
| 0052 | verfeinert 0042/0044/0046/0048 | R6 Schritt 6b-B: `FileFieldKind`, `FileValue`/`AssetRef`/`AssetStore` (RAM je Tab, nie serialisiert), `BinaryOutput`, `FilePickerPort`, Datei als Base64 im Server, `ctx.partial` (Abbruch verwirft das Teilergebnis), `flag_lookup` ist `omitted` |
| 0053 | verfeinert 0044/0034/0010 | R6 Schritt 6b-C: Server führt jeden Tool-Lauf in einem eigenen Isolate aus (`GCW_ISOLATE`, Standard an); Zeitlimit und `DELETE` beenden den Isolate hart (auch synchrone Tools); Web bleibt kooperativ; `dart:isolate` nur im Server (ARCH-019) |

## 2a. Pflicht-Lesepfad (höchstens sechs ADRs)

Wer am Neubau mitarbeitet, liest **zuerst nur diese sechs** ADRs. Sie tragen die heutige Architektur; die übrigen
sind Begründungen, Korrekturen oder Details und werden nur bei Bedarf gelesen (Anforderung „Pflicht-Lesepfad“ in
[`anforderungen.md`](../anforderungen.md), Abschnitt 13).

| # | ADR | Worum es geht |
|---|---|---|
| 1 | [ADR-0002](ADR-0002-schichten-pakete.md) | drei Pakete, flutterfreier Kern, Abhängigkeitsregel |
| 2 | [ADR-0042](ADR-0042-feldmodell-tool-arten.md) | Tool = Definition (Daten) + Verhalten; Feldmodell, zentrale Prüfung |
| 3 | [ADR-0044](ADR-0044-einheitlicher-lauf-vertrag.md) | ein Lauf-Vertrag für jedes Tool: Fortschritt, Abbruch, Lauf gehört dem Tab |
| 4 | [ADR-0045](ADR-0045-ordner-pro-tool-paketschnitt.md) | ein Ordner pro Tool im Kern; wann ein zweiter Ort in der App nötig ist |
| 5 | [ADR-0047](ADR-0047-body-varianten-komplexe-ein-ausgabe.md) | Standardformular, eigene Ein-/Ausgabe-Views, Symboltabellen |
| 6 | [ADR-0048](ADR-0048-navigation-von-tool-zu-tool.md) | Tabs mit Navigationsstapel, Tool-zu-Tool-Navigation |

Pflege: Ersetzt ein neuer ADR einen dieser sechs, tritt er an dessen Stelle; die Liste bleibt bei höchstens sechs.

## 3. Lesereihenfolge für Neueinsteiger

1. `ADR-0001` (Rebuild) → `ADR-0002` (Pakete) → `ADR-0003` (Tool).
2. `ADR-0039` (Tool-Vertrag) → `ADR-0038` (Tabs) → `ADR-0004` (Zustand).
3. `ADR-0005` (Navigation) → `ADR-0006` (UI) → `ADR-0032` (Sprache/Theme).
4. `ADR-0007` (Fehler) → `ADR-0009` (Tests) → `ADR-0010`/`0034` (Server/Jobs).
5. `ADR-0036` (Erweiterungen) → `ADR-0043` (Vereinfachungen; ersetzt `ADR-0037`) → `ADR-0040` (Generator) → `ADR-0041` (Korrekturen R3) → `ADR-0042` (Korrekturen R4) → `ADR-0044` bis `ADR-0050` (R6 Schritt 3: Lauf, Ordner, Ausgabe, Body, Navigation, Tabs, Persistenz) → `ADR-0051` (generierte Views, Symbol-Maler) → `ADR-0052` (Dateien, Bilder, Teilergebnisse) → `ADR-0053` (Server-Isolate).

## 4. Warum nicht alles zusammengeschmolzen?

Mehrere ADRs dokumentieren **verworfene Alternativen** und die Begründung. Sie zu löschen würde die
Entscheidungsgeschichte und die Review-Rückverfolgung zerstören. Die Verdichtung passiert hier im
Index; die Einzel-ADRs bleiben Nachschlagewerk. Wer eine Entscheidung ändert, legt einen neuen ADR an
und markiert den alten als „ersetzt durch“ – nie durch stilles Umschreiben.
