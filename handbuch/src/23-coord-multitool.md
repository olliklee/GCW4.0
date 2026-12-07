# 23 · HowTo: Koordinatenformat und Multitool-Decoder
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: T1, T3, T4, U7, P2
Verbindlich: [`spec/17-erweiterungen.md`](../../spec/17-erweiterungen.md) (EXT-001 bis EXT-013, EXT-016, EXT-022 bis EXT-024, EXT-027, EXT-037, EXT-041), [`spec/02-tool.md`](../../spec/02-tool.md) (TOOL-020, TOOL-023, TOOL-035, TOOL-044), [ADR-0012](../../adr/ADR-0012-koordinaten.md), [ADR-0018](../../adr/ADR-0018-multitool.md), [ADR-0036](../../adr/ADR-0036-erweiterungspunkte.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

**Worum es geht und was du danach kannst.** Zwei Sammlungen wachsen im Alltag am schnellsten: die Liste der
**Koordinatenformate** und die Liste der **Decoder im Multitool**. Beide sind nach demselben Prinzip gebaut wie
Zahlenfolgen ([Kapitel 21](21-familien.md)): Ein neuer Eintrag soll eine Definition sein, nicht eine Änderung an
vielen Stellen ([T4](../../anforderungen.md)). Das Kapitel führt dich durch ein neues Format („Dezimalgrad mit
Himmelsrichtung“, zum Beispiel `N 50.02057 E 8.20575`) und einen neuen Decoder („Caesar, Verschiebung 3“). Du lernst
dabei, was `parts`, `subtypes` und `parseMode` bedeuten, warum die Formatliste **generiert** wird, der Decoder-Eintrag
aber **nicht**, und welche Tests dich schützen. Die zwei Muster sind absichtlich verschieden: Beim Format sammelt der
Generator die Beiträge aus mehreren Ordnern ein, beim Decoder bündelt ein Tool seine Mitglieder selbst.

Pfade stehen relativ zu `refactoring/arc/prototype/`, Befehle sind für **Windows PowerShell** geschrieben.

## 1. Koordinatenformate

### 1.1 Wie es funktioniert

Ein **Koordinatenformat** beschreibt, wie ein Koordinatentext aussieht und wie er in ein Zahlenpaar (Breite, Länge)
übersetzt wird. Der Prototyp kennt vier: Dezimalgrad, Grad + Dezimalminuten (DDM), Grad/Minuten/Sekunden (DMS) und
Gauß-Krüger als Demo mit Untertypen. Alle vier stehen in **einer Beitragsdatei**
[`contrib/coordinate_formats.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/coords/coordinate_format/contrib/coordinate_formats.dart)
des Tools `coordinate_format`.

Ein Format ist ein Objekt vom Typ `CoordinateFormatInfo` ([`src/coords_types.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/coords_types.dart)):

```dart
// packages/gcw_core/lib/src/coords_types.dart (Ausschnitt)
final class CoordinateFormatInfo {
  final String key;                       // stabile ID, z. B. 'coords_dmm'
  final String titleKey;                  // Textschlüssel des Namens
  final List<CoordinatePart> parts;       // Teilfelder; leer = ein freies Textfeld
  final List<String> subtypes;            // Untertypen, z. B. gk1 bis gk5; leer = keine
  final CoordinateParseMode parseMode;    // whole oder prefix
  final (double, double)? Function(String input) parse;   // Text -> (lat, lon) oder null
  final String Function(double lat, double lon) format;   // (lat, lon) -> Text
  // ... const-Konstruktor
}
```

| Baustein | Bedeutung | Wirkung |
|---|---|---|
| `key` | stabile ID | steht in Verlauf, Link, REST (Schlüssel `format`); darf sich nie ändern ([EXT-006](../../spec/17-erweiterungen.md)) |
| `parts` | Teilfelder als Daten | die App zeichnet daraus **generisch** die Eingabemaske, ohne ein Widget je Format ([EXT-009, EXT-013](../../spec/17-erweiterungen.md)) |
| `subtypes` | Untertypen | eine zweite Auswahl erscheint (Gauß-Krüger: GK1 bis GK5, [EXT-023](../../spec/17-erweiterungen.md)) |
| `parseMode` | `whole` oder `prefix` | siehe unten |
| `parse` | Text zu Zahlenpaar | `null` heißt „passt nicht zu diesem Format“ |
| `format` | Zahlenpaar zu Text | die kanonische Ausgabe (im Prototyp immer Dezimalgrad) |

Das Eingabe-Widget und das Tool kennen **kein einziges Format beim Namen**. Sie fragen die Liste `coordinateFormats`.
Die Liste kommt vom Generator: Er sammelt alle Dateien `tools/**/contrib/coordinate_formats.dart` und schreibt sie
in `format_registry.g.dart` ([EXT-003](../../spec/17-erweiterungen.md)). Ein neues Format ändert daher weder die
App noch das Tool. Der Vertrag hat eine feste Namensregel: Die Liste in der Beitragsdatei heißt
`coordinateFormatsContributions`. Aus dem Namen des Erweiterungspunkts (`coordinate_formats`) macht der Generator
`coordinateFormats` und hängt `Contributions` an. Heißt die Liste anders, bricht er mit
`<datei>: Liste coordinateFormatsContributions fehlt` ab.

```mermaid
%% caption: Vom Beitrag zur Eingabemaske: der Generator sammelt, die App rendert aus den Daten
flowchart TB
  c1["contrib/coordinate_formats.dart im Tool coordinate_format"] --> gen["tool/gen.dart"]
  c2["weitere Beitragsdatei in einem anderen Tool-Ordner"] --> gen
  gen --> reg["format_registry.g.dart: coordinateFormats"]
  reg --> core["Kern: validateValues prüft format"]
  reg --> ui["App: GcwCoordinateField zeichnet parts"]
  reg --> api["Server: OpenAPI-Enum für format"]
```

**Was `parts` genau bewirkt.** Hat ein Format Teilfelder, zeichnet die App für jedes ein kleines Textfeld
(Schlüssel `field:input.<part-id>`). Beim Abschicken fügt sie die Inhalte in **Reihenfolge der Liste** mit
Leerzeichen zu **einem Text** zusammen (`N 50 01.234 E 008 12.345`) und übergibt diesen Text als Wert des Koordinatenfeldes.
Beim Wiederherstellen (Tab, Verlauf, Link) geschieht das Umgekehrte: Der gespeicherte Text wird an Leerzeichen
geteilt und auf die Teilfelder verteilt, **sofern die Anzahl der Teile genau zur Zahl der Teilfelder passt**. Zwei
Folgen: Die Reihenfolge von `parts` ist Teil des Vertrags mit `parse`, und `parse` muss den zusammengefügten
Text lesen können. Ist `parts` leer, gibt es ein freies Textfeld (Dezimalgrad).
Der Wert `numeric: true` am Teilfeld stellt die Zahlentastatur ein und macht das Feld etwas schmaler.

**`whole` oder `prefix`?** Die Funktion `parseCoordinate` ([`src/coords.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/coords.dart))
versucht erst den ganzen Text. Bei `parseMode: prefix` probiert sie danach immer kürzere Anfänge, bis einer passt.
Das hilft bei Text, der hinter der Koordinate noch Zusätze trägt (`N 50 01.234 E 008 12.345 Zusatz`), und
für das **Einfügen** aus der Zwischenablage ([EXT-024](../../spec/17-erweiterungen.md)). `whole` (der Standard) heißt: Der
ganze Text muss passen.

**Die Reihenfolge der Liste ist wichtig.** Das **erste** Format ist der Standard, wenn nichts gewählt wurde: `validateValues` nimmt
`coordinateFormats.first`. Außerdem ist die Reihenfolge die der Auswahl und, im Zielbild, die der Auto-Erkennung
beim Einfügen ([EXT-012](../../spec/17-erweiterungen.md), [TOOL-035](../../spec/02-tool.md): Pfadreihenfolge, innerhalb einer Datei wie notiert).
Hänge neue Formate darum **hinten** an.

!shots[proto](proto-coord-dmm "DMM: Teilfelder aus den parts, vorbefüllt"; proto-coord-gk "Gauß-Krüger: zusätzliche Auswahl für den Untertyp")

### 1.2 Schritt für Schritt: das Format „Dezimalgrad mit Himmelsrichtung“

Das Format liest `N 50.02057 E 8.20575` und `S 33.9 W 18.4`. Vier Teilfelder: Richtung Breite, Grad Breite,
Richtung Länge, Grad Länge.

**Schritt 1: den Eintrag und die Teilfelder in der Beitragsdatei ergänzen.** Du hängst ein
`CoordinateFormatInfo` **ans Ende** der Liste und ergänzt unten die Teilfelder und die `parse`-Funktion. Alles in
derselben Datei `contrib/coordinate_formats.dart`:

```dart
// packages/gcw_core/lib/tools/coords/coordinate_format/contrib/coordinate_formats.dart
final List<CoordinateFormatInfo> coordinateFormatsContributions = [
  // ... coords_dec, coords_dmm, coords_dms, coords_gk (unverändert) ...
  const CoordinateFormatInfo(
    'coords_dec_hemisphere',
    'coord.dec_hemisphere',
    _parseDecHemisphere,
    _formatDec,
    parts: _decHemisphereParts,
    parseMode: CoordinateParseMode.prefix,
  ),
];

const _decHemisphereParts = [
  CoordinatePart('latDir', 'coord.part.latDir'),
  CoordinatePart('latDeg', 'coord.part.latDeg', numeric: true),
  CoordinatePart('lonDir', 'coord.part.lonDir'),
  CoordinatePart('lonDeg', 'coord.part.lonDeg', numeric: true),
];

/// `N 50.02057 E 8.20575`: Richtung, Dezimalgrad, Richtung, Dezimalgrad.
(double, double)? _parseDecHemisphere(String input) {
  final parts = _tokens(input);
  if (parts.length != 4) return null;
  final latDir = parts[0].toUpperCase();
  final lonDir = parts[2].toUpperCase();
  if (latDir != 'N' && latDir != 'S') return null;
  if (lonDir != 'E' && lonDir != 'W') return null;
  final lat = double.tryParse(parts[1]);
  final lon = double.tryParse(parts[3]);
  if (lat == null || lon == null) return null;
  if (lat < 0 || lat > 90 || lon < 0 || lon > 180) return null;
  return (latDir == 'S' ? -lat : lat, lonDir == 'W' ? -lon : lon);
}
```

Was dabei neu ist, wenn du Dart noch nicht gut kennst:

- **Record als Rückgabe.** `(double, double)?` ist ein Record aus zwei Zahlen, das auch `null` sein darf. Du erzeugst
  ihn mit `return (lat, lon);` und liest ihn mit `final (lat, lon) = parsed;` oder `parsed.$1`.
- **Wiederverwendung.** `_tokens` und `_formatDec` stehen weiter oben in **derselben Datei** und sind mit dem Unterstrich
  *privat* für diese Datei. `_tokens` ersetzt `°`, `′`, `″`, Anführungszeichen und Kommas durch Leerzeichen und
  zerlegt den Text. Du brauchst sie nur aufrufen.
- **`parse` liefert `null` statt zu werfen.** `null` heißt „passt nicht zu diesem Format“, das ist ein **erwarteter** Fall
  und keine Ausnahme ([ERR-002](../../spec/06-fehler.md)). Das Tool macht daraus den Fehler `error_coordinate_invalid`.
- **Grenzen prüfen.** Ohne die Bereichsprüfung läse `N 95 E 8` als Koordinate. Das wäre ein stiller Fehlwert.
- **`const` vor dem Konstruktor.** Die Funktionsnamen `_parseDecHemisphere` und `_formatDec` sind Konstanten
  (Funktionen auf oberster Ebene), darum darf der Konstruktor `const` sein. Die **Liste** ist trotzdem `final`
  und nicht `const`: so steht es im Prototyp, und das Anhängen eines Eintrags ändert daran nichts.

**Schritt 2: die Texte.** Der Name des Formats ist ein Textschlüssel. Die Teilfeld-Beschriftungen
(`coord.part.latDir` usw.) gibt es schon und werden **wiederverwendet**. Ergänze in
`packages/gcw_core/lib/tools/coords/coordinate_format/l10n/en.arb`:

```json
  "coord.dec_hemisphere": "Decimal degrees with hemisphere",
```

und deutsch am Ende von `packages/gcw_core/lib/l10n/app_de.arb`:

```json
  "coord.dec_hemisphere": "Dezimalgrad mit Himmelsrichtung",
```

**Schritt 3: Generator.** Beitragsdatei und Texte werden eingesammelt:

```powershell
cd refactoring\arc\prototype\packages\gcw_core
dart run tool/gen.dart
```

Die Ausgabe zählt weiterhin `coordinate_formats=1` (eine **Datei**, nicht ein Format).

**Schritt 4: Tests.**

```dart
// packages/gcw_core/test/coords_dec_hemisphere_test.dart
import 'package:gcw_core/gcw_core.dart';
import 'package:test/test.dart';

import 'support/run_tool.dart';

typedef HemisphereCase = ({String input, double lat, double lon});

void main() {
  final format = coordinateFormatByKey('coords_dec_hemisphere')!;

  final cases = <HemisphereCase>[
    (input: 'N 50.02057 E 8.20575', lat: 50.02057, lon: 8.20575),
    (input: 'S 33.9 W 18.4', lat: -33.9, lon: -18.4),
    (input: 'n 1 e 2', lat: 1, lon: 2),
  ];
  for (final c in cases) {
    test('${c.input} -> ${c.lat}, ${c.lon}', () {
      final parsed = format.parse(c.input);
      expect(parsed, isNotNull);
      expect(parsed!.$1, closeTo(c.lat, 1e-9));
      expect(parsed.$2, closeTo(c.lon, 1e-9));
    });
  }

  test('falsche Richtung -> null', () => expect(format.parse('X 1 E 2'), isNull));
  test('Breite über 90 -> null', () => expect(format.parse('N 95 E 8'), isNull));

  test('Präfix-Modus ignoriert Zusatztext', () {
    final parsed = parseCoordinate(format, 'N 50.02057 E 8.20575 Zusatz');
    expect(parsed, isNotNull);
    expect(parsed!.$1, closeTo(50.02057, 1e-9));
  });

  test('über das Tool: Ausgabe ist Dezimalgrad', () async {
    final output = await runOk('coordinate_format', {
      'format': 'coords_dec_hemisphere',
      'input': 'N 50.02057 E 8.20575',
    });
    expect((output as TextOutput).value, '50.020570, 8.205750');
  });

  test('Unsinn -> error_coordinate_invalid am Feld input', () async {
    final error = await runErr('coordinate_format', {
      'format': 'coords_dec_hemisphere',
      'input': 'hier nichts',
    });
    expect(error.code, 'error_coordinate_invalid');
    expect(error.fields['field'], 'input');
  });
}
```

Der UI-Test prüft, dass die Maske **ohne UI-Änderung** entsteht und die Teilfelder vorbefüllt sind. Er folgt dem
vorhandenen DMM-Test in `field_renderer_test.dart`:

```dart
// packages/gcw_app/test/coords_dec_hemisphere_ui_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/pump.dart';

void main() {
  testWidgets('Dezimalgrad mit Himmelsrichtung: Teilfelder aus den parts', (tester) async {
    await pumpTool(
      tester,
      'coordinate_format',
      values: {'format': 'coords_dec_hemisphere', 'input': 'N 50.02057 E 8.20575'},
    );
    final latDeg = find.byKey(const ValueKey('field:input.latDeg'));
    expect(tester.widget<TextField>(latDeg).controller!.text, '50.02057');
    await run(tester);
    expect(find.text('50.020570, 8.205750'), findsOneWidget);
  });
}
```

```powershell
cd refactoring\arc\prototype
dart test packages/gcw_core/test/coords_dec_hemisphere_test.dart
cd packages\gcw_app
flutter test test/coords_dec_hemisphere_ui_test.dart
```

**Schritt 5: per REST ausprobieren.** Das OpenAPI-Dokument nimmt das Format automatisch in das Enum von `format`
auf ([`openapi.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/openapi.dart)). Nach dem Neustart des Servers:

```powershell
'{"input":"N 50.02057 E 8.20575","format":"coords_dec_hemisphere"}' | curl.exe -s -X POST http://127.0.0.1:8080/tools/coordinate_format -H "Content-Type: application/json" --data-binary "@-"
```

Antwort: `{"type":"text","value":"50.020570, 8.205750"}`. Ein unbekanntes Format (`"format":"nope"`) lehnt der Kern mit
`error_coordinate_format` ab (HTTP 422).

### 1.3 Untertypen und ein zweiter Beitragsort

**Untertypen** (`subtypes`) brauchst du, wenn zu einem Format eine zweite Auswahl gehört. Gauß-Krüger hat die Streifen
GK1 bis GK5: `subtypes: ['gk1', …, 'gk5']`. Die App zeigt dann eine zweite Auswahl (Schlüssel `field:subtype.<format>`),
und der Kern akzeptiert den zusätzlichen Schlüssel `subtype`. Er prüft ihn gegen die `subtypes` des Formats
(unbekannt ergibt `error_choice_unknown`, fehlend wird zum ersten Untertyp, [`fields_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/fields_test.dart)). Das Tool bekommt den gewählten Untertyp über
`values.subtype`. Ellipsoid und Genauigkeit sind **keine** Untertypen, sondern Parameter von `format(...)` oder Nutzereinstellungen
([EXT-023](../../spec/17-erweiterungen.md)).

Ein Format muss nicht in der Datei des Koordinaten-Tools stehen. Der Generator sammelt **jede** Datei
`tools/**/contrib/coordinate_formats.dart`. Ein Tool für Kartenprojektionen kann also in seinem eigenen Ordner eine
Datei mit demselben Namen und der Liste `coordinateFormatsContributions` anlegen. Sie braucht nur den Import
`../../../../src/coords_types.dart` (nicht `coords.dart`, sonst entstünde ein Import-Kreis; der Kommentar in
`coords_types.dart` erklärt das). Beachte die Reihenfolge: Sie folgt dem **Pfad**. Eine Datei in
`tools/coords/aaa/contrib/…` käme **vor** `coordinate_format` und würde damit das Standardformat.

### 1.4 Liste der angefassten Dateien (Szenario 4)

| Datei | Änderung |
|---|---|
| `packages/gcw_core/lib/tools/coords/coordinate_format/contrib/coordinate_formats.dart` | Eintrag, Teilfelder und `parse`-Funktion |
| `packages/gcw_core/lib/tools/coords/coordinate_format/l10n/en.arb` | `coord.dec_hemisphere` |
| `packages/gcw_core/lib/l10n/app_de.arb` | Übersetzung (freiwillig) |
| `packages/gcw_core/test/coords_dec_hemisphere_test.dart`, `packages/gcw_app/test/coords_dec_hemisphere_ui_test.dart` | neue Tests |
| `packages/gcw_core/lib/*.g.dart` | neu erzeugt, nicht eingecheckt |

**Nicht** angefasst: `coords.dart`, das Eingabe-Widget (`coordinate_field.dart`), `definition.dart`, `run.dart`, der Server. Das ist die
Schema-Erweiterung (Art B, [EXT-009](../../spec/17-erweiterungen.md)).

### 1.5 Prototyp und Spezifikation

Zwei Stellen unterscheiden sich vom Zielbild, und beide stehen so in den Spezifikationsdateien:

- Der Vertrag in [EXT-022](../../spec/17-erweiterungen.md) verlangt **typisierte** Teilfelder (Hemisphäre, Ganzzahl, Dezimal, Text)
  mit Grenzen, Zeichensatz, Nachkommastellen und Fokus-Sprung. Der Prototyp hat nur `numeric: true/false`. Die Grenzen prüft
  deshalb `parse` selbst (siehe oben).
- Die Beispielzeile in [Abschnitt 4 von Spezifikation 17](../../spec/17-erweiterungen.md) zeigt `CoordinatePart.decimal('east')`. Diese
  benannten Konstruktoren und die Felder `priority` und `exclusive` aus der Vertragstabelle gibt es im Prototyp **nicht**.
  Maßgeblich für den Prototyp ist der Code in `coords_types.dart`.

## 2. Multitool-Decoder

### 2.1 Wie es funktioniert

Das **Multitool** nimmt einen Text und lässt **mehrere Decoder gleichzeitig** darüber laufen. Ein Decoder ist eine
reine Funktion von Text zu Text. Der Typ steht im Kern ([`src/multitool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/multitool.dart)):

```dart
// packages/gcw_core/lib/src/multitool.dart
typedef Decoder = String Function(String input);
```

Wie bei der Zahlenfolge sind **Daten** und **Funktionen** auf zwei Dateien verteilt, aus demselben Grund
(die Definition darf nur Daten importieren, [TOOL-023](../../spec/02-tool.md), siehe [Kapitel 21](21-familien.md)):

```dart
// packages/gcw_core/lib/tools/crypto/multi_tool/members_data.dart
const List<Choice> multiToolMembers = [
  Choice('rot13', 'member.mt_rot13'),
  Choice('atbash', 'member.mt_atbash'),
];
```

```dart
// packages/gcw_core/lib/tools/crypto/multi_tool/members.dart (Ausschnitt)
const Map<String, Decoder> multiToolDecoders = {
  'rot13': rotate13,
  'atbash': atbashText,
};
```

Die Definition macht aus den Daten ein **Mehrfachauswahlfeld**. `MultiFieldKind(multiToolMembers)` erzeugt in der App eine
Liste mit Häkchen, im Kern die Prüfung „nur bekannte IDs“ und im OpenAPI ein Array mit Enum. Der Startwert
`defaultValue: ['rot13', 'atbash']` wählt zu Beginn beide Decoder aus:

```dart
// packages/gcw_core/lib/tools/crypto/multi_tool/definition.dart (Ausschnitt)
FieldSpec(
  'decoders',
  'multi_tool.decoders',
  MultiFieldKind(multiToolMembers),
  defaultValue: ['rot13', 'atbash'],
),
```

`run.dart` läuft alle gewählten Decoder und schreibt eine Zeile je Decoder (`<id>: <Ergebnis>`):

```dart
// packages/gcw_core/lib/tools/crypto/multi_tool/run.dart (Ausschnitt)
for (final id in model.decoders) {
  buffer.writeln('$id: ${multiToolDecoders[id]!(model.input)}');
}
```

Das **Einzeiler-Prinzip** („Multitool-Eintrag per Einzeiler“, [T4](../../anforderungen.md)) heißt hier: eine Zeile
`Choice` und eine Funktion `Decoder`. Jeder Decoder bringt **sinnvolle Standardoptionen** mit (ROT-13 fragt nicht nach einem
Alphabet), darum genügt `String → String` ([TOOL-020](../../spec/02-tool.md)). Das Zielbild gibt Decodern ein Optionsschema
und Presets ([EXT-027, EXT-035](../../spec/17-erweiterungen.md), siehe Abschnitt 2.4).

```mermaid
%% caption: Multitool: Daten wählen die Decoder, die Funktionen rechnen, ein Test hält beide gleich
flowchart TB
  data["members_data.dart: Choice id und labelKey"] --> def["definition.dart: MultiFieldKind"]
  def --> ui["App: Mehrfachauswahl"]
  def --> val["Kern: nur bekannte IDs"]
  funcs["members.dart: Map id zu Decoder"] --> run["run.dart: eine Zeile je Decoder"]
  val --> run
  test["members_consistency_test.dart"] --> data
  test --> funcs
```

!shot[proto](proto-multitool "Multitool: Eingabe, Mehrfachauswahl der Decoder und eine Ergebniszeile je Decoder")

### 2.2 Schritt für Schritt: der Decoder „Caesar, Verschiebung 3“

Der Decoder macht eine Caesar-Verschlüsselung mit Verschiebung 3 rückgängig: `Khoor` wird zu `Hello`.

**Schritt 1: die ID in den Daten ergänzen.** Wieder am **Ende**, damit die Reihenfolge der Auswahl stabil bleibt:

```dart
// packages/gcw_core/lib/tools/crypto/multi_tool/members_data.dart
const List<Choice> multiToolMembers = [
  Choice('rot13', 'member.mt_rot13'),
  Choice('atbash', 'member.mt_atbash'),
  Choice('caesar3', 'member.mt_caesar3'), // neu
];
```

**Schritt 2: die Funktion schreiben und eintragen.** Beides in `members.dart`:

```dart
// packages/gcw_core/lib/tools/crypto/multi_tool/members.dart
const Map<String, Decoder> multiToolDecoders = {
  'rot13': rotate13,
  'atbash': atbashText,
  'caesar3': caesar3Text, // neu
};

/// Macht eine Caesar-Verschiebung um 3 rückgängig: D -> A, E -> B, A -> X.
String caesar3Text(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x41 && rune <= 0x5A) {
      buffer.writeCharCode(((rune - 0x41 - 3) % 26) + 0x41);
    } else if (rune >= 0x61 && rune <= 0x7A) {
      buffer.writeCharCode(((rune - 0x61 - 3) % 26) + 0x61);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}
```

Der Operator `%` liefert in Dart bei positivem Teiler **nie** ein negatives Ergebnis: `(0 - 3) % 26` ist `23`, nicht `-3`.
Darum landet `A` verschoben bei `X`. In einigen anderen Sprachen müsstest du dafür `+ 26` addieren. Gemeinsamer Code, den
auch ein anderes Tool braucht, gehört nach `tools/crypto/_common/` und nicht in eine Kopie
([ARC-008](../../spec/01-architektur.md), wie `rotate13` dort steht). Für einen reinen Decoder dieses Multitools genügt
`members.dart`.

**Schritt 3: Texte.** Die Definition bleibt **unverändert**. Du ergänzt nur den Namen:

```json
  "member.mt_caesar3": "Caesar (shift 3)",
```

in `tools/crypto/multi_tool/l10n/en.arb` und deutsch in `lib/l10n/app_de.arb`:

```json
  "member.mt_caesar3": "Caesar (Verschiebung 3)",
```

**Schritt 4: Generator.** Wegen der Texte:

```powershell
cd refactoring\arc\prototype\packages\gcw_core
dart run tool/gen.dart
```

**Schritt 5: Tests.** Der Konsistenztest
[`members_consistency_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/members_consistency_test.dart) deckt das neue
Mitglied **ohne Änderung** ab: Er vergleicht für das Multitool die IDs in `multiToolMembers` mit den Schlüsseln von
`multiToolDecoders` und prüft, dass jedes Label im englischen Katalog steht. Für die Funktion selbst schreibst du einen
fachlichen Test:

```dart
// packages/gcw_core/test/caesar3_test.dart
import 'package:gcw_core/gcw_core.dart';
import 'package:test/test.dart';

import 'support/run_tool.dart';

typedef DecoderCase = ({String input, String expected});

void main() {
  final cases = <DecoderCase>[
    (input: 'Khoor', expected: 'caesar3: Hello'),
    (input: 'abc', expected: 'caesar3: xyz'), // Wrap-around
    (input: 'D-E!', expected: 'caesar3: A-B!'), // Sonderzeichen bleiben
  ];
  for (final c in cases) {
    test('${c.input} -> ${c.expected}', () async {
      final output = await runOk('multi_tool', {
        'input': c.input,
        'decoders': ['caesar3'],
      });
      expect((output as TextOutput).value, c.expected);
    });
  }
}
```

Und der UI-Test, der die Auswahl in der Maske prüft (analog zum vorhandenen Multitool-Test, der `field:decoders.atbash`
abwählt):

```dart
// packages/gcw_app/test/caesar3_ui_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/pump.dart';

void main() {
  testWidgets('Multitool: Caesar 3 lässt sich zuwählen', (tester) async {
    await pumpTool(tester, 'multi_tool');
    await enter(tester, 'input', 'Khoor');
    await tester.tap(find.byKey(const ValueKey('field:decoders.caesar3')));
    await tester.pumpAndSettle();
    await run(tester);
    expect(find.textContaining('caesar3: Hello'), findsOneWidget);
  });
}
```

Der Schlüssel der Checkbox ist `field:decoders.<id>`. Der Startwert wählt nur `rot13` und `atbash`; `caesar3` ist neu und
darum nicht gesetzt. Du musst es im Test anwählen.

**Schritt 6: per REST.**

```powershell
'{"input":"Khoor","decoders":["caesar3"]}' | curl.exe -s -X POST http://127.0.0.1:8080/tools/multi_tool -H "Content-Type: application/json" --data-binary "@-"
```

Antwort: `{"type":"text","value":"caesar3: Hello"}`.

### 2.3 Fehlerverhalten

Eine **unbekannte Decoder-ID** wird nicht übersprungen und nicht ignoriert. Der Kern prüft jede ID gegen die Optionen
des `MultiFieldKind` und meldet `error_choice_unknown` mit dem Feld `decoders` und dem falschen Wert
([TOOL-041](../../spec/02-tool.md), „unbekannte Optionen DÜRFEN NICHT übersprungen werden“). Über REST ist das HTTP 422:

```powershell
'{"input":"x","decoders":["nope"]}' | curl.exe -s -i -X POST http://127.0.0.1:8080/tools/multi_tool -H "Content-Type: application/json" --data-binary "@-"
```

Fehlt dagegen eine **Funktion** (ID in `members_data.dart`, aber kein Eintrag in `members.dart`), liefe `run.dart` in
`multiToolDecoders[id]!` auf `null` und wirft einen Programmierfehler. Der Konsistenztest verhindert das schon beim
Testlauf: Er meldet, dass die Menge der Funktions-IDs nicht der Menge der Daten-IDs entspricht (sinngemäß; die genaue
Ausgabe stammt von `package:test`).

### 2.4 Richtig und falsch, Grenzen

```dart
// FALSCH: zweite Liste der Decoder in der Oberfläche oder im Tool (EXT-016, EXT-004)
const decoderNames = ['rot13', 'atbash', 'caesar3'];

// FALSCH: Fallunterscheidung über die ID (EXT-005)
switch (id) { case 'caesar3': return caesar3Text(input); }

// RICHTIG: eine Choice in members_data.dart und ein Map-Eintrag in members.dart
Choice('caesar3', 'member.mt_caesar3')
'caesar3': caesar3Text
```

Grenzen des Prototyps (Zielbild, [EXT-027, EXT-028, EXT-029, EXT-035](../../spec/17-erweiterungen.md)):

- Ein Decoder liefert im Prototyp einen **String**. Im Zielbild liefert er ein `ToolOutput` (auch Bild oder Bytes).
- Optionen (zum Beispiel ein Schlüsselwort oder ein Alphabet) und **Presets** sind im Zielbild Teil des Eintrags. Im
  Prototyp gibt es nur Standardoptionen.
- Nutzerkonfigurationen des Multitools sind im Zielbild `MultiToolInstance`-Datensätze im Speicher. Derselbe Decoder
  darf mehrfach instanziiert werden. Der Prototyp merkt sich nur die Auswahl der IDs.

### 2.5 Liste der angefassten Dateien (Szenario 5)

| Datei | Änderung |
|---|---|
| `packages/gcw_core/lib/tools/crypto/multi_tool/members_data.dart` | eine Zeile `Choice('caesar3', …)` |
| `packages/gcw_core/lib/tools/crypto/multi_tool/members.dart` | Funktion `caesar3Text` und ein Map-Eintrag |
| `packages/gcw_core/lib/tools/crypto/multi_tool/l10n/en.arb` | `member.mt_caesar3` |
| `packages/gcw_core/lib/l10n/app_de.arb` | Übersetzung (freiwillig) |
| `packages/gcw_core/test/caesar3_test.dart`, `packages/gcw_app/test/caesar3_ui_test.dart` | neue Tests |

**Nicht** angefasst: `definition.dart`, `run.dart`, `model.dart`, die App, der Server. Die Checkliste dazu ist
[CHK-016](../../spec/12-checklisten.md). Sie nennt noch eine eigene Datei `multi_tool.dart` im Decoder-Ordner. Der Prototyp
nutzt dafür `members_data.dart` und `members.dart` ([TOOL-020](../../spec/02-tool.md)); bei Widerspruch gilt die Spezifikation.

## 3. Vergleich der beiden Muster

| | Koordinatenformat | Multitool-Decoder |
|---|---|---|
| Wohin | `contrib/coordinate_formats.dart` irgendeines Tool-Ordners | `members_data.dart` + `members.dart` des Multitools |
| Wer sammelt | der **Generator** (`format_registry.g.dart`) | die **Definition** liest `members_data.dart` direkt |
| Warum | Beiträge können aus mehreren Ordnern kommen | die Mitglieder gehören zu **einem** Tool |
| Texte | Namen in `l10n/en.arb` des Beitrags-Ordners | Namen in `l10n/en.arb` des Multitools |
| Schutz gegen Vergessenes | `registry_coverage_test.dart` (jede Beitragsdatei, jeder Textschlüssel) | `members_consistency_test.dart` |
| Generator nötig? | ja (Datei und Texte) | nur wegen der Texte |

Der Überblick über **alle** Erweiterungspunkte mit dem Entscheidungsbaum steht in [Kapitel 58](58-erweiterungen.md). Einheiten, Konstanten
und Alphabete folgen in [Kapitel 24](24-daten-erweiterungen.md).
