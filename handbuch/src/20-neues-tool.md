# 20 · HowTo: ein neues Tool bauen, Schritt für Schritt
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: T1, T2, T5, T6, Q1, Q2, Q3, U5
Verbindlich: [`spec/02-tool.md`](../../spec/02-tool.md) (TOOL-001 bis TOOL-044), [`spec/12-checklisten.md`](../../spec/12-checklisten.md) (CHK-001 ff.), [`spec/08-tests.md`](../../spec/08-tests.md) (TEST-005 bis TEST-007), [ADR-0003](../../adr/ADR-0003-tool-modell.md), [ADR-0040](../../adr/ADR-0040-generierte-dateien.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

**Worum es geht und was du danach kannst.** Dieses Kapitel baut ein vollständiges Tool von null: das
Spiegelalphabet **Atbash** (A wird Z, B wird Y, …). Du legst einen Ordner an, schreibst fünf kleine Dateien,
startest den Generator und hast danach eine Seite in der App, einen REST-Endpunkt mit OpenAPI-Schema, englische
und deutsche Texte, einen Logiktest und einen UI-Test. Keine Datei außerhalb des Tool-Ordners wird von Hand
geändert (Anforderung [T1](../../anforderungen.md)). Danach zeigt das Kapitel drei Varianten mit anderer Tool-Art:
ein Rechentool mit Fehlerpfad (Division), ein langes Tool mit Fortschritt (Job) und ein Tool mit Asset-Datei
(Flaggen). Du brauchst keine Vorkenntnisse über die interne Registrierung. Wenn dir ein Dart-Begriff
fremd ist, hilft die [Dart- und Flutter-Referenz](96-dart-flutter-referenz.md) oder das
[Glossar](95-glossar.md).

Alle Pfade stehen relativ zu `refactoring/arc/prototype/`. Alle Befehle sind für **Windows PowerShell**
geschrieben und laufen in dem Ordner, der jeweils davor steht. Voraussetzung ist, dass du den Prototyp einmal
nach dem Auschecken eingerichtet hast (`./tool/setup.ps1` im Ordner `refactoring/arc/prototype`, siehe
[Kapitel 90](90-build-pipeline.md)). Das Skript führt `flutter pub get` im Workspace aus und startet den Generator zum ersten Mal.

## 1. Vorher klären: vier Fragen

Bevor du Code schreibst, beantwortest du vier Fragen. Sie entscheiden, **welche Art Tool** du baust und ob du
überhaupt ein neues Tool brauchst.

| Frage | Antwort für Atbash | Folge |
|---|---|---|
| Ist es ein eigenes Tool oder nur ein Eintrag in einer Sammlung? | eigenes Tool (eigene Seite, eigene Felder) | dieser Ordner; bei Sammlungen siehe [Kapitel 58](58-erweiterungen.md) |
| Welche Eingaben hat es? | ein Text | `FormBody` mit einem `FieldSpec` und der Feldart `TextFieldKind` |
| Gibt es Verschlüsseln **und** Entschlüsseln? | ja (hier symmetrisch) | `CodecTool` mit `codec: true` |
| Kann ein Lauf lange dauern (über etwa 100 ms)? | nein | normales `run` genügt; sonst `async` mit `ctx.checkpoint()` (siehe [Kapitel 45](45-jobs.md)) |

Die Art des Tools ist im Prototyp ein **Typ**, kein Schalter. Es gibt genau zwei Arten (`CalcTool`, `CodecTool`), und der Compiler
kennt sie alle, weil `Tool<M>` eine `sealed class` ist (siehe [Kapitel 12](12-tool-modell.md)):

```mermaid
%% caption: Welche Tool-Art passt: eine Frage führt zu CalcTool oder CodecTool. Langsamkeit ist keine Art.
flowchart TB
  start["Neues Tool"] --> q2{"Gibt es zwei Richtungen encode und decode"}
  q2 -->|"ja"| codec["CodecTool encode und decode"]
  q2 -->|"nein"| calc["CalcTool run liefert Result"]
  codec --> c1["definition: codec true"]
  calc --> k1["definition: codec false"]
```

Die Zuordnung zwischen Flag und Art steht in [TOOL-050](../../spec/02-tool.md): `codec: true` genau dann, wenn das Tool
ein `CodecTool` ist. Ein „langes Tool“ ist keine eigene Art mehr (`TOOL-030` ist ENTFALLEN, [RUN-002](../../spec/19-lauf.md)).

## 2. Ordner anlegen

Ein Tool ist ein Ordner. Die Kategorie (`crypto`) ist der Elternordner, die Tool-ID (`atbash`) der Ordnername
([TOOL-001](../../spec/02-tool.md)).

```text
packages/gcw_core/lib/tools/crypto/atbash/
├─ definition.dart   Daten: ID, Titel, Felder, Gruppen, Suchbegriffe
├─ model.dart        Eingaben als unveränderliche Klasse
├─ codec.dart        encode und decode als reine Funktionen (optional, hier der Übersicht halber)
├─ run.dart          die Tool-Klasse und createEntry()
└─ l10n/
   └─ en.arb         englische Texte (Quelle für die Übersetzung)
```

`definition.dart`, `model.dart`, `run.dart` und `l10n/en.arb` sind Pflicht. `codec.dart` ist freiwillig. ROT-13
macht es genauso (siehe [`rotation_rot13/`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/run.dart)).

> Gemeinsamer Code mehrerer Tools einer Kategorie gehört nach `tools/crypto/_common/`, nie in den Ordner eines
> anderen Tools ([ARC-008, ARC-027](../../spec/01-architektur.md)). Der Prototyp-Multitool enthält schon eine
> eigene Funktion `atbashText`. Bei einem echten Atbash-Tool würdest du sie nach `_common/atbash.dart` verschieben
> und aus beiden Ordnern importieren. Hier schreiben wir sie in `codec.dart`, damit das Beispiel in einem Ordner
> bleibt. Ein Architekturtest meldet jeden Import in einen fremden Tool-Ordner.

## 3. Das Modell: `model.dart`

Das Modell ist ein kleiner Datenbehälter mit den **geprüften** Eingaben, die dein Tool braucht.

```dart
// packages/gcw_core/lib/tools/crypto/atbash/model.dart
library;

/// Eingabe des Atbash-Tools. Bewusst ohne Modus: Die Richtung wählt der Kern (T5).
final class AtbashModel {
  final String input;
  const AtbashModel(this.input);
}
```

`final class` heißt, dass niemand davon erbt. `const` am Konstruktor erlaubt unveränderliche Instanzen. Das
Modell enthält **keine Richtung**: Ob verschlüsselt oder entschlüsselt wird, entscheidet der Kern anhand des
Schlüssels `mode`, das Tool sieht ihn nie ([TOOL-006](../../spec/02-tool.md)). Das beantwortet Anforderung
[T5](../../anforderungen.md) („kein `if (switch)` im `build()`“).

## 4. Die Definition: `definition.dart`

Die Definition beschreibt das Tool **nur mit Daten**. Sie wird beim App-Start für Liste und Suche geladen, die
Logik erst beim Öffnen. Darum darf sie keine Logik importieren ([TOOL-002, TOOL-023](../../spec/02-tool.md)).

```dart
// packages/gcw_core/lib/tools/crypto/atbash/definition.dart
library;

import '../../../src/fields.dart';
import '../../../src/tool.dart';

const atbashDefinition = ToolDefinition(
  id: 'atbash', // stabil: Links, Verlauf, Tabs, REST
  titleKey: 'tool.atbash', // statischer Textschlüssel, nie zusammengesetzt
  category: 'crypto',
  codec: true, // Umschalter in der UI, Schlüssel `mode`, Enum im OpenAPI
  body: FormBody([
    FieldSpec('input', 'atbash.input', TextFieldKind(multiline: true)),
  ]),
  keywords: ['atbash.keywords'], // ARB-Schlüssel (L10N-012)
  groups: ['group.letter_codes'],
  order: 15,
);
```

Zeile für Zeile:

- `id` ist snake_case und im ganzen Projekt eindeutig ([TOOL-003](../../spec/02-tool.md)). Der Generator
  bricht bei einer doppelten ID ab.
- `titleKey` und `labelKey` sind **Textschlüssel**, keine Texte. Die Übersetzung steht in den ARB-Dateien
  (Abschnitt 7). Schlüssel sind immer ausgeschriebene Strings, nie `'tool.' + id` ([L10N-002](../../spec/07-i18n.md)),
  damit man jede Verwendung mit der Textsuche findet.
- `FieldSpec('input', 'atbash.input', TextFieldKind(multiline: true))` beschreibt ein Feld: ID, Textschlüssel
  und **Feldart**. Die Art `TextFieldKind` legt den Dart-Typ (`String`), das Widget der App und das JSON-Schema
  des Servers fest. Mehr Feldarten siehe [Kapitel 12](12-tool-modell.md).
- Ein Feld **ohne** `defaultValue` ist Pflicht. Fehlt es, meldet der Kern `error_field_missing`
  ([TOOL-043](../../spec/02-tool.md)). Das Tool setzt nie selbst einen stillen Ersatzwert ein.
- `groups` bestimmt, in welchen Auswahlgruppen das Tool erscheint. `order` ist die Position in der Gruppe:
  kleiner heißt weiter vorn, bei gleichem Wert entscheidet die `id` ([TOOL-012](../../spec/02-tool.md), [T3](../../anforderungen.md)).
  ROT-13 hat 10, Buchstabenwerte 20, Base64 30. Mit 15 steht Atbash in der Gruppe „Letter codes“ genau
  zwischen ROT-13 und Buchstabenwerten.
- `keywords` nennt die Suchbegriffe als ARB-Schlüssel `<toolId>.keywords`. Der Text steht in der `en.arb` des Tool-Ordners
  (Abschnitt 7), nicht in einer zentralen Datei ([TOOL-018](../../spec/02-tool.md), [L10N-012](../../spec/07-i18n.md)).
  Die Suche prüft die aktuelle Sprache und zusätzlich Englisch.

Das `const` vor `ToolDefinition` heißt: Das Objekt entsteht zur Übersetzungszeit. Alle Argumente müssen daher
selbst konstant sein. Eine Definition mit Werten aus einem Erweiterungspunkt (Einheiten, Konstanten) wird stattdessen
`final` ([Kapitel 24](24-daten-erweiterungen.md)).

## 5. Die Logik: `codec.dart`

Hier stehen die beiden Richtungen als **reine Funktionen**: gleiche Eingabe, gleiche Ausgabe, keine Seiteneffekte.

```dart
// packages/gcw_core/lib/tools/crypto/atbash/codec.dart
library;

import '../../../src/output.dart';
import '../../../src/result.dart';
import 'model.dart';

/// Spiegelt A-Z und a-z; alle anderen Zeichen bleiben unverändert.
String mirrorAlphabet(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x41 && rune <= 0x5A) {
      buffer.writeCharCode(0x5A - (rune - 0x41)); // A (65) -> Z (90)
    } else if (rune >= 0x61 && rune <= 0x7A) {
      buffer.writeCharCode(0x7A - (rune - 0x61)); // a (97) -> z (122)
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

// Atbash ist selbstinvers: Entschlüsseln ist nochmal Verschlüsseln.
Result<ToolOutput> encodeAtbash(AtbashModel model) =>
    Ok(TextOutput(mirrorAlphabet(model.input)));

Result<ToolOutput> decodeAtbash(AtbashModel model) =>
    Ok(TextOutput(mirrorAlphabet(model.input)));
```

Das Ergebnis ist ein `Result<ToolOutput>`: entweder `Ok(...)` mit einer Ausgabe (`TextOutput` oder `NumberOutput`)
oder `Err(AppException(...))`. Die Logik **wirft keine** Ausnahme für erwartete Fehler und gibt keinen leeren
Text zurück, um einen Fehler zu verstecken ([ERR-002, ERR-004](../../spec/06-fehler.md)). Atbash kann nicht
scheitern, deshalb gibt es hier nur `Ok`. Ein Beispiel mit `Err` zeigt Abschnitt 13.

Importe in Tool-Ordnern sind **relative Pfade**. `../../../src/output.dart` führt von
`lib/tools/crypto/atbash/` nach `lib/src/output.dart`. `TextOutput` steht in `output.dart`, `Ok` und `Err` in
`result.dart`, `RunContext` in `run_contract.dart`.

## 6. Das Tool: `run.dart`

`run.dart` verbindet Definition, Modell und Logik. Es ist die Datei, die der Generator sucht.

```dart
// packages/gcw_core/lib/tools/crypto/atbash/run.dart
library;

import '../../../src/fields.dart';
import '../../../src/output.dart';
import '../../../src/result.dart';
import '../../../src/run_contract.dart';
import '../../../src/tool.dart';
import 'codec.dart';
import 'definition.dart';
import 'model.dart';

final class AtbashTool extends CodecTool<AtbashModel> {
  const AtbashTool();

  @override
  ToolDefinition get definition => atbashDefinition;

  /// Geprüfte Werte werden zum Modell. `values.text('input')` ist sicher ein String.
  @override
  AtbashModel create(FieldValues values) => AtbashModel(values.text('input'));

  @override
  Result<ToolOutput> encode(AtbashModel model, RunContext ctx) => encodeAtbash(model);

  @override
  Result<ToolOutput> decode(AtbashModel model, RunContext ctx) => decodeAtbash(model);
}

/// Die Naht zum Generator: genau diese Top-Level-Funktion sucht er (TOOL-038).
ToolEntry createEntry() => const ToolEntry(AtbashTool());
```

Was hier **nicht** steht, ist Absicht:

| Fehlt in `run.dart` | Warum | Wer macht es |
|---|---|---|
| Prüfung, ob `input` ein Text ist | Der Kern prüft jeden Wert gegen die Feldart ([TOOL-039](../../spec/02-tool.md)) | `validateValues` |
| Auswahl zwischen encode und decode | Der Schlüssel `mode` entscheidet ([TOOL-006](../../spec/02-tool.md)) | `ToolEntry.runValues` |
| Widgets | Das Tool beschreibt nur Daten | die App (`field_renderer.dart`) |
| Eintrag in einer Liste | Der Generator findet die Datei | `tool/gen.dart` |

`create` heißt nur: Aus den geprüften Rohwerten (`FieldValues`) baust du das Modell. Der Getter `text('input')`
casts ohne erneute Prüfung, weil der Kern den Typ vorher sichergestellt hat. Schreibst du einen falschen
Feldnamen, wirft der Getter, und schon der erste Test zeigt es.

## 7. Texte: `l10n/en.arb` und die Übersetzung

Englisch ist die Quelle und liegt im Tool-Ordner ([TOOL-016, L10N-001](../../spec/07-i18n.md)).

```json
{
  "tool.atbash": "Atbash",
  "atbash.input": "Text",
  "atbash.keywords": "atbash spiegel mirror hebrew"
}
```

Datei: `packages/gcw_core/lib/tools/crypto/atbash/l10n/en.arb`. Jeder Schlüssel, den die Definition nennt, braucht
hier einen Text. Der Test `registry_coverage_test.dart` schlägt sonst an.

Die **deutsche Übersetzung** liegt, wie alle Übersetzungen, in einer zentralen Datei je Sprache, weil sie aus
dem Übersetzungsdienst (Crowdin) kommt. Du hängst die drei Zeilen an das Ende von
`packages/gcw_core/lib/l10n/app_de.arb` an (vor der schließenden Klammer, nach einem Komma an der alten letzten Zeile):

```json
  "alphabet.de": "Deutsch (A–Z, Ä, Ö, Ü, ß)",
  "tool.atbash": "Atbash",
  "atbash.input": "Text",
  "atbash.keywords": "atbash spiegel hebräisch"
}
```

Die Übersetzung ist **freiwillig**. Fehlt ein Schlüssel in `app_de.arb`, zeigt die App für ihn den englischen
Text (Rückfall je Schlüssel). Umgekehrt ist ein Schlüssel in `app_de.arb`, den es auf Englisch nicht gibt,
ein Generatorfehler (`unbekannter Schlüssel in …`). Mehr dazu in [Kapitel 50](50-i18n.md).

## 8. Generator laufen lassen

Jetzt kennt noch niemand das neue Tool. Der Generator liest alle Tool-Ordner und schreibt die Registrierung neu.

```powershell
cd refactoring\arc\prototype\packages\gcw_core
dart run tool/gen.dart
```

Erwartete Ausgabe (die Zahl der Texte hängt vom Stand der Dateien ab):

```text
generiert: 12 Tools, <n> Texte in 2 Sprachen, Erweiterungen coordinate_formats=1, unit_categories=1, constants=1, alphabets=1
```

Aus **11 Tools werden 12**. Der Generator hat dabei drei Dinge neu geschrieben, ohne dass du eine Liste angefasst hast:

```mermaid
%% caption: Der Generator macht aus dem neuen Ordner die Einträge in tool_summaries, tool_entries und texts
flowchart TB
  folder["tools/crypto/atbash/"] --> gen["dart run tool/gen.dart"]
  arb["l10n/en.arb und app_de.arb"] --> gen
  gen --> sum["tool_summaries.g.dart toolDefinitions und loadTool"]
  gen --> ent["tool_entries.g.dart toolEntries für Server und Tests"]
  gen --> txt["texts.g.dart und texts_de.g.dart"]
  sum --> app["App: Liste, Suche, Laden beim Öffnen"]
  ent --> srv["Server und Tests"]
  txt --> app
```

| Generierte Datei | Was jetzt zusätzlich drinsteht |
|---|---|
| `lib/tool_summaries.g.dart` | `atbashDefinition` in `toolDefinitions`; ein `deferred`-Import und ein `case 'atbash'` in `loadTool` |
| `lib/tool_entries.g.dart` | `createEntry()` des Atbash-Tools in `toolEntries` |
| `lib/texts_en.g.dart`, `lib/texts_de.g.dart` | die zwei neuen Schlüssel |

Diese Dateien heißen `*.g.dart` und werden **nicht eingecheckt** ([ADR-0040](../../adr/ADR-0040-generierte-dateien.md),
[TOOL-010](../../spec/02-tool.md)). Du bearbeitest sie nie von Hand. Wenn du sie vergisst zu erzeugen, kennt die App
dein Tool nicht und ein Test sagt dir: „Generator ausführen: dart run tool/gen.dart“. Mit `--check` prüfst du nur, ob die
Dateien aktuell sind, ohne zu schreiben:

```powershell
dart run tool/gen.dart --check
```

Einen Gesamtüberblick zum Ablauf gibt [Kapitel 15](15-generator.md).

## 9. Logiktest mit `runOk` und `runErr`

Die Logiktests liegen in `packages/gcw_core/test/` und laufen mit `package:test`, **ohne Flutter**. Du rufst das
Tool wie App und Server über `ToolEntry.runValues` auf. Dafür gibt es die Hilfen `runOk` und `runErr` in
[`test/support/run_tool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/test/support/run_tool.dart): Sie suchen das Tool in
`toolEntries`, führen es mit Rohwerten aus und liefern die Ausgabe bzw. den Fehler. Dadurch testest du die
Feldprüfung gleich mit ([TEST-006](../../spec/08-tests.md)).

```dart
// packages/gcw_core/test/atbash_test.dart
import 'package:gcw_core/gcw_core.dart';
import 'package:test/test.dart';

import 'support/run_tool.dart';

/// Falltabelle als Records (TEST-026): Tippfehler im Namen fallen beim Übersetzen auf.
typedef AtbashCase = ({String name, String input, String mode, String expected});

void main() {
  final cases = <AtbashCase>[
    (name: 'encode: Hello -> Svool', input: 'Hello', mode: 'encode', expected: 'Svool'),
    (name: 'decode: Svool -> Hello', input: 'Svool', mode: 'decode', expected: 'Hello'),
    (name: 'Sonderzeichen bleiben', input: 'a-b!', mode: 'encode', expected: 'z-y!'),
  ];

  // Jeder Fall ist ein eigener Test (TEST-027), der Name nennt die Erwartung (TEST-028).
  for (final c in cases) {
    test(c.name, () async {
      final output = await runOk('atbash', {'input': c.input, 'mode': c.mode});
      expect((output as TextOutput).value, c.expected);
    });
  }

  test('ohne mode gilt sichtbar encode', () async {
    final output = await runOk('atbash', {'input': 'Hello'});
    expect((output as TextOutput).value, 'Svool');
  });

  test('ohne input -> error_field_missing am Feld input', () async {
    final error = await runErr('atbash', {});
    expect(error.code, 'error_field_missing');
    expect(error.fields['field'], 'input');
  });

  test('Zahl statt Text -> error_field_type', () async {
    final error = await runErr('atbash', {'input': 5});
    expect(error.code, 'error_field_type');
  });
}
```

Drei Hinweise für Einsteiger:

1. `runErr` prüft den **Fehlercode** (`error.code`), nie einen Fehlertext ([TEST-007](../../spec/08-tests.md)).
   Texte werden übersetzt und ändern sich, Codes bleiben stabil.
2. `typedef AtbashCase = (...)` gibt einem **Record** einen Namen. Ein Record bündelt Werte ohne eigene Klasse.
   Gegenüber `Map<String, Object?>` merkt der Compiler Tippfehler.
3. Die Tests für die Feldprüfung (`error_field_missing`, `error_field_type`) brauchst du für jedes Tool nur
   einmal exemplarisch. Die Prüfung selbst ist in `fields_test.dart` ausführlich getestet.

Ausführen (im Ordner `refactoring/arc/prototype`):

```powershell
dart test packages/gcw_core/test/atbash_test.dart
dart test packages/gcw_core
```

Der erste Befehl läuft nur deine Datei, der zweite alle Kerntests (78 Stück im Prototyp, plus deine). Dabei laufen
auch `registry_coverage_test.dart` und `architecture_test.dart`: Sie prüfen, dass der Generator gelaufen ist, jeder
Textschlüssel einen Text hat und dein Ordner kein anderes Tool importiert.

## 10. UI-Test mit `pumpTool`

Der **generische** UI-Test in `field_renderer_test.dart` öffnet bereits jedes Tool aus `toolEntries` und prüft,
dass jedes Feld sein Widget hat ([TEST-006](../../spec/08-tests.md)). Dein neues Tool ist damit ohne eine Zeile
Testcode abgedeckt. Einen **fachlichen** UI-Test schreibst du, wenn du das Zusammenspiel prüfen willst:

```dart
// packages/gcw_app/test/atbash_ui_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'support/pump.dart';

void main() {
  testWidgets('Atbash: Hello -> Svool', (tester) async {
    await pumpTool(tester, 'atbash');
    await enter(tester, 'input', 'Hello');
    await run(tester);
    expect(find.text('Svool'), findsOneWidget);
  });

  testWidgets('Atbash: Decode über den Umschalter', (tester) async {
    await pumpTool(tester, 'atbash');
    await tester.tap(find.text('Decode'));
    await tester.pumpAndSettle();
    await enter(tester, 'input', 'Svool');
    await run(tester);
    expect(find.text('Hello'), findsOneWidget);
  });
}
```

Die drei Hilfen kommen aus [`test/support/pump.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/test/support/pump.dart):

| Hilfe | Was sie tut |
|---|---|
| `pumpTool(tester, 'atbash', values: {...})` | zeigt genau eine Tool-Seite ohne Rahmen, mit Speicher im Arbeitsspeicher, auf Englisch |
| `enter(tester, 'input', 'Hello')` | schreibt Text in das Feld mit dem Schlüssel `field:input` |
| `run(tester)` | tippt „Run“ und wartet, bis alles fertig ist |

Eigene `MaterialApp`-Aufbauten in Tool-Tests sind nicht erlaubt ([TEST-005](../../spec/08-tests.md)): Sie
würden die Tests von der echten App trennen. Ausführen (Ordner `refactoring/arc/prototype/packages/gcw_app`):

```powershell
flutter test test/atbash_ui_test.dart
flutter test
```

So sieht die Tool-Seite eines Codec-Tools aus (hier ROT-13; Atbash sieht genauso aus, nur der Titel ist anders):

!shot[proto](proto-rot13-result "ROT-13 als Beispiel für ein Codec-Tool: Umschalter Encode und Decode, Textfeld, Ergebnis")

## 11. Server: dieselbe Logik per REST

Der Server hat keine Zeile, die Atbash kennt. Er liest `toolEntries` und baut daraus Endpunkte und das
OpenAPI-Dokument ([TOOL-007](../../spec/02-tool.md), [Kapitel 65](65-server.md)). Du musst ihn nur neu starten, weil die
Tool-Liste beim Start gelesen wird. Im Ordner `refactoring/arc/prototype`:

```powershell
dart run packages/gcw_server/bin/server.dart
```

In einem **zweiten** PowerShell-Fenster rufst du das Tool auf (Port 8080):

```powershell
Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8080/tools/atbash `
  -ContentType 'application/json' -Body '{"input":"Hello","mode":"encode"}'
```

Antwort (als JSON `{"type":"text","value":"Svool"}`):

```text
type value
---- -----
text Svool
```

Dasselbe mit `curl.exe`. Das `.exe` ist nötig, weil `curl` in Windows PowerShell 5.1 ein Alias für
`Invoke-WebRequest` ist. Das JSON steht in einfachen Anführungszeichen und geht über die Pipe (`|`) an
`curl.exe`, das es mit `--data-binary "@-"` von der Standardeingabe liest. So musst du in PowerShell keine
doppelten Anführungszeichen maskieren:

```powershell
'{"input":"Svool","mode":"decode"}' | curl.exe -s -X POST http://127.0.0.1:8080/tools/atbash -H "Content-Type: application/json" --data-binary "@-"
```

Antwort: `{"type":"text","value":"Hello"}`. Ein **Fehler** zeigt sich mit `-i` (Kopfzeilen ausgeben). Hier fehlt das
Pflichtfeld `input`. Für Fehlerfälle ist `curl.exe` die bessere Wahl: `Invoke-RestMethod` wirft bei einem
HTTP-Status ab 400 eine PowerShell-Ausnahme, und den JSON-Text des Fehlers siehst du in Windows PowerShell 5.1
nur mit Umwegen.

```powershell
curl.exe -s -i -X POST http://127.0.0.1:8080/tools/atbash -H "Content-Type: application/json" -d "{}"
```

```text
HTTP/1.1 422 Unprocessable Entity
content-type: application/problem+json; charset=utf-8

{"type":"about:blank","title":"error_field_missing","code":"error_field_missing","kind":"input","fields":{"field":"input"}}
```

Die Fehlerart `input` wird zu HTTP 422, ein Dateifehler (`io`) zu 502, ein Limit zu 504 (Datei
[`json.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_server/lib/src/json.dart), [BUILD-010](../../spec/09-build-server.md)).

