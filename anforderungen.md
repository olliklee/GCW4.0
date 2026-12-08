# Anforderungen – Rückverfolgung

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Runde 5.2) · Datum: 2026-12-01 · Betrifft: T1–T6, U1–U8, Q1–Q5, P1–P6, Z1–Z2

Legende Status: **offen** = noch kein ADR · **adressiert** · **teilweise** · **begründet verworfen**.
Stand Runde 6: ADR-0001…0040 sind geführt (Freeze-Liste: [`zielbild.md`](zielbild.md) §10); die Spalte „Ist" hält den Befund aus [`bestand.md`](bestand.md) fest,
„ADR" den zuständigen Entscheidungsort, „Spec" die Regel-IDs aus `refactoring/arc/spec/`.

## 1. Tool-Modell und Erweiterbarkeit

| ID | Anforderung (kurz) | Ist-Befund | Status | ADR | Spec |
|---|---|---|---|---|---|
| T1 | Neues Tool = ein Ordner; keine Änderung zentraler Dateien (Registry, all-views, i18n, Suchstrings, pubspec) | 6-8 zentrale Stellen, 12.314-Zeilen-Registry, 386 Asset-Zeilen | teilweise | 0002, 0003, 0033, 0036, 0042, 0045, 0047 | TOOL-001, TOOL-028/029, TOOL-014, TOOL-016, CHK-009, EXT-001–018, TOOL-043/044; TOOL-045–047, BODY-001–011, ARC-032/033 |
| T2 | Keine monolithische Registry, keine Datei mit Abhängigkeit auf alle Tools; Generator nur mit automatischem Build und echtem Nutzen; Alternativen vergleichen | 12.314 Zeilen, 584 Imports; zweite Liste in `all_tools_view.dart` (983 Zeilen); kein Generator | teilweise | 0003, 0021 | TOOL-008–011, ARC-010 |
| T3 | Reihenfolgen explizit modellieren | implizit: Registry-Reihenfolge in Filtern, alphabetisch/Nutzungszähler in Listen | adressiert | 0003, 0042 | TOOL-012, TOOL-012 (Gruppen-ID = Textschlüssel) |
| T4 | Plugin-Prinzip im Kleinen (Multitool-Einzeiler, neue Zahlenfolge = eine Definition, Koordinatenformat, irrationale Zahlen) | 50 Adapter + zentrale Liste; Zahlenfolge an ~8 Stellen; Format als `part`; je irrationale Zahl eigenes Tool | teilweise | 0003, 0017, 0018, 0036, 0042 | TOOL-013, TOOL-019–020, COMP-015–017, COMP-019, COMP-021, EXT-001–018, TOOL-013, EXT-038–041 |
| T5 | Encode/Decode als Tool-Eigenschaft, kein `if (switch)` im `build()`; Tools ohne Struktur unterscheidbar | kein Vertrag; `AbstractRotation` als Sonderfall; `mode` nur in 5 API-Mappern | adressiert | 0003, 0006, 0042, 0044 | TOOL-006, UI-004, TOOL-024/030, UI-024; TOOL-048–050, RUN-001/002 (JobTool entfällt) |
| T6 | Assets ohne `pubspec`-Überfrachtung („alle Dateien aus Ordner XYZ") | 386 Einträge; Symboltabellen nutzen `AssetManifest` (Teillösung) | teilweise | 0003 | TOOL-014–015, TOOL-019, TOOL-021 |

## 2. UI, Zustand, Navigation

| ID | Anforderung (kurz) | Ist-Befund | Status | ADR | Spec |
|---|---|---|---|---|---|
| U1 | UI-Rahmen nach `refactoring/ui/`, GUI austauschbar ohne Tool-Ordner, keine tiefen Bäume, eine GUI für alle Größen | `GCWTool` = Seite + Rahmen; Tools bauen direkt mit Material | teilweise | 0006, 0033, 0047, 0049 | UI-001–010, UIX-APP, UIX-KIT; BODY-001–008, NAV-020–022 |
| U2 | Eindeutige IDs für Tools und Eingabeelemente; Werte zentral speicher- und wiederherstellbar; kein gigantisches JSON | keine Feld-IDs, Zustand im `State`, 24 Tool-Dateien mit Prefs | adressiert | 0004, 0042, 0043, 0046, 0048, 0050 | TOOL-004, STATE-001–005, TOOL-044, STATE-034/035; R6: keine festen Größenlimits, keine vertraulichen Felder; Aufräumen nach Einstellung (STATE-041/042, ADR-0043); OUT-001–009, STATE-043–048 |
| U3 | Tabbing von Anfang an (parallel offen, Ansicht behalten, Eingaben zwischen Tabs übernehmen/verschieben) | Tabs im Speicher, nicht persistiert; Kopieren per `clone()`; kein Feldtransfer | teilweise | 0004, 0005, 0024, 0034, 0044, 0048, 0049 | STATE-012–016, NAV-008–011, JOB-014/015/021; RUN-011–017, NAV-020–033, STATE-043/044; R6: NAV-011/JOB-015 ENTFALLEN (Tab-Wechsel bricht nicht ab) |
| U4 | Persistenz neu bewerten (heute alles String in SharedPreferences) | 42 Keys, 303 Aufrufe, JSON-Dump als Backup, keine Schema-Version | adressiert | 0004, 0043, 0050 | STATE-006–008, STATE-011, STATE-017–020, STATE-040; R6: STATE-009/010 ENTFALLEN (keine festen Limits, Schreibfehler typisiert), Aufräumen nach Tagen/Anzahl als Einstellung: STATE-041/042 (ADR-0043); STATE-045–048 |
| U5 | i18n/Suche ohne Context-Ballast, statisch auffindbare Schlüssel, übergreifend nutzbar, Crowdin bleibt, Suche einfacher | 3.697 `i18n(context,…)`, zusammengesetzte Schlüssel, 8.359 Keys je Locale, fehlend → `''` | teilweise | 0008, 0019, 0032, 0042 | L10N-001–021, L10N-006/017 |
| U6 | Theme-Konstanten zentral (Icon-Größen, Abstände) | Konstanten + Funktionen gemischt, Roboto fest | adressiert | 0006 | UI-011–014, UIX-THM |
| U7 | Spezialkomponenten neu (Coord, Map, Tabelle, Painter-Basis, Formelrechner) | 30 Formate als `part`; MapView >1.300 Zeilen; Tabelle `List<List<Object?>>`; Painter im Widget | adressiert (Papier, unverifiziert) | 0012–0018, 0033, 0046, 0047 | COMP-001–020, UIX-KIT; BODY-001–011, OUT-007 |
| U8 | Sprach-, Theme- und Schriftgrößenwechsel wirken ad hoc ohne Neustart (auch in offenen Tabs/Dialogen); Schriftgröße in drei Stufen (0,875/1,0/1,25) × Systemskala, persistiert | Prototyp: Sprache/Theme/Schriftgröße live | adressiert (Prototyp) | 0032 | UIX-THM-011/012 |

## 3. Qualität

| ID | Anforderung (kurz) | Ist-Befund | Status | ADR | Spec |
|---|---|---|---|---|---|
| Q1 | Typisierte Fehler, kein Schlucken, UI entscheidet; UI-/Framework-Fehler global abfangen, zentrales Fehler-Widget mit Opt-in-Bericht | 52 leere `catch`, kein `ErrorWidget.builder`, `i18n` → `''`; Meldungen ad hoc | teilweise | 0007, 0034, 0042, 0043, 0044, 0046 | R6: Schreibfehler typisiert (STATE-040), `SecretStore` entfällt; ERR-001–019, JOB-023, TOOL-039/043, UI-025, ERR-020/021; RUN-005/015/018/019, OUT-002, STATE-047/048 |
| Q2 | Einfaches UI-Testkonzept, Tool-GUIs automatisiert prüfbar | 0 aktive UI-Tests (2 auskommentierte `testWidgets`), Helfer auskommentiert | teilweise | 0009, 0034, 0042, 0044 | TEST-001–025, UIX-TST, JOB-012–015/021, TEST-005–007; RUN-001–030, TEST-031–038; JOB-012–015/021 ENTFALLEN |
| Q3 | Zeitgemäße Logiktests, komplexe Datenstrukturen, Bestandstests migrierbar | 874 tabellengetriebene Tests, aber `flutter_test` auch für reine Logik, Logik teils Flutter-gebunden | adressiert | 0002, 0009 | TEST-003, TEST-026–030, ARC-021–023 |
| Q4 | Schlanke Abhängigkeiten, Wrapper-Pflicht, Extraktion prüfen, keine Doppelversionen | 57 + 7 Einträge, 4 Git-Forks, `any`-Constraints, `shelf` in der App, Lock ignoriert | teilweise | 0011, 0027 | DEP-001–017 |
| Q5 | Testkonzept: tabellengetrieben mit **einem Test je Fall**; neue oder geänderte Falltabellen typisiert (Record/Klasse), Widget-Fälle über `ValueVariant`; bestehende `Map`-Tabellen dürfen bleiben (kein Massenumbau) | 874 tabellengetriebene Tests, meist `Map<String, Object?>`; Formelrechner 712 Zeilen | adressiert (Prototyp) | 0009 | TEST-026–030 |

## 4. Plattform und Betrieb

| ID | Anforderung (kurz) | Ist-Befund | Status | ADR | Spec |
|---|---|---|---|---|---|
| P1 | Build-Varianten Normal/Gold/Nightly per Konfiguration (App-ID, Name, Logo) | keine Flavors, feste ID, Name/Logo über PackageInfo/Asset | teilweise | 0010, 0022 | BUILD-001–005, BUILD-020–021 |
| P2 | Server-Variante ohne GUI: REST → Logik → JSON; Kern flutterfrei; Einstiegspunkt, Schema je Tool, Fehlerabbildung, Konfiguration; im Prototyp belegt | 5 Mapper, Server importiert Flutter-UI-Datei, keine Registry-Anbindung, kein Schema | teilweise | 0002, 0010, 0020, 0024, 0030, 0034, 0044, 0045, 0046 | BUILD-006–015, BUILD-022/024/025, ARC-002, ARC-025, JOB-016–026; RUN-028–030, ARC-032/033, OUT-008, BUILD-028 |
| P3 | Deeplinks: Web-Link mit Tool + Eingaben; App öffnet denselben Link | Hash-URL + Alias, `webParameter`; kein App-Link/Universal-Link | teilweise | 0005, 0048, 0049 | NAV-003–007, NAV-012, NAV-016–018; NAV-027, NAV-032 |
| P4 | Web eigenständig und schnell, Lazy Loading je Seite | kein `web/`, 0 `deferred`, ~15 MB Datencode | teilweise | 0005, 0021 | NAV-012–016, BUILD-016–020, UIX-APP-019/020 |
| P5 | Migration: Rebuild plus Umzug funktionierender Widgets/Logik, hoher Automatisierungsgrad | `logic/` vs `widget/` getrennt, aber durchlässig | teilweise | 0001 | STATE-017, COMP-014, ARC-027 |
| P6 | Build-Pipeline für PR/Main/Tag: Generatorlauf (ADR-0040), Format/Analyse, Tests, Web/Server/Varianten, Artefakte; Prototyp baut damit | keine CI; Generator und Tests nur lokal | teilweise | 0023 | CI-001–024 (Zusatz-ID zu Q-10, keine AGENTS-ID) |

## 5. Übergreifende Fragen

| ID | Frage | Ist-Befund | Status | ADR | Spec |
|---|---|---|---|---|---|
| Z1 | Reicht der Bestand den heutigen Ansprüchen oder ist ein Rebuild sinnvoller? | Globaler Zustand, Zyklen, monolithische Registry, keine UI-Tests, Web ohne Build-Ordner | adressiert | 0001 | — (ADR-0001) |
| Z2 | Was hat sich in Flutter/Dart seit 2019 getan (Widgets, Persistenz, i18n, Codegen, Sprache)? | Flutter 3.50.0/Dart 3.14.0 bestätigt; Spikes S-1/S-2/S-4/S-5/S-6 bestanden | adressiert | [`stand-der-technik.md`](stand-der-technik.md) | — (Doku) |

## 6. Szenarien (Abnahme Runde 3)

Die 14 Szenarien aus AGENTS Abschnitt 8 sind in [`zielbild.md`](zielbild.md) §9 mit Ablauf und Dateien durchgespielt.
Die Spalte „Ist" hält fest, ob der Bestand das Szenario heute trägt; der Soll-Zustand steht in §9.

| Nr. | Szenario | Ist heute |
|---|---|---|
| 1 | Neues Encode/Decode-Tool (ROT-13) | 6–8 Stellen (siehe T1) |
| 2 | Neue Symboltabelle mit Bildern | Ordner + `pubspec`-Zeile + Registry + i18n + ZIP |
| 3 | Neue Zahlenfolge (n-te Zahl, Vorkommen) | ~8 Stellen, 5 Widget-Klassen |
| 4 | Neues Koordinatenformat | `part` + `allCoordinateWidgetInfos` + Enum + i18n |
| 5 | Neuer Multitool-Eintrag | Adapterdatei + zentrale Liste |
| 6 | Zweite Sprache / Übersetzung ändern | JSON je Locale, 23 Dateien, Crowdin |
| 7 | Tool in zwei Tabs, Eingaben übernehmen, Neustart | Tabs nicht persistiert, kein Transfer |
| 8 | Logikfehler / unerwarteter Widget-Fehler | kein Fehlermodell, kein globaler Hook |
| 9 | Deeplink Browser + installierte App | Web ja (Hash), App nein |
| 10 | Gold-/Nightly-Build | nein (keine Flavors) |
| 11 | REST-Aufruf einer Logikfunktion | 5 Mapper, nicht Registry-breit |
| 12 | UI-Test für ein Tool | nein (kein Harnisch) |
| 13 | Rahmen/Theme tauschen ohne Tool-Ordner | nein |
| 14 | Externe Lib austauschen (nur Wrapper) | nur teilweise gekapselt |

## 7. Abdeckungsstand

| Gruppe | Anzahl | offen | adressiert | teilweise | verworfen |
|---|---|---|---|---|---|
| T | 6 | 0 | 2 | 4 | 0 |
| U | 7 | 0 | 4 | 3 | 0 |
| Q | 4 | 0 | 1 | 3 | 0 |
| P | 6 | 0 | 0 | 6 | 0 |
| Z | 2 | 0 | 2 | 0 | 0 |
| **Summe** | **27** | **0** | **11** | **16** | 0 |

## 8. Entscheidungen der Klärungsrunde (2026-11-30)

Alle Fragen Q-01 bis Q-09 und alle Widersprüche W1–W5 sind entschieden (Details in
[`offene-fragen.md`](offene-fragen.md), Begründungen in [`ui-abgleich.md`](ui-abgleich.md)). Q-11 ist entschieden (ADR-0033); offen sind
nur Bytes im Server, CI-Runner und Redaktion.

- **T1/T2/T4:** Tool-Ordner als Quelle, Generator scans, Kern im eigenen Paket (Q-04, Q-06, Q-09)
- **T3:** explizite Reihenfolge (`order`/`sortMode`) – technische Entscheidung in ADR-0003
- **T5:** `Codec`-Merkmal – technische Entscheidung in ADR-0003/0006
- **T6:** generierter `pubspec`-Block im Kern (Q-06)
- **U1/U2/U5:** Body-Deskriptor, Feld-IDs, Tool-Texte im Tool-Ordner (Q-04, Q-09)
- **U3:** einmalige Feld-Kopie, Verlauf zentral (Q-05)
- **P1:** drei App-IDs (Q-03)
- **P2:** kuratierter Katalog, kurze Tools synchron, lange als Job, flutterfreier Kern (Q-02, Q-09, ADR-0030/0034)
- **P5:** Altlasten nur Referenz (Q-07)

Offen ist keine ID. **11 adressiert, 16 teilweise** (T1, T2, U5, P2, P5 sind „umgedeutet“). Teilweise
sind T1 (Q-11: Body-Varianten, ~98 % ein Ordner), T2 (CI/Generator), T4 (Multitool kein Einzeiler), T6
(~380 Asset-Zeilen), U1 (CustomBody ≤ 15), U3 (Jobs), U5 (i18n-Migration), Q1 (Berichtskanal), Q2
(Testmatrix), Q4 (Lock/Forks), P1–P6 (native Ressourcen, Ausgabevertrag, Hosting, Lazy Loading,
Migration, Pipeline). Begründung: `review/opus-5.5-2026-12-01.md` und
[`review/opus-5.5-full-2026-12-01.md`](review/opus-5.5-full-2026-12-01.md); Korrekturen in ADR-0019–0033.

## 9. Szenario-Abdeckung (Runde 3)

Alle 14 Szenarien aus AGENTS Abschnitt 8 sind in [`zielbild.md`](zielbild.md) §9 mit Ablauf und den angefassten
Dateien durchgespielt. Sollwert bei Erweiterungen: nur der Tool-Ordner (plus Assets/Texte) und
generierte Dateien.

| Nr. | Szenario | Deckt IDs | ADR |
|---|---|---|---|
| 1 | Neues Encode/Decode-Tool | T1, T2, T5, U2 | 0002, 0003, 0004, 0006 |
| 2 | Neue Symboltabelle mit Bildern | T1, T6, U5 | 0003, 0008 |
| 3 | Neue Zahlenfolge (n-te Zahl, Vorkommen) | T3, T4, U5 | 0003, 0017 |
| 4 | Neues Koordinatenformat | T4, U7 | 0003, 0012 |
| 5 | Neuer Multitool-Eintrag | T4 | 0003, 0018 |
| 6 | Zweite Sprache / Übersetzung ändern | T1, U5 | 0003, 0008 |
| 7 | Zwei Tabs, Eingaben übernehmen, Neustart | U2, U3 | 0004, 0005 |
| 8 | Logikfehler / unerwarteter Widget-Fehler | Q1 | 0007 |
| 9 | Deeplink Browser + installierte App | P3, U3 | 0005 |
| 10 | Gold-/Nightly-Build | P1 | 0010 |
| 11 | REST-Aufruf einer Logikfunktion | P2 | 0002, 0010 |
| 12 | UI-Test für ein Tool | Q2, Q3 | 0009 |
| 13 | Rahmen/Theme tauschen | U1, U6 | 0006 |
| 14 | Externe Lib austauschen | Q4 | 0011 |

Damit ist jede Anforderung mindestens einmal praktisch verortet; die Spezifikationsregeln (Runde 4)
erhalten je Szenario einen Prüfweg.

## 10. Review Runde 4.1 (Opus 5.5)

Grundlage: `review/opus-5.5-2026-12-01.md` (Urteil: tragfähig mit Auflagen). Die zwei Blocker sind
durch neue ADRs adressiert, die Statusangaben korrigiert.

| Befund | Maßnahme | Ort |
|---|---|---|
| B1: `gen-l10n` im flutterfreien Kern | eigener ARB→Dart-Textkatalog, `lookup`/`format` | ADR-0019, L10N-006/016/017 |
| B2: kein Ausgabe-/Ausführungsvertrag | `describe()`, `run()`, `sealed ToolOutput`, `ToolCodec` | ADR-0020, TOOL-002/024/006, BUILD-008/009 |
| T2: Generator manuell, keine CI | ein Generator-Einstieg, Bootstrap, `--check`; Pipeline ADR-0023 | ADR-0021, Q-10 |
| M2: Generator-Mechanik unklar | Top-Level `toolDefinition`, Bootstrap-Ausführung | ADR-0021, S-4 |
| M5: Reaktivität im Kern | `GcwObservable` + App-Adapter | ADR-0021, ARC-026 |
| M6: CustomBody nicht nachladbar | `custom_views.g.dart` deferred | ADR-0021, NAV-016 |
| M7: Assets im Kern/Server | `AssetSource` + `GCW_ASSET_ROOT` | ADR-0021, ARC-025, BUILD-013 |
| M9: P1 nur `dart-define` | native Flavors, `appFlavor`, Web-Präfix | ADR-0022, BUILD-003/020/021 |
| M10: 501-Anteil | A-18 entschieden: kuratierter Katalog, `omitted` = 404 | A-18, ADR-0030 |
| M11: Testmatrix | ein generischer Smoke, volle Matrix nur CI | TEST-002/009/017 |
| M12: Freeze vor Spikes | Freeze vorläufig, Spikes S-1…S-6 bestanden | [`spikes/README.md`](spikes/README.md), README |
| Build-Pipeline | Pflicht: PR/Main/Tag, Generatorlauf, Tests, Web/Server/Varianten; Prototyp baut mit | ADR-0023, CI-001–024, [`handbuch/src/90-build-pipeline.md`](handbuch/src/90-build-pipeline.md) |

Offen: nur Plattformdetails (iOS-Flavors, Web-Jobs im Browser, echte `deferred`-Größe); Q-11 ist
entschieden (ADR-0033), alle Spikes S-1…S-10 sind bestanden.

## 11. Voll-Review Runde 4.4 (Opus 5.5, gesamtes Projekt)

Grundlage: [`review/opus-5.5-full-2026-12-01.md`](review/opus-5.5-full-2026-12-01.md). Vollzählung: 1.182 Registry-Einträge = **1.056 Tools**
+ 118 Selections + 8 App-Seiten. Die wichtigsten Korrekturen:

| Befund | Maßnahme | Ort |
|---|---|---|
| B1: `run()` synchron, 233 Async-Einträge | `runJob` als `Stream<JobEvent>` mit Fortschritt und Abbruch | ADR-0034, TOOL-024, ERR-018, UI-020 |
| 501-Anteil 42,0 % (444/1.056) | ungeeignete Tools sind `omitted` (404), kein 501 | ADR-0025, BUILD-011, COMP-020 |
| „Tool = Ordner“ gilt nur für ~309 | Einzeltool / Familienmitglied / Symboltabelle trennen | ADR-0026, TOOL-001 |
| 214/506 Wurzeln importieren fremde Tools | Shared-Code-Extraktion vor Migration; 157 Ziele | ADR-0026, ARC-027, CHK-034 |
| Unterseiten fehlen | `/tool/<id>/<subpath>`, `subRoutes` | NAV-002/019, DELTA-018 |
| Generator zieht Daten (7,2 MB) | `definition.dart` ohne Logik/Daten; Lader generiert; S-4b | ADR-0026, TOOL-023 |
| Textkatalog lädt alle 23 Sprachen | Katalog je Locale, `deferred` | ADR-0019, L10N-018 |
| Lock inkonsistent, Git ohne Commit | Caret + Lock + `--enforce-lockfile`; Ref-Pflicht; Lizenzliste | ADR-0027, DEP-003–005/016/017 |
| `config.file` 85/374 | optional mit Defaults; ein Ordner je Tabelle | ADR-0025, TOOL-019 |
| Status zu optimistisch | 9 adressiert, 16 teilweise; U1/U3/Q4 teilweise, Z2 adressiert | §7 |

Nicht übernommen: die M3/M4-Alternative „View im Tool-Ordner“ (verworfen, ADR-0033); iOS-Build bleibt manuell.

## 12. Review Runde 3 (extern)

Grundlage: `review/review-extern-r3.md`. Entscheidungen in **ADR-0041**.

| Befund | Maßnahme | Ort |
|---|---|---|
| N1 Tab schließen überschreibt Nachbarn | Snapshot per Tab-ID; Regressionstest (Controller + Widget) | STATE-033 |
| N2 Handbuch-Kapitel 31/33 defekt | Handbuch neu gebaut; Prüfung auf Code-Fences und interne Platzhalter | CHK-041 |
| N3 Doppelpflege Decoder/Folgen | `members_data.dart` + Konsistenztest | EXT-037 |
| N4 stille Koerzierung, OpenAPI unvollständig | `acceptedKeys`, strenge `parse`, vollständiges OpenAPI | TOOL-041, BUILD-026 |
| N5 `StateError` als Steuerfluss | `UnknownToolException` | TOOL-042 |
| N6 Drift-Reste nach ADR-0040 | [`zielbild.md`](zielbild.md), CHK-007/012/024, P6 angepasst | CHK-007/012/024 |
| N7 Renderer-Map ohne Compilerprüfung | `switch` über sealed `FieldKind` | UIX-KIT-015 |
| N8 falsche `material_ui`-Begründung | Migration auf `package:material_ui`, keine Unterdrückung | DEP-018 |

Status-Änderung: T4 bleibt **teilweise** (Multitool-Einzeiler aus T4 braucht weiterhin zwei
Einträge, Daten und Funktion), U3 und P2 bleiben **teilweise** (iOS, Betrieb). Neu belegt im
Prototyp: Tab-Persistenz ohne Datenverlust, strenge REST-Eingaben, vollständiges OpenAPI.

## 13. Konzeptprüfung nach R4 (2026-12-02)

Prüfung jedes Architekturkonzepts aus #130/#131 gegen Spezifikation, ADR und Prototyp. „Beleg“ ist ein
Test oder eine Datei im Prototyp (`refactoring/arc/prototype/`). Der Status in den Tabellen 1–5 bleibt
bis zur Freigabe durch die Maintainer unverändert; die Spalte „Vorschlag“ nennt den neuen Stand.

| Konzept | IDs | Regeln / ADR | Beleg im Prototyp | Rest (Zielbild) | Vorschlag |
|---|---|---|---|---|---|
| Ein Ordner pro Tool | T1 | TOOL-001/014/015, ADR-0042 | 11 Tools; Asset `flags.json` im Tool-Ordner, Generator schreibt den Asset-Block; `registry_coverage_test` | `CustomBody`-Views (TOOL-029) | adressiert |
| Keine Registry | T2 | TOOL-008/009/031, ADR-0040 | `gen.dart --check`, keine handgeschriebene Liste | – | adressiert |
| Reihenfolgen | T3 | TOOL-012/035 | `toolGroups`, `fields_test` (Gruppen) | – | adressiert |
| Plugin im Kleinen | T4 | TOOL-013/020, EXT-001–041 | Multitool, Zahlenfolgen (n-te, Vorkommen), Formate, Einheiten, Konstanten, Alphabete | irrationale Zahlen als Konstanten-Beitrag | adressiert |
| Encode/Decode | T5 | TOOL-006/024/030 | `CodecTool`, `rot13_test`, Umschalter | – | adressiert |
| Assets ohne pubspec-Pflege | T6 | TOOL-014/019/021 | Generator-Block in `gcw_core/pubspec.yaml`, Web-Build lädt `packages/gcw_core/…` | Symboltabellen als ZIP + `config.file` | teilweise |
| Eine UI für alle Größen, austauschbar | U1 | UI-001–026, ADR-0006 | Fensterklassen, `buildField`, `GcwTokens`/`GcwMetrics`, Schriften | `go_router`, Aktionsleiste, Sheets | teilweise |
| IDs, Werte zentral | U2 | TOOL-004/044, STATE-001–038 | Feld-IDs geprüft, Werte-Maps, Datensatz je Eintrag | – | adressiert |
| Tabs und Verlauf | U3 | STATE-012–016/033/036/037, NAV-* | Vorschau/Tab, Kopie hinter Original, Neustart, keine Tab-Obergrenze (Q-25 entschieden), Verlauf ohne feste Obergrenze, Aufräumen nach Einstellung (STATE-041, ADR-0043) | „Fortsetzen“, Verlauf im Tool-Sheet | adressiert |
| Zwischenablage und Kontextmenü | U4, U1 | STATE-039, UI-027, ui:ST-131–137 | `ClipboardService` (Kern), `GcwTextInput` (Kontextmenü, Rechtsklick im Web), `GcwResult` (Kopieren); `clipboard_test`, `ui_kit_test` | Editor-Seite `/clipboard`; Einfügen aus der Systemzwischenablage wird gespeichert; keine feste Mengen-/Größengrenze, Aufräumen nach `keepDays`/`keepEntries` (STATE-041, Q-24 entschieden, ADR-0043) | adressiert |
| Vereinfachungen: keine Limits, keine vertraulichen Daten (Maintainer 2026-12-02, **ersetzt** die Zeile „Sichere Tokens“) | Q1, U2, U4 | STATE-004/009/010/024–026/028 ENTFALLEN, STATE-027/030/039/040, ADR-0043 (ersetzt ADR-0037) | Mapbox-Token öffentlich per `--dart-define`; Schreibfehler typisiert; Systemzwischenablage wird beim Einfügen gespeichert; Spätere Idee: Nutzer-API-Schlüssel (nicht Teil des Umfangs), dann `SecretStore` hinter Schnittstelle | Migration `EAN_DEFAULT_OPENGTIN_APIKEY` (als normaler Wert), Spike S-13 | adressiert |
| Persistenz | U4 | STATE-006/008/038, ADR-0004 | `KeyValueStore`, `{v, data}`, Schreibfehler typisiert (STATE-040) | Safe-Mode, Migration Altschlüssel | adressiert |
| i18n und Suche | U5 | L10N-001–026 | ARB überall, Sprachen deferred, Suchbegriffe als ARB-Schlüssel | Suchindex, Crowdin-Lauf | teilweise |
| Theme-Konstanten | U6 | UIX-THM-*, UI-010/012 | `tokens.dart`, `theme.dart` | Kontrasttest THM-14 | adressiert |
| Spezialkomponenten | U7 | COMP-001–021, ADR-0012–0018 | Koordinatenfeld mit Teilfeldern und Untertypen | Karte, Tabelle, Painter, Formelrechner | adressiert (Papier) |
| Fehlerkonzept | Q1 | ERR-001–021, TOOL-039/043 | zentrale Feldprüfung, Feldfehler, Snackbar + Details, Ersatz-Widget | `ReportSink`-Versand | teilweise |
| UI-Tests | Q2 | TEST-005–009 | `pumpTool`, generischer Test je Tool, 62 App-Tests | Goldens, Größenmatrix in CI | teilweise |
| Logiktests | Q3 | TEST-001–030 | `runOk`/`runErr`, Falltabellen als Records | – | adressiert |
| Abhängigkeiten | Q4 | DEP-001–018 | 4 Pakete, Caret + Lockdatei (`material_ui` exakt), Wrapper (`KeyValueStore`) | Lizenzliste aus Lock | teilweise |
| Varianten | P1 | BUILD-020/021, ADR-0022 | Android-Flavors, Web-Präfix | Logo je Flavor, iOS | teilweise |
| Server | P2 | BUILD-001–027, ADR-0010/0030/0034 | REST, Jobs, OpenAPI aus `FieldSpec`, `ServerConfig`; 22 Tests | Auth/Rate-Limit (bewusst nicht) | adressiert |
| Deeplinks | P3 | NAV-001–019 | `parseToolLink`, Vorbefüllen, Familien-Segment | App Links/Universal Links | teilweise |
| Web Lazy Loading | P4 | BUILD-016–019, TOOL-040 | 19 Teildateien, Sprachen deferred | Bundle-Report | adressiert |
| Migration | P5, Z1 | ADR-0001, `85-migration` | Muster Bestand → Feldarten | Migrationsplan (Runde 7, optional) | teilweise |
| Pipeline | P6 | CI-001–024 | `tool/setup.*`, `.woodpecker.yml` | Lauf auf Codeberg | teilweise |
| Pflicht-Lesepfad (Maintainer-Anforderung 2026-12-08): Es MUSS einen Einstieg mit höchstens sechs ADRs geben, die die aktuelle Architektur tragen; ersetzt ein neuer ADR einen davon, wird die Liste angepasst | Z1, U1 (Einstiegshürde) | [`adr/README.md`](adr/README.md) §2a | Liste ADR-0002, 0042, 0044, 0045, 0047, 0048; Handbuch Kapitel 00 §4.0 | Prüfweg Review (Liste ≤ 6, alle Links gültig) | adressiert |

Ergebnis: Jedes Konzept ist in Spezifikation und ADR adressiert; die verbleibenden „teilweise“ betreffen
Bausteine des Zielbilds, die der Prototyp bewusst nicht baut (Abschnitt „Rest“), keine Architekturlücken.