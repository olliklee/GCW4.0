# 90 · Build-Pipeline und Setup
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: T2, Q2, Q4, P1, P2, P4
Verbindlich: [`spec/14-build-pipeline.md`](../../spec/14-build-pipeline.md) (CI-001 bis CI-024), [`spec/18-architekturqualitaet.md`](../../spec/18-architekturqualitaet.md) (ARCH-028, ARCH-033 bis ARCH-035), [`spec/09-build-server.md`](../../spec/09-build-server.md) (BUILD-016 bis BUILD-019, BUILD-031, Abschnitt Befehle), [`spec/10-abhaengigkeiten.md`](../../spec/10-abhaengigkeiten.md) (DEP-016), [ADR-0023](../../adr/ADR-0023-build-pipeline.md), [ADR-0027](../../adr/ADR-0027-reproduzierbare-abhaengigkeiten.md), [ADR-0040](../../adr/ADR-0040-generierte-dateien.md)

Dieses Kapitel erklärt, wie aus dem Quelltext ein geprüftes, lauffähiges Programm wird: auf deinem Rechner nach einem
frischen Checkout und automatisch in der Build-Pipeline auf dem Server des Projekts. Du lernst, warum eine frisch
ausgecheckte Kopie des Prototyps zuerst nicht kompiliert und was `tool/setup.ps1` dagegen tut, welche Stufen (Stages)
die Pipeline hat und was in jeder Stufe läuft (Format, Analyse, Tests, Generator, Web-Build, Server-Binary, APK), und
du bekommst die Befehle, um dieselbe Kette lokal auszuführen. Aktueller Stand des Prototyps (Review R6, Schritt 6b-C): **13 Tools**, Tests
**Kern 266, Server 50, App 184**. (Das `README.md` und das [`HOWTO.md`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/HOWTO.md) des Prototyps nennen noch ältere Zahlen, siehe
Abschnitt 9.) Den Generator erklärt [Kapitel 15](15-generator.md), die Tests [Kapitel 60](60-tests.md), die Varianten
[Kapitel 70](70-varianten.md), den Server [Kapitel 65](65-server.md).

## 1. Warum es eine Pipeline gibt
Eine **Pipeline** (auch CI, „Continuous Integration“) ist eine Folge von Schritten, die ein Server bei jeder Änderung
automatisch ausführt. Sie ist im Neubau Pflicht ([CI-001](../../spec/14-build-pipeline.md)), weil die Qualitätszusagen der
Architektur sonst Papier bleiben: Dass ein Tool nur aus einem Ordner besteht, dass der Kern ohne Flutter läuft, dass die
generierten Listen aktuell sind, prüft kein Mensch bei jedem Commit. Die Pipeline tut es, und ein roter Pflicht-Job blockiert
den Merge ([CI-005](../../spec/14-build-pipeline.md)). Die Konfiguration selbst ist Code im Repository und wird reviewt
([CI-018](../../spec/14-build-pipeline.md)). Der Prototyp liefert sie als `.woodpecker.yml`; als Runner wird Woodpecker auf
Codeberg angenommen (Annahme A-21), die Stufen sind unabhängig vom CI-System.

### 1.1 Der Weg von der Änderung bis zum Artefakt
> **Änderung (Review R6):** Neuer Unterabschnitt: die ganze Kette auf einen Blick, mit „wer löst was aus“.

**Wer löst was aus?** Du selbst lokal (Abschnitt 5) oder der CI-Server bei jedem Push und Pull Request ([CI-002](../../spec/14-build-pipeline.md)). In beiden Fällen läuft **dieselbe** Reihenfolge; der CI-Server (Woodpecker, ANNAHME A-21) führt sie nur im Container mit festem Flutter-Image aus (`ghcr.io/cirruslabs/flutter:3.50.0`) und blockiert bei Rot den Merge ([CI-005](../../spec/14-build-pipeline.md)).

```mermaid
%% caption: Der Weg von der Änderung bis zum Artefakt. Jede Stufe hängt von der vorigen ab; Web, Server und Android laufen erst nach der Prüfkette.
flowchart TB
  C["Änderung im Tool-Ordner (Push oder Pull Request)"] --> G["Generator: dart run tool/gen.dart<br/>Registry, Texte, Assets, custom_views.g.dart"]
  G --> F["Format-Check und Analyse: dart format, flutter analyze"]
  F --> T["Tests: Kern, Server, App"]
  T --> AR["Architekturtests ARCH-017 bis ARCH-035<br/>(im Kern-Testlauf enthalten)"]
  AR --> W["Web-Build: flutter build web<br/>deferred Teile je Tool, View, Maler"]
  AR --> S["Server-Binary: dart compile exe"]
  AR --> A["Android: APK pro Flavor"]
```
*Eine Aussage: Ein Artefakt entsteht erst, wenn Generator, Analyse, Tests und Architekturtests grün sind.*

| Stufe | Befehl (Ordner `refactoring/arc/prototype`) | Was sie sichert |
|---|---|---|
| Generator | `(cd packages/gcw_core && dart run tool/gen.dart)` | schreibt `tool_summaries.g.dart`, `tool_entries.g.dart`, Texte, Asset-Block und **`gcw_app/lib/tools/generated/custom_views.g.dart`** ([Kapitel 15](15-generator.md), Schritt 4b, [ARCH-033](../../spec/18-architekturqualitaet.md) bis [ARCH-035](../../spec/18-architekturqualitaet.md), [ADR-0051](../../adr/ADR-0051-generierte-views-und-symbolmaler.md)) |
| Format, Analyse | `dart format --set-exit-if-changed …`, `flutter analyze` | Stil und statische Fehler |
| Tests | `dart test packages/gcw_core`, `dart test packages/gcw_server`, `flutter test packages/gcw_app` | Logik, Server, UI ([Kapitel 60](60-tests.md)) |
| Architekturtests | Teil von `dart test packages/gcw_core` (`architecture_rules_test.dart`) und der beiden anderen Pakete | Importgrenzen, Tool-Ordner-Vertrag, Wrapper, Textschlüssel, Generat-Drift ([Kapitel 16](16-architektur-qualitaet.md), Abschnitt 5a); `ARCH-028` ruft `gen.dart --check` auf |
| Web | `flutter build web` | Lazy Loading: Tool-Module, Views und Maler liegen in `deferred`-Teilen (`main.dart.js_<n>.part.js`) |
| Server | `dart compile exe packages/gcw_server/bin/server.dart -o build/server.exe` | der Kern läuft ohne Flutter (P2) |
| Android | `flutter build apk --debug --flavor normal` in `packages/gcw_app` | Flavors sind auflösbar (P1) |

**Lokal reproduzierbar.** Jede Zeile der Tabelle kannst du selbst ausführen; die Reihenfolge und die genauen Befehle stehen in Abschnitt 5. Der Prototyp liefert dafür `tool/setup.ps1`/`tool/setup.sh` (Abschnitt 2). Es gibt keinen Schritt, den nur der CI-Server kann. **Der Generator gehört in jeder Umgebung an den Anfang**, weil die `.g.dart`-Dateien nicht eingecheckt sind ([ADR-0040](../../adr/ADR-0040-generierte-dateien.md)).

**Hinweis zum Stand.** `.woodpecker.yml` fasst die Stufen in drei Schritte zusammen (`verify`, `android`, `build`); ein eigener Schritt „Architekturtests“ ist nicht nötig, weil sie im Testlauf stecken. Ein eigener `gen.dart --check`-Schritt fehlt in der Datei (das erledigt ARCH-028 im Test).

## 2. Der frische Checkout und `tool/setup.ps1`
### 2.1 Das Problem: generierte Dateien sind nicht eingecheckt
Der Generator erzeugt aus den Tool-Ordnern die Listen, die App und Server brauchen ([Kapitel 15](15-generator.md)): die Tool-Registrierung,
die Textkataloge, die Register der Erweiterungspunkte. Diese Dateien (`packages/gcw_core/lib/*.g.dart`) sind **nicht
eingecheckt**. Das ist eine bewusste Entscheidung ([ADR-0040](../../adr/ADR-0040-generierte-dateien.md), [CI-006](../../spec/14-build-pipeline.md)),
und sie steht in der `.gitignore` des Prototyps:

```text
# Generiert (ADR-0040); im Build/Setup erzeugen.
packages/gcw_core/lib/*.g.dart
```

Der Grund: Eine eingecheckte generierte Datei ist eine zweite Wahrheit. Sie könnte vom Quellordner abweichen, und bei jedem
neuen Tool entstünde in jedem Pull Request ein großer Diff, den niemand liest. Die Kehrseite: Nach einem frischen
`git clone` fehlen Dateien, die der Code importiert, und die Analyse meldet Fehler. Das ist kein Defekt, sondern der
erwartete Zustand vor dem Setup.

### 2.2 Die Lösung: ein Setup-Skript
Das Skript `tool/setup.ps1` (Windows PowerShell) erzeugt alles, was nach dem Checkout fehlt. Für Linux und macOS gibt es
das Gegenstück `tool/setup.sh`.

```powershell
# refactoring/arc/prototype/tool/setup.ps1
# Erzeugt die generierten Dateien nach einem frischen Checkout (ADR-0040).
$ErrorActionPreference = "Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)
flutter pub get
Push-Location packages/gcw_core
dart run tool/gen.dart
Pop-Location
Write-Host "Setup fertig: Registry erzeugt."
```

Zeile für Zeile: `$ErrorActionPreference = "Stop"` bricht das Skript beim ersten Fehler ab, damit nicht stillschweigend
weitergebaut wird. `Set-Location (Split-Path $PSScriptRoot -Parent)` wechselt in den Ordner über `tool/`, also in die Wurzel des
Prototyps, egal von wo du das Skript aufrufst. `flutter pub get` löst die Abhängigkeiten **aller drei Pakete gemeinsam** auf
(Dart-Workspace, siehe die `pubspec.yaml` in der Wurzel) und lädt sie herunter. Dann wechselt `Push-Location` in das Kernpaket,
weil der Generator dort laufen muss, startet ihn mit `dart run tool/gen.dart` und kehrt mit `Pop-Location` zurück. Der
Generator schreibt seine Dateien bereits formatiert (er ruft intern `dart format` auf), sodass der Format-Check später grün
bleibt.

Die Shell-Variante:

```bash
# refactoring/arc/prototype/tool/setup.sh
set -e
cd "$(dirname "$0")/.."
flutter pub get
(cd packages/gcw_core && dart run tool/gen.dart)
echo "Setup fertig: Registry erzeugt."
```

Du führst das Skript **einmal nach jedem Checkout** aus und danach immer dann, wenn du einen Tool-Ordner, eine Beitragsdatei
oder eine `.arb`-Datei änderst (dann genügt `dart run tool/gen.dart` im Ordner `packages/gcw_core`).

```mermaid
%% caption: Ablauf nach einem frischen Checkout. Ohne Generator fehlen die importierten Dateien, mit dem Setup sind Analyse und Tests lauffähig.
flowchart TB
  A["git clone: Quelltext ohne .g.dart"] --> B["tool/setup.ps1"]
  B --> C["flutter pub get: Pakete aller drei Workspace-Teile"]
  C --> D["dart run tool/gen.dart in packages/gcw_core"]
  D --> E["lib/*.g.dart entstehen, formatiert"]
  E --> F["Analyse, Tests, Start möglich"]
```

> **Tipp für Einsteiger:** Meldet die Analyse oder `flutter run` „Target of URI doesn't exist“ für eine Datei, die auf `.g.dart` endet,
> dann wurde das Setup nicht ausgeführt. Rufe `./tool/setup.ps1` auf.

### 2.3 Was `--check` tut
Mit `dart run tool/gen.dart --check` (im Ordner `packages/gcw_core`) schreibt der Generator nichts, sondern prüft, ob die
lokalen Dateien zu den Quellen passen. Bei einer Abweichung endet er mit einem Fehlercode. Die Ausgabe nennt die Zahlen des
Laufs, zum Beispiel `check-ok: <n> Tools, <m> Texte in <k> Sprachen, Erweiterungen …`. Da die Pipeline die Dateien selbst
erzeugt, ist `--check` dort kein Pflichtschritt; **lokal** und in der Prüfliste für Agent-Ergebnisse ([Kapitel 88](88-ai.md))
ist er die schnelle Antwort auf die Frage, ob alles aktuell ist.

## 3. Die Stufen der Pipeline
Die Spezifikation verlangt eine Kette aus Stufen ([CI-002, CI-003, CI-006 bis CI-011](../../spec/14-build-pipeline.md)):

| Stufe | Inhalt | Warum |
|---|---|---|
| Generate | `flutter pub get`, `dart run tool/gen.dart` | Registry und Texte entstehen aus den Ordnern (T2) |
| Verify | Format-Check, Analyse | Stil und statische Fehler |
| Test | Kern- und Server-Tests, App-Tests | Logik und UI ([Kapitel 60](60-tests.md)) |
| Web | `flutter build web` (JS) | Lazy Loading, Bundle |
| Server | Server-Binary bauen | Beleg, dass der Kern ohne Flutter läuft (P2) |
| Android | APK je Flavor | Varianten auflösbar (P1) |

Für Pull Requests müssen mindestens Generate, Verify und Test laufen; der Default-Branch baut zusätzlich Web, Server und
Android ([CI-002, CI-003](../../spec/14-build-pipeline.md)). Das Ziel der Laufzeit: Pull Request höchstens 15 Minuten, Main höchstens 30
Minuten ([CI-015](../../spec/14-build-pipeline.md)).

Der Prototyp fasst die Stufen in **drei Schritten** (Woodpecker nennt sie *steps*) zusammen, die voneinander abhängen:

```mermaid
%% caption: Die drei Schritte der Prototyp-Pipeline. verify muss grün sein, dann laufen android und build.
flowchart TB
  V["verify: pub get, gen, Format, Analyse, Tests Kern Server App"] --> A["android: APK normal debug"]
  V --> B["build: Web-Build und Server-Binary"]
```

Der Inhalt der Datei `.woodpecker.yml`:

```yaml
# refactoring/arc/prototype/.woodpecker.yml
when:
  - event: [push, pull_request]
steps:
  - name: verify
    image: ghcr.io/cirruslabs/flutter:3.50.0
    commands:
      - flutter pub get
      - (cd packages/gcw_core && dart run tool/gen.dart)
      - dart format --set-exit-if-changed packages/gcw_core/lib packages/gcw_core/test packages/gcw_core/tool packages/gcw_server/lib packages/gcw_server/bin packages/gcw_server/test packages/gcw_app/lib packages/gcw_app/test
      - flutter analyze
      - dart test packages/gcw_core
      - dart test packages/gcw_server
      - flutter test packages/gcw_app --exclude-tags golden,isolate
  - name: android
    image: ghcr.io/cirruslabs/flutter:3.50.0
    commands:
      - flutter pub get
      - (cd packages/gcw_app && flutter build apk --debug --flavor normal)
    depends_on: [verify]
  - name: build
    image: ghcr.io/cirruslabs/flutter:3.50.0
    commands:
      - flutter pub get
      - (cd packages/gcw_app && flutter build web)
      - dart compile exe packages/gcw_server/bin/server.dart -o build/server.exe
    depends_on: [verify]
```

Die Schritte im Einzelnen:

* **`image`** ist die Umgebung, in der der Schritt läuft: ein Container mit Flutter 3.50.0 und dem dazugehörigen
  Dart-SDK. Ob dieser Tag so existiert, ist im Prototyp noch als unverifiziert vermerkt (Kommentar „Tag noch unverifiziert“). Das
  HOWTO nennt als getestete Umgebung Flutter 3.50.0 mit Dart 3.14.0 unter Windows 11.
* **`flutter pub get`** löst die Pakete auf. Es steht in jedem Schritt, weil jeder Schritt in einem frischen Container beginnt.
* **`(cd packages/gcw_core && dart run tool/gen.dart)`** ist der Generator. Die Klammern führen den Wechsel des Ordners
  in einer Unter-Shell aus, danach ist man wieder in der Wurzel.
* **`dart format --set-exit-if-changed …`** prüft, ob alle genannten Ordner so formatiert sind, wie `dart format` es schreiben
  würde. Es ändert nichts; bei einer Abweichung endet der Befehl mit Fehlercode, und der Schritt wird rot. Die Pfadliste ist
  ausdrücklich, damit erzeugte Dateien und Plattformordner nicht geprüft werden.
* **`flutter analyze`** führt die statische Analyse über den ganzen Workspace aus. Die Regeln stehen in
  `analysis_options.yaml` der Wurzel: strenge Typregeln (`strict-casts`, `strict-raw-types`) und vier Lints
  (`unawaited_futures`, `avoid_catching_errors`, `cancel_subscriptions`, `empty_catches`). Hinweise zu veralteten
  Funktionen (`deprecated_member_use`) werden **nicht unterdrückt** ([DEP-018](../../spec/10-abhaengigkeiten.md)); das Ziel sind
  0 Hinweise.
* **`dart test packages/gcw_core`** und **`dart test packages/gcw_server`** führen die Tests der reinen Dart-Pakete aus. Sie
  brauchen kein Flutter.
* **`flutter test packages/gcw_app --exclude-tags golden,isolate`** führt die Widget-Tests aus und überspringt Tests mit den
  Tags `golden` und `isolate`. Der Prototyp hat solche Tests nicht; die Ausschlussliste ist vorbereitet für das Zielbild
  ([TEST-025](../../spec/08-tests.md)).
* **`flutter build apk --debug --flavor normal`** baut die Android-App für den Flavor `normal`. Das ist der Beleg, dass die
  Flavor-Konfiguration auflösbar ist ([Kapitel 70](70-varianten.md)).
* **`flutter build web`** erzeugt die Web-App.
* **`dart compile exe …`** übersetzt den Server in eine eigenständige ausführbare Datei. Das belegt, dass der Server ohne
  Flutter auskommt (P2, [Kapitel 65](65-server.md)).

Weil die Schritte `android` und `build` mit `depends_on: [verify]` verbunden sind, starten sie erst, wenn Format, Analyse und
Tests grün sind. Schlägt `verify` fehl, wird nicht gebaut: Das spart Laufzeit und Strom.

## 4. Die Befehle einzeln
Alle Befehle laufen im Ordner `refactoring/arc/prototype` (Wurzel des Workspaces), wenn nichts anderes dasteht. Sie
stammen aus `.woodpecker.yml`, [`HOWTO.md`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/HOWTO.md) und `README.md` des Prototyps.

### 4.1 Format
```powershell
dart format --set-exit-if-changed packages/gcw_core/lib packages/gcw_core/test packages/gcw_core/tool `
  packages/gcw_server/lib packages/gcw_server/bin packages/gcw_server/test `
  packages/gcw_app/lib packages/gcw_app/test
```

Willst du nur formatieren statt prüfen, lässt du `--set-exit-if-changed` weg: `dart format <Pfade>` schreibt die Dateien
um. Die Spezifikation nennt `dart format -l 120` ([TEST-015](../../spec/08-tests.md)); die Pipeline des Prototyps nutzt die
Standardbreite. Wer die Zeilenbreite ändert, muss sie überall gleich setzen (siehe Abschnitt 9).

### 4.2 Analyse
```powershell
flutter analyze
```

`flutter analyze` im Wurzelordner prüft alle drei Pakete. Alternativ prüft `dart analyze packages/gcw_core packages/gcw_server`
nur die reinen Dart-Pakete (so nennt es die Spezifikation, [CI-007](../../spec/14-build-pipeline.md)). Der Ausdruck „0 Hinweise“ ist das
Ziel; eine Warnung wird repariert, nicht unterdrückt.

### 4.3 Tests
```powershell
dart test packages/gcw_core
dart test packages/gcw_server
flutter test packages/gcw_app
```

Einzelne Tests und Auswahl nach Name stehen in [Kapitel 60](60-tests.md), Abschnitt 7. Reihenfolge-Tipp: Zuerst die reinen
Dart-Tests (Sekunden), dann die App-Tests (länger), und bei einem Fehler zuerst den einzelnen Test ausführen, bevor du
den ganzen Lauf wiederholst.

### 4.4 Generator
```powershell
cd packages/gcw_core
dart run tool/gen.dart            # erzeugen
dart run tool/gen.dart --check    # nur prüfen
```

Die Spezifikation nennt in der Befehlstabelle von [`spec/09-build-server.md`](../../spec/09-build-server.md) `dart run
tool/gen.dart text`. Der Prototyp kennt keinen Unterbefehl `text`; er erzeugt immer alle Ausgaben.

### 4.5 Web-Build
```powershell
cd packages/gcw_app
flutter build web
```

Das Ergebnis liegt in `packages/gcw_app/build/web`. Der Prototyp baut als **JavaScript** (nicht Wasm), weil nur dort die
Tool-Module als echte Teildateien nachgeladen werden ([BUILD-016](../../spec/09-build-server.md)). Das lässt sich im
Build-Ordner sehen: neben `main.dart.js` liegen Dateien `main.dart.js_1.part.js`, `main.dart.js_2.part.js` und weitere, die
Tool-Module der `deferred`-Importe ([Kapitel 35](35-navigation.md)). Die App lädt beim Start nur die Definitionen (Daten für
Liste und Suche) und ein Tool-Modul erst, wenn jemand es öffnet (`loadTool`). Einen **Bundle-Report**, der Startgröße und Ladezeit
dokumentiert ([BUILD-018](../../spec/09-build-server.md)), enthält der Prototyp nicht. Zum Ausprobieren ohne Build:

```powershell
cd packages/gcw_app
flutter run -d chrome
```

Für andere Varianten gilt `--dart-define=APP_FLAVOR=gold` ([Kapitel 70](70-varianten.md)).

### 4.6 Server und Binary
```powershell
dart run packages/gcw_server/bin/server.dart             # direkt starten
dart compile exe packages/gcw_server/bin/server.dart -o build/server.exe   # eigenständiges Programm
.\build\server.exe
```

Der Ordner `build/` steht in `.gitignore`. Details, Port und Beispielaufrufe: [Kapitel 65](65-server.md).

### 4.7 Android
```powershell
cd packages/gcw_app
flutter run --flavor normal -d emulator-5554           # auf dem Emulator starten (Flavor ist Pflicht)
flutter build apk --debug --flavor gold                # APK bauen, Beispiel Gold
```

Die Ausgabe liegt unter `packages/gcw_app/build/app/outputs/flutter-apk/` (zum Beispiel `app-normal-debug.apk`). Der erste
Android-Build lädt Gradle-Abhängigkeiten und dauert mehrere Minuten. Die Geräte-ID des Emulators zeigt `flutter devices`.
iOS wurde im Prototyp nicht geprüft (kein `ios/`-Ordner, [CI-012](../../spec/14-build-pipeline.md)).

## 5. Alles lokal wie die Pipeline
Wer vor dem Push dieselbe Kette prüfen will, führt die Schritte der Pipeline in dieser Reihenfolge aus. Das folgende Skript ist
eine Zusammenstellung aus den Befehlen der `.woodpecker.yml` und liegt **nicht** im Repository:

```powershell
cd refactoring/arc/prototype
./tool/setup.ps1                                   # pub get und Generator
dart format --set-exit-if-changed packages/gcw_core/lib packages/gcw_core/test packages/gcw_core/tool `
  packages/gcw_server/lib packages/gcw_server/bin packages/gcw_server/test `
  packages/gcw_app/lib packages/gcw_app/test
flutter analyze
dart test packages/gcw_core
dart test packages/gcw_server
flutter test packages/gcw_app --exclude-tags golden,isolate
cd packages/gcw_app
flutter build web
cd ../..
dart compile exe packages/gcw_server/bin/server.dart -o build/server.exe
```

Die langen Builds (Web, APK) musst du nicht bei jeder Änderung laufen lassen. Für den Alltag genügen Setup, Format, Analyse
und die Tests der Pakete, die du verändert hast. Die Reihenfolge ist absichtlich vom Billigen zum Teuren geordnet: Wer zuerst
analysiert, spart die Wartezeit der Tests, wenn schon die Analyse einen Fehler zeigt.

## 6. Anleitung: Prototyp frisch einrichten und prüfen
1. **Voraussetzungen.** Das Flutter-SDK (die Maintainer testeten mit 3.50.0 und Dart 3.14.0, im Prototyp steht `sdk: ^3.14.0`)
   muss im `PATH` liegen. `flutter --version` zeigt die Version. Ein Update des SDK ist eine Systemänderung und gehört dir, nicht dem
   Projekt.
2. **Setup.** `cd refactoring/arc/prototype`, dann `./tool/setup.ps1` (oder `sh tool/setup.sh`). Am Ende erscheint „Setup fertig:
   Registry erzeugt.“
3. **Analyse und Tests.** `flutter analyze`, `dart test packages/gcw_core`, `dart test packages/gcw_server`,
   `flutter test packages/gcw_app`.
4. **Starten.** `cd packages/gcw_app`, `flutter run -d chrome`. Den Server startest du im Wurzelordner mit
   `dart run packages/gcw_server/bin/server.dart`.
5. **In Android Studio:** Öffne den Ordner **`packages/gcw_app`** (nicht `packages`, nicht `prototype`) und setze das
   Flutter-SDK unter *Settings, Languages & Frameworks, Flutter*. Grund: Das Wurzelpaket ist nur ein Workspace ohne Flutter-
   Abhängigkeit, und `packages` enthält kein `pubspec.yaml`.

Häufige Stolpersteine (aus [`HOWTO.md`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/HOWTO.md)):

| Meldung | Lösung |
|---|---|
| `Target of URI doesn't exist` für eine `.g.dart`-Datei | Setup ausführen (Abschnitt 2). |
| „No devices found“ | Emulator starten, `flutter devices` prüfen. |
| „Android license status unknown“ | Einmal `flutter doctor --android-licenses` (Systemänderung, bewusst durch dich). |
| Port 8080 belegt | `$env:PORT = 9090` setzen. |
| „Dart SDK is not configured“ in Android Studio | Flutter-SDK-Pfad in den Einstellungen setzen. |
| Kein Geräte-Dropdown | Falschen Ordner geöffnet; `packages/gcw_app` öffnen. |

## 7. Release, Artefakte und Geheimnisse
Der Prototyp baut nur Debug-Artefakte. Die Spezifikation sieht mehr vor ([CI-003, CI-004, CI-014](../../spec/14-build-pipeline.md)): Der
Default-Branch baut zusätzlich Web, Server und Android, ein Tag kann die Release-Artefakte erzeugen (Web-Bundle,
Server-Binary, Android-AAB oder -APK, Bundle-Report, Server-Katalog, OpenAPI), und der Store-Upload bleibt **manuell**. Ein
paar Regeln, die im Prototyp (noch) keine Rolle spielen, aber für den echten Betrieb gelten:

* **Signierschlüssel und Tokens** liegen nur auf geschützten Refs, Pull Requests bekommen keine Geheimnisse
  ([CI-016](../../spec/14-build-pipeline.md)); aus einem Pull Request erfolgt kein Deployment ([CI-017](../../spec/14-build-pipeline.md)).
* Ein fehlendes Geheimnis macht den **Release** rot, der Pull Request bleibt grün.
* **Caches** für Pub und Flutter beschleunigen die Läufe; ein defekter Cache führt zu einem Lauf ohne Cache, nicht zum
  Abbruch ([CI-015](../../spec/14-build-pipeline.md), Fehlerfälle in Abschnitt 5 der Spezifikation).
* **Flaky Tests** (Tests, die mal grün, mal rot sind) werden repariert, nicht still übersprungen.
* **Es gibt keine Geheimnisse in der App.** Alle Nutzereingaben sind öffentlich; `SecretStore`, `flutter_secure_storage` und
  ein Demo-Token entfallen ([ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md), [STATE-026](../../spec/03-zustand.md)).
  Der einzige Build-Wert mit „Token“-Charakter ist der **Mapbox-Token**: ein **öffentlicher** Client-Token (`pk.`), der per
  `--dart-define` einkompiliert wird. Ein geheimer Token (`sk.`) darf **nie** einkompiliert werden ([STATE-027](../../spec/03-zustand.md)).
  Echte Geheimnisse bleiben damit auf Signierschlüssel und Store-Zugänge der CI beschränkt (oben).
* **iOS** wird manuell gebaut, solange kein macOS-Runner existiert, und der Verzicht wird dokumentiert
  ([CI-012](../../spec/14-build-pipeline.md)).

## 8. Zusammenhang mit den Architekturregeln
```mermaid
%% caption: Welche Pipeline-Stufe welche Regel sichert. Jede Stufe macht eine Zusage der Architektur prüfbar.
flowchart TB
  G["Generate und --check"] --> G1["T1 und T2: Tool-Ordner ist die einzige Quelle"]
  F["Format und Analyse"] --> F1["Q3 und Q4: Stil, strenge Typen, keine Unterdrückung"]
  T["Tests Kern Server App"] --> T1["Q2 und Q3: Logik und UI"]
  W["Web-Build"] --> W1["P4: Teildateien je Tool-Modul"]
  S["Server-Binary"] --> S1["P2: Kern ohne Flutter"]
  A["Android-Build"] --> A1["P1: Flavors auflösbar"]
```

## 9. Abweichungen zwischen Spezifikation und Prototyp
Bei Widerspruch gilt die Spezifikation. Die Pipeline des Prototyps ist ein Beleg für die Kette, nicht eine vollständige
Umsetzung:

| Regel | Spezifikation | Prototyp |
|---|---|---|
| [CI-002, CI-003](../../spec/14-build-pipeline.md) | Pull Requests: Generate, Verify, Test; Web, Server, Android nur auf dem Default-Branch | alle drei Schritte laufen bei `push` und `pull_request` |
| [CI-010, CI-020](../../spec/14-build-pipeline.md) | Server mit **eigenständigem Dart-SDK** bauen und das Binary **ausführen** | `dart compile exe` im Flutter-Image, ohne Ausführung |
| [CI-021](../../spec/14-build-pipeline.md) | Web-Bundle als Artefakt behalten, Bundle-Report zeigen | kein Artefakt-Upload, kein Report |
| [CI-022, DEP-016](../../spec/10-abhaengigkeiten.md) | `dart pub get --enforce-lockfile` | `flutter pub get --enforce-lockfile` (erfüllt bis auf `dart` statt `flutter`) |
| [DEP-004](../../spec/10-abhaengigkeiten.md) | `pubspec.lock` eingecheckt | erfüllt: `.gitignore` schließt sie nicht mehr aus |
| [CI-023](../../spec/14-build-pipeline.md) | `--exclude-tags golden,slow` | `--exclude-tags golden,isolate` |
| [CI-024](../../spec/14-build-pipeline.md) | zwei Images: reines Dart (Kern, Server) und Flutter (App, Web) | ein Flutter-Image für alle Schritte |
| [TEST-015](../../spec/08-tests.md) | `dart format -l 120` | `dart format` ohne `-l 120` |
| [CI-011](../../spec/14-build-pipeline.md) | die drei Flavors auflösbar | nur `--flavor normal` im Pipeline-Lauf |
| Pipeline-Lauf | läuft in der Codeberg-CI | wurde dort **nicht ausgeführt**; die Stufen wurden lokal nachgestellt (laut [`HOWTO.md`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/HOWTO.md)) |

**Veraltete Dokumente im Prototyp.** `README.md` und [`HOWTO.md`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/HOWTO.md) im Ordner `prototype/` nennen noch die Testzahlen **76/20/58**; der Code hat
**78/22/62** Tests (Kern/Server/App, [Kapitel 60](60-tests.md)). Der Abschnitt „Etwas
hinzufügen“ im HOWTO (Zahlenfolge in `sequence_family.dart`, Koordinatenformat in `coords.dart`) beschreibt eine frühere Struktur; die
heutige steht in den Kapiteln [21](21-familien.md) und [23](23-coord-multitool.md). Das HOWTO sagt außerdem,
`pubspec.lock` bleibe lokal (siehe `.gitignore`); das ist überholt: die Datei ist eingecheckt
([DEP-004](../../spec/10-abhaengigkeiten.md)) und `tool/setup.*` sowie `.woodpecker.yml` lösen mit `--enforce-lockfile` auf.
Im Zweifel gelten die Befehle in diesem Kapitel und in `.woodpecker.yml`.

## 10. Häufige Fehler
| Fehler | Richtig |
|---|---|
| Nach `git clone` sofort `flutter run`. | Erst `./tool/setup.ps1`. |
| Der Generator wird im Wurzelordner gestartet. | Er läuft im Ordner `packages/gcw_core` (das Setup-Skript wechselt dorthin). |
| Eine `.g.dart`-Datei wird eingecheckt oder von Hand bearbeitet. | Nie ([AI-004](../../spec/16-ai.md), [CI-006](../../spec/14-build-pipeline.md)). |
| Ein Format-Fehler wird mit `dart format` im ganzen Repo „behoben“. | Nur die Pfade der Pipeline formatieren; generierte und Plattformordner bleiben unberührt. |
| Der Web-Build wird als Wasm erwartet. | Der Primärbuild ist JS ([BUILD-016](../../spec/09-build-server.md)). |
| Der Server-Test scheitert beim Asset-Zugriff. | Im Wurzelordner `prototype` ausführen oder `GCW_ASSET_ROOT` setzen. |
| Der APK-Build ohne `--flavor`. | Immer `--flavor normal`, `gold` oder `nightly` ([Kapitel 70](70-varianten.md)). |

## 11. Verweise
Generator: [Kapitel 15](15-generator.md). Tests: [Kapitel 60](60-tests.md). Server: [Kapitel 65](65-server.md). Varianten:
[Kapitel 70](70-varianten.md). Abhängigkeiten: [Kapitel 75](75-abhaengigkeiten.md). Agent-Prüfliste: [Kapitel 88](88-ai.md).
Anforderungen: [T2](../../anforderungen.md), [Q2](../../anforderungen.md), [Q4](../../anforderungen.md), [P1](../../anforderungen.md),
[P2](../../anforderungen.md), [P4](../../anforderungen.md).