Das OpenAPI-Dokument kennt `atbash` jetzt auch. Das Eingabeschema zeigt `input` als Pflichtfeld und `mode` als
Enum mit `encode` und `decode`:

```powershell
(Invoke-RestMethod http://127.0.0.1:8080/openapi.json).paths.'/tools/atbash'.post.requestBody.content.'application/json'.schema | ConvertTo-Json -Depth 10
```

Beende den Server mit Strg+C. Der Ablauf eines Aufrufs im Kern:

```mermaid
%% caption: Ein REST-Aufruf an das Atbash-Tool: Server, Prüfung im Kern, Tool, JSON
sequenceDiagram
  participant C as Client
  participant S as Server
  participant E as ToolEntry
  participant V as validateValues
  participant T as AtbashTool
  C->>S: POST /tools/atbash mit input und mode decode
  S->>E: runValues(values, ctx)
  E->>V: Felder und Schlüssel prüfen
  V-->>E: FieldValues oder genau ein Fehler
  E->>T: create(values), dann decode(model)
  T-->>E: Ok(TextOutput) oder Err
  E-->>S: RunDone oder RunError
  S-->>C: 200 mit Text oder 422 problem+json
```

## 12. Liste der angefassten Dateien

Das ist der Sollwert aus Szenario 1 („neues einfaches Tool mit Encode/Decode“): **nur der eigene Tool-Ordner**,
dazu die Übersetzung und die Tests.

