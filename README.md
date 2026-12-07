# Architektur-Neubau GC Wizard 4.0 – Einstieg

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Runde 6 (Prototyp mit UI-Palette; 6 Tools, App, Server, Pipeline) · Datum: 2026-12-01 · Betrifft: alle

## Auftrag in drei Sätzen

Entwurf einer **komplett neuen Architektur** für GC Wizard 4.0, die alle Anforderungen aus #130
(T1–T6, U1–U7, Q1–Q4, P1–P5, Z1–Z2) und #131 (`refactoring/ui/`) von Anfang an adressiert.
Leitplanken sind Clean Architecture und SOLID, Maßstab ist der geringste langfristige Aufwand für
wenige Hobby-Maintainer. Alles entsteht unter `refactoring/arc/`; der Bestand bleibt unverändert.

## Stand

| Datei | Inhalt |
|---|---|
| [`bestand.md`](bestand.md) | Kennzahlen, Ist-Architektur, Muster je Anforderung, Abhängigkeits-Inventar, Stichproben |
| [`anforderungen.md`](anforderungen.md) | alle 27 IDs mit Ist-Befund, Status (11 adressiert, 16 teilweise) und ADR |
| [`ui-abgleich.md`](ui-abgleich.md) | Bewertung der UI-Spezifikation: übernehmbar / Ergänzung / Abweichung / Widerspruch |
| [`offene-fragen.md`](offene-fragen.md) | 22 Annahmen, 20 Fragen (19 entschieden, 1 zurückgezogen), 6 Backlog-Ideen |
| `adr/ADR-0001…0041` | Rebuild, Pakete, Tool-Modell, Zustand, Navigation, UI, Fehler, i18n, Tests, Server, Abhängigkeiten, Spezialkomponenten, Textkatalog, Ausgabe, Infrastruktur, Varianten, Pipeline, async, Symboltabellen, Tool-Begriff, Lock, Metadaten/Runner, Subroutes, Server-Katalog, Einsprachig (ersetzt), Mehrsprachigkeit, Body-Varianten, Job-Stream, Handbuch-Technik, Erweiterungspunkte, Secrets/Tokens, Tabs-Vorschau, validierender Tool-Vertrag, Generator-Policy |
| [`stand-der-technik.md`](stand-der-technik.md) | Flutter/Dart seit 2019, nur Entscheidungsrelevantes |
| [`zielbild.md`](zielbild.md) | Gesamtbild mit Diagrammen, Pipeline, Freeze und 14 Szenarien samt Dateien |
| `spec/` | Gesamtspezifikation: Teil A (Architektur, 16 Kapitel) + Teil B (UI/UX, 5 Kapitel) + Landkarte |
| `review/opus-5.5-2026-12-01.md` | erster Review (Blocker/Major/Minor, Spikes) |
| [`review/opus-5.5-full-2026-12-01.md`](review/opus-5.5-full-2026-12-01.md) | Voll-Review des gesamten Projekts |
| [`spikes/README.md`](spikes/README.md) | Plan und Ergebnisse S-1…S-10; alle bestanden |
| `handbuch/src/` | Alle Kapitel: Einstieg, Architektur, Architekturqualität, Tool-Modell, Generator, neues Tool (inkl. Codec), Familien, Symboltabellen, Koordinaten/Multitool, Zustand, Navigation, Fehler, Jobs, i18n/Crowdin, UI-Rahmen, Erweiterungen, Tests, Server, Varianten, Abhängigkeiten, Spezialkomponenten, Migration, AI, Build, Glossar, Sprachreferenz |
| [`handbuch/README.md`](handbuch/README.md) | Kapitelplan, Konzeptabdeckung und Build-Anleitung (HTML) |
| `handbuch/html/` | gebaute HTML-Ausgabe: Kapitel, Spezifikation, ADRs, eingebettetes UI-Handbuch, Diagramme, Screenshots |
| [`prototype/README.md`](prototype/README.md) | Plan und CI-Pflicht des Prototyps |

Prototyp (Runde 6, korrigiert nach Review R3) läuft: `gcw_core` (37 Tests), `gcw_server` (18), `gcw_app` (41), `flutter analyze` sauber ohne Unterdrückung;
Generator sammelt Tool-Ordner, Formatbeiträge, Symboltabellen und ARB-Texte (`--check` grün).

