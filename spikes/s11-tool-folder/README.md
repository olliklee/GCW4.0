# Spike S-11: Ein Ordner pro Tool vs. gcw_core / gcw_app
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Datum: 2026-12-07   Betrifft: T1, T2, T6, P2, P4, Q2, Q3

## Frage
Kann **ein** Ordner pro Tool flutterfreie Logik **und** Flutter-View, Assets und Konfiguration enthalten,
während der Server (reines Dart, ohne Flutter-SDK-Abhängigkeit im Code) die Logik nutzt? Ist das sinnvoll
oder zerbricht es mehr, als es bringt? (Maintainer, Punkt 8)

## Aufbau
Flutter 3.50.1 / Dart 3.14.0, Prüfskript `run-checks.ps1` (Gruppen `v1`, `v3`, `v6`, `v5`, `v5x`), Ergebnis `checks.log`
(Stand 2026-12-07T13:25:53), Zusatzlauf `_log.txt` (gleiche Befunde für v3/v6, ältere Teilausgabe).

| Variante | Idee | Ordner |
|---|---|---|
| V1 | Tool-Ordner **außerhalb** jedes Pakets (`tools/<id>/logic.dart`, `view.dart`, `assets/`), generierte relative Re-Exports in `core/lib/generated/tools.g.dart` und `app/lib/generated/views.g.dart` | `tools/`, `core/`, `app/`, `server/` |
| V2 | Ordner pro Tool im App-Paket | nicht als eigener Ordner umgesetzt; im Spike über V1-`app/` abgedeckt (gleiche Fehlerkette) |
| V3 | **Ein** Paket `tools` für alle Tools, mit Flutter-Abhängigkeit; Logik und View je Tool in `lib/<id>/` | `v3/` |
| V4 | Generator kopiert Tool-Ordner in Pakete | **nicht umgesetzt** (keine Dateien vorhanden) |
| V5 | Ein Ordner pro Tool mit **zwei Unterpaketen**: `tools/<id>/logic` (reines Dart) und `tools/<id>/ui` (Flutter, Assets), Pub-Workspace | `v5/` |
| V6 | wie V3 (Paketaufbau identisch, gleiche Prüfergebnisse) | `v6/` |

```
v5/
├─ pubspec.yaml            workspace: tools/*/logic, tools/*/ui, app, server
├─ tools/hanoi/
│  ├─ logic/  pubspec.yaml (tool_hanoi, nur Dart)   lib/logic.dart
│  └─ ui/     pubspec.yaml (tool_hanoi_ui, flutter, assets: assets/)   lib/view.dart   assets/config.txt
├─ app/       pubspec.yaml (flutter, tool_hanoi_ui)   lib/main.dart   test/hanoi_test.dart
└─ server/    pubspec.yaml (tool_hanoi)   bin/server.dart
```

## Ergebnisse je Variante (Auszug aus `checks.log`)

**V1 – scheitert am Paketmodell.**
```
### [.] dart analyze core  -> exit 3
  error - lib\generated\tools.g.dart:1:8 - Target of URI doesn't exist: '../../../tools/rot13/logic.dart'. ... - uri_does_not_exist
### [.] dart run server/bin/server.dart  -> exit 254
  server/bin/server.dart:3:67: Error: Method not found: 'echo'.
### [.] dart compile exe ...  -> exit 254   Error: AOT compilation failed
```
Einzeltest `dart test tools/rot13/test/rot13_test.dart` grün (`+1: All tests passed!`), aber nur, weil die Datei ohne Paket läuft.
`dart format ... tools core` → exit 1: Dateien außerhalb von Paketen erben die Root-`analysis_options.yaml` des Hauptprojekts
(`Failed to resolve package URI "package:flutter_lints/flutter.yaml"`).

**V2 (über V1-app) – Folgefehler.**
```
### [app] flutter analyze  -> exit 1
  error - The function 'HanoiView' isn't defined. ... - lib\main.dart:5:62 - undefined_function
### [app] flutter test  -> exit 1
  test/hanoi_test.dart:7:48: Error: Method not found: 'HanoiView'.
```