| Datei | Neu oder geändert | Wer pflegt sie |
|---|---|---|
| `packages/gcw_core/lib/tools/crypto/atbash/definition.dart` | neu | du |
| `packages/gcw_core/lib/tools/crypto/atbash/model.dart` | neu | du |
| `packages/gcw_core/lib/tools/crypto/atbash/codec.dart` | neu | du |
| `packages/gcw_core/lib/tools/crypto/atbash/run.dart` | neu | du |
| `packages/gcw_core/lib/tools/crypto/atbash/l10n/en.arb` | neu | du |
| `packages/gcw_core/lib/l10n/app_de.arb` | drei Zeilen angehängt | Übersetzung (Crowdin) |
| `packages/gcw_core/test/atbash_test.dart` | neu | du |
| `packages/gcw_app/test/atbash_ui_test.dart` | neu | du |
| `packages/gcw_core/lib/*.g.dart` | neu erzeugt, nicht eingecheckt | Generator |

**Nicht** angefasst: `gcw_core.dart`, `pubspec.yaml`, eine Registry, die Startseite, Suchdateien, der Server, die
App-Pakete (außer dem Test). Das ist die Prüfung „keine Produktionsänderung außerhalb des Tool-Ordners“
([CHK-028](../../spec/12-checklisten.md)).