## Geklärte Entscheidungen (2026-11-30)

| Nr. | Entscheidung |
|---|---|
| Q-01 | Optik/sichtbares Verhalten → Prototyp; Unterbau/Architektur → Spezifikation; Grenzfälle einzeln |
| Q-02 | Server: kuratierter Katalog, `omitted` = 404, kurze Tools synchron, lange als Job |
| Q-03 | Drei App-IDs (Normal/Gold/Nightly), parallel installierbar |
| Q-04 | Tool-Texte als ARB-Fragment im Tool-Ordner + zentrale Commons-Einheit, Generator merged |
| Q-05 | Feld-Kopie zwischen Tabs, keine Synchronisation, zentraler Verlauf beim Verlassen/Schließen |
| Q-06 | Assets im Tool-Ordner, `pubspec`-Block generiert und per Test geprüft |
| Q-07 | Altlasten (`gcw_server`, `external_helpers`, `tmp`, `doc`, Skizzen) nur als Referenz |
| Q-08 | Prototyp: drei Tools + Symboltabellen-Ausschnitt + ein Koordinatenformat |
| Q-09 | Drei Pakete im Pub-Workspace (core/app/server), flutterfreier Kern, Body als Daten |
| Q-11 | Drei Pakete + Body-Varianten (Form/Map/Painter/Table/File/Editor), CustomBody ≤ 15 |
| Q-10 | Build-Pipeline auf Codeberg: PR/Main/Tag, Generator-Drift, Tests, Web/Server/Varianten |
| Q-12 | Alle Spikes S-1…S-10 vor dem Handbuch; S-8 (Flavors) im Prototyp, iOS manuell |

Damit sind Q-01 bis Q-20 geschlossen (Q-18 zurückgezogen). Der CI-Runner ist als Annahme A-21
(Woodpecker) festgehalten; die redaktionelle Vereinheitlichung ist erledigt. Alle Technik-Spikes
S-1…S-10 sind bestanden; offen ist nur die iOS-Seite der Varianten (manuell).

## Kernbefunde (Details in [`bestand.md`](bestand.md))

1. **Registry** 12.314 Zeilen, 584 Imports, 810 `GCWTool` + 372 `GCWSymbolTableTool` = 1.182 Einträge
   (**1.056 Tools** + 118 Selections + 8 App-Seiten); eine zweite Tool-Liste in `all_tools_view.dart`
   (983 Zeilen, ~328 Typen). T1/T2 klar verletzt.
2. **Ein neues Tool** braucht heute 6–8 zentrale Änderungen (Registry, Startseiten-Set, Selector-Liste,
   `en.json` mit 8.359 Schlüsseln, Suchtexte, `pubspec`-Assets, ggf. Lizenz).
3. **i18n** 3.697 `i18n(context, …)`-Aufrufe, zusammengesetzte Schlüssel, fehlend → leerer String;
   keine ARB, kein Fehler. Suche läuft über getrennte JSON-Dateien und einen Startindex.
4. **Zustand** liegt in Widget-`State`; Tabs nur im RAM; 42 Pref-Schlüssel, 303 `Prefs.`-Aufrufe;
   keine Feld-IDs, kein zentraler Eingabespeicher.
5. **Qualität** 52 leere `catch`, kein globaler Fehler-Hook, **0 aktive UI-Tests** (2 auskommentiert),
   874 Logiktests. Formelparser ist ein brauchbares Sicherheitsnetz.
6. **Plattform** keine Build-Varianten, kein `web/` (gitignored), 0 `deferred`, Hash-Deeplinks ohne
   App-Link; Server erreicht 5 Tools und importiert eine Flutter-UI-Datei.

## Nächster Schritt

Runde 0–6 und die HTML-Ausgabe (Runde 5) sind abgeschlossen. Der Handbuch-Review hat die Auflagen
bestätigt; `handbuch/tool/check.py` ist grün.

**Jetzt:** Warten auf Maintainer-Feedback. Keine weiteren Änderungen ohne Rückmeldung.

Offene Maintainer-Punkte:
1. Browser-Sicht prüfen (Diagramme hell/dunkel, Theme, Screenshots, mobile Sidebar).
2. ~~Toolchain bestätigen~~ – bestätigt am 2026-12-01: Python 3 (Standardbibliothek), Node/`npx` nur lokal.

