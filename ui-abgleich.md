# UI-Abgleich – `refactoring/ui/` gegen den Architektur-Auftrag

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Runde 4.1, geprüft) · Datum: 2026-12-01 · Betrifft: U1–U7, T1–T6, Q1–Q4, P1–P5

## 1. Lesart und Rangfolge

`refactoring/ui/` ist **führend für alles, was Nutzer sehen und bedienen** (AGENTS Abschnitt 3, Rang 1).
Seine Technikvorschläge sind **Rang 3, nicht bindend**: Sie werden gegen Abschnitt 4 geprüft. Die dortige
Architektur ist bereits sehr weit ausgearbeitet ([`spec/01-architektur.md`](spec/01-architektur.md) mit 93 Regeln, `03-framework.md`
mit Tool-Vertrag, `06-zustand.md` mit Speicher/Tabs, `09b` mit 25 Familien und 118 Auswahlgruppen).
Sie ist als **Entwurf einer reinen GUI-App** gedacht; die Server-Variante (P2) ist dort bewusst
ausgeklammert (D15). Daraus folgen die Abweichungen in §4.

Kurzurteil: **Übernehmen kann die Architektur sehr viel** (Tool-Vertrag, Familien, Auswahlgruppen als
Daten, typisierte Fehler, Tab-Snapshots, Capabilities, ARB, Lazy Loading). **Abweichen muss sie** dort,
wo der Auftrag mehr verlangt als eine GUI-App: flutterfreier Kern für den Server, Tool-Ordner als
einzige Quelle (T1), Build-Varianten (P1) und explizite Reihenfolgen (T3).

## 2. Übersicht

| Bewertung | Anzahl | Beispiele |
|---|---|---|
| Übernehmbar | 19 | Tool-Vertrag, ToolModel/Felder, Result/ErrorCenter, Tab-Snapshots, Capabilities, ARB, Lazy Loading, WindowClass, Gcw-Tokens |
| Übernehmbar mit Ergänzung | 8 | Encode/Decode-Vertrag (T5), Reihenfolge (T3), Server-Schema (P2), Varianten (P1), Feldtransfer (U3) |
| Abweichung nötig | 8 | flutterfreier Kern als eigenes Paket, ARB je Tool statt zentral, Registry generiert statt Liste, Assets, CSV-Wahrheiten, `foundation` im Modell, Server-Einstiegspunkt, Body als Daten |
| Widerspruch (geklärt) | 5 | W1–W5: Prototyp/Spec, Server, Assets, App-IDs, i18n (siehe §6) |

## 3. Was die UI-Spezifikation besser macht als der Bestand (übernehmen)

| Thema | UI-Vorgabe | Warum architektonisch richtig |
|---|---|---|
| Tool-Vertrag | `ToolField<T>`, `ToolModel`, `ToolDefinition<M>`, `ToolEntry` (`03-framework.md` §2–§5) | Feld-IDs + serialisierbarer Snapshot lösen U2, U3, P2 und Q3 gleichzeitig |
| Familien | 25 Familien, eine View, Parameter je Mitglied (`09b` §2, FW-93–98) | Genau T4: neue Zahlenfolge = Datensatz, nicht fünf Widget-Klassen |
| Auswahlgruppen | 118 Gruppen als Daten, keine handgeschriebenen Listen (FW-99–104) | Ersetzt `NumberSequenceSelection` & Co. und macht T3 explizit möglich |
| Symboltabellen | `SymbolTableDefinition`, eine View, flache Assets (FW-105–111) | Ersetzt 372 Registry-Einträge und `part`-Ketten |
| Tabs | `TabsController` mit Snapshot, `pristine`, Persistenz (ST-96–120) | Deckt U3 vollständig, inklusive Neustart (`sensitive` entfällt, ADR-0043) |
| Fehler | `AppException` (sealed), `Result<T>`, `ErrorBoundary`, `ErrorCenter`, `AppLog` (`07-fehler.md`) | Deckt Q1 präziser als jede Eigenlösung |
| Fähigkeiten | `Capability` mit `requires`/`optional` (A4/A50) | Trennt Tool von Plattform (U1/P2) |
| Lazy Loading | `deferred as` je Tool-Modul (ARC-54–61, D11/A12) | Notwendig für P4; heute 0 Importe |
| Layout | `WindowClass`, `ToolPage`, `PinnedResultBar` | Eine GUI für alle Größen (U1) |
| Theme | `GcwTokens`, `GcwMetrics` (`02-theme-schrift-sprache.md`) | Ersetzt `gcwTextStyle()` mit festem Roboto (U6) |
| Tests | Harnisch `pumpTool(tester, tool, start: …)` (D12, `10-tests.md`) | Deckt Q2; heute **0 aktive** UI-Tests |
| Start/Storage | Bootstrap-Reihenfolge, Safe-Mode, `KeyValueStore` (ARC-76–87) | Deckt U4/Q1, ohne SQLite (D8) |