## 13. Variante A: Rechentool mit Fehlerpfad (Division)

Ein `CalcTool` rechnet einmal und liefert ein `Result`. Interessant wird es, wenn die Eingabe zwar den richtigen
Typ hat, aber fachlich nicht geht: Division durch 0. Der Prototyp-Code liegt in
[`tools/math/divide/`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/math/divide/run.dart).

```dart
// tools/math/divide/definition.dart (Ausschnitt)
const divideDefinition = ToolDefinition(
  id: 'divide',
  titleKey: 'tool.divide',
  category: 'math',
  body: FormBody([
    FieldSpec('numerator', 'divide.numerator', DecimalFieldKind()),
    FieldSpec('denominator', 'divide.denominator', DecimalFieldKind()),
  ]),
  keywords: ['divide.keywords'],
  groups: ['group.calculators'],
  order: 10,
);
```

`DecimalFieldKind` nimmt `int` und `double` an und gibt dem Tool immer `double`. Es gibt kein `codec: true`, also
erbt das Tool von `CalcTool`:

```dart
// tools/math/divide/run.dart (Ausschnitt)
final class DivideTool extends CalcTool<DivideModel> {
  const DivideTool();

  @override
  ToolDefinition get definition => divideDefinition;

  @override
  DivideModel create(FieldValues values) =>
      DivideModel(values.decimal('numerator'), values.decimal('denominator'));

  @override
  Result<ToolOutput> run(DivideModel model, RunContext ctx) {
    if (model.denominator == 0) {
      return const Err(
        AppException('error_divide_by_zero', fields: {'field': 'denominator'}),
      );
    }
    return Ok(NumberOutput(model.numerator / model.denominator));
  }
}

ToolEntry createEntry() => const ToolEntry(DivideTool());
```