Danach optional: Runde 7 (Migration, nur auf Wunsch) und die Restpunkte aus dem Feedback.

Externer Review ist ausgewertet: `review/bewertung-review-extern.md`.
Kernpunkte abgearbeitet. Entscheidungen: **Tabs-Vorschau** (ADR-0038) und **validierender Tool-Vertrag** (ADR-0039) sind umgesetzt (inklusive Tab-Persistenz und `Tool<M>`).

Review Runde 3 ist umgesetzt (ADR-0041, Spezifikation: Änderungsprotokoll in [`spec/README.md`](spec/README.md)):
Tab-Snapshot per ID, `members_data.dart`, strenge Eingaben, vollständiges OpenAPI, `material_ui`.
Das Handbuch ist neu gebaut (29 Kapitel, 17 Prototyp-Screenshots hell/dunkel, Rundgang und
Code-Kapitel zum Prototyp, Architekturanalyse). Offen für Maintainer: Browser-Sicht des Handbuchs,
iOS, Pipeline-Lauf auf Codeberg.

**Review R4 ist umgesetzt (2026-12-02, ADR-0042):** Feldmodell `FieldSpec`/`FieldKind` mit zentraler
Prüfung, Tool-Arten `CalcTool`/`CodecTool`/`JobTool`, Erweiterungspunkte Einheiten/Konstanten/Alphabete
(11 Tools), Rahmen mit vier Zielen, Favoriten, Rahmen-Texte in ARB, Server ohne globalen Zustand.
Tests: Kern 76, Server 20, App 58 grün; Web-Build mit 19 Teildateien. Spezifikation: Änderungsprotokoll
in [`spec/README.md`](spec/README.md). Handbuch neu: 37 Kapitel ohne Längenbegrenzung, zentrale Konzepttabelle (Kapitel 03),
26 Prototyp-Motive hell/dunkel, Anforderungen in [`handbuch/anforderungen-handbuch.md`](handbuch/anforderungen-handbuch.md) (HB-01–HB-41).
Nachtrag 2026-12-02: Abweichungen O-01–O-18 und D-01–D-15 bearbeitet (`review/r4-umsetzung-offen.md`); SecretStore als Demo genutzt; Tokens, Textrollen und Schriften im Prototyp; Handbuch um Objektkatalog (Kapitel 56) und Farben/Schriften (09) ergänzt. Tests: Kern 78, Server 22, App 62. Offene Frage: Q-21.

**Jetzt:** Maintainer-Feedback zu R4 (Browser-Sicht des Handbuchs, Q-21, Abweichungen O-/D-).

**Review R6 (2026-12-02), 24 Punkte:** läuft in Schritten, Plan [`umsetzungsplan.md`](umsetzungsplan.md), Stand
[`uebergabe.md`](uebergabe.md) Abschnitt 0 (dort auch Flutter-Werkzeuge und Prüfbefehle). **Alle neuen Stände stehen nur in `uebergabe.md`.** Schritte 1, 1b, 2 erledigt, Schritt 3 wartet auf Entscheidungen.

Übergabe für die nächste Sitzung: [`uebergabe.md`](uebergabe.md).

## Konsistenzcheck der ADRs (Runde 1–5.2)

