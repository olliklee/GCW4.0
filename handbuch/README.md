# Begleithandbuch (Entwurf)

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Stand nach Review R5) · Datum: 2026-12-02 · Betrifft: alle

Das Handbuch erklärt die Spezifikation (`refactoring/arc/spec/`), das Zielbild und den Prototyp.
Es enthält **keine neuen Regeln**; bei Widerspruch gilt die Spezifikation, für Sichtbares die
UI-Spezifikation. HTML, Navigation, Diagramme und die Einbettung des UI-Handbuchs folgen
[ADR-0035](../adr/ADR-0035-handbuch-technik.md).

## Kapitel

| Teil | Kapitel | Datei | Inhalt |
|---|---|---|---|
| Einstieg | Änderungen R6 | [`src/00-aenderungen-r6.md`](src/00-aenderungen-r6.md) | laufende Liste der Änderungen aus Review R6 (Limits, Geheimnisse, Zwischenablage, Capabilities, `ui_kit`, Kontextmenü), mit Verweisen auf die Kapitel |
|  | Einstieg | [`src/00-einstieg.md`](src/00-einstieg.md) | Rollen der Dokumente, Lesepfade, Prototyp starten |
|  | Rundgang | [`src/01-rundgang.md`](src/01-rundgang.md) | jeder Bildschirm des Flutter-Prototyps mit dem Konzept dahinter |
|  | Prototyp von innen | [`src/02-prototyp.md`](src/02-prototyp.md) | Dateien, Datenfluss eines Laufs, Composition Root, was belegt ist |
|  | Konzepte | [`src/03-konzepte.md`](src/03-konzepte.md) | alle Konzepte auf einen Blick mit Kapitelverweis |
| UI/UX: was man sieht | UI-Konzepte | [`src/05-ui-ueberblick.md`](src/05-ui-ueberblick.md) | Rangfolge der Quellen, Fensterklassen, Anatomie der Tool-Seite, Tabs, Theme, Zielbild |
|  | Start und Listen | [`src/06-ui-start-listen.md`](src/06-ui-start-listen.md) | Willkommen, Startseite, Suche, Werkzeuglisten mit Buchstabentrennern, Favoriten |
|  | Tool-Seite | [`src/07-ui-tool-seite.md`](src/07-ui-tool-seite.md) | Eingabe, `GcwChoice`, Ergebnis und Tabelle, Verlauf, Teilen |
|  | Tabs, Menü, Einstellungen | [`src/08-ui-tabs-menue.md`](src/08-ui-tabs-menue.md) | Tabs, Kopie, Neustart, Menü, Einstellungen, Capabilities |
|  | Design | [`src/09-ui-design.md`](src/09-ui-design.md) | Tokens, Farben, Typografie, Schriftstufen, Abstände |
| Architektur-Grundlagen | Architektur | [`src/10-architektur.md`](src/10-architektur.md) | Pakete, Schichten, Ports/Adapter, Composition Root, Architekturtests |
|  | Tool-Modell | [`src/12-tool-modell.md`](src/12-tool-modell.md) | Definition, `Tool<M>`, `ToolEntry`, `acceptedKeys`, Codec, Body-Varianten |
|  | Feldmodell | [`src/13-feldmodell.md`](src/13-feldmodell.md) | `FieldSpec`, Feldarten, zentrale Prüfung |
|  | Generator | [`src/15-generator.md`](src/15-generator.md) | drei generierte Dateien, Lazy Loading, Setup |
|  | Architekturanalyse | [`src/16-architektur-qualitaet.md`](src/16-architektur-qualitaet.md) | Clean Architecture und SOLID am Prototyp, Abweichungen, Änderungsimpact |
| HowTos und Erweiterungen | Neues Tool | [`src/20-neues-tool.md`](src/20-neues-tool.md) | Atbash Schritt für Schritt inkl. Tests und Checkliste |
|  | Familien | [`src/21-familien.md`](src/21-familien.md) | `members_data.dart`, neue Zahlenfolge |
|  | Symboltabellen | [`src/22-symboltabellen.md`](src/22-symboltabellen.md) | Asset-Port, Zielbild Ordner/ZIP |
|  | Format und Decoder | [`src/23-coord-multitool.md`](src/23-coord-multitool.md) | neues Koordinatenformat, neuer Multitool-Decoder |
|  | Einheiten, Konstanten, Alphabete | [`src/24-daten-erweiterungen.md`](src/24-daten-erweiterungen.md) | Beiträge zu Erweiterungspunkten |
|  | HowTo | [`src/25-views-und-maler.md`](src/25-views-und-maler.md) | HowTo: Eigene Views und Symbol-Maler (generiert, lazy geladen) |
|  | HowTo | [`src/26-dateien-bilder-teilergebnisse.md`](src/26-dateien-bilder-teilergebnisse.md) | HowTo: Dateien, Bilder und Teilergebnisse |
| Querschnittskonzepte | Zustand | [`src/30-zustand.md`](src/30-zustand.md) | Records, Tabs, STATE-033, Verlauf |
|  | Zwischenablage | [`src/31-zwischenablage.md`](src/31-zwischenablage.md) | App-Zwischenablage, eigenes Kontextmenü, Rechtsklick im Web |
|  | Navigation | [`src/35-navigation.md`](src/35-navigation.md) | Routen, Deeplinks, Web-Auslieferung |
|  | Fehler | [`src/40-fehler.md`](src/40-fehler.md) | `Result`, Fehlercodes, globaler Fang, HTTP-Abbildung |
|  | Jobs | [`src/45-jobs.md`](src/45-jobs.md) | Ereignisstrom, Abbruch, Server-Jobs |
|  | i18n | [`src/50-i18n.md`](src/50-i18n.md) | ARB, Crowdin, Fallback, Sprachwechsel |
| UI-Technik: wie es gebaut ist | UI-Technik | [`src/55-ui.md`](src/55-ui.md) | Renderer-`switch`, Fensterklassen im Code, Theme-Rollen, Schriftskala, `material_ui` |
|  | Objektkatalog | [`src/56-objektkatalog.md`](src/56-objektkatalog.md) | Baustein → Feldart/Body, Ort im Neubau, Stand im Prototyp |
|  | UI und Architektur | [`src/57-ui-und-architektur.md`](src/57-ui-und-architektur.md) | wer regelt was zwischen UI-Handbuch und Architektur |
|  | Erweiterungspunkte | [`src/58-erweiterungen.md`](src/58-erweiterungen.md) | Entscheidungsbaum, Beitragsarten, Grenzen |
| Qualität und Betrieb | Tests | [`src/60-tests.md`](src/60-tests.md) | Ebenen, Konsistenz- und Regressionstests, Falltabellen |
|  | Server | [`src/65-server.md`](src/65-server.md) | Endpunkte, flacher JSON-Body, OpenAPI |
|  | Wie der Server Läufe beendet | [`src/66-server-laeufe-beenden.md`](src/66-server-laeufe-beenden.md) | Wie der Server Läufe beendet |
| Varianten, Abhängigkeiten, Spezialfälle | Varianten | [`src/70-varianten.md`](src/70-varianten.md) | Flavors, Web-Präfix |
|  | Abhängigkeiten | [`src/75-abhaengigkeiten.md`](src/75-abhaengigkeiten.md) | Policy, Prototyp-Pakete, `material_ui`-Befund |
|  | Spezialkomponenten | [`src/80-spezial.md`](src/80-spezial.md) | Karte, Tabelle, Painter, Formelrechner (Ausblick) |
|  | Migration | [`src/85-migration.md`](src/85-migration.md) | Grundsatz, Klassifikation, DoD |
|  | AI-Agents | [`src/88-ai.md`](src/88-ai.md) | Regeln, Lehren aus den Reviews |
| Referenz | Pipeline | [`src/90-build-pipeline.md`](src/90-build-pipeline.md) | Stages, Setup, frischer Checkout |
|  | Glossar | [`src/95-glossar.md`](src/95-glossar.md) | Glossar |
|  | Dart- und Flutter-Referenz für Einsteiger | [`src/96-dart-flutter-referenz.md`](src/96-dart-flutter-referenz.md) | Dart- und Flutter-Referenz für Einsteiger |