**V3 / V6 – läuft, aber Server hängt am Flutter-Paket.**
```
### [v3] dart pub get  -> exit 0      Got dependencies!
### [v3] dart run server/bin/server.dart  -> exit 0      ABC
### [v3] dart compile exe server/bin/server.dart -o ...s11_server.exe  -> exit 0      Generated: ...
### [v3] dart analyze app  -> exit 3
  error - lib\main.dart:2:8 - Unused import: 'package:tools/hanoi/view.dart'. - unused_import
```
Server kompiliert, weil nur Logik-Dateien importiert werden. Die **Paketauflösung** des Servers zieht aber `flutter: sdk` mit
(geht nur mit Dart aus dem Flutter-SDK). Der Analyze-Fehler in `app` ist ein Spike-Mangel (ungenutzter Import), kein Befund.

**V5 – grün, bis auf einen Testfehler, der kein Architekturproblem ist.**
```
### [v5] dart pub get  -> exit 0      Changed 25 dependencies!
### [v5] dart run server/bin/server.dart  -> exit 0      {"hanoi":7}
### [v5] dart compile exe server/bin/server.dart -o ...  -> exit 0      Generated: ...
### [v5] dart analyze app  -> exit 2   (nur Warnung deprecated_member_use für package:flutter/material.dart)
### [v5/app] flutter test  -> exit 1   Failing tests: ... hanoi_test.dart: asset
```
Nachprüfung (diese Sitzung, `flutter test test/hanoi_test.dart --plain-name asset`): Die echte Meldung ist
`trailing characters: \r\n`. Das Asset **wurde gefunden und geladen** (`packages/tool_hanoi_ui/assets/config.txt`),
nur der Vergleich scheiterte an CRLF. Der Test vergleicht jetzt `.trim()`. Damit ist es **nicht** die Flutter-Grenze
„Assets außerhalb des Pakets“: Das Asset liegt im eigenen Paket `tool_hanoi_ui` und wird über `packages/<paket>/…` geladen,
ohne Eintrag im App-`pubspec.yaml`.

Weitere Läufe dieser Sitzung (Asset per `../` im App-`pubspec.yaml`, Generator-Kopie nach `app/assets_gen/`, `flutter build bundle`)
lieferten **keine verwertbaren Belege**: Testergebnisse kamen aus einem veralteten `build/`-Cache (bestanden mit falschem Schlüssel),
`flutter build bundle` hing und wurde beendet. Siehe „Unverifiziert“.

## Vor- und Nachteile
| Kriterium | V1 Ordner außerhalb + Re-Exports | V3/V6 ein Tools-Paket mit Flutter | V5 Ordner pro Tool, logic/ui-Unterpakete | Split gcw_core / gcw_app |
|---|---|---|---|---|
| Server bleibt flutterfrei | nein (baut nicht) | Code ja, Auflösung nein (`flutter: sdk` im Graph) | **ja** (`server` hängt nur an `tool_hanoi`) | ja |
| Assets außerhalb des Pakets | Problem (kein Paket) | im Paket `tools`, ein großer Block | **im eigenen `ui`-Paket**, kein App-Eintrag nötig | Assets zentral in App oder je Feature-Paket |
| Lazy Loading / deferred | unklar | `deferred as` je Datei möglich (unverifiziert) | je Paket `deferred as` möglich (unverifiziert) | wie V5 |
| Analyse/Tests je Tool-Ordner | nein (erbt Root-Optionen) | nur fürs ganze Paket | **ja**, je Unterpaket | nur je Schicht |
| Generator-Aufwand | Re-Export-Dateien (bricht T2-Kritik) | Liste der Views/Tools | Workspace-Glob `tools/*/logic` reicht; App braucht noch Abhängigkeit + Liste je Tool | Registry je Schicht |
| Drift-Risiko | hoch (relative Pfade) | gering | mittel: zwei `pubspec.yaml` je Tool | hoch: Tool über zwei Bäume verteilt |
| Einstiegshürde | niedrig wirkend, real hoch | niedrig | mittel (Pub-Workspace, 2 Pakete) | mittel (zwei Orte suchen) |
| Neues Tool: was tun | Ordner + Generator | Unterordner + Eintrag | Ordner kopieren (`logic/`, `ui/`), `name` setzen; App-Abhängigkeit + Eintrag (generierbar) | Datei in core **und** app + Registrierung |

