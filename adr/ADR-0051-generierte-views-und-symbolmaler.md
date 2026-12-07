# ADR-0051: Generierte, deferred Views und Symbol-Maler in der UI-Schicht

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: C   Datum: 2026-12-08   [R6-S6b]
Betrifft: T1, T2, T6, U1, U7, P2, P4, Q1, Q2
Verfeinert: ADR-0045 (Ort der View bis V5), ADR-0047 Nr. 1/4/6 (Registrierung, Symboltabellen), ADR-0021 (Lazy Loading). Ersetzt keinen ADR. Anlass: Offene-Punkte-Prüfung nach Schritt 6, Maintainer-Entscheidung zu Punkt 2 (`uebergabe.md` §0).

## Entscheidung

1. **Ort:** Ein Tool mit eigener View legt `view.dart` in einen **gespiegelten App-Ordner** `gcw_app/lib/tools/<kategorie>/<id>/` (gleiche Kategorie und ID wie `gcw_core/lib/tools/<kategorie>/<id>/`). Der Kern-Ordner bleibt flutterfrei und unverändert der Regelfall (ADR-0045 Nr. 1). Einstieg: Top-Level `ToolViewBuilder createView()` (BODY-012).
2. **Registrierung nur generiert:** Derselbe Generator `gcw_core/tool/gen.dart` (gleicher Aufruf, gleicher `--check`) liest die App-Ordner und schreibt `gcw_app/lib/tools/generated/custom_views.g.dart`: je Datei ein `deferred as`-Import, `customViewIds`/`symbolPainterIds` und `loadCustomViewModule(id)`/`loadSymbolPainterModule(id)` mit `loadLibrary()`. Keine handgeschriebene Datei zählt Tools mit View auf (ARCH-033/034/035).
3. **Lazy Loading:** Die Tool-Seite lädt die View beim Öffnen (`ensureCustomView`), zeigt bis dahin einen Platzhalter, fällt bei Ladefehler auf das Standardformular zurück und meldet den Fehler an den globalen Abfang (NAV-034, Q1). Geladene Views werden je Tool-ID gemerkt.
4. **Symboltabellen:** Der Kern liefert nur Daten: `SymbolEntry(code, name, image?)` mit `image` als relativem Asset-Pfad (kein `dart:ui`, BODY-013); `encodeHook`/`sortHook` bleiben textbasiert. Ein **bildproduzierender** Maler liegt als `painter.dart` (`SymbolPainterBuilder createPainter()`) im App-Ordner und wird wie eine View generiert und deferred geladen (BODY-014). Beispiel: `flag_lookup` malt die Folge als Kachelstreifen.
5. **Server:** unverändert. Im Zielbild bleiben Symboltabellen `omitted` (ADR-0030, BODY-011); ein Maler schafft keinen Server-Weg. **Prototyp heute (geprüft, nicht geändert):** `flag_lookup` hat ein `run.dart` (Nachschlagen eines Codes, Text-Ergebnis) und ist mit dem Standard `server: exposed` erreichbar (`gcw_server/test/api_test.dart` Z. 133 ruft `POST /tools/flag_lookup`). Das ist eine bestehende, bewusste Prototyp-Abweichung zu BODY-011 (Asset-Port-Beleg im Server, ADR-0030-Test); sie bleibt, weil der Maler sie nicht berührt und ein Umstellen den Server-Beleg des Asset-Ports entfernen würde. Server-Tests unverändert grün (29). **Überholt (2026-12-09, ADR-0052 Nr. 8):** Auf Maintainer-Entscheidung ist `flag_lookup` jetzt `server: ServerExposure.omitted` (404 im Server); der Asset-Port des Servers bleibt über `FileAssetSource` getestet.

## Kontext

