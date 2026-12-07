# 01 · Architektur, Pakete, Importe, Bootstrap

Status: Entwurf (Runde 4) · Datum: 2026-12-01 · Betrifft: P2, Q3, U1, T1, T2

## 1. Pakete und Schichten

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| ARC-001 | Das Repository MUSS ein Pub-Workspace mit genau den Paketen `packages/gcw_core`, `packages/gcw_app` und `packages/gcw_server` sein. | P2, ADR-0002 | `pubspec_test.dart` |
| ARC-002 | `gcw_core` MUSS reines Dart sein: kein `package:flutter/*`, kein `dart:ui`, kein `dart:io`, kein Paket der Klasse a. | P2, ADR-0002 | `imports_test.dart` |
| ARC-003 | Importe dürfen nur zeigen: `app → core`, `server → core`, `ui_kit → core`, `platform → core`. `ui_kit` ist **kein** Dart-Paket, sondern ein **Ordner** in `gcw_app` (Prototyp: `gcw_app/lib/src/ui_kit/`; Zielbild: `lib/ui_kit/<kategorie>/`); dasselbe gilt für `app` und `platform`. | ADR-0002 | `imports_test.dart` |
| ARC-004 | `core` DARF NICHT `app`, `server`, `ui_kit` oder `platform` importieren. | ADR-0002 | `imports_test.dart` |
| ARC-005 | Die Composition Root (Verdrahtung) MUSS ausschließlich in `gcw_app` und `gcw_server` liegen. | ADR-0002 | Review, `imports_test.dart` |
| ARC-006 | `ui_kit` DARF NICHT die `logic/` eines Tools importieren; es kennt nur `core` und `platform`-Schnittstellen. | U1, ADR-0006 | `imports_test.dart` |
| ARC-007 | `platform` MUSS Schnittstellen aus `core` implementieren und DARF NICHT UI enthalten. | Q4, ADR-0002 | Review, `imports_test.dart` |
| ARC-008 | Ein Tool DARF NICHT ein anderes Tool importieren; gemeinsamer Code liegt in `<kategorie>/_common/`. | T1, ADR-0003 | `imports_test.dart` |
| ARC-009 | Es MUSS keine Importzyklen geben. | Q3 | `imports_test.dart` |
| ARC-010 | Erzeugte Dateien liegen in `packages/gcw_core/lib/*.g.dart` (Tabelle in TOOL-031); dazu der markierte Asset-Block in `pubspec.yaml`. Sie werden nie von Hand geändert; die `*.g.dart` werden nicht eingecheckt, der Asset-Block schon (TOOL-010, ADR-0040). | T2, ADR-0021, ADR-0040, ADR-0042 | `gen.dart --check` |

## 2. Plattform und Web

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| ARC-011 | Innerhalb eines Pakets MÜSSEN Importe in `lib/` relativ sein; paketübergreifend und in `test/` MÜSSEN sie `package:…` sein. Relative Importe über Paketgrenzen sind unzulässig. | Q4 | Lints `prefer_relative_imports`, `avoid_relative_lib_imports` |
| ARC-012 | `dart:io` KANN in `platform/**/*_io.dart`, `tool/`, Tests und `gcw_server` stehen; sonst MUSS es fehlen. | P4, ADR-0002 | `imports_test.dart` |
| ARC-013 | `dart:js_interop` und `package:web` KÖNNEN nur in `platform/**/*_web.dart` stehen. | P4 | `imports_test.dart` |
| ARC-014 | `kIsWeb`, `defaultTargetPlatform` und `Platform.is*` MÜSSEN ausschließlich in `platform/**` stehen. | A6 | `imports_test.dart` |
| ARC-015 | Eine fehlende Plattformfähigkeit MUSS über `Capability` (`requires`/`optional`) gemeldet werden, nicht über Plattformweichen im Tool. Das Konzept ist für künftigen Bedarf vorgesehen und beschreibt nur **reale** Unterschiede; GC Wizard nutzt weder Kamera noch Mikrofon, und Teilen (Link, QR) funktioniert auch auf Desktop (ADR-0043). | A4 | Review, `capability_test.dart` |

## 3. Startsequenz

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| ARC-016 | Der Start MUSS in dieser Reihenfolge laufen: Binding → `ErrorCenter`/`AppLog` → URL-Strategie → Registry → Capabilities → `AppInfo` → `KeyValueStore` → Migration → Repositories → `runApp`. | Q1, ADR-0004 | `bootstrap_test.dart` |
| ARC-017 | Das `ErrorCenter` MUSS vor jedem Code installiert sein, der scheitern kann. | Q1, ADR-0007 | `bootstrap_test.dart` |
| ARC-018 | Die Registry MUSS vor Speicher und Migration aufgebaut und geprüft sein. | T2, ADR-0003 | `bootstrap_test.dart` |
| ARC-019 | Ist der Speicher nicht verfügbar, MUSS der Safe-Mode starten: Standardwerte, keine Schreibzugriffe, sichtbarer Hinweis. | Q1, ADR-0004 | `bootstrap_test.dart` |
| ARC-020 | Dialoge (Willkommen, Neuigkeiten, Spenden) dürfen erst nach dem ersten Frame erscheinen, nicht im `initState` des Starts. | Q1 | `bootstrap_test.dart` |

## 4. Qualität und Befehle

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| ARC-021 | `dart analyze` (Core/Server) und `flutter analyze` (App) MÜSSEN ohne Fehler und Warnungen laufen; `dart format -l 120` MUSS eingehalten sein. | Q3 | Befehl |
| ARC-022 | `print`, leere `catch`-Blöcke und `// ignore:` ohne Begründung sind unzulässig. | Q1 | Lint, Review |
| ARC-023 | Der Analyzer MUSS `strict-casts`, `strict-inference` und `strict-raw-types` aktivieren. | Q3 | `analysis_options.yaml` |
| ARC-024 | Neue Architekturentscheidungen MÜSSEN als ADR festgehalten werden; nach dem Freeze nur als „Ersetzt durch“. | AGENTS 6.2 | Review |
| ARC-025 | Der Kern MUSS Assets ausschließlich über `AssetSource` laden; `rootBundle` und `dart:io` sind dort unzulässig. | P2, ADR-0021 | `imports_test.dart` |
| ARC-026 | ENTFALLEN (siehe ADR-0042, DELTA-032): Der Kern hält keinen reaktiven Zustand. Eingabezustand liegt in der App (`ToolForm`, `ChangeNotifier`); der Kern kennt nur `FieldSpec` und Werte. | – | – |
| ARC-027 | Gemeinsame Logik mehrerer Tools MUSS in `<kategorie>/_common/` oder `core/domain/<thema>/` liegen; Cross-Tool-Importe sind unzulässig. | T1, P5, ADR-0026 | `imports_test.dart` |
| ARC-028 | Berechtigungen (Speicher, Standort) MÜSSEN über die Capability-Stufe angefordert werden; eine Ablehnung führt zu einem typisierten Fehler, nie zu einem Absturz. | Q1, ARC-015 | `permission_test.dart` |
| ARC-029 | Ein `switch` über einen `sealed` Typ MUSS ohne `default`/`_` geschrieben werden; die Vollständigkeit erzwingt der Compiler. | Q3, Z2 | Review, `architecture_test.dart` |
| ARC-030 | Dateien unter `gcw_core/lib/src/` DÜRFEN KEINE generierten Dateien (`*.g.dart`) importieren. Die Beiträge der Erweiterungspunkte (Koordinatenformate, Einheiten, Alphabete) MÜSSEN als `Catalogs` hereingereicht werden: `RunContext.catalogs` bzw. Parameter `catalogs` von `validateValues`; gefüllt in `gcw_core/lib/catalogs.dart`. | ARC-001, T2, P2 | `architecture_test.dart` („src/ importiert keine generierten Dateien“), `fields_test.dart` („eigener Katalog“) |
| ARC-031 | `toolEntries` (alle Tools, nicht verzögert) MUSS über `package:gcw_core/all_tools.dart` erreichbar sein, nicht über `gcw_core.dart`; `gcw_app/lib` DARF `all_tools.dart` NICHT importieren. | P4, TOOL-036 | `architecture_test.dart` („App-Code importiert all_tools.dart nicht“) |

## 5. Nicht konform / konform

```dart
// NICHT KONFORM: Tool importiert anderes Tool
import 'package:gcw_core/tools/crypto/rot13/logic/rot13.dart';

// KONFORM: gemeinsame Logik in _common
import 'package:gcw_core/tools/crypto/_common/text.dart';
```

## 6. R6 Schritt 3: Architekturtest (ADR-0045)

Der vollständige Architekturtest steht in [`18-architekturqualitaet.md`](18-architekturqualitaet.md) §6 (ARCH-017–032). Hier nur die zwei Importregeln als Prüfweg.

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| ARC-032 | Tool-Logik (`gcw_core/**`, `tools/<id>/logic/**`) DARF weder `package:flutter*` noch `dart:ui` importieren. Ein V5-`logic`-Paket DARF in der `pubspec.yaml` keine Flutter-Abhängigkeit haben. | P2, Q3, ADR-0045 | `architecture_test.dart` (Importscanner), `pubspec_test.dart` |
| ARC-033 | `gcw_server` und alles, was der Server baut, DARF keine View (`view.dart`, `gcw_app`, `tools/<id>/ui`) importieren. | P2, ADR-0045 | `architecture_test.dart` (Importscanner) |