Skalierung auf ~800 Tools = ~1600 Workspace-Pakete: `dart pub get`-Dauer und IDE-Last sind **nicht gemessen**.

## Architekturtest
`arch_test.dart` (reines `dart:io`, Regex über Imports): Dateien `*/logic.dart` dürfen weder `package:flutter*` noch `dart:ui`
importieren, Dateien unter `/server/` keine `view.dart`. Grün: `dart run arch_test.dart` → `ARCH OK` (V1),
`dart run ../arch_test.dart .` in `v5` → `ARCH OK`. In V5 erzwingt zusätzlich schon die Paketgrenze die Regel
(`tool_hanoi` hat keine Flutter-Abhängigkeit, ein Flutter-Import würde nicht auflösen). Der Regex-Test ist dort nur Zweitsicherung.

## Ergebnis
1. Lose Dateien außerhalb von Paketen (V1/V2) funktionieren in Dart nicht tragfähig: Analyse, Server-Build und App scheitern.
2. Ein gemeinsames Paket mit Flutter (V3/V6) kompiliert den Server, hält ihn aber nicht flutterfrei in der Auflösung.
3. **Ein Ordner pro Tool geht**, wenn er zwei Pakete enthält (V5): Server ohne Flutter, Assets im Tool-`ui`-Paket ohne App-Eintrag.
4. Der Asset-Fehler war CRLF, kein Flutter-Limit.
5. Kosten: zwei `pubspec.yaml` pro Tool, Paketanzahl bei 800 Tools ungemessen.

## Empfehlung
**V5 „Tool-Ordner mit `logic/` und `ui/`“**, nicht der globale Split gcw_core/gcw_app. Begründung: Nur V5 erfüllt T1
(alles eines Tools an einem Ort) und P2 (Server flutterfrei) zugleich; die Abhängigkeitsregel wird durch Paketgrenzen
erzwungen statt durch Disziplin. Ehrlich: Das ist **kein** „ein Paket pro Tool“, sondern ein Ordner mit zwei Paketen.
Die Zeremonie (zwei Pubspecs) ist eine Vorlage zum Kopieren, aber echte Mehrlast. Bevor das ins Zielbild geht, muss die
Workspace-Skalierung gemessen werden (siehe unten). Fällt die schlecht aus, ist der Fallback „wenige gebündelte
Kategorie-Pakete mit logic/ui-Paar“ statt des globalen Splits.

## Unverifiziert
- Asset-Varianten „`../`-Pfad im App-`pubspec.yaml`“ und „Generator kopiert Assets nach `app/assets_gen/`“: Läufe durch
  `build/`-Cache verfälscht, kein Beleg. Nach Flutter-Doku sind Asset-Pfade relativ zum Paket; `../` ist nicht belegt.
- Der letzte `flutter test` nach `.trim()`-Korrektur hat in dieser Sitzung keine Ausgabe geliefert; grün ist nur aus der
  Fehlermeldung (Inhalt `discs=3\r\n` geladen) abgeleitet. Erneut prüfen: `cd v5/app; flutter test`.
- `flutter build bundle` in `v5/app` hing; Prozesse beendet. Bundle-Inhalt (`packages/tool_hanoi_ui/assets/…`) nicht geprüft.
- Skalierung (Pub-Workspace mit ~1600 Paketen), `deferred as` über Paketgrenzen im Web-Build, Server-`pub get` mit reinem Dart-SDK
  ohne Flutter (für V3/V6 erwartet Fehler, nicht gemessen).
- V4 (Generator-Kopie) wurde nicht umgesetzt.