Der Fehlerpfad besteht aus drei Entscheidungen, die du bei jedem Tool triffst:

| Entscheidung | Im Beispiel | Warum |
|---|---|---|
| Fehlercode | `'error_divide_by_zero'` (Textschlüssel in `en.arb`) | die UI übersetzt ihn, der Server nennt ihn als `code` |
| Fehlerart | Standard `ErrorKind.input` | wird zu HTTP 422; Dateifehler wären `io` (502), Limits `limit` (504) |
| Betroffenes Feld | `fields: {'field': 'denominator'}` | die App markiert dieses Feld rot ([UI-025](../../spec/05-ui.md)) |

Der Text zum Code steht in `l10n/en.arb`: `"error_divide_by_zero": "Division by zero is not allowed."` (und
deutsch in `app_de.arb`). Denselben Fehler zeigt die UI zweimal: am Feld und im Ergebnisbereich. Die UI
**entscheidet** über die Darstellung, die Logik liefert nur den typisierten Fehler ([ERR-006](../../spec/06-fehler.md),
[Kapitel 40](40-fehler.md)).

!shots[proto](proto-divide-error "Fehler am Feld Denominator und im Ergebnisbereich"; proto-divide-error-de "Derselbe Fehler auf Deutsch")

**Richtig und falsch** (typischer Einsteigerfehler: den Fehler verstecken):

```dart
// FALSCH: stiller Default, der Nutzer sieht ein Ergebnis, das nicht stimmt (ERR-004)
if (model.denominator == 0) return Ok(NumberOutput(0));

// FALSCH: wirft für einen erwarteten Fehler (ERR-002)
if (model.denominator == 0) throw ArgumentError('denominator is 0');

// RICHTIG: typisierter Fehler als Wert
if (model.denominator == 0) {
  return const Err(AppException('error_divide_by_zero', fields: {'field': 'denominator'}));
}
```

Der Logiktest prüft Code, Feld und Art:

```dart
// packages/gcw_core/test/divide_test.dart
import 'package:gcw_core/gcw_core.dart';
import 'package:test/test.dart';

import 'support/run_tool.dart';

void main() {
  test('6 / 3 -> 2', () async {
    final output = await runOk('divide', {'numerator': 6, 'denominator': 3});
    expect((output as NumberOutput).value, 2);
  });

  test('1 / 0 -> error_divide_by_zero am Feld denominator', () async {
    final error = await runErr('divide', {'numerator': 1, 'denominator': 0});
    expect(error.code, 'error_divide_by_zero');
    expect(error.kind, ErrorKind.input);
    expect(error.fields['field'], 'denominator');
  });
}
```