## 4. Abweichungen mit Begründung

### Abw-01 · Server-Variante (D15 vs. P2)

- **UI-Vorgabe:** D15: „`gcw_server` … nicht Teil dieser Spezifikation"; ARC-21: `gcw_server/` ist nicht
  Teil der App.
- **Auftrag:** P2 verlangt die Server-Variante **vollständig** (Einstiegspunkt, Ein-/Ausgabeschema je Tool,
  Fehlerabbildung, Konfiguration) und im Prototyp als Beleg.
- **Befund:** `gcw_server` importiert heute `application/webapi/deeplinks/deeplinks.dart`, also Flutter-UI;
  nur 5 von 1.056 Tools sind erreichbar; Fehler werden zu `null`/404.
- **Abweichung:** Die Architektur führt einen **flutterfreien Kern als eigenes Dart-Paket**
  (`packages/gcw_core`), den App (`packages/gcw_app`) und Server (`packages/gcw_server`) gemeinsam
  nutzen; ein Pub-Workspace hält Lockfile und Auflösung zusammen (Q-09). Der Server bekommt einen
  eigenen Einstiegspunkt und ein aus `ToolField` abgeleitetes JSON-Schema. **Umfang (Q-02):** alle
  schemafähigen Tools, nicht unterstützte sind `omitted` (404); kurze Tools synchron, lange als Job (ADR-0034).
  Die UI-Spezifikation bleibt für die GUI zuständig; D15 wird als reine Scope-Notiz gelesen, nicht als
  Architekturentscheidung.
- **Begründung:** Ohne Paketgrenze ist „flutterfrei" nicht prüfbar; der heutige Server beweist das
  Gegenteil. P2 ist ausdrückliche Maintainer-Vorgabe und höherrangig als D15 (Rang 2 vs. 3).
- **Konsequenz:** ADR-0002 (Schichten/Pakete) und ADR-0010 (Server) müssen die Paketgrenze festlegen;
  `ARC-25` (nur fünf Wurzelordner in `lib/`) gilt dann nur für das App-Paket.

### Abw-02 · `package:flutter/foundation.dart` im Modell (ARC-42)

- **UI-Vorgabe:** `model.dart` darf `package:flutter/foundation.dart` importieren.
- **Befund:** `foundation` zieht `dart:ui`-Anteile; ein reines `dart run` ohne Flutter-SDK ist damit
  nicht garantiert (unverifiziert, Spike in Runde 6).
- **Abweichung:** Modelle und Feldtypen bleiben **reines Dart** (kein `foundation`); `@immutable` wird
  durch eigene Annotation oder `meta` ersetzt.
- **Begründung:** P2 verlangt einen Kern, der ohne Flutter läuft. Ein einzelner Flutter-Import im
  Modell würde die gesamte Server-Kette blockieren.
- **Konsequenz:** Prüfregel im Architekturtest: `model.dart` und `logic/` importieren kein `package:flutter/*`.

### Abw-03 · i18n: zentrale ARB vs. T1

- **UI-Vorgabe:** R4/ARC-68: neue Schlüssel nur in `app_en.arb`; ARC-57: Schlüsselregel
  `tool<Id>Title|Description|Example|Keywords`.
