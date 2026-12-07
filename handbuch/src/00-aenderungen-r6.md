# Änderungen aus Review R6
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf · Stand: Schritt 7b-2 · Betrifft: alle Kapitel (laufende Liste)

Diese Seite sammelt alle Änderungen am Handbuch, die aus den Entscheidungen der Maintainer im Review R6 folgen. Sie enthält **keine neuen Regeln**. Die Regeln stehen in [ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md) und im Abschnitt „Änderungsprotokoll R6“ in [`spec/README.md`](../../spec/README.md). In den Kapiteln sind die betroffenen Stellen mit „Änderung (Review R6):“ markiert, je Abschnitt einmal.

> **Änderung (Review R6):** Diese Liste wächst mit jedem Schritt. Aktueller Stand: Schritt 7b-1 (Handbuch-Quellen an Prototyp und ADR-0043 bis ADR-0053 angepasst).

## Stand: Schritt 1

| Thema | Was ändert sich | Betroffene Kapitel | Regel / ADR |
|---|---|---|---|
| Keine festen Größen- und Mengenlimits, Aufräumen nach Einstellung | Verlauf, Tabs, App-Zwischenablage und JSON-Datensätze haben keine feste Obergrenze und keine Größenbegrenzung; Tabs haben keine Obergrenze. Verlauf und Zwischenablage räumen sich nach zwei Einstellungen je Bereich auf: `keepDays` (nach X Tagen) und `keepEntries` (jenseits von Y Einträgen), `0` = aus. Standardwerte (Annahme): Verlauf 30 Tage / 0, Zwischenablage 7 Tage / 0. Aufgeräumt wird beim App-Start und nach einer Änderung der Einstellung (Annahme), nicht bei jedem Hinzufügen; die Regel ist eine reine Funktion `retention.dart` mit injizierbarer Uhr. Technische Fehler (Browser-Quote etwa 4,7 MB, Spike S-7; Speicher voll) sind kein Limit der App, sondern typisierte Fehler, die nie verschluckt werden. Q-24 und Q-25 sind entschieden. | [07](07-ui-tool-seite.md), [08](08-ui-tabs-menue.md), [30](30-zustand.md), [31](31-zwischenablage.md), [35](35-navigation.md), [01](01-rundgang.md), [02](02-prototyp.md) | [ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md), Änderungsprotokoll R6 (u. a. STATE-009, STATE-010, STATE-016, STATE-030, neu STATE-041, STATE-042) |
| Keine vertraulichen Nutzerdaten, kein `SecretStore` | Alle Eingaben sind öffentlich. `SecretStore`, `flutter_secure_storage`, Demo-Token und Keystore/Keychain entfallen. Eine kurze Skizze bleibt: Nutzer-API-Schlüssel als spätere Idee (Kapitel 30, Abschnitt 11). Der Mapbox-Token ist ein öffentlicher Client-Token (`pk.`) per `dart-define`, ein geheimer (`sk.`) nie. | [30](30-zustand.md), [10](10-architektur.md), [16](16-architektur-qualitaet.md), [75](75-abhaengigkeiten.md), [80](80-spezial.md), [01](01-rundgang.md), [02](02-prototyp.md), [03](03-konzepte.md), [60](60-tests.md), [88](88-ai.md), [95](95-glossar.md), [96](96-dart-flutter-referenz.md) | [ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md), Änderungsprotokoll R6 (u. a. STATE-024 bis STATE-028) |
| Einfügen aus der Systemzwischenablage | Ein Wert aus der Systemzwischenablage wird im Moment des Einfügens in die App-Zwischenablage übernommen. | [31](31-zwischenablage.md), [07](07-ui-tool-seite.md), [03](03-konzepte.md) | [STATE-039](../../spec/03-zustand.md), [ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md) |
| Capabilities ohne Kamera, Mikrofon und Desktop-Einschränkung | GC Wizard nutzt nirgends Kamera oder Mikrofon; Teilen per Link und QR geht auch auf dem Desktop. Das Capability-Konzept bleibt für spätere Fälle, nur mit echten Unterschieden (sonst „unverifiziert“). | [08](08-ui-tabs-menue.md), [03](03-konzepte.md), [40](40-fehler.md), [75](75-abhaengigkeiten.md), [95](95-glossar.md) | [ARC-015](../../spec/01-architektur.md), [ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md) |
| `ui_kit` ist ein Ordner, kein Paket | `gcw_app/lib/src/ui_kit/` im Prototyp, `lib/ui_kit/<kategorie>/` im Zielbild. Der Widerspruch in Kapitel 56 (Abschnitt 1.2 gegen 1.3) und die Aussagen „kein `ui_kit`“ in Kapitel 55 sind aufgelöst. | [55](55-ui.md), [56](56-objektkatalog.md) | [UIX-KIT-002](../../spec/ui/21-ui-kit.md), [ARC-003](../../spec/01-architektur.md) |
| Kontextmenü ist umgesetzt | `gcw_text_input.dart` (`contextMenuBuilder`, `gcwTextContextMenu`, Eintrag „Zwischenablage…“, [UI-027](../../spec/05-ui.md)); Aussagen „Einfügen-/Löschen-Knopf nur im Zielbild“ korrigiert. Ein Test kommt hinzu. | [07](07-ui-tool-seite.md), [31](31-zwischenablage.md), [56](56-objektkatalog.md) | [UI-027](../../spec/05-ui.md), [STATE-039](../../spec/03-zustand.md) |
| Links auf Code | Alle Links auf Dateien unter `prototype/` zeigen auf das GitHub-Repository (Branch `main`), auch für noch nicht vorhandene Dateien. Links auf Dokumente bleiben relativ. | alle Kapitel | – |