Der UI-Test steht schon in `field_renderer_test.dart` („Division: Fehler markiert das Feld“): Er trägt 1 und 0 ein,
drückt „Run“ und erwartet den Text zweimal (`findsNWidgets(2)`). Per REST antwortet der Server auf
`{"numerator":1,"denominator":0}` mit **422** und `"code":"error_divide_by_zero"`, `"fields":{"field":"denominator"}`:

```powershell
'{"numerator":1,"denominator":0}' | curl.exe -s -i -X POST http://127.0.0.1:8080/tools/divide -H "Content-Type: application/json" --data-binary "@-"
```

Die Fehlerart `input` ist der Standard von `AppException`. Du schreibst sie nur dann aus, wenn sie abweicht,
wie `ErrorKind.io` beim Asset-Fehler in Variante C.

## 14. Variante B: langsames Tool mit Fortschritt (`slow_counter`)

> **Änderung (Review R6):** Es gibt kein `JobTool` mehr. Der Zähler ist ein normales `CalcTool`; die Oberfläche merkt zur Laufzeit, dass er lange braucht ([Kapitel 45](45-jobs.md)). Der Unterschied zu Atbash steckt in zwei Stellen:

```dart
// tools/jobs/slow_counter/definition.dart (Ausschnitt)
const slowCounterDefinition = ToolDefinition(
  id: 'slow_counter',
  titleKey: 'tool.slow_counter',
  category: 'jobs',
  runMode: RunMode.manual, // optional: „bekannt langsam“, gleich ein Berechnen-Knopf
  body: FormBody([
    FieldSpec('limit', 'slow_counter.limit', IntegerFieldKind(min: 1)),
  ]),
  keywords: ['slow_counter.keywords'],
);
```

```dart
// tools/jobs/slow_counter/run.dart (Ausschnitt)
final class SlowCounterTool extends CalcTool<SlowCounterModel> {
  const SlowCounterTool();

  @override
  ToolDefinition get definition => slowCounterDefinition;

  @override
  SlowCounterModel create(FieldValues values) =>
      SlowCounterModel(values.integer('limit'));

  @override
  Future<Result<ToolOutput>> run(SlowCounterModel model, RunContext ctx) async {
    final total = model.limit;
    for (var i = 0; i < total; i++) {
      if (i % 1000 == 0) {
        ctx.progress(i, total); // Fortschritt melden
        await ctx.checkpoint(); // Luft holen, Abbruch prüfen
      }
      // ... Rechenarbeit ...
    }
    return Ok(NumberOutput(total));
  }
}
```

Was ist neu?

- `run` ist `async`: Das Tool darf warten, ohne zu blockieren. Die Signatur bleibt `FutureOr<Result<ToolOutput>>`, wie bei jedem `CalcTool`.
- `await ctx.checkpoint()` gibt dem Event-Loop alle ca. 8 ms Luft (im Browser zeichnet dann die Seite) und wirft nach einem Abbruch `RunCancelled`. Ohne diesen Aufruf friert die Oberfläche ein, weil Web nur einen Thread hat.
- **Abbruch braucht keinen weiteren Code.** `checkpoint()` beendet den Lauf, und der Rahmen macht daraus `cancelled`, nie einen Fehler.
- `ctx.progress(done, total)` meldet Fortschritt; ein Teilergebnis ginge mit `ctx.partial(output)`.
- `IntegerFieldKind(min: 1)`: 0 oder negative Werte lehnt der Kern vor dem Start ab (`error_field_range`).

!shot[proto](proto-job-progress "Langsamer Zähler: Fortschrittsbalken und Knopf Cancel")

Logiktest ohne echtes Warten ([TEST-021](../../spec/08-tests.md)): Die Hilfsfunktionen `runOk` und `runErr` stehen in
`support/run_tool.dart` und rufen `ToolEntry.runValues` auf:

```dart
// packages/gcw_core/test/slow_counter_test.dart (Beispiel)
import 'package:gcw_core/gcw_core.dart';
import 'package:test/test.dart';

import 'support/run_tool.dart';

void main() {
  test('limit 3000 -> Ergebnis 3000', () async {
    final output = await runOk('slow_counter', {'limit': 3000});
    expect(output, isA<NumberOutput>());
  });

  test('limit 0 -> error_field_range', () async {
    final error = await runErr('slow_counter', {'limit': 0});
    expect(error.code, 'error_field_range');
  });
}
```

Ein UI-Test mit dem `FakeRunController` prüft Fortschrittsbalken und „Abbrechen“ ([TEST-032](../../spec/08-tests.md), `run_area_test.dart`). Im **Server** brauchst du nichts Besonderes: Dauert der Lauf länger als `GCW_RUN_SYNC_MS` (500 ms), antwortet derselbe Endpunkt mit `202` ([Kapitel 65](65-server.md)):

```powershell
# Dauert der Lauf länger als 500 ms: Antwort 202 mit id und statusUrl
'{"limit":100000000}' | curl.exe -s -i -X POST http://127.0.0.1:8080/tools/slow_counter -H "Content-Type: application/json" --data-binary "@-"
# Status abfragen, bei Bedarf abbrechen
curl.exe -s http://127.0.0.1:8080/jobs/<id-aus-der-antwort>
curl.exe -s -X DELETE http://127.0.0.1:8080/jobs/<id-aus-der-antwort>
```

## 15. Variante C: Tool mit Asset (`flag_lookup`)

Wenn ein Tool Daten aus einer Datei braucht (Symboltabellen, große Listen), liest es sie **nicht** selbst. Es
bekommt eine Quelle über `RunContext.assets`, einen Port namens `AssetSource`. Der Kern kennt nur diese
Schnittstelle: In der App liefert sie das Asset-Bundle von Flutter, im Server das Dateisystem, im Test eine Map
(Anforderung [T6](../../anforderungen.md), [ARC-025](../../spec/01-architektur.md)). Die Details stehen in
[Kapitel 22](22-symboltabellen.md). Hier nur das, was sich gegenüber Atbash ändert:

```dart
// tools/symbols/flag_lookup/run.dart (Ausschnitt)
const _assetError = AppException('error_symbol_asset', kind: ErrorKind.io);

@override
Future<Result<ToolOutput>> run(FlagLookupModel model, RunContext ctx) async {
  final source = ctx.assets;
  if (source == null) return const Err(_assetError);
  final String raw;
  try {
    raw = await source.loadString(flagTablePath);
  } on Object {
    return const Err(_assetError); // Datei fehlt oder nicht lesbar: Art io
  }
  // ... JSON lesen, Eintrag suchen ...
  return const Err(
    AppException('error_symbol_not_found', fields: {'field': 'code'}), // Art input
  );
}
```

Das Tool unterscheidet zwei Fehlerarten: Fehlt die Tabelle, ist das ein **Dateifehler** (`ErrorKind.io`, HTTP 502),
fehlt nur der Code in der Tabelle, ist es ein **Eingabefehler** (HTTP 422). Der Logiktest braucht keine echte
Datei, sondern eine `InMemoryAssetSource`:

```dart
// packages/gcw_core/test/flag_asset_test.dart (Ausschnitt)
const ctx = RunContext(
  assets: InMemoryAssetSource({
    flagTablePath: '[{"code":"DE","name":"Germany"}]',
  }),
);

test('unbekannter Code -> typisierter Fehler', () async {
  final events = await createEntry().runValues({'code': 'XX'}, ctx).toList();
  expect(events.single, isA<RunError>());
});
```

Im UI-Test über `pumpTool` gibt es **standardmäßig keine** Daten: `inMemoryServices()` verwendet eine leere
`InMemoryAssetSource`. Das nutzt der vorhandene Test „Flaggen: Asset fehlt → IO-Fehler sichtbar“ und prüft den Text
„The symbol table could not be loaded.“. Für den Erfolgsfall gibst du dem Test eine gefüllte Quelle mit
(`pumpTool` nimmt dafür den Parameter `services`):

```dart
// packages/gcw_app/test/flag_lookup_ui_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:gcw_core/gcw_core.dart';

import 'support/pump.dart';
import 'support/test_services.dart';

void main() {
  testWidgets('Flaggen: Treffer aus der Tabelle', (tester) async {
    await pumpTool(
      tester,
      'flag_lookup',
      services: inMemoryServices(
        assets: const InMemoryAssetSource({
          flagTablePath: '[{"code":"DE","name":"Germany"}]',
        }),
      ),
    );
    await enter(tester, 'code', 'de'); // Kleinbuchstaben: das Tool macht GROSS
    await run(tester);
    expect(find.textContaining('Germany'), findsOneWidget);
  });
}
```

> **Änderung (Review R6):** `flag_lookup` ist inzwischen `server: omitted` (Symboltabellen sind nicht Teil der API, [BODY-011](../../spec/20-ausgabe-body.md)); `POST /tools/flag_lookup` antwortet **`404`**. Die folgenden Aufrufe zeigen das frühere Verhalten und gelten nur noch für ein `exposed`-Tool mit Assets.

Per REST bekommt das Tool die echte Datei über `FileAssetSource`. Der Server liest den Ordner aus der
Umgebungsvariable `GCW_ASSET_ROOT` (Standard `packages/gcw_core`, relativ zum Startordner). Ein Treffer, ein
unbekannter Code und eine fehlende Tabelle liefern drei verschiedene Antworten:

```powershell
# Treffer: 200
'{"code":"DE"}' | curl.exe -s -X POST http://127.0.0.1:8080/tools/flag_lookup -H "Content-Type: application/json" --data-binary "@-"

# Code nicht in der Tabelle: 422 mit code error_symbol_not_found
'{"code":"XX"}' | curl.exe -s -i -X POST http://127.0.0.1:8080/tools/flag_lookup -H "Content-Type: application/json" --data-binary "@-"

# Server mit falschem Asset-Ordner starten (Strg+C beendet den ersten Server): 502 mit code error_symbol_asset
$env:GCW_ASSET_ROOT = 'C:\gibt-es-nicht'
dart run packages/gcw_server/bin/server.dart
```

Warum drei Antworten statt einer? Ein Nutzer, der einen Code falsch tippt, kann etwas ändern (HTTP 422). Ein
fehlender Ordner ist ein Betriebsfehler des Servers, den der Nutzer nicht beheben kann (HTTP 502). Die Logik
trennt beides, und die UI oder der Server entscheiden daraus, wie sie es zeigen. Ausführlich in
[Kapitel 22](22-symboltabellen.md).

### Angefasste Dateien der drei Varianten

Die drei Tools gibt es im Prototyp schon. Die Tabelle nennt, welche Dateien du für ein **vergleichbares neues**
Tool anlegen würdest. Die Tests heißen hier so, wie du sie nennen würdest (die vorhandenen Tests des Prototyps
stecken teils in gemeinsamen Dateien wie `family_coords_test.dart`).

| Variante | Neue Dateien | Geänderte Dateien |
|---|---|---|
| A · Rechentool (`divide`) | `tools/math/divide/{definition,model,run}.dart`, `l10n/en.arb`, `test/divide_test.dart` | `lib/l10n/app_de.arb` (Übersetzung, freiwillig) |
| B · langsam mit Fortschritt (`slow_counter`) | `tools/jobs/slow_counter/{definition,model,run}.dart`, `l10n/en.arb`, `test/slow_counter_test.dart` | `lib/l10n/app_de.arb` (freiwillig) |
| C · Asset (`flag_lookup`) | `tools/symbols/flag_lookup/{definition,model,run}.dart`, `l10n/en.arb`, `test/flag_asset_test.dart`, `assets/flags.json` | `lib/l10n/app_de.arb` (freiwillig); keine (der Generator ergänzt den Asset-Block in `packages/gcw_core/pubspec.yaml`, siehe [Kapitel 15](15-generator.md)) |

Bei Variante C liegt die Datei im Tool-Ordner (`assets/flags.json`). Der Generator trägt den Ordner ein, zentrale Dateien
bleiben unberührt (Szenario 2, [Kapitel 22](22-symboltabellen.md)).

## 16. Checkliste „Neues Tool“

Die Checkliste steht verbindlich in [`spec/12-checklisten.md`](../../spec/12-checklisten.md). So hast du sie im
Atbash-Beispiel abgearbeitet:

| ID | Schritt | Im Beispiel |
|---|---|---|
| [CHK-001](../../spec/12-checklisten.md) | Ordner `tools/<kategorie>/<tool_id>/` anlegen | Abschnitt 2 |
| [CHK-002](../../spec/12-checklisten.md) | Logik als reines Dart mit Unit-Tests | `codec.dart`, Abschnitt 9 |
| [CHK-003](../../spec/12-checklisten.md) | `model.dart` mit stabilen Feld-IDs, `FormBody` | Abschnitt 3 und 4 |
| [CHK-004](../../spec/12-checklisten.md) | `definition.dart` mit Kategorie, Gruppen, `order`, `keywords`, `codec` | Abschnitt 4 |
| [CHK-005](../../spec/12-checklisten.md) | `l10n/en.arb` mit allen Schlüsseln | Abschnitt 7 |
| [CHK-006](../../spec/12-checklisten.md) | Assets nur im Tool-Ordner | kein Asset nötig, siehe Abschnitt 15 |
| [CHK-007](../../spec/12-checklisten.md) | `dart run tool/gen.dart`, nicht einchecken | Abschnitt 8 |
| [CHK-008](../../spec/12-checklisten.md) | GUI-Test mit `pumpTool` | Abschnitt 10 |
| [CHK-009](../../spec/12-checklisten.md) | keine Handarbeit an Registry, Startseite, Suche, `pubspec` | Abschnitt 12 |
| [CHK-024](../../spec/12-checklisten.md) | `dart format`, `flutter analyze`, `flutter test` grün | siehe unten |
| [CHK-025](../../spec/12-checklisten.md) | Tool öffnet aus Liste, Suche und Link; Eingaben bleiben nach Neustart | in der App ausprobieren |
| [CHK-026](../../spec/12-checklisten.md) | Server-Schema vorhanden oder Tool ist `omitted` | Abschnitt 11 |
| [CHK-028](../../spec/12-checklisten.md) | keine Produktionsänderung außerhalb des Tool-Ordners | Abschnitt 12 |