- T1/T2: ADR-0047 verlangte bereits die generierte, deferred `custom_views.g.dart` (NAV-016, BODY-005). Der Prototyp hatte eine handgeschriebene `const`-Map mit zwei Einträgen (Abweichung in `prototype/README.md`). Bei 800 Tools wäre das die nächste zentrale Liste.
- P4: Eine nicht-deferred Map zieht allen View-Code ins Start-Bundle.
- P2/Q3: Der Kern darf weder Flutter noch `dart:ui` importieren (ARCH-017). Eine View im Kern-Ordner ist ohne Paketschnitt (V5) nicht möglich: S-11 zeigt, dass lose Dateien außerhalb eines Pakets nicht kompilieren und ein gemeinsames Flutter-Tools-Paket den Server mit Flutter belastet (ADR-0045, Kontext).
- Maintainer (nach Schritt 6): Für Symboltabellen gibt es keinen Server-Weg; Bild-Erzeugung liegt in der UI-Schicht, der Kern liefert Code, Name und Bild-Referenz.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A. **Gespiegelter App-Ordner + ein Generator** | T1 (zwei Ordner gleichen Namens, keine zentrale Datei), T2, P2, P4 | ein Generator, ein `--check`; Ort per Test erzwungen | keine | niedrig: Views 1:1 verschieben, `createView()` ergänzen | je View ein Teilprogramm (gemessen) |
| B. V5: `tools/<id>/logic` + `tools/<id>/ui` als Pakete | T1 (ein Ordner), T2, P2 | zwei `pubspec.yaml` je Tool, S-14 ungemessen | Pub-Workspace | hoch | `deferred` über Paketgrenzen im Web unverifiziert |
| C. Handgeschriebene Map (Ist) | P2 | jede View = Eintrag in zentraler Datei | keine | keine | alles im Start-Bundle |

## Begründung

A ist die kleinste Lösung, die T2 und P4 erfüllt, und ändert nichts am Regelfall. Sie nutzt den vorhandenen Generator (kein zweites Skript, keine neue Toolchain) und macht die Spiegelung prüfbar statt zur Konvention: Der Generator bricht ab, wenn ein App-Ordner keinen Kern-Ordner gleicher Kategorie/ID mit passendem Body hat. B bleibt Zielbild-Option nach S-14 (TOOL-046/047); der Vertrag `createView()` ist mit B kompatibel, ein Wechsel verschiebt nur Dateien. C widerspricht T2 und NAV-016.

Für Symboltabellen trennt die Entscheidung „was“ (Folge von Einträgen, Kern, testbar ohne Flutter) von „wie es aussieht“ (Maler, UI). So bleibt `encodeHook` auch für Server-nahe Nutzung oder Tests reines Dart, und der Maler ist austauschbar, ohne den Kern anzufassen (Szenario 13).

## Konsequenzen und Risiken

- **Zwei Ordner je Eigen-View-Tool** (Kern + App) statt einem. Das ist die ehrliche Gegenrechnung zu ADR-0045: Für die wenigen `CustomBody`-Tools (Richtwert, BODY-007) und Maler-Tabellen (8 im Bestand) gilt T1 als „ein Ordnername, zwei Pakete“. Der Generator meldet verwaiste oder falsch benannte App-Ordner (ARCH-035).
- **Gemessen (Web-Build, Flutter 3.50.1):** `flutter build web` erzeugt 24 `main.dart.js_<n>.part.js`; die Kennungen `view.divide`, `view.counter` und `symbols.painter` stehen nur in je einem Teil (`_4`, `_2`, `_6`), nicht in `main.dart.js`.
- **Tests:** `loadLibrary()` wird im Widget-Test von `pumpAndSettle` nicht angetrieben; außerdem kommen nach einem Laden im echten Loop spätere `loadLibrary()` im gefälschten Loop nicht mehr an (beobachtet, Ursache nicht geklärt, **unverifiziert** gegen Flutter-Doku). Darum lädt `test/support/pump.dart` alle deferred Teile vorab (TEST-040).
- Tab-Vorschau (NAV-031 a) braucht die geladene View; nach Neustart lädt `TabsController.load` die Views offener Tabs im Hintergrund nach. Bis dahin gilt die Standardvorschau.
- `SymbolEntry.image` wird im Prototyp gelesen und validiert, aber nicht angezeigt (keine Bilddateien); die Bildanzeige kommt mit dem Bild-ZIP (ADR-0025) und dem Datei/Bild-Spike (`AssetRef`, NAV-029, Schritt 6b Punkt 3).

## Umkehrbarkeit / Überprüfen, wenn

Hoch: Ort und Generatorpfad sind lokal; der Vertrag (`createView`, `createPainter`, `ensure…`) bleibt. Überprüfen, wenn S-14 vorliegt (dann ggf. B), wenn die Zahl der App-Ordner deutlich über ca. 30 wächst oder wenn ein Maler mehr als Folge + `config` braucht (A-44).

## Annahmen (→ [`offene-fragen.md`](../offene-fragen.md))

A-43 gespiegelter App-Ordner statt Kern-Ordner; A-44 die 8 Bestands-Maler zerlegen sich in `encodeHook` + `SymbolPainterBuilder`.