## Stand: Schritt 6b-A

| Thema | Was ändert sich | Betroffene Kapitel | Regel / ADR |
|---|---|---|---|
| Generierte, deferred Views und Symbol-Maler | `view.dart`/`painter.dart` im gespiegelten App-Ordner `gcw_app/lib/tools/<kategorie>/<id>/`; der Generator erzeugt `custom_views.g.dart` (deferred), keine Handliste; Laden beim Öffnen mit Platzhalter; Kern liefert `SymbolEntry.image` als relativen Pfad, Malen in der UI. | neu [25](25-views-und-maler.md); später nachzuziehen: [12](12-tool-modell.md), [15](15-generator.md), [22](22-symboltabellen.md), [60](60-tests.md) | [ADR-0051](../../adr/ADR-0051-generierte-views-und-symbolmaler.md), BODY-012–014, NAV-034, ARCH-033–035, TEST-039/040 |

## Stand: Schritt 6b-B

| Thema | Was ändert sich | Betroffene Kapitel | Regel / ADR |
|---|---|---|---|
| Dateien, Bilder und Teilergebnisse | Feldart FileFieldKind, FileValue/AssetRef/AssetStore (RAM je Tab, nie serialisiert), FilePickerPort (Prototyp: nicht verdrahtet), BinaryOutput, ctx.partial und partial im Job, Datei als Base64 im Server, flag_lookup im Server omitted | neu [26](26-dateien-bilder-teilergebnisse.md); später nachzuziehen: [13](13-feldmodell.md), [35](35-navigation.md), [45](45-jobs.md), [60](60-tests.md), [65](65-server.md) | [ADR-0052](../../adr/ADR-0052-dateien-assetref-teilergebnisse.md), TOOL-054–057, OUT-010–012, NAV-035–039, RUN-031–033, BUILD-029/030, UI-029, TEST-041, CHK-046 |
| Server-Läufe im Isolate | jeder Lauf im Server in eigenem Isolate; Zeitlimit und `DELETE` beenden auch synchrone Tools; Web bleibt kooperativ; `GCW_ISOLATE`; `syncTimeout`/`GCW_TIMEOUT_MS` in 45/65 nachgetragen (`GCW_RUN_SYNC_MS`, 30 s nach RUN-019) | neu [66](66-server-laeufe-beenden.md); ergänzt [45](45-jobs.md), [65](65-server.md) | [ADR-0053](../../adr/ADR-0053-server-isolate.md), RUN-034–037, BUILD-031, ARCH-019 |
## Stand: Schritt 7b-1 (Handbuch-Quellen nachgezogen)

| Thema | Was ändert sich | Betroffene Kapitel | Regel / ADR |
|---|---|---|---|
| Einheitlicher Lauf-Vertrag | Kapitel 45 ist neu gefasst („Lauf-Vertrag: ein `run` für jedes Tool“): `RunEvent`, `RunController`, `ToolSession`, `RunMode`, `checkpoint()`, 30-s-Limit, Tab-Besitz, `200`/`202`. `JobTool`, `longRunning`, `JobController`, `GcwJobArea` und `JobEvent` entfallen überall | [45](45-jobs.md), [12](12-tool-modell.md), [20](20-neues-tool.md), [40](40-fehler.md), [07](07-ui-tool-seite.md), [10](10-architektur.md), [16](16-architektur-qualitaet.md), [55](55-ui.md), [56](56-objektkatalog.md), [57](57-ui-und-architektur.md), [95](95-glossar.md), [96](96-dart-flutter-referenz.md) | [ADR-0044](../../adr/ADR-0044-einheitlicher-lauf-vertrag.md), RUN-001–037 |
| Server | Kapitel 65 ohne `_runSync`/`syncTimeout`/`/jobs`-Endpunkt je Tool; `200`/`202`, Job-Abruf, `omitted`, Dateien als Base64 | [65](65-server.md), [66](66-server-laeufe-beenden.md) | [ADR-0053](../../adr/ADR-0053-server-isolate.md), RUN-028–037 |
| Persistenz erklärt | neuer Abschnitt 15 in Kapitel 30: Schlüssel, Tab-Record `v:2`, `shared_preferences` einheitlich, Plattformen (Unverifiziertes gekennzeichnet), Legacy-Migration (Q-32 offen), Aufräumen, `error_storage_write`, Austauschpunkt, neuer Schlüssel | [30](30-zustand.md), [40](40-fehler.md), [75](75-abhaengigkeiten.md) | [ADR-0050](../../adr/ADR-0050-persistenz-einheitlich-shared-preferences.md), STATE-040–048 |
| Tabs, Tool zu Tool, Teilen | Tabs als Bottom-Sheet, Aktionsspalte ab 600 dp und Fortsetzen-Pille, Stapel je Tab, `qrMaxBytes` 1.000, Teilen-Dialog | [08](08-ui-tabs-menue.md), [06](06-ui-start-listen.md), [07](07-ui-tool-seite.md), [35](35-navigation.md) | [ADR-0048](../../adr/ADR-0048-navigation-von-tool-zu-tool.md), [ADR-0049](../../adr/ADR-0049-tabs-bottom-sheet-vorschau-neustart.md), NAV-023–039 |
| Build und Architekturtests | Weg von der Änderung zum Artefakt, Geheimnisse ohne `SecretStore`, Generator-Schritt 4b, Architekturtests ARCH-017–035 | [90](90-build-pipeline.md), [16](16-architektur-qualitaet.md), [60](60-tests.md), [15](15-generator.md) | ARCH-017–035, [ADR-0051](../../adr/ADR-0051-generierte-views-und-symbolmaler.md) |
| Felder, Symboltabellen | `FileFieldKind` (zehnte Feldart), `SymbolTableBody`, Symbol-Hooks, `flag_lookup` ist `omitted` | [13](13-feldmodell.md), [22](22-symboltabellen.md) | TOOL-054–057, BODY-011–014 |
| Glossar | neue Begriffe: RunController, ToolSession, RunMode, checkpoint, RunPartial, AssetRef, FilePickerPort, SymbolPainterBuilder, qrMaxBytes, Aktionsspalte, WithCache, retention, ToolFrame, OpenToolAction, TabPreview | [95](95-glossar.md) | – |