| Prüfung | Ergebnis |
|---|---|
| ADR-0001 (Rebuild) vs. 0002–0005 | kein Widerspruch; alle setzen Neubau und familienweise Migration voraus |
| ADR-0002 (Pakete) vs. 0003 (Tool-Ordner) | konsistent: Regelfall im Kern, CustomBody-View in der App |
| ADR-0002 vs. 0004 (Speicher) | konsistent: Schnittstellen im Kern, Adapter in `platform/` |
| ADR-0003 vs. 0005 (Lazy Loading) | konsistent: Generator erzeugt `deferred`-Lader, Router nutzt Registry |
| ADR-0004 vs. 0005 (Tabs) | konsistent: `_tab`-Parameter, Snapshot, Verlauf beim Verlassen |
| ADR-0006 vs. 0003 (Body) | konsistent: Deskriptor im Kern, Rendering im Rahmen |
| ADR-0007 vs. 0010 (Fehler) | konsistent: `Result` → HTTP-Codes, problem+json |
| ADR-0008 vs. 0019 (Texte) | konsistent: ARB bleibt Quelle, Katalog ersetzt gen-l10n im Kern |
| ADR-0009 vs. 0006/0020 | konsistent: Harnisch testet Deskriptor, `run()` und REST-Contract |
| ADR-0011 vs. 0002 (Klassen) | konsistent: Klasse a nur `platform/`/`ui_kit`, Klasse b im Kern |
| ADR-0012–0018 vs. 0006/0020 | konsistent: Spezialfälle liefern Daten/Deskriptoren und `ToolOutput` |
| ADR-0021 vs. 0002/0003/0005 | konsistent: Generator, AssetSource, Observable, App-Deferred präzisieren die Grenzen |
| ADR-0022 vs. 0010 (Varianten) | konsistent: native Ressourcen ersetzen reine `dart-define`-Steuerung |
| ADR-0023 vs. 0021/0022 | konsistent: Pipeline prüft Generator, Assets, Textkatalog, Ausgabe und Varianten |
| ADR-0024 vs. 0020 (async) | konsistent: `FutureOr`/`RunContext` ersetzt den synchronen Vertrag |
| ADR-0025 vs. 0003/0010 | konsistent: Symboltabellen-Ordner und `omitted` ersetzen die Bild-501 |
| ADR-0026 vs. 0003/0021 | konsistent: Einzeltool/Familie/Symboltabelle, Shared-Code, Metadaten ohne Daten |
| ADR-0027 vs. 0011 | konsistent: Caret + Lock + enforce ersetzt exakte Pins |
| ADR-0028 vs. 0020/0026 | konsistent: Metadaten in `definition.dart`, `run`/`codec` in `run.dart`, Runner generiert |
| `review/opus-5.5-full` vs. Docs | Befunde B1/M1-M9 in ADR-0024–0033 und Spec-Korrekturen adressiert; Q-11 entschieden |
| [`zielbild.md`](zielbild.md) vs. ADRs | konsistent: Schichten, Flows und Szenarien verweisen auf 0001–0035 |
| `spec/` vs. ADRs | konsistent: jede Regel nennt R-IDs/ADR; keine Regel ohne Prüfweg |
| [`anforderungen.md`](anforderungen.md) vs. `spec/` | konsistent: alle 25 IDs verweisen auf Regel-IDs |
| Abdeckung | 11 IDs adressiert, 16 teilweise; keine offenen IDs |
| Offene Abhängigkeit | nur iOS-Flavors und Web-Jobs im Browser (Prototyp, manuell) |
| Spikes | S-1 (Workspace/Compile), S-2 (Kern-Assets), S-4/S-4b (Generator 3,1 s/1,6 s), S-5 (Textkatalog), S-6/S-6b (Ausgabe/Async), S-3 (JS splittet), S-7 (Web-Speicher), S-9 (122 ms/Tool), S-1b (6,6-MB-Server) |

## Arbeitsregeln (Kurzfassung)

- Schreiben nur unter `refactoring/arc/`; `refactoring/ui/` und Bestand sind read-only.
- Pfade vollständig relativ zur Projektwurzel; Dokumente Deutsch, Bezeichner Englisch.
- Status „Akzeptiert" setzen nur die Maintainer; der Agent schreibt „Vorschlag".
- IDs und Überschriften stabil; ergänzen statt neu schreiben; nichts erfinden, Unsicheres markieren.
- Am Sitzungsende: `git status --porcelain`, kein `_tmp_agent_*`, keine laufenden Prozesse.

## Regel-Check dieser Sitzung

| Prüfung | Ergebnis |
|---|---|
| `git status --porcelain` | nur `AGENTS.md`, `refactoring/` (neu), `tmp/` (vorbestehend, unberührt) |
| `_tmp_agent_*` | keiner angelegt |
| Prozesse | keine gestartet/übrig |
| Schreibbereich | ausschließlich `refactoring/arc/` (88 Dateien + Prototyp: 7 Dokumente + 36 ADRs + 24 Spec-Dateien + 13 Spike-Dateien + 4 Handbuch-Dateien + 1 Prototyp-Plan + 3 Reviews) |