## Bilder

| Art | Quelle | Kurzschrift in den Quellen |
|---|---|---|
| Flutter-Prototyp (45 Motive, hell/dunkel) | `assets/img/proto/*.png` | `!shot[proto](name "Text")`, `!shots[…](a "…"; b "…")`, `!wide[…](…)` |
| UI-Zielbild (aus dem UI-Handbuch) | `html/ui/img/screens/*.png` | `!shot[ui](name "Text")` |
| UI-Bausteine (aus dem UI-Handbuch) | `html/ui/img/widgets/*.png` | `!shot[widget](name "Text")` |
| Architekturdiagramme | Mermaid im Kapitel → `html/diagrams/*.svg` | ```` ```mermaid ```` mit `%% caption:` |

Die Prototyp-Bilder sind echte Aufnahmen der Web-Variante (412 × 860, 900 × 800 bzw. 1280 × 800 CSS-Pixel,
Faktor 2, `prefers-color-scheme` hell/dunkel). Alle Bilder sind anklickbar und folgen dem Theme-Schalter.
Aufnahme: in `prototype/packages/gcw_app` `flutter build web --dart-define=SHOT_SCENES=true`, dann
`python ../../../handbuch/tool/shots.py [name …]`. Das Skript (nur Standardbibliothek) liefert `build/web` selbst aus,
steuert Microsoft Edge headless über das DevTools-Protokoll und ruft je Motiv einen Deeplink mit `shot=<szene>` auf;
die Szenen (Tippen, Langdruck, Text) stehen als Doku-Hilfe in `gcw_app/lib/src/shot_scenes.dart` und fehlen in normalen Builds.

## HTML bauen und prüfen

```bash
cd refactoring/arc
python handbuch/tool/build.py          # baut handbuch/html, rendert geänderte Diagramme
python handbuch/tool/check.py          # Code-Fences, Platzhalter, Hashes, Links, Struktur
```

- Ausgabe: `handbuch/html/index.html` (offline, relative Links).
- Mermaid: lokal über `npx @mermaid-js/mermaid-cli`; die SVGs liegen mit Hash in `html/diagrams/`.
- Codeblöcke: Pygments erzeugt das Syntax-Highlighting; Blöcke über 14 Zeilen sind eingeklappt.
- `check.py` prüft seit Review R3 auch eine gerade Zahl von Code-Fences je Quelle und das Fehlen
  interner Platzhalter (`@@BLOCK`) im HTML ([CHK-041](../spec/12-checklisten.md)).

## Regeln für dieses Handbuch

- Regel-IDs als Text mit relativem Link auf die Spezifikation; keine Regel neu formulieren.
- How-To-Stil: Warum → Konzept → Beispiel → Diagramm → Schritt für Schritt → häufige Fehler.
- Code stammt aus dem Prototyp oder ist ausdrücklich als Zielbild markiert; Kommentare erklären
  Dart- und Flutter-Begriffe.
- Zahlen (Tests, Dateien, Größen) stammen aus einem echten Lauf, nicht aus dem Plan.
- Jeder Fachbegriff, der nicht selbsterklärend ist, steht im Glossar ([CHK-038](../spec/12-checklisten.md)).
