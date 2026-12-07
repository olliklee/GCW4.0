# Spezifikation – Landkarte

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Runde 4.1) · Datum: 2026-12-01 · Betrifft: alle

Normative Spezifikation für Menschen und AI-Agenten. Sie beschreibt **was gilt**, nicht warum; das
Warum steht in `refactoring/arc/adr/` und im Handbuch (Runde 5). Bei Widerspruch gilt diese
Spezifikation für den Unterbau, `refactoring/ui/` für alles Sichtbare (Q-01).

## Konventionen

- **MUSS / DARF NICHT / SOLL / SOLL NICHT / KANN** wie RFC 2119. Verbote stehen als `DARF NICHT`;
  `darf nicht`, `unzulässig` und `dürfen nur` gelten als gleichbedeutend und werden bei Änderungen
  ersetzt. Nur diese Verben für Pflichten.
- Jede Regel hat eine **stabile ID** (`ARC-001` …), den Bezug (R-ID/ADR) und einen **Prüfweg**.
- `D<n>`/`A<n>` verweisen auf `refactoring/ui/doc/spec/ai/ENTSCHEIDUNGEN.md`; `A-<n>` (mit Bindestrich)
  auf `refactoring/arc/offene-fragen.md`.
- IDs werden nie umnummeriert oder gelöscht; entfallene Regeln heißen `ENTFALLEN (siehe …)`.
- **Zielpfade** (`packages/…`, `tool/…`, `web/…`) gelten für das künftige Repository; **Dokumentpfade**
  (`refactoring/arc/…`) gelten heute.
- Code und Bezeichner Englisch; Dokumente Deutsch. Kommentare im Zielrepository Englisch; im Prototyp Deutsch, weil er Lernmaterial für das deutschsprachige Team ist (Entscheidung R4, [`prototype/README.md`](../prototype/README.md)).
- Keine Erklärprosa. Beispiele sind höchstens ~10 Zeilen und nur zur Abgrenzung konform/nicht konform.
- **Prüfweg lesen:** Ein Dateiname mit `_test.dart` ist ein Test, den der Prototyp **heute** enthält
  (`prototype/packages/*/test/`), wenn er dort existiert; sonst ist er ein Zieltest, der mit der
  Umsetzung entsteht. `Compiler`, `Generator`, `Lint …` und `flutter analyze` prüfen automatisch;
  `Review` heißt Checkliste in [`12-checklisten.md`](12-checklisten.md). „(Zielbild)“ kennzeichnet Regeln ohne Beleg im Prototyp.

## Landkarte

### Teil A · Architektur

| Thema | Datei | ID-Bereich | Wann lesen |
|---|---|---|---|
| Architektur, Pakete, Importe, Bootstrap | [`01-architektur.md`](01-architektur.md) | ARC-001–033 | immer zuerst |
| Tool-Definition, Registry, Assets, Familien | [`02-tool.md`](02-tool.md) | TOOL-001–057 | neues Tool, Generator |
| Identität, Zustand, Persistenz, Tabs | [`03-zustand.md`](03-zustand.md) | STATE-001–048 | Speicher, Tabs, Migration |
| Navigation, Links, Web | [`04-navigation.md`](04-navigation.md) | NAV-001–039 | Router, Deeplink, Tabs, Lazy Loading von Views |
| UI-Rahmen, Deskriptor, `ui_kit`, Theme | [`05-ui.md`](05-ui.md) | UI-001–029 | jede View |
| Fehler | [`06-fehler.md`](06-fehler.md) | ERR-001–021 | Logik und UI |
| i18n und Suche | [`07-i18n.md`](07-i18n.md) | L10N-001–026 | Texte, Schlüssel, Suche |
| Tests | [`08-tests.md`](08-tests.md) | TEST-001–041 | jeder Test |
| Build, Varianten, Server | [`09-build-server.md`](09-build-server.md) | BUILD-001–031 | Release, REST |
| Abhängigkeiten | [`10-abhaengigkeiten.md`](10-abhaengigkeiten.md) | DEP-001–018 | neue Lib, Wrapper |
| Spezialkomponenten | [`11-spezialkomponenten.md`](11-spezialkomponenten.md) | COMP-001–021 | Coord, Map, Tabelle, Painter, Formel, Folgen, Multitool |
| Checklisten | [`12-checklisten.md`](12-checklisten.md) | CHK-001–046 | vor jedem PR |
| Delta zur UI-Spezifikation | [`13-ui-delta.md`](13-ui-delta.md) | DELTA-001–041 | bei Konflikt mit `refactoring/ui/` |
| Build-Pipeline | [`14-build-pipeline.md`](14-build-pipeline.md) | CI-001–024 | PR, Release, Mini |
| Server-Jobs (Registry; Lauf-Vertrag ab R6 in 19) | [`15-jobs.md`](15-jobs.md) | JOB-018–020, 024–026 gelten (JOB-001–017, 021–023 ENTFALLEN, Nachfolger RUN-xxx) | Server-Job-Registry: Abbruch, Grenzen, Konfiguration |
| Arbeitsregeln für AI-Agents | [`16-ai.md`](16-ai.md) | AI-001–011 | Agenten, Code-Review |
| Erweiterungspunkte (Plugin-Konzept) | [`17-erweiterungen.md`](17-erweiterungen.md) | EXT-001–041 | Format/Folge/Decoder hinzufügen |
| Architekturqualität (Clean Architecture, SOLID) | [`18-architekturqualitaet.md`](18-architekturqualitaet.md) | ARCH-001–035 | Architektur-Review, neue Schicht |
| Lauf-Vertrag (ein `run`, RunController, Server-Lauf) [R6-S3] | [`19-lauf.md`](19-lauf.md) | RUN-001–037 | jedes Tool, Fortschritt, Teilergebnis, Abbruch, Server |
| Ausgabe (Anzeige-/Kopierwert) und Body-Varianten [R6-S3] | [`20-ausgabe-body.md`](20-ausgabe-body.md) | OUT-001–012, BODY-001–014 | Ergebnis, Datei-/Bildausgabe (`BinaryOutput`), `CustomBody`, eigene View (`view.dart`), Symboltabellen und Maler (`painter.dart`) |

### Teil B · UI/UX

| Thema | Datei | ID-Bereich | Wann lesen |
|---|---|---|---|
| Theme, Farbe, Schrift, Maße | [`ui/20-theme.md`](ui/20-theme.md) | UIX-THM-001–012 | jede View |
| UI-Kit | [`ui/21-ui-kit.md`](ui/21-ui-kit.md) | UIX-KIT-001–015 | jede View |
| App-Rahmen | [`ui/22-rahmen.md`](ui/22-rahmen.md) | UIX-APP-001–022 | Rahmen, Navigation, Tabs |
| Bildschirme/Dialoge | [`ui/23-bildschirme.md`](ui/23-bildschirme.md) | UIX-SCR-001–012 | App-Seiten |
| UI-Tests/Screenshots | [`ui/24-tests.md`](ui/24-tests.md) | UIX-TST-001–014 | Tests, Handbuch |

**ID-Namensraum:** Verweise auf die UI-Quelle tragen das Präfix `ui:` (z. B. `ui:ERR-82`), damit sie
nicht mit Arc-IDs wie `ERR-082` verwechselt werden.

**Vorrang:** Teil A ist bei technischen Konflikten führend; Teil B bei sichtbarem Verhalten, soweit
[`13-ui-delta.md`](13-ui-delta.md) nichts anderes sagt. Die UI-Quelle (`refactoring/ui/doc/spec/`) bleibt Detailkatalog
für Bausteine/Screens; sie wird nicht dupliziert (Single Point of Truth).

## Konsistenzcheck (Runde 5.0)

| Prüfung | Ergebnis |
|---|---|
| Regel-IDs | 563 Teil-A-Regeln (466 bis R5, +97 in R6 Schritt 3; ENTFALLEN-Zeilen zählen mit) + 75 UIX-Regeln (Zählung: `^\| <PRÄFIX>-<NNN> \|` über `spec/*.md` bzw. `spec/ui/*.md`); keine Duplikate, keine Lücken |
| Vorrang A/B | technische Konflikte → A; sichtbares Verhalten → B/UI, außer `13-ui-delta` |
| i18n | ADR-0032: aktuelle Locale + Englisch, Rest deferred; keine „nur Englisch“-Regel mehr |
| Server | ADR-0030: kuratierter Katalog, omitted = 404; Bytes nur exposed, ohne Größenobergrenze (ADR-0043) |
| Tool-Modell | ADR-0033/0045/0047: Regelfall ein Ordner im Kern, Body-Varianten, `CustomBody` ohne Grenze (Richtwert); Metadaten/Runner getrennt |
| Lauf | ADR-0044 (ersetzt ADR-0034): ein `run`, `RunEvent`, `checkpoint()`, Lauf gehört dem Tab; Server `200`/`202` (R6 Schritt 3) |
| Unterseiten | ADR-0029: View/Route am Elterntool, kein eigener Server-Endpunkt |
| UI-Quelle | 1.600 UI-Regeln bleiben Referenz; keine Kopie, keine zweite Wahrheit |
| Offen | nur iOS-Varianten (manuell); Architektur, Jobs und Spec sind geschlossen |

Migration ist **nicht** Teil dieser Fassung; sie folgt in Runde 7 (optional) und ergänzt dann
`15-migration.md`, ohne bestehende IDs zu ändern.

## Lesereihenfolge

| Rolle | Reihenfolge |
|---|---|
| Neues Tool | [02 · Tool-Definition, Registry, Assets, Familien](02-tool.md) → [05 · UI-Rahmen, Deskriptor, ui_kit, Theme](05-ui.md) → [06 · Fehler](06-fehler.md) → [07 · i18n und Suche](07-i18n.md) → [08 · Tests](08-tests.md) → [12 · Checklisten](12-checklisten.md) |
| Speicher/Tabs | [03 · Identität, Zustand, Persistenz, Tabs](03-zustand.md) → [04 · Navigation, Tabs, Deeplinks, Web](04-navigation.md) → [08 · Tests](08-tests.md) |
| Server | [01 · Architektur, Pakete, Importe, Bootstrap](01-architektur.md) → [02 · Tool-Definition, Registry, Assets, Familien](02-tool.md) → [06 · Fehler](06-fehler.md) → [09 · Build-Varianten, Web und Server](09-build-server.md) |
| Review | [12 · Checklisten](12-checklisten.md) → betroffenes Thema → [01 · Architektur, Pakete, Importe, Bootstrap](01-architektur.md) |

## Verhältnis zu anderen Quellen

| Quelle | Rolle |
|---|---|
| `refactoring/arc/adr/` | Begründungen und Optionen; diese Spezifikation setzt sie um |
| `refactoring/arc/zielbild.md` | Überblick und Szenarien; keine Regeln |
| `refactoring/ui/` | führend für Aussehen/Verhalten (Q-01); Technik nur, soweit hier bestätigt |
| `refactoring/arc/bestand.md` | Ist-Befund; keine Gültigkeit für 4.0 |

## Änderungsprotokoll

| Datum | Anlass | Änderung | ADR |
|---|---|---|---|
| 2026-12-01 | Review R3 (`review/review-extern-r3.md`) | neu: TOOL-041 (strenge Schlüssel, keine Koerzierung), TOOL-042 (UnknownToolException), STATE-033 (Tab per ID), EXT-037 (`members_data.dart` + Konsistenztest), BUILD-026 (vollständiges OpenAPI), DEP-018 (`material_ui`), CHK-041 (Handbuch-Fences); präzisiert: UIX-KIT-015 (`switch` statt Registry-Map), CHK-007/012/024 (kein Drift-Test mehr, ADR-0040), L10N-002 (Schlüsselschema an TOOL-016 angeglichen) | ADR-0041 |
| 2026-12-02 | Review R4 ([`review/review-extern-r4.md`](../review/review-extern-r4.md)) | Feldmodell und Tool-Arten: TOOL-001/002/004/006/012/013/016/020/023/024/030/039/040/041 präzisiert, TOOL-025 ENTFALLEN, neu TOOL-043/044; UI-023/024 präzisiert, neu UI-025/026; neu EXT-038–041 (Einheiten, Konstanten, Alphabete, Daten-Import); STATE-026 präzisiert, neu STATE-034/035; BUILD-008/024 präzisiert, neu BUILD-027; neu ERR-020/021; L10N-006/017 präzisiert; TEST-005–007 auf Harness; ARC-026 ENTFALLEN; DELTA-025 präzisiert, neu DELTA-032/033 | ADR-0042 |
| 2026-12-02 | Maintainer: Zwischenablage, Kontextmenü, UI-Kit-Bausteine | neu STATE-039 (App-Zwischenablage), UI-027 (eigenes Kontextmenü inkl. Rechtsklick im Web); Prototyp: `GcwTextInput`, `GcwChoice`, `GcwResult`/`GcwTable` (Sortieren), `TableOutput`/`SectionsOutput` | ADR-0042 |
| 2026-12-02 | Maintainer: Buchstabentrenner, Sortierung der Werkzeuglisten | neu UI-028 (`GcwGroupedList` mit `PinnedHeaderSliver`, Buchstabenleiste als Eigenbau mit „springen und nachführen“, Q-23 entschieden); STATE-023 präzisiert (`lastUsed` für „Zuletzt“); UI-023 an die `auto`-Regel von `GcwChoice` angeglichen (ui:41 statt „≤ 3 Optionen“); Prototyp: Startseite A–Z/Zuletzt, „Häufig“ bewusst weggelassen | – |
| 2026-12-02 | Review R5 (`review/review-extern-r5.md`), Maintainer-Entscheide | TOOL-009/010, ARC-010, CHK-007/028 vereinheitlicht (nur der Asset-Block der `pubspec.yaml` ist eingecheckt, `--check` prüft ihn in der CI); neu ARC-030/031 (`src/` importiert keine `*.g.dart`, `Catalogs` per `RunContext`; `toolEntries` nur über `all_tools.dart`); TOOL-037/019 (Symboltabellen sind sichtbare Tools); TOOL-002/016 (optionale Beschreibung, Beispiel, Tipp, `placement`); STATE-004/025, NAV-006, CHK-021 ENTFALLEN (keine vertraulichen Felder), STATE-003/012/021, ERR-010 angepasst; STATE-036 mit `restore_tabs` und „Beim Start“; neu DELTA-036/037 | ADR-0040 |
| 2026-12-02 | Maintainer: sichere Tokens als Anforderung | STATE-026: Keystore-Adapter MUSS vorhanden sein (statt „erst mit dem ersten Tool“); Zeile in [`anforderungen.md`](../anforderungen.md) §13 | ADR-0037 (ab R6 durch ADR-0043 ersetzt) |

## Pflege

- Neue Regel: nächste freie Nummer im Thema, Bezug und Prüfweg angeben.
- Regel ändern: nur mit ADR (Architektur-Freeze), sonst redaktionell präzisieren.
- Jede Regel MUSS prüfbar sein; sonst streichen oder als SOLL mit Review-Prüfweg führen.

## Änderungsprotokoll R6 (2026-12-02, Maintainer-Review, ADR-0043)

Formulierungen der sechs Entscheide (Handbuch bitte wortgleich übernehmen):

1. **Keine festen Limits, Aufräumen nach Einstellung:** „Es gibt keine feste Obergrenze für Zwischenablage, Verlauf, JSON-Objekte, Tabellen und Records; Tabs haben keine Obergrenze. Verlauf und Zwischenablage räumen sich nach `keepDays`/`keepEntries` auf (0 = aus; STATE-041/042). Ein Schreibfehler (Browser-Quota ~4,7 MB laut Spike S-7, Platte voll) wird als typisierter Fehler gemeldet, nie verschluckt; die App setzt kein eigenes Limit.“ Q-24/Q-25 entschieden (2026-12-02).
2. **Keine vertraulichen Daten:** „Alles, was Nutzer eingeben, ist öffentlich.“ Und: „Spätere Idee: Nutzer-API-Schlüssel (nicht Teil des Umfangs). Dann wäre ein SecretStore hinter einer Schnittstelle sinnvoll; bis dahin nicht gebaut.“ Mapbox: „öffentlicher Client-Token, per Build-Konfiguration (`--dart-define`) einkompiliert, nicht exportiert, nicht in den Einstellungen; es darf nur ein öffentlicher Token (`pk.`) einkompiliert werden, ein geheimer (`sk.`) nie.“
3. **Systemzwischenablage:** „Ein aus der Systemzwischenablage eingefügter Wert wird in diesem Moment in die App-Zwischenablage aufgenommen.“
4. **Capabilities:** „Das Konzept bleibt für künftigen Bedarf und beschreibt nur reale Unterschiede. GC Wizard nutzt weder Kamera noch Mikrofon; Teilen (Link, QR) funktioniert auch auf Desktop.“ Konkrete Liste: unverifiziert (Q-29).
5. **`ui_kit`:** „Es gibt kein Dart-Paket `ui_kit`, sondern einen Ordner: `gcw_app/lib/src/ui_kit/` (Prototyp) bzw. `lib/ui_kit/<kategorie>/` (Zielbild).“
6. **Kontextmenü:** UI-027 ist im Prototyp umgesetzt (`gcw_app/lib/src/ui_kit/gcw_text_input.dart`, Eintrag „Zwischenablage…“ bei Langdruck/Rechtsklick). In Spec und ADRs stand kein Satz „nicht umgesetzt“; keine Änderung nötig.

| Datei | Änderung |
|---|---|
| `01-architektur.md` | ARC-003 (Ordner statt Paket), ARC-015 (Capabilities nur reale Unterschiede) |
| `03-zustand.md` | ENTFALLEN: STATE-009, STATE-010, STATE-024, STATE-026, STATE-028 (STATE-004/025 waren schon ENTFALLEN, Text angepasst); neu gefasst: STATE-008, STATE-021, STATE-027 (Mapbox-Token öffentlich), STATE-030 (keine Obergrenze), STATE-039 (Systemzwischenablage wird beim Einfügen gespeichert); neu: STATE-040 (Schreibfehler typisiert) |
| `06-fehler.md` | ERR-003 (`limit` nur `time`) |
| `09-build-server.md` | BUILD-022 (keine Bytes-Obergrenze), BUILD-023 (öffentlicher Token) |
| `11-spezialkomponenten.md` | COMP-011 ENTFALLEN (kein Zeilenlimit) |
| `17-erweiterungen.md` | EXT-023 (API-Schlüssel sind keine Format-Metadaten) |
| `18-architekturqualitaet.md` | ARCH-005 (ohne Secrets) |
| `README.md` | Landkarte Server-Zeile, dieser Block |

ENTFALLEN-Marker (ID-Zeile bleibt): STATE-009, STATE-010, STATE-024, STATE-026, STATE-028, COMP-011; bereits früher: STATE-004, STATE-025, NAV-006, CHK-021.
Bewusst unverändert (Betriebsschutz bzw. Rechengrenzen, siehe Q-25–Q-27): JOB-019/021/024, BUILD-013/014, STATE-016/037 (Tab-Anzahl der UI-Spec), TOOL-021/EXT-026 (Asset statt Quelltext ab 100 KB; Auslieferung, kein Limit), ADR-0017 (`maxIndex`).
- Nachtrag R6 (Schritt 1): `03-zustand.md` STATE-016 (Tab-Obergrenze) ENTFALLEN, passend zum Prototyp (`TabsController.maxTabs` entfernt). Annahme, siehe Q-25.
## Änderungsprotokoll R6 · Schritt 3 (2026-12-07, ADR-0044–0050) [R6-S3]

Neue Dateien: [`19-lauf.md`](19-lauf.md) (RUN-001–030), [`20-ausgabe-body.md`](20-ausgabe-body.md) (OUT-001–009, BODY-001–011). Neue Regeln je Datei (alle ohne Umnummerierung):

| Datei | Neu | ENTFALLEN (siehe) |
|---|---|---|
| `15-jobs.md` | – (Intro) | JOB-001–017, JOB-021–023 (ADR-0044, RUN-…); JOB-018–020, 024–026 gelten weiter |
| `19-lauf.md` | RUN-001–030 | – |
| `20-ausgabe-body.md` | OUT-001–009, BODY-001–011 | – |
| `02-tool.md` | TOOL-045–052 | TOOL-024 (TOOL-049), TOOL-026 (RUN-006), TOOL-029 (BODY-007), TOOL-030 (TOOL-050), TOOL-032 (BODY-009); TOOL-002/005/037 redaktionell: `longRunning` → `runMode`, `SymbolTableBody` |
| `01-architektur.md` | ARC-032, ARC-033 | – |
| `03-zustand.md` | STATE-043–048 | – (STATE-022 redaktionell: Läufe laufen weiter) |
| `04-navigation.md` | NAV-020–033 | NAV-011 (RUN-016/017) |
| `05-ui.md` | – | UI-020 (RUN-025), UI-021 (RUN-027) |
| `08-tests.md` | TEST-031–038 | TEST-019, 021, 022, 023, 024, 025 (TEST-031–035) |
| `09-build-server.md` | BUILD-028 | BUILD-012 (RUN-028, BUILD-028) |
| `12-checklisten.md` | CHK-042–045 | CHK-035 (CHK-043), CHK-037 (CHK-042) |
| `13-ui-delta.md` | DELTA-038–041 | – |

Entscheidungen: ADR-0044 (Lauf-Vertrag), ADR-0045 (Ordner pro Tool), ADR-0046 (Anzeige-/Kopierwert), ADR-0047 (Body-Varianten, Symboltabellen), ADR-0048 (Tool-zu-Tool-Stapel), ADR-0049 (Tabs-Sheet), ADR-0050 (`shared_preferences`).
Neue Annahmen: A-27 bis A-41, Fragen Q-30 bis Q-32 ([`offene-fragen.md`](../offene-fragen.md)). Der Handbuch-Satz „Tab-Wechsel bricht den Job ab“ ist zurückgezogen.## Änderungsprotokoll R6 · Schritt 6 (2026-12-08, Architekturtests) [R6-S6]
Neu in [`18-architekturqualitaet.md`](18-architekturqualitaet.md): §6 ARCH-017–032 (Importgrenzen, Tool-Ordner-Vertrag, zentrale Dateien, Wrapper, Textschlüssel, Zyklen, IDs, Tool-Art, Generat-Drift, verbotene APIs, OpenAPI, Ausnahmen, Selbsttests) und §7 Prüfabdeckung (Inventar). `01-architektur.md` ARC-032/033: Verweis. Keine ID umnummeriert oder entfernt.

## Änderungsprotokoll R6 · Schritt 6b-A (2026-12-08, ADR-0051) [R6-S6b]

Generierte, deferred Views und Symbol-Maler. Neu: BODY-012–014 ([`20-ausgabe-body.md`](20-ausgabe-body.md) §4), NAV-034 ([`04-navigation.md`](04-navigation.md)), ARCH-033–035 ([`18-architekturqualitaet.md`](18-architekturqualitaet.md) §6, Inventarzeile §7), TEST-039/040 ([`08-tests.md`](08-tests.md) §6); [`02-tool.md`](02-tool.md): Zeile `custom_views.g.dart` in der Pflichttabelle (aus „Zielbild“ dorthin verschoben). NAV-016 und BODY-005 gelten unverändert, BODY-012 präzisiert den Ort. Annahmen A-43, A-44 ([`offene-fragen.md`](../offene-fragen.md)). Keine ID umnummeriert oder entfernt.

## Änderungsprotokoll R6 · Schritt 6b-B (2026-12-09, ADR-0052) [R6-S6b]
Dateien, Bilder, `AssetRef` und Teilergebnisse. Neu, ohne Umnummerierung: TOOL-054–057 ([`02-tool.md`](02-tool.md), Dateifeld, Filter, Grenze, Base64), OUT-010–012 ([`20-ausgabe-body.md`](20-ausgabe-body.md), `BinaryOutput`), NAV-035–039 ([`04-navigation.md`](04-navigation.md), `FileValue`/`AssetRef`, Sitzungsspeicher je Tab, Neustart, Links ohne Dateien, Frame-Fix), RUN-031–033 ([`19-lauf.md`](19-lauf.md), `ctx.partial`, Verwerfen bei Abbruch, `partial` im Job); RUN-006 und RUN-029 präzisiert. BUILD-029/030 ([`09-build-server.md`](09-build-server.md), Datei als Base64, `GCW_MAX_BODY_BYTES`), UI-029 ([`05-ui.md`](05-ui.md), `FilePickerPort`), TEST-041 ([`08-tests.md`](08-tests.md)), CHK-046 ([`12-checklisten.md`](12-checklisten.md)). BODY-011 gilt jetzt auch im Prototyp: `flag_lookup` ist `omitted` (ADR-0052 Nr. 8). Neue Annahmen: A-45 bis A-49; A-37 aktualisiert.

## Änderungsprotokoll R6 · Schritt 6b-C (2026-12-10, ADR-0053) [R6-S6b-C]
Server führt Tool-Läufe in einem Isolate aus. Neu, ohne Umnummerierung: RUN-034–037 ([`19-lauf.md`](19-lauf.md) §7: Isolate je Lauf, Beenden bei Limit/`DELETE`, sendbare Daten, Web und `GCW_ISOLATE` aus bleiben kooperativ), BUILD-031 ([`09-build-server.md`](09-build-server.md): `GCW_ISOLATE`, Standard an). Präzisiert: RUN-030 (gilt nur noch bei `GCW_ISOLATE` aus), BUILD-013 (Variablenliste), ARCH-019 ([`18-architekturqualitaet.md`](18-architekturqualitaet.md): `dart:isolate` im Server erlaubt, im Kern weiter verboten nach ARCH-017; Selbsttests ergänzt). RUN-009/019 unverändert (Isolate ist Server-Mechanismus, kein Vertrag für Tools).