> Die Checkliste nennt unter CHK-003 noch eine Datei `form.dart` und unter CHK-005 Schlüssel der Form
> `tool<Id>…`. Der Prototyp legt den `FormBody` direkt in `definition.dart` ab und nutzt die Schlüssel nach
> [TOOL-016](../../spec/02-tool.md) (`tool.<id>`, `<id>.<feld>`). Bei Widerspruch gilt die Spezifikation.

Abschlussprüfung (im Ordner `refactoring/arc/prototype`):

```powershell
dart format packages/gcw_core/lib/tools/crypto/atbash packages/gcw_core/test packages/gcw_app/test
flutter analyze
dart test packages/gcw_core
cd packages\gcw_app
flutter test
```

## 17. Typische Fehler und Meldungen

Die Meldungen des **Generators** (`dart run tool/gen.dart`) sind im Quelltext
[`tool/gen.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/tool/gen.dart) festgelegt und hier wörtlich genannt.
Analyzer-Meldungen sind **sinngemäß** wiedergegeben.

| Meldung | Ursache | Behebung |
|---|---|---|
| `keine Tools gefunden` | du führst den Generator im falschen Ordner aus | in `packages/gcw_core` wechseln |
| `<pfad>/run.dart: Top-Level-Funktion createEntry() fehlt (TOOL-038)` | `run.dart` hat kein `ToolEntry createEntry()` oder einen anderen Namen/Rückgabetyp | Funktion wie in Abschnitt 6 ergänzen |
| `doppelte Tool-ID atbash` | zwei Ordner mit derselben `id` | eine ID ändern ([TOOL-003](../../spec/02-tool.md)) |
| `keine ToolDefinition in <pfad>/definition.dart` | die Konstante heißt anders oder ist keine `ToolDefinition` | `const xDefinition = ToolDefinition(` bzw. `final` schreiben |
| `keine id in <pfad>/definition.dart` | `id:` fehlt oder steht nicht in einfachen Anführungszeichen | `id: 'atbash'` |
| `Schlüssel doppelt mit anderem Text: <schlüssel> (<datei>)` | derselbe Textschlüssel hat in zwei Tool-Ordnern unterschiedliche Texte ([L10N-004](../../spec/07-i18n.md)) | Schlüssel eindeutig machen |
| `unbekannter Schlüssel in lib/l10n/app_de.arb: <schlüssel>` | Übersetzung ohne englische Quelle (Tippfehler) | Schlüssel in `en.arb` anlegen oder korrigieren |
| `Nicht-String in <pfad>: <schlüssel>` | ein ARB-Wert ist kein Text | Wert als JSON-String schreiben |
| `check-fehler: lib/… ist veraltet` | `--check` findet veraltete generierte Dateien | Generator ohne `--check` ausführen |

Fehler in **Tests und Analyse**:

| Symptom | Ursache | Behebung |
|---|---|---|
| `Bad state: No element` in `runOk` | Generator nicht gelaufen, Tool fehlt in `toolEntries` | `dart run tool/gen.dart` |
| Test `registry_coverage_test.dart`: Reason „Generator ausführen“ | Tool-Ordner und `toolEntries` stimmen nicht überein | Generator ausführen |
| `error_field_unknown` im Test | du sendest einen Schlüssel, den das Tool nicht kennt (Feld-ID falsch geschrieben) | Feld-ID gegen `definition.dart` prüfen |
| `error_field_missing` | Pflichtfeld ohne `defaultValue` nicht gesetzt | Wert im Test setzen oder bewusst `defaultValue` deklarieren |
| `expect(englishTexts, contains(key))` schlägt fehl | Textschlüssel in der Definition ohne Text in `en.arb` | Schlüssel in `l10n/en.arb` ergänzen |
| Architekturtest: „importiert ein anderes Tool“ | Import aus einem fremden Tool-Ordner | gemeinsamen Code nach `_common/` verschieben |
| Architekturtest: „importiert Logik“ | `definition.dart` importiert z. B. `codec.dart` | nur `src/tool.dart`, `src/fields.dart`, `members_data.dart` und `*_registry.g.dart` importieren ([TOOL-023](../../spec/02-tool.md)) |
| Analyzer (sinngemäß): fehlende konkrete Implementierung von `encode`/`decode` | `codec: true`, aber Klasse erbt von `CalcTool` oder umgekehrt | Tool-Art und Flag abgleichen ([TOOL-050](../../spec/02-tool.md)) |
| Analyzer (sinngemäß): Wert ist keine Konstante | Nicht-`const`-Ausdruck in einer `const`-Definition | `final` statt `const` nur bei Erweiterungspunkt-Daten |
| Analyzer (sinngemäß): `sealed` darf nicht außerhalb der Bibliothek abgeleitet werden | du erbst direkt von `Tool<M>` | von `CalcTool` oder `CodecTool` erben |

**Richtig und falsch** bei den häufigsten Anfängerfehlern:

```dart
// FALSCH: zusammengesetzter Textschlüssel, nicht auffindbar (L10N-002)
titleKey: 'tool.' + id,

// RICHTIG
titleKey: 'tool.atbash',
```

```dart
// FALSCH: Richtung im Tool abfragen (T5)
Result<ToolOutput> run(AtbashModel m, RunContext ctx) =>
    Ok(TextOutput(m.mode == 'decode' ? un(m.input) : enc(m.input)));

// RICHTIG: CodecTool mit encode und decode, der Kern wählt
```

```dart
// FALSCH: eigene Typprüfung im Tool (TOOL-039)
final input = raw['input'] is String ? raw['input'] as String : '';

// RICHTIG: Feldart deklarieren, values.text('input') nutzen
```

## 18. Wie geht es weiter

- Das Tool ist **keine** Sammlung? Dann bist du hier richtig. Gehört es zu einer Sammlung (Zahlenfolge,
  Multitool-Decoder, Koordinatenformat, Einheit)? Dann lies [Kapitel 58](58-erweiterungen.md).
- Familien und Zahlenfolgen: [Kapitel 21](21-familien.md).
- Symboltabellen und Asset-Port: [Kapitel 22](22-symboltabellen.md).
- Koordinatenformat und Multitool-Decoder: [Kapitel 23](23-coord-multitool.md).
- Einheiten, Konstanten, Alphabete: [Kapitel 24](24-daten-erweiterungen.md).
- Fehler richtig melden: [Kapitel 40](40-fehler.md). Tests im Überblick: [Kapitel 60](60-tests.md).