## Stand: Schritt 7b-2 (UI-Kapitel, Farbfelder)

| Thema | Was ändert sich | Betroffene Kapitel | Regel / ADR |
|---|---|---|---|
| Aktionsspalte und „Fortsetzen“ | ab 600 dp offene Aktionsknöpfe (kein ⋮, kein Langdruck), kompakt Langdruck-Sheet; Pille „Fortsetzen · vor 3 min“ | [06](06-ui-start-listen.md), [01](01-rundgang.md), [95](95-glossar.md), [03](03-konzepte.md) | UI-Katalog `GcwListItem`, Schritt 5a |
| Lauf-Fläche, Anzeige- gegen Kopierwert | neu §7.2 (Zustände, Balken, Auto→Manuell, Tab-Besitz, Test `run_area_test.dart`) und §7.3 | [07](07-ui-tool-seite.md), [45](45-jobs.md), [03](03-konzepte.md) | [RUN-025–026](../../spec/19-lauf.md), [RUN-032](../../spec/19-lauf.md), [OUT-008–009](../../spec/20-ausgabe-body.md) |
| Tabs-Sheet, Tool→Tool, Menü unten, Teilen/QR | neu §4.1–4.4 in Kapitel 08; Kapitel 35 nennt fünftes Ziel, Teilen und Lauf je Frame | [08](08-ui-tabs-menue.md), [35](35-navigation.md), [01](01-rundgang.md) | [NAV-020–039](../../spec/04-navigation.md), [ADR-0048](../../adr/ADR-0048-navigation-von-tool-zu-tool.md), [ADR-0049](../../adr/ADR-0049-tabs-bottom-sheet-vorschau-neustart.md) |
| Farbfelder (R6-23) | Farbmarker `sw:#RRGGBB` (in doppelten geschweiften Klammern) in `build.py`, Klasse `.sw` in `extra.css`, gesetzt in den Farbtabellen | [09](09-ui-design.md), [56](56-objektkatalog.md) | – |
| Einstieg, Rundgang, Konzepttabelle | Lesepfade nennen 25, 26, 45, 66; Rundgang um neue Bildschirme (mit `SHOT`-Markern); Konzepttabelle um Lauf-Vertrag, Teilergebnisse, `display`/`copy`, Views, Dateien, Isolate, Retention, Architekturtests ergänzt; `03-konzepte.md` von einer Textbeschädigung („S“ → „t“) repariert | [00](00-einstieg.md), [01](01-rundgang.md), [03](03-konzepte.md) | – |

## Noch offen im Handbuch
Diese Punkte sind **nicht** eingearbeitet oder nicht geprüft:

- Abbildungen (`!shot`) zeigen teils den Stand vor R6 (Tabs-Seite, Job-Balken, Menü); neue Screenshots folgen in Schritt 8.
- Kapitel 25, 26 und 66 stehen in `nav.json` (neu erzeugt mit `relink.py --write`, 43 Einträge); `html/` ist weiter veraltet.
- Kapitel 96 (Dart-Referenz) nennt weiter einzelne Bestandsnamen in Prosa; die Codebeispiele zum Lauf sind angepasst.
- Farbfelder (Marker `sw:#RRGGBB`) sind in den Quellen gesetzt und im gebauten HTML als `class="sw"` sichtbar (Schritt 8c).
- Das HTML-Handbuch wird erst in Schritt 8 gebaut; `html/` ist veraltet.
