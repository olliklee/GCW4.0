# 02 · Der Prototyp von innen: Dateien, Datenfluss, Start
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: T1, T2, T5, U1, U2, P2, P4, Q1, Q2
Verbindlich: [`spec/01-architektur.md`](../../spec/01-architektur.md) (ARC-001 bis ARC-031), [`spec/02-tool.md`](../../spec/02-tool.md) (TOOL-001 bis TOOL-044), [ADR-0002](../../adr/ADR-0002-schichten-pakete.md), [ADR-0003](../../adr/ADR-0003-tool-modell.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

> **Quellcode des Prototyps:** [github.com/S-Man42/GCW4.0](https://github.com/S-Man42/GCW4.0) (Flutter-App, Kern und Server mit Tests). Den UI-Prototyp zum Durchklicken gibt es unter [s-man42.de/gcwizard/ui/prototyp](https://s-man42.de/gcwizard/ui/prototyp/gcw-paper-prototype.html).

Dieses Kapitel ist die Karte durch den Code des Prototyps. Du lernst, welches der drei Pakete welche
Aufgabe hat, wozu jede Datei da ist, welchen Weg ein Tastendruck bis zum Ergebnis nimmt, an welcher einen
Stelle alles zusammengesteckt wird und welche der elf Beispieltools welches Konzept zeigt. Außerdem
steht hier ehrlich, was der Prototyp **nicht** belegt. Nach dem Lesen kannst du jede Datei des Prototyps
einordnen und weißt, wo du für eine Änderung anfangen musst. Wie du ihn startest, steht in
[Kapitel 00](00-einstieg.md#5-den-prototyp-starten); die Bilder dazu zeigt der [Rundgang](01-rundgang.md).

## 1. Drei Pakete, eine Richtung

Der Prototyp liegt in `refactoring/arc/prototype/` und ist ein Dart-Workspace. Die Datei
[`pubspec.yaml`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/pubspec.yaml) im Wurzelordner listet die drei Pakete; ein einziges
`flutter pub get` löst alle gemeinsam auf.

| Paket | Technik | Aufgabe | Importiert |
|---|---|---|---|
| [`gcw_core`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/pubspec.yaml) | reines Dart, keine Laufzeit-Abhängigkeit | Regeln: Tool-Modell, Felder, Fehler, Jobs, alle Tools, Erweiterungspunkte, Generator | nichts außer `dart:`-Bibliotheken |
| [`gcw_app`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/pubspec.yaml) | Flutter, `package:material_ui` | Oberfläche für Web und Android: Rahmen, Seiten, Zustand, Speicher | `gcw_core` |
| [`gcw_server`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/pubspec.yaml) | reines Dart, nur `dart:io` | REST-Server ohne Oberfläche | `gcw_core` |

Die Pfeile gehen **nach innen**: App und Server kennen den Kern, der Kern kennt weder App noch Server. Das
ist die Abhängigkeitsregel aus [Kapitel 10](10-architektur.md). Deshalb kann derselbe Kern in einer Handy-App
und in einem Serverprozess laufen, und deshalb laufen Logiktests ohne Flutter in Millisekunden.

```mermaid
%% caption: Die drei Pakete und die Richtung der Abhängigkeit
flowchart TB
  app["gcw_app (Flutter)"] --> core["gcw_core (reines Dart)"]
  server["gcw_server (dart:io)"] --> core
  core --> dart["Dart-SDK: dart:async, dart:convert"]
  app --> mui["material_ui, shared_preferences"]
  server --> io["dart:io"]
```

## 2. Das Paket `gcw_core`

Der Kern hat zwei Schichten: handgeschriebene Dateien unter `lib/src/` und `lib/tools/`, und **generierte**
Dateien `*.g.dart` direkt unter `lib/`. Die generierten Dateien sind **nicht eingecheckt**; sie entstehen im
Setup ([Kapitel 15](15-generator.md), [ADR-0040](../../adr/ADR-0040-generierte-dateien.md)).

### 2.1 Öffentliche Oberfläche und Verträge

| Datei | Zweck |
|---|---|
| [`lib/gcw_core.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/gcw_core.dart) | Die **einzige** Datei, die App und Server importieren. Sie exportiert Verträge, Ports, Typen der Erweiterungspunkte und generierte Listen. Ein neues Tool ändert sie nie. |
| [`src/tool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/tool.dart) | `ToolDefinition` (Daten), `ToolBody` (`FormBody`, `FamilyBody`), `Tool<M>` mit den Arten `CalcTool`, `CodecTool`, und `ToolEntry` (ein Vertrag für alle Aufrufer). |
| [`src/fields.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/fields.dart) | `FieldSpec`, `sealed class FieldKind`, `Choice`, `validateValues`, `FieldValues`. Prüft Eingaben zentral. |
| [`src/result.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/result.dart) | `Result` mit `Ok` und `Err`, `AppException`, `ToolOutput`. Das Fehlermodell. |
| [`src/run_contract.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/run_contract.dart) | `RunEvent` (`RunProgress`, `RunPartial`, `RunDone`, `RunError`), `RunContext`, `RunController`, `ToolSession`, `RunMode` ([Kapitel 45](45-jobs.md)). Die frühere Datei `job.dart` entfällt. |
| [`src/groups.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/groups.dart) | `toolGroups`: Gruppen und ihre Reihenfolge. |

### 2.2 Ports und Erweiterungspunkte

Ein **Port** ist eine Schnittstelle, die der Kern vorgibt und die ein äußerer Ring umsetzt. Ein
**Erweiterungspunkt** ist ein Typ, zu dem Tool-Ordner Daten beitragen.

| Datei | Art | Zweck |
|---|---|---|
| [`src/key_value_store.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/key_value_store.dart) | Port | Speicher für Schlüssel und Werte; die App setzt `shared_preferences` ein, Tests einen In-Memory-Speicher. |
| [`src/assets.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/assets.dart) | Port | Liest Dateien eines Tool-Ordners, ohne die Quelle zu kennen (App: Asset-Bundle, Server: Dateisystem). |
| [`src/coords.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/coords.dart), [`coords_types.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/coords_types.dart) | Erweiterungspunkt | Koordinatenformate mit Teilfeldern. |
| [`src/units.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/units.dart) | Erweiterungspunkt | `UnitCategory`, `UnitInfo(factor, offset)`, `convertUnit`. |
| [`src/constants.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/constants.dart) | Erweiterungspunkt | `ConstantInfo`. |
| [`src/alphabets.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/alphabets.dart) | Erweiterungspunkt | `AlphabetInfo.valueOf`. |
| [`src/multitool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/multitool.dart) | Erweiterungspunkt | Typ der Multitool-Decoder. |
| [`src/sequence_family.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/sequence_family.dart) | Erweiterungspunkt | Zahlenfolgen-Abfragen `nth` und `find`, `findInSequence`. |
| [`src/symbols.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/symbols.dart) | Hilfstyp | Typen für Symboltabellen. |

### 2.3 Generierte Dateien (`lib/*.g.dart`)

| Datei | Inhalt |
|---|---|
| [`tool_summaries.g.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tool_summaries.g.dart) | `toolDefinitions` (nur Daten) und `loadTool`, mit einem `deferred`-Import je Tool. App-Start und Web-Teilung hängen daran. |
| [`tool_entries.g.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tool_entries.g.dart) | Alle Tools **sofort** geladen. Server und Tests nutzen sie. |
| [`texts.g.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/texts.g.dart), [`texts_en.g.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/texts_en.g.dart), [`texts_de.g.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/texts_de.g.dart) | Textkataloge je Sprache und `loadTexts`. |
| [`format_registry.g.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/format_registry.g.dart), [`unit_registry.g.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/unit_registry.g.dart), [`constant_registry.g.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/constant_registry.g.dart), [`alphabet_registry.g.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/alphabet_registry.g.dart) | Je Erweiterungspunkt eine Liste, gesammelt aus `tools/**/contrib/`. |

Zusätzlich liegen unter [`lib/l10n/`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/l10n/common_en.arb) die Texte, die keinem Tool gehören (`common_en.arb`, `app_de.arb`).

### 2.4 Tools und Generator

| Pfad | Zweck |
|---|---|
| [`lib/tools/<bereich>/<tool>/`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/run.dart) | Ein Ordner pro Tool. Typisch: `definition.dart` (Daten), `model.dart` (typisierte Eingabe), `run.dart` (Tool-Klasse und `createEntry()`), `l10n/en.arb` (Texte), optional `codec.dart` oder weitere Logik. |
| `lib/tools/<bereich>/<tool>/contrib/` | Beiträge zu einem Erweiterungspunkt, z. B. [`coordinate_formats.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/coords/coordinate_format/contrib/coordinate_formats.dart). |
| [`lib/tools/crypto/_common/rot13.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/_common/rot13.dart) | Gemeinsamer Code mehrerer Tools. Der Generator sucht Ordner mit `run.dart`; ein Ordner ohne diese Datei (hier `_common`) ist kein Tool. |
| [`tool/gen.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/tool/gen.dart) | Der Generator (nur `dart:io`, 320 Zeilen). Mit `--check` vergleicht er statt zu schreiben. |

### 2.5 Tests des Kerns

| Datei | Prüft |
|---|---|
| [`test/support/run_tool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/support/run_tool.dart) | Hilfen `runOk` und `runErr`: ein Tool wie der Server aufrufen. |
| [`test/fields_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/fields_test.dart) | Feldprüfung und Fehlercodes. |
| [`test/rot13_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/rot13_test.dart), [`base64_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/base64_test.dart), [`flag_asset_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/flag_asset_test.dart), [`family_coords_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/family_coords_test.dart) | Fachlogik einzelner Tools. |
| [`test/registry_coverage_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/registry_coverage_test.dart) | Jedes Tool ist registriert, hat Texte, Gruppe und gültige Felder. |
| [`test/members_consistency_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/members_consistency_test.dart) | Daten und Funktionen einer Familie bleiben gleich. |
| [`test/architecture_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/architecture_test.dart) | Der Kern importiert nichts Verbotenes. |

## 3. Das Paket `gcw_app`

Die App ist klein gehalten: Der Rahmen steht in zwei Dateien direkt unter `lib/`, alles andere unter `lib/src/`.

### 3.1 Einstieg und Rahmen

| Datei | Zweck |
|---|---|
| [`lib/main.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/main.dart) | `main()`: Fehler-Hooks setzen (`installErrorHandlers`), `AppServices.standard()` bauen, `runApp`. Enthält `showErrorDialog`, `errorPlaceholder` und `PrototypeApp`, das Sprache, Theme und Schriftstufe hält. |
| [`lib/tab_host.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/tab_host.dart) | Der Rahmen: `AppDestination` (start, tools, favorites, tabs), untere Leiste bei compact, Seitenleiste (248 dp) bei breit, `IndexedStack` der geöffneten Tools, Deeplink beim Start. |
| [`src/app_scope.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/app_scope.dart) | `AppScope` (ein `InheritedWidget`): Sprache, Theme und `FontSizeLevel` für alle Widgets darunter. |
| [`src/services.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/services.dart) | **Composition Root**: `AppServices` mit Speicher, Verlauf, Favoriten, Asset-Quelle, Uhr, ID-Erzeugung und Toolliste. |
| [`src/flavor.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/flavor.dart) | Build-Variante (Kanal) aus der Konfiguration. |

### 3.2 Seiten und Zustand

| Datei | Zweck |
|---|---|
| [`src/home_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/home_page.dart) | Start mit Suche und Toolliste. |
| [`src/destination_pages.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/destination_pages.dart) | `ToolsPage` (Gruppen), `FavoritesPage`. Die Tabs sind jetzt ein Bottom-Sheet (`tabs_sheet.dart`, [Kapitel 08](08-ui-tabs-menue.md)); `TabsPage` entfällt. |
| [`src/tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_page.dart) | Die Tool-Seite: Kopf, Formular, Ergebnis, Job-Anzeige; speichert beim Verlassen. |
| [`src/tool_form.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_form.dart) | `ToolForm` (`ChangeNotifier`): Eingabewerte eines Tools, `values()` und `snapshot()`. |
| [`src/fields/field_renderer.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/field_renderer.dart) | `buildField`: ein `switch` über `FieldKind`, ein Widget je Feldart. |
| [`src/fields/coordinate_field.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/coordinate_field.dart), [`multi_select_field.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/multi_select_field.dart) | Zusammengesetzte Felder. |
| [`src/member_list.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/member_list.dart) | Mitgliederliste einer Familie. |
| [`src/result_view.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/result_view.dart) | Ergebnis oder Fehler anzeigen, `formatNumber`. |
| [`src/run_session.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/run_session.dart), [`run_area.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/run_area.dart) | `createToolSession` (Sitzung je Tab) und `GcwRunArea`: Fortschritt, Abbrechen, Berechnen-Knopf. Der Lauf selbst liegt im Kern (`run_contract.dart`). |
| [`src/tabs_controller.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tabs_controller.dart) | Vorschau, Tabs mit ID, `closeTab`, `leaveTool`. |
| [`src/history.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/history.dart), [`history_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/history_page.dart) | Verlauf speichern und anzeigen. |
| [`src/favorites.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/favorites.dart), [`usage.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/usage.dart) | Favoriten und Nutzungszähler. |
| [`src/settings_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/settings_page.dart) | Sprache, Theme, Schriftstufe, Standard-Koordinatenformat, Löschen. |
| [`src/deeplink.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/deeplink.dart) | `parseToolLink`: aus einer Adresse Tool, Mitglied und Feldwerte lesen. |
| [`src/l10n.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/l10n.dart) | `tr(locale, key)` und `ensureLocale`. |
| [`src/theme.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/theme.dart), [`tool_tile.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_tile.dart) | Farben und Maße; Kachel in Listen. |
| [`src/prefs_key_value_store.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/prefs_key_value_store.dart), [`root_bundle_asset_source.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/root_bundle_asset_source.dart) | **Adapter**: setzen die Ports des Kerns um. |

Zur App gehören außerdem die Android-Konfiguration unter `android/` (Flavors in `app/build.gradle.kts`) und `web/`.

### 3.3 Tests der App

| Datei | Prüft |
|---|---|
| [`test/support/pump.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/support/pump.dart) | Hilfen `pumpTool`, `pumpApp`, `enter`, `run`, `choose`. |
| [`test/support/test_services.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/support/test_services.dart) | Testdienste (Speicher im Arbeitsspeicher, feste Uhr). |
| [`test/field_renderer_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/field_renderer_test.dart) | Generischer Test über alle Tools plus fachliche Fälle. |
| [`test/tool_form_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/tool_form_test.dart), [`app_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/app_test.dart) | Formularzustand; Rahmen, Tab-Kopie, Fehlerhinweis und -dialog, Verlauf. |
| [`test/tabs_controller_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/tabs_controller_test.dart), [`tabs_close_regression_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/tabs_close_regression_test.dart) | Tab-Lebenszyklus, Schließen ohne Nachbarn zu überschreiben. |
| [`test/deeplink_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/deeplink_test.dart), [`history_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/history_test.dart), [`architecture_app_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/architecture_app_test.dart) | Link-Parser, Verlauf (Schlüssel mit Umschlag, kaputter Datensatz wird übersprungen), Importregeln der App. |

## 4. Das Paket `gcw_server`

| Datei | Zweck |
|---|---|
| [`bin/server.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/bin/server.dart) | Einstiegspunkt mit `main()`: Port lesen, `startServer` aufrufen. Dünn gehalten, damit Tests keinen Prozess starten müssen. |
| [`lib/server.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/server.dart) | `startServer` und `GcwApi.handle`: ein Pattern-`switch` über Methode und Pfad (`GET /health`, `/openapi.json`, `/tools`, `/tools/<id>`, `POST /tools/<id>` mit `200` oder `202`, `GET` und `DELETE /jobs/<id>`). |
| [`lib/src/config.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/config.dart) | `ServerConfig.fromEnvironment`: Konfiguration aus Umgebungsvariablen. |
| [`lib/src/jobs.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/jobs.dart) | `JobRegistry`: Läufe, die länger als `GCW_RUN_SYNC_MS` dauern, Begrenzung der Anzahl. |
| [`lib/src/json.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/json.dart) | `outputJson`, `statusFor` (Fehler zu HTTP-Status), `problemJson`. |
| [`lib/src/openapi.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/openapi.dart) | OpenAPI aus den Feldbeschreibungen (`inputSchema`, `fieldSchema`). |
| [`lib/file_asset_source.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/file_asset_source.dart) | Asset-Port als Dateisystem-Adapter. |
| [`test/api_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/test/api_test.dart), [`architecture_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/test/architecture_test.dart) | HTTP, Fehlerpfade, Jobs; Importregeln. |

Der Server enthält **keine** Tool-Logik und keine Liste von Tools. Er liest `toolEntries` aus dem Kern. Mehr in [Kapitel 65](65-server.md).

## 5. Der Datenfluss eines Laufs

Das folgende Diagramm zeigt, was passiert, wenn du in der App ROT-13 öffnest, einen Text eingibst und
„Run“ drückst. Es ist derselbe Weg, den eine REST-Anfrage im Server nimmt; nur die erste und die letzte
Station unterscheiden sich.

```mermaid
%% caption: Ein Lauf von der Eingabe bis zum Ergebnis in der App
sequenceDiagram
  participant U as Nutzerin
  participant P as ToolPage
  participant F as ToolForm
  participant J as ToolSession und RunController
  participant E as ToolEntry
  participant T as Rot13Tool
  U->>P: Text eingeben
  P->>F: setValue(input, text)
  U->>P: (auto: 250 ms Pause) oder Berechnen drücken
  P->>J: inputChanged(values), runNow
  J->>E: runValues(values, ctx)
  E->>E: validateValues(definition, values)
  E->>T: create(FieldValues), dann encode
  T-->>E: Ok(ToolOutput)
  E-->>J: Stream mit RunDone
  J-->>P: states (Zustand done)
  P-->>U: GcwResultView zeigt Ergebnis
```

Die Schritte im Einzelnen:

1. **Eingabe.** Jedes Feld der Seite schreibt seinen Wert in das [`ToolForm`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_form.dart). Das Formular ist ein
   `ChangeNotifier`: Wenn sich ein Wert ändert, benachrichtigt es die Seite, und die baut sich neu.
2. **Start.** Unter `auto` ruft die Seite nach 250 ms Pause `ToolSession.inputChanged(values)` auf, unter `manual` der Knopf „Berechnen“ `runNow()` (in
   [`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_page.dart)). `values()` ist eine einfache `Map<String, Object?>` ohne Typen.
3. **Prüfen.** [`ToolEntry.runValues`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/tool.dart) ruft `validateValues` auf. Die zentrale
   Prüfung erzeugt aus der Map typisierte `FieldValues` oder genau einen Fehler (zum Beispiel `error_field_missing`).
   Kein Tool prüft selbst ([Kapitel 13](13-feldmodell.md)).
4. **Modell und Art.** Bei Erfolg ruft der Eintrag `create(values)` und bekommt das typisierte Modell des Tools. Ein
   `switch` über die Art (`CalcTool`, `CodecTool`) wählt, wie gelaufen wird. Beim `CodecTool` entscheidet der
   Kern anhand des Schlüssels `mode` zwischen `encode` und `decode` ([Kapitel 12](12-tool-modell.md)).
5. **Ergebnis als Strom.** Alle Arten liefern einen `Stream<RunEvent>`, der mit genau einem `RunDone` oder `RunError` endet. Fortschritt und Teilergebnis meldet ein langsames Tool über `ctx.progress` und `ctx.partial` ([Kapitel 45](45-jobs.md)).
6. **Anzeige.** Der [`RunController`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/run_contract.dart) trägt das Ereignis in den `RunState` ein, die `GcwRunArea` hört den Strom `states` ab und zeigt Ergebnis, Fortschritt oder Fehler. Ein neuer Lauf verwirft verspätete Ereignisse eines alten (`runId`).
7. **Verlassen.** Verlässt die Nutzerin das Tool, schreibt `_saveOnLeave` einen Verlaufseintrag; dazu merkt der
   `TabsController` den Eingabestand des Tabs ([Kapitel 30](30-zustand.md)).

Der Server läuft genauso, nur ersetzt er Schritt 1 und 2 durch das Lesen des JSON-Bodys und Schritt 6 durch das
Schreiben der Antwort:

```mermaid
%% caption: Derselbe Lauf als REST-Aufruf im Server
sequenceDiagram
  participant C as Client
  participant A as GcwApi
  participant E as ToolEntry
  participant J as json.dart
  C->>A: POST /tools/rotation_rot13
  A->>E: runValues(values, ctx)
  E-->>A: RunDone oder RunError
  A->>J: outputJson oder problemJson
  J-->>A: JSON und HTTP-Status
  A-->>C: 200 oder 400/422/502
```

## 6. Die Composition Root: eine Stelle für die Verdrahtung

Eine **Composition Root** ist die eine Stelle, an der alle Teile zusammengesteckt werden. Alle anderen
Klassen bekommen ihre Abhängigkeiten **übergeben** und erzeugen sie nicht selbst. Das macht Tests einfach, weil
du dort andere Teile einsetzt, und es macht Austausch billig (Szenario 14 der Architektur).

In der App ist das `AppServices.standard()` in [`services.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/services.dart):

```dart
factory AppServices.standard() {
  final storage = PrefsKeyValueStore(prefix: storagePrefix);
  return AppServices(
    history: HistoryStore(storage),
    usage: UsageStore(storage),
    storage: storage,
    assets: const RootBundleAssetSource(),
    now: DateTime.now,
    newId: () => DateTime.now().microsecondsSinceEpoch.toString(),
    tools: core.toolDefinitions,
    loadTool: core.loadTool,
  );
}
```

Ein `factory`-Konstruktor ist ein Konstruktor, der erst Teile baut und dann das fertige Objekt zurückgibt.
Hier entsteht **ein** Speicher, den alle Stores teilen. `tools` sind nur Daten für Liste und Suche; `loadTool` lädt
das Modul eines Tools erst beim Öffnen (im Web als eigene JavaScript-Teildatei). Der Test setzt stattdessen
[`test_services.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/support/test_services.dart) ein.

`main()` in [`main.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/main.dart) ruft diese Fabrik genau einmal auf:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  runApp(PrototypeApp(services: AppServices.standard()));
}
```

Der Server hat sein Gegenstück in [`bin/server.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/bin/server.dart) und [`config.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/config.dart).

> **Falsch** wäre `final store = PrefsKeyValueStore();` mitten in einem Widget. Dann wäre der Speicher im Test nicht
> austauschbar, und mehrere Widgets würden mehrere Speicher anlegen. Die Regeln dazu sind
> [ARC-007 und ARC-012](../../spec/01-architektur.md).

## 7. Die elf Tools und ihr Konzept

Elf Tools reichen, um jedes Muster der Architektur einmal zu zeigen. Sie sind klein, damit du die Struktur siehst und nicht die Fachlogik.

| Tool (Ordner) | Art | Konzept | Kapitel |
|---|---|---|---|
| [`rotation_rot13`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/run.dart) | `CodecTool` | Kleinstes Tool; `codec: true` in der Definition, gemeinsamer Code in `_common/` | [12](12-tool-modell.md), [20](20-neues-tool.md) |
| [`base64`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/base64/run.dart) | `CodecTool` | Zwei **verschiedene** Richtungen, Fehlerpfad bei ungültiger Eingabe | [20](20-neues-tool.md) |
| [`divide`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/math/divide/run.dart) | `CalcTool` | Typisierter Fehler (Division durch null) am Feld „Denominator“ | [40](40-fehler.md) |
| [`number_sequences`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/numbers/number_sequences/run.dart) | `CalcTool` mit `FamilyBody` | **Familie**: Mitglieder aus `members_data.dart` und `members.dart`; „n-te Zahl“ und „Vorkommen suchen“ entstehen automatisch | [21](21-familien.md) |
| [`coordinate_format`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/coords/coordinate_format/run.dart) | `CalcTool` | Erweiterungspunkt **Koordinatenformat**; Teilfelder aus Daten | [23](23-coord-multitool.md), [80](80-spezial.md) |
| [`multi_tool`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/multi_tool/run.dart) | `CalcTool` | Erweiterungspunkt **Decoder**; unbekannter Decoder ist ein Fehler | [23](23-coord-multitool.md) |
| [`unit_converter`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/science/unit_converter/run.dart) | `CalcTool` | Erweiterungspunkt **Einheiten**; abhängiges Feld (`categoryField`) | [24](24-daten-erweiterungen.md) |
| [`constants`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/science/constants/run.dart) | `CalcTool` | Erweiterungspunkt **Konstanten** | [24](24-daten-erweiterungen.md) |
| [`alphabet_values`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/alphabet_values/run.dart) | `CalcTool` | Erweiterungspunkt **Alphabete**; Feldart `AlphabetFieldKind` | [24](24-daten-erweiterungen.md) |
| [`flag_lookup`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/symbols/flag_lookup/run.dart) | `CalcTool` | **Asset** über den Asset-Port; E/A-Fehler getrennt von „nicht gefunden“ | [22](22-symboltabellen.md) |
| [`slow_counter`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/jobs/slow_counter/run.dart) | `CalcTool` (`runMode: manual`) | **Langsamer Lauf**: Fortschritt, Teilergebnis und Abbruch, auch im Server | [45](45-jobs.md) |

Ein Tool-Ordner sieht überall ähnlich aus. Als Beispiel ROT-13 (Zeilenzahlen aus dem Dateibaum):

| Datei im Ordner `rotation_rot13/` | Zeilen | Inhalt |
|---|---|---|
| [`definition.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/definition.dart) | 21 | Daten: ID, Titel-Schlüssel, `codec: true`, Feld `input`, Gruppe und Reihenfolge |
| [`model.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/model.dart) | 8 | Typisierte Eingabe `Rot13Model` |
| [`codec.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/codec.dart) | 18 | Reine Funktionen |
| [`run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/run.dart) | 33 | Die Klasse `Rot13Tool` und `createEntry()` |
| [`l10n/en.arb`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/l10n/en.arb) | 4 | Englische Texte |

Fünf kleine Dateien, kein Eintrag in einer zentralen Datei. Wie du so einen Ordner schreibst, zeigt [Kapitel 20](20-neues-tool.md).

## 8. Was der Prototyp belegt und was nicht

Ein Prototyp beweist nur, was er tut. Die Tabelle trennt beides, damit niemand Zielbild für Bestand hält.

| Anforderung | Belegt im Prototyp | Nicht belegt (Zielbild) |
|---|---|---|
| T1 Ein Ordner pro Tool | Elf Tools; neues Tool ändert keine zentrale Datei | Asset-Ordner im Tool-Ordner; der Generator trägt sie ein ([Kapitel 22](22-symboltabellen.md)). Offen: Ordner je Tabelle mit ZIP |
| T2 Keine monolithische Registry | Generator schreibt Listen im Setup; `--check` | Erzeugung im Build der Pipeline auf dem Server der Maintainer (nur lokal nachgestellt) |
| T3 Reihenfolgen | `order` und Gruppen in `toolGroups` | Reihenfolge innerhalb großer Gruppen im Alltag |
| T4 Plugin im Kleinen | Familie, Koordinatenformat, Decoder, Einheit, Konstante, Alphabet | Weitere Muster (Karte, Tabelle) |
| T5 Encode/Decode | `CodecTool`, Umschalter aus `codec: true` | – |
| T6 Assets | Eine Beispieltabelle über den Asset-Port | Ordner mit `config.file`, ZIP, generierter Asset-Block |
| U1 Rahmen und Tool getrennt | Rahmen in `tab_host.dart`; Tools ohne Widgets | Austauschbares zweites Theme; Bausteine nach dem ganzen Objektkatalog |
| U2 IDs und Persistenz | Tool- und Feld-IDs; `v1/…`-Schlüssel hinter `KeyValueStore` | Migration von Schlüsselversionen im Betrieb |
| U3 Tabs | Tabs mit ID, Neustart-Zustand, „In neuen Tab kopieren“ | Eingaben zwischen Tabs verschieben |
| U4 Persistenz neu bewertet | `shared_preferences` hinter Port, Wahl begründet | Datenbank für große Datenmengen |
| U5 i18n und Suche | Statische Schlüssel, zwei Sprachen, einfache Suche | ARB für alles, ein Katalog je Sprache und `deferred` |
| U6 Theme-Konstanten | Zentrales `theme.dart` | Vollständige Token-Familie |
| U7 Spezialkomponenten | Koordinateneingabe | Karte, Tabelle, Painter-Basis, Formelrechner |
| U8 Sofort wirksame Einstellungen | Sprache, Theme, Schriftstufe ohne Neustart | – |
| Q1 Fehlerkonzept | `Result`, Feldfehler, globaler Fang, Dialog, Opt-in-Bericht über `ReportSink` (ohne Empfänger) | echter Versand, Vorschau des Berichts vor dem Senden |
| Q2 UI-Tests | `pumpTool`, generischer Test über alle Tools | Screenshot-Tests als fester Bestandteil der Pipeline |
| Q3 Logiktests | `runOk`, `runErr`, Architekturtests | Migration von Bestandstests (z. B. Formelrechner) |
| Q4 Abhängigkeiten | Vier Pakete, begründet | Wrapper für weitere Bibliotheken |
| P1 Varianten | Android-Flavors (ID, Name) | Logo je Variante, iOS-Schemes |
| P2 Server | REST, JSON, Fehlerabbildung, Jobs, OpenAPI | Authentifizierung, Betrieb unter Last |
| P3 Deeplinks | `parseToolLink`, Vorbefüllen aus der Adresse | App Links und Universal Links auf dem Gerät |
| P4 Web lazy | `deferred`-Import je Tool | Messwerte der Ladezeit |
| P5 Migration | Muster an Beispieltools | Automatisierung für 800 Tools ([Kapitel 85](85-migration.md)) |
| iOS | – | **nicht geprüft** (kein `ios/`-Ordner) |

Die vollständige Liste bewusster Abweichungen steht in [`prototype/README.md`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/README.md) („Bekannte Abweichungen vom Zielbild“) und,
je Thema, in den Fachkapiteln. Die Anforderungen selbst erklärt [`anforderungen.md`](../../anforderungen.md).

## 9. Wo geht es weiter

- Dieser Dateibaum in Aktion mit Bildern: [Rundgang](01-rundgang.md).
- Alle Konzepte mit Fundstellen: [Konzepttabelle](03-konzepte.md).
- Aufbau und Regeln der Schichten: [Kapitel 10](10-architektur.md) und [16](16-architektur-qualitaet.md).
- Dein erstes Tool: [Kapitel 20](20-neues-tool.md).