- **Auftrag:** T1: keine Änderung an zentralen i18n-Dateien; U5: Schlüssel statisch auffindbar.
- **Befund:** Heute 8.359 Schlüssel je Locale in 23 JSON-Dateien, 3.697 `i18n(context, …)`-Aufrufe,
  zusammengesetzte Schlüssel (`tool.id + '_title'`).
- **Abweichung:** Texte liegen **im Tool-Ordner** (z. B. `tools/<tool>/l10n/en.arb`) und werden von
  einer **zentralen Commons-Einheit** für geteilte Strings ergänzt. Ein Generator führt beides zu
  `app_en.arb` zusammen (Crowdin bleibt eine Datei) und erzeugt einen **reinen Dart-Textkatalog**
  (ADR-0019); `gen-l10n` ist im Kern unzulässig. Kein Handeditieren einer 8k-Schlüssel-Datei.
  Kollisionen brechen den Build.
- **Begründung:** T1 ist ohne diese Abweichung nicht erfüllbar; der Generator erfüllt T2 („läuft im
  Build automatisch und entfernt Pflege_last"), weil die Quelle im Tool-Ordner bleibt. Die
  Commons-Einheit verhindert, dass derselbe Text in 1.056 Ordnern gepflegt wird.
- **Konsequenz:** ADR-0003 (Tool-Modell) und ADR-0008 (i18n) legen Ordnerformat und Generator fest;
  ARB bleibt als Austauschformat zu Crowdin erhalten (R4).

### Abw-04 · Registry und CSV als zweite Wahrheit (T1/T2)

- **UI-Vorgabe:** `tools/registry.dart` als „Verzeichnis der Definitionen"; `tool_entries.g.dart`,
  `families.g.dart`, `selection_groups.g.dart`, `symbol_tables.g.dart` erzeugt aus
  `tools/id_map.csv`, `family_members.csv`, `group_members.csv` (ARC-28, ARC-57, FW-96, FW-100, TL-B3/B6).
- **Auftrag:** T1 (ein Ordner), T2 (keine monolithische Registry; Generator nur mit echtem Nutzen).
- **Befund:** Der Bestand hat bereits zwei Wahrheiten (Registry-Literal + `_mainToolTypes`-Set) und
  584 Registry-Importe. Ein CSV-Master würde eine **dritte** schaffen.
- **Abweichung:** Maßgeblich ist ausschließlich der Tool-Ordner (`tool.dart`/`definition.dart`).
  Generatoren **scannen** die Ordner und schreiben `tool_entries.g.dart`; CSV-Dateien sind reine
  **Migrationsartefakte** (Runde 7) und werden nach der Migration gelöscht. `tools/registry.dart`
  enthält höchstens die generierte Liste, keine Handpflege.
- **Begründung:** Sonst bleibt die Pflegelast an zwei Stellen; T2 nennt genau dieses Muster.
- **Konsequenz:** ADR-0003; der Generator ist Teil des normalen Builds (`flutter pub get`/CI), nicht
  ein manueller Schritt (sonst T2-Verstoß).

### Abw-05 · Assets: Tool-Ordner + generierter `pubspec`-Block (ARC-33/34 vs. T1/T6)

- **UI-Vorgabe:** ARC-33: Bilder und Daten unter `assets/`, nicht unter `lib/tools/**/assets/`;
  ARC-34: Symboltabellen flach in `assets/symbol_tables/` mit **einem** `pubspec`-Eintrag.
- **Auftrag:** T1: Assets im Tool-Ordner; T6: „alle Dateien aus Ordner XYZ" ohne `pubspec`-Überfrachtung.
- **Befund:** 386 `pubspec`-Zeilen; Symboltabellen liegen unter `lib/tools/symbol_tables/_common/assets/`
  und werden über `AssetManifest` gefunden (`symbol_table_data.dart:176`).
- **Entscheidung (Q-06):** Assets liegen **physisch im Tool-Ordner**
  (`packages/gcw_core/lib/tools/<kategorie>/<tool>/assets/`); Symboltabellen behalten je Tabelle einen
  Unterordner (`symbol_tables/<key>/` mit Config, ZIP(s), Logo, Texten). `tool/gen_assets.dart` schreibt einen markierten
  Block in `packages/gcw_core/pubspec.yaml`; ein Architekturtest prüft ihn mit `--check`. Damit ist der
  Tool-Ordner vollständig, und es gibt keinen manuell gepflegten Asset-Eintrag.
- **Begründung:** Der Maintainer will vermeiden, dass Teile eines Tools über das Repository verstreut
  liegen. T1 (keine zentrale Pflegeliste) und T6 (Ordner deklarieren, nicht Dateien) sind so
  gleichzeitig erfüllt; der Generator erfüllt T2 (automatischer Build-Schritt).
- **Risiko:** `pubspec.yaml` wird zum generierten Artefakt. Der Generator muss vor dem ersten Build
  laufen; die CI erkennt Drift, der Build selbst bleibt reproduzierbar. Ob ein reiner Block ohne
  `pub get` übernommen wird, klärt ein Spike in Runde 6.
- **Laden:** Der Kern lädt Assets ausschließlich über `AssetSource` (App: `rootBundle`, Server:
  `GCW_ASSET_ROOT`; ADR-0021).
- **Konsequenz:** ADR-0003 legt Ordnerlayout, Marken im `pubspec` und den Generator fest; die
  Checkliste „Neues Tool" enthält `dart run tool/gen_assets.dart`.

### Abw-06 · Tabs: D16 erfüllt U3; Feldtransfer als Kopie, Verlauf zentral

- **UI-Vorgabe:** D16/ST-96–120: Tabs nur auf Wunsch, Snapshot, Kopie, Persistenz, sensible Werte nur im
  RAM. Das deckt U3 („mehrere Tools parallel, Ansicht behalten, Neustart") **vollständig**.
- **Entscheidung (Q-05):** Werte werden **einmalig kopiert**, nie synchronisiert; zwei Tabs desselben
  Tools bleiben unabhängig. Der **zentrale Verlauf** ist der gemeinsame Punkt; beide Instanzen schreiben
  beim Verlassen/Schließen. „Verschieben" entfällt (U3 sagt „übernehmen **oder** verschieben").
- **Abweichung/Ergänzung:** Eine Aktion „Werte aus Tab … übernehmen" ergänzt `copy(tabId)` (ganzer Tab);
  sie kopiert nur Felder mit gleicher ID und kompatiblem Typ, ohne Listener.
- **Konsequenz:** ADR-0004/0005; Verlaufstest über zwei Tabs; keine Synchronisationslogik.

### Abw-07 · Encode/Decode als Tool-Eigenschaft (T5 fehlt in der UI-Spezifikation)

- **UI-Vorgabe:** `ToolField`, Familien mit `params` (z. B. Rotation), aber kein explizites
  Encode/Decode-Merkmal.
- **Auftrag:** T5: zwei Standardfunktionen/Parameter, kein `if (switch)` im `build()`, Tools ohne
  Struktur unterscheidbar.
- **Abweichung:** `ToolDefinition` erhält ein optionales `Codec`-Merkmal (`encode`, `decode`,
  `modeField`). Die View wird daraus erzeugt (Umschalter), der Server nutzt `mode` als Parameter.
  Tools ohne `Codec` sind strukturell unterscheidbar.
- **Begründung:** Reine UI-Spezifikation braucht das nicht; für P2 und T5 ist es der kleinste gemeinsame
  Nenner. Kein Widerspruch, additive Erweiterung.
- **Konsequenz:** ADR-0003/0006.

### Abw-08 · Reihenfolgen (T3 fehlt teilweise)

- **UI-Vorgabe:** FW-103: Gruppenmitglieder alphabetisch nach lokalisiertem Titel, feste Anker oben.
- **Auftrag:** T3: Reihenfolgen explizit modellieren, nicht zufällig.
- **Befund:** Heute bestimmt die Registry-Reihenfolge die Unterseiten (`filterTools`), während die
  Startseite alphabetisch sortiert. Zahlenfolgen stehen in einer fachlich willkürlichen Reihenfolge.
- **Abweichung/Ergänzung:** Jede Definition/Gruppe erhält ein optionales `order` (int) und eine
  `sortMode`-Angabe (`manual`, `alphabetical`, `usage`). Der Generator schreibt die Reihenfolge
  deterministisch. Alphabetisch bleibt Standard, wo nichts angegeben ist.
- **Konsequenz:** ADR-0003; Test: zwei Builds erzeugen identische Reihenfolge.

### Abw-09 · Build-Varianten (P1 fehlt in der UI-Spezifikation)

- **UI-Vorgabe:** ARC-5: Anwendungs-ID bleibt `de.sman42.gc_wizard`, Build-Nummer > 369; D3: gleiche ID
  wie Altapp (Update). Keine Flavors.
- **Auftrag:** P1: Normal/Gold/Nightly über Konfiguration (App-ID, Name, Logo), ohne Code-/Bildänderung.
- **Konflikt:** D3 (eine ID für Update) und P1 (drei IDs) widersprechen sich für Gold/Nightly.
- **Abweichung:** Normal behält die Alt-ID (Update-Pfad). Gold/Nightly erhalten eigene IDs und werden
  über `--dart-define`/Flavor-Konfiguration erzeugt (Name, Logo, Basis-URL, Feature-Schalter). Kein
  Quellcode- und kein Bildaustausch pro Build.
- **Konsequenz:** ADR-0010; Frage an Maintainer: gewünschte IDs/Namen für Nightly (Q-03).

### Abw-10 · Speicher: `KeyValueStore` statt SQLite (D8) – übernehmen, aber Schema prüfen

- **UI-Vorgabe:** D8: SQLite vertagt; `SharedPreferencesWithCache` hinter `KeyValueStore`;
  Record-Format, Pruning, Migration (ST-1–ST-84).
- **Bewertung:** Für 1.056 Tools und Web ist das tragfähig, **wenn** die Migration versioniert ist. Der Bestand zeigt die Gegenprobe:
  ein JSON-Dump aller Prefs als Backup ist unstrukturiert, aber klein.
- **Abweichung:** keine in der Technik; Ergänzung: Das Record-Format bekommt eine **Schema-Version je
  Record-Typ** und eine Größenprüfung im Test (nicht nur zur Laufzeit).
- **Konsequenz:** ADR-0004; im Prototyp zu belegen.

### Abw-11 · `provider`/`prefs` entfernen (D2/ARC-10) – übernehmen, Migration unterschätzt

- **UI-Vorgabe:** `provider`, `prefs`, `universal_html` entfallen; `ChangeNotifier` +
  `ListenableBuilder`/`InheritedNotifier`; `SharedPreferencesWithCache` hinter `KeyValueStore`.
- **Befund:** 303 `Prefs.`-Aufrufe, 42 Schlüssel, `TabsModel`/`AppLanguage` als Provider. Die
  Entfernung ist architektonisch richtig (U2/U4), aber ein **Querschnittsumzug**, kein Nebenprodukt.
- **Abweichung:** keine; Konsequenz: Migration der 42 Schlüssel in ADR-0004/0006 einplanen, mit
  Altdaten-Import (ST-13.x). Kein Tool darf `Prefs` direkt sehen.

### Abw-12 · Prototyp führend (D18) vs. AGENTS-Rangfolge

- **UI-Vorgabe:** D18: Der Prototyp ist in Design/Farben/Formen/Bildschirmen/Verhalten führend;
  Abweichungen nur laut `ai/ENTSCHEIDUNGEN.md`.
- **AGENTS:** Rang 1 sind `refactoring/ui/doc/` (Spezifikation) **und** Prototyp; bei Widerspruch gilt
  (Annahme) die Spezifikation, Widerspruch ist in `ui-abgleich.md` zu melden.
- **Bewertung:** Für **Aussehen/Verhalten** ist D18 unproblematisch und wird übernommen. Für
  **Architektur** ist der Prototyp keine Quelle. Der Widerspruch betrifft nur den Vorrang bei
  Detailkonflikten, nicht die Architektur.
- **Konsequenz:** Entschieden (Q-01): Optik und sichtbares Verhalten → Prototyp; Unterbau und
  Architektur → Spezifikation; Grenzfälle einzeln, D18-Ausnahmen gelten weiter.

### Abw-13 · Tool-Body als Daten, nicht als Widget (Paketgrenze, Q-09)

- **UI-Vorgabe:** `ToolDefinition` trägt einen `ToolBody`; je Tool gibt es `view.dart`-Code
  (`03-framework.md` §4, ARC-63).
- **Entscheidung:** `ToolBody` wird ein **Daten-Deskriptor** (Felder, Layout, Aktionen); die App rendert
  ihn mit `ui_kit`. Nur `CustomBody`-Ausnahmen (Painter, Karte, Dateien) behalten Flutter-Code in
  `packages/gcw_app/lib/tools/<…>/view.dart`. Die Ausführung liefert `run() → Result<ToolOutput>`
  (ADR-0020), damit UI und Server dasselbe Ergebnis nutzen.
- **Begründung:** Nur so kann der Regelfall vollständig im flutterfreien Kern
  (`packages/gcw_core`) liegen und dieselbe Definition UI und Server bedienen (P2/Q-09). Eine
  Widget-Fabrik im Kern würde Flutter in den Kern ziehen.
- **Konsequenz:** ADR-0003/0006 legen den Deskriptor fest; die Ausnahmenliste (`09a`) wächst um die
  Tools, deren Body nicht datenförmig ist. Der Prototyp-Beleg muss mindestens einen Deskriptor und eine
  Ausnahme zeigen.

## 5. Lücken ohne Widerspruch (additiv zu ergänzen)

| Thema | Lücke | Ergänzung |
|---|---|---|
| P2 | Kein REST-Schema, keine Fehlerabbildung, kein Server-Einstieg | `ADR-0010`: Schema aus `ToolField` (Name, Typ, Pflicht, Default); `Result`→HTTP (400/422/501/504/500); `GET /tools` mit Server-Status je Tool |
| P1 | Keine Varianten | `ADR-0010`: Flavor/`dart-define`-Schema für ID, Name, Logo, Nightly-Kanal |
| T3 | Nur alphabetisch/Anker | `order`/`sortMode` in Definition und Gruppe (Abw-08) |
| T5 | Kein Codec-Merkmal | `Codec`-Merkmal (Abw-07) |
| U3 | Kein Feldtransfer | Einmalige Feld-Kopie zwischen Tabs, keine Synchronisation, zentraler Verlauf (Abw-06) |
| U5 | Suche nur über Titel/Keywords; Bestand nutzt separate Suchdateien | Suchbegriffe als Feld der Definition, in ARB/generierter Tabelle; Suchindex zur Build-Zeit |
| Q2 | Kein Server-Test | Gemeinsame Contract-Tests: gleiche Eingabe → gleiches `Result` in UI-Test und REST-Test |
| P3 | Kein App-Link/Universal-Link | Verifikationsdateien (`assetlinks.json`, `apple-app-site-associations`) und Intent-Filter in ADR-0005 |
| P4 | Kein Web-Ordner, kein Lazy Loading | `web/` versionieren, `deferred` je Modul, Bundle-Report als Test |

## 6. Geklärte Widersprüche (2026-11-30)

| Nr. | Widerspruch | Entscheidung |
|---|---|---|
| W1 | D18 (Prototyp führend) vs. AGENTS (Spezifikation bei Widerspruch) | Bereichsregel: Optik/Verhalten → Prototyp, Unterbau → Spec (Q-01) |
| W2 | D15 (Server ausgeklammert) vs. P2 (Server Pflicht) | P2 gewinnt; D15 nur Scope der UI-Spec |
| W3 | T1 (Assets im Tool-Ordner) vs. ARC-33/34 (zentrale Assets) | Tool-Ordner, `pubspec`-Block generiert (Abw-05) |
| W4 | D3 (eine App-ID) vs. P1 (drei Varianten) | drei IDs, Normal behält Alt-ID (Q-03) |
| W5 | T1 (keine zentrale i18n-Datei) vs. R4/ARC-68 (nur `app_en.arb`) | Tool-Ordner + Commons als Quelle, Generator merged, Übersetzungen zentral (Abw-03) |

## 7. Nicht Gegenstand

Rein visuelle Festlegungen (Farben, Formen, Abstände, Icons, Sheet-Verhalten) werden **nicht** bewertet
oder geändert; sie folgen `refactoring/ui/` unverändert. Die Architektur liefert nur die Bausteine
(`GcwTokens`, `GcwMetrics`, `ui_kit`), nicht deren Aussehen.

## 8. Prüfliste für Runde 1/2

1. ADR-0002 legt die Paketgrenze App ↔ flutterfreier Kern fest (Abw-01/02).
2. ADR-0003 entscheidet Tool-Ordner, Generator, i18n-Ordner, `order`, `Codec` (Abw-03/04/07/08).
3. ADR-0004 übernimmt Tab-/Speichermodell und ergänzt Schema-Version (Abw-10/11).
4. ADR-0005 übernimmt Router/Links und ergänzt App Links (P3).
5. ADR-0010 legt Server-Schema und Varianten fest (Abw-01/09).
6. ADR-0006 legt den Body-Deskriptor fest (Abw-13).
7. Jede Abweichung erhält im ADR einen Satz „weicht ab von `<Quelle>`, weil `<R-ID>`"; die
   UI-Spezifikation selbst bleibt unverändert (read-only).

## 9. Spezialkomponenten (Runde 2)

| Baustein | UI-Vorgabe | Architektur | Bewertung |
|---|---|---|---|
| Koordinaten | `GcwCoordinateInput`, Format-GUIs | ADR-0012: Definition je Format, generierte Registry | bestätigt, ersetzt `part`-Kette |
| Karte | `GcwMap` | ADR-0013: `MapScene` + `MapSurface` + `GcwMap` | bestätigt, Adapter ergänzt |
| Tabelle | `GcwTable` | ADR-0014: `TableData` statt `List<List<Object?>>` | bestätigt, typisiert |
| Painter | `GcwPainter` | ADR-0015: Szenenmodell getrennt vom `CustomPainter` | bestätigt, testbar |
| Formelrechner | `Formulatext`, Solver | ADR-0016: Parser/Evaluator/Renderer/Editor getrennt | bestätigt, Tests bleiben Netz |
| Zahlenfolgen | Familien (37 × 5) | ADR-0017: eine Definition, fünf generierte Werkzeuge | bestätigt, weniger Stellen |
| Multitool | Adapterliste | ADR-0018: `MultiToolMember` im Tool-Ordner | bestätigt, keine zentrale Liste |

Keine neuen Widersprüche. Die Kapitel `04`, `09`, `09b` der UI-Spezifikation werden inhaltlich
bestätigt; die Architektur ergänzt Datenmodelle und Adapter, damit die Bausteine testbar und
serverfähig bleiben.

## 10. Review Runde 4.1

Der unabhängige Review (`review/opus-5.5-2026-12-01.md`) hat zwei Blocker und mehrere Lücken benannt.
Die UI-Spezifikation bleibt unverändert; die technische Umsetzung wird an diesen Stellen präzisiert:

| Thema | UI-Vorgabe | Arc-Korrektur |
|---|---|---|
| Texte im Kern | `gen-l10n`/`AppLocalizations` | reiner Dart-Katalog (ADR-0019) |
| Ausgabe | Widget als Ergebnis | `run()` + `ToolOutput` (ADR-0020) |
| Generator | Import aller Tools | Bootstrap-Ausführung, ein Einstieg (ADR-0021) |
| Assets | `rootBundle` | `AssetSource` (ADR-0021) |
| Reaktivität | `ChangeNotifier` | `GcwObservable` (ADR-0021) |
| Sonder-Views | im Startbundle | `custom_views.g.dart` deferred (ADR-0021) |
| Varianten | `dart-define` | native Flavors (ADR-0022) |
| Tests | Test je Tool | ein generischer Smoke, Matrix in CI (TEST-017) |
| Jobs | ERR-77–88 (`JobSink`) | `Stream<JobEvent>` + `GcwJobArea` (ADR-0034); UI-Verhalten übernommen |
| Unterseiten | TL-67 (`/tool/<id>/…`) | übernommen (NAV-002/019) |
| Symboltabellen-Ausgabe | Bilder in der UI | Server: Schlüsselliste/Text (ADR-0025) |
| Tool-Begriff | „ein Ordner“ | Einzeltool/Familie/Symboltabelle (ADR-0026) |
| Abhängigkeiten | exakte Pins | Caret + Lock + `--enforce-lockfile` (ADR-0027) |

Offen: nur Plattformdetails (iOS-Flavors, Web-Jobs); Q-11 ist entschieden (ADR-0033), Spikes S-1…S-10 bestanden.

## Nachtrag 2026-12-02: Konflikte mit Maintainer-Entscheiden (ADR-0043)
`refactoring/ui/` bleibt unverändert (read-only). Die Arc-Dokumente folgen den Maintainer-Entscheiden; Lesart: **Maintainer-Entscheid schlägt UI-Spec bei Limits und Vertraulichkeit.**

| UI-Quelle | UI-Spec sagt | Arc-Stand (ADR-0043) |
|---|---|---|
| `05-zustand-und-verlauf.md` §Grenzen (`maxLastBytes`, `maxHistoryEntry*`, `maxTabBytes`, `maxCollectionBytes`, Zeilen 41–43, 1145–1151) | Byte-/Anzahl-Obergrenzen für `last`, Verlauf (200 / 512 KiB), Tabs (20 / 16 KiB), Sammlungen (512 KiB) | keine Größen- oder Mengenlimits; Schreibfehler werden typisiert gemeldet (STATE-040) |
| `05-zustand-und-verlauf.md` ST-105/111 | höchstens 20 Tabs | **offen** (Q-25): Arc nennt 20 weiter als UI-Vorgabe, behauptet aber keine Pflicht |
| `05-zustand-und-verlauf.md` ST-107, Z. 1428 (Felder „vertraulich“) | vertrauliche Felder, `sensitive`, nicht im Verlauf | entfällt: alles ist öffentlich (STATE-004/025, NAV-006 ENTFALLEN) |
| `05-zustand-und-verlauf.md` Z. 63 | Systemzwischenablage „gehört dem Betriebssystem“ (nicht gespeichert) | beim Einfügen wird der Wert in der App-Zwischenablage gespeichert (STATE-039) |
| ST-133 (Zwischenablage 10 Einträge / 7 Tage) | Anzahl- und Zeitgrenze | Anzahl entfällt; Tage offen (Q-24) |

## Nachtrag 2026-12-07: Konflikte mit R6 Schritt 3 (ADR-0044–0049) [R6-S3]
`refactoring/ui/` bleibt unverändert. Maintainer-Entscheid schlägt UI-Spec auch hier; Zeilen kurz, Details in den ADRs.
| UI-Quelle | UI-Spec sagt | Arc-Stand |
|---|---|---|
| ERR-77–88 (Job-Modell, `JobSink`, `ToolJobController`, Job-Tool) | eigener Job-Weg, 30 s | ADR-0044: ein Lauf-Vertrag für jedes Tool, `GcwRunArea`; UI-Verhalten (inline, Linear, „latest wins“) bleibt; Tab-Wechsel bricht **nicht** ab (DELTA-038) |
| APP-5 (Tabs als Seite, laut Prototyp-Kommentar) | Tabs-Seite | ADR-0049: Bottom-Sheet, feste Kopfzeile (DELTA-039) |
| ST-105/111 (höchstens 20 Tabs) | Tab-Obergrenze | keine Obergrenze (Q-25, ADR-0043); Stapel je Tab (ADR-0048) |
| `GcwOpenInTarget` („In Tool öffnen“) | Aktion, Ziel nicht festgelegt (unverifiziert) | ADR-0048: Unter-Navigation im selben Tab (DELTA-040) |
| `GcwResult`, Kopieren/Teilen | Rundung/Format nicht geregelt (unverifiziert) | ADR-0046: exakter Kopierwert, getrennter Anzeigewert (DELTA-041) |