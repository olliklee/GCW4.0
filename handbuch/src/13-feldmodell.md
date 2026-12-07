# 13 · Das Feldmodell: FieldSpec, Feldarten, zentrale Prüfung
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: T1, T4, T5, U1, U2, Q1, Q2, P2
Verbindlich: [`spec/02-tool.md`](../../spec/02-tool.md) (TOOL-004, TOOL-039, TOOL-041, TOOL-043, TOOL-044), [`spec/05-ui.md`](../../spec/05-ui.md) (UI-023, UI-025), [`spec/13-ui-delta.md`](../../spec/13-ui-delta.md) (DELTA-032, DELTA-034), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

Jedes Tool hat Eingaben: einen Text, eine Zahl, einen Schalter, eine Auswahl. Dieses Kapitel erklärt, wie
der Kern diese Eingaben als **Daten** beschreibt (`FieldSpec` und `FieldKind`), wie er die rohen Werte
**einmal zentral** prüft (`validateValues`) und wie das Tool danach typisierte Werte (`FieldValues`) in der
Hand hält. Danach kannst du ein Eingabefeld für ein Tool deklarieren, die passende Feldart wählen, die
Fehlercodes lesen, die der Kern liefert, und weißt, an welchen vier Stellen eine neue Feldart entsteht. Du
verstehst auch, warum der Kern dafür kein `ValueNotifier` benutzt. Wie ein ganzes Tool aufgebaut ist,
steht in [Kapitel 12](12-tool-modell.md). Wie Fehler dargestellt werden, steht in
[Kapitel 40](40-fehler.md). Unbekannte Dart-Begriffe findest du in der
[Dart- und Flutter-Referenz](96-dart-flutter-referenz.md).

## 1. Die Idee: beschreiben statt prüfen

Im Bestand schreibt jedes Tool seine Eingabeprüfung selbst: „Ist das ein Text? Ist die Zahl ganz? Ist sie
im Bereich?“ Bei rund 800 Tools sind das 800 kleine Prüfungen, die sich langsam voneinander entfernen. Ein
Tool meldet `error_not_a_number`, ein anderes `invalid input`, ein drittes rechnet still mit `0`. Wer das
vereinheitlichen will, müsste alle Tools anfassen.

Das Feldmodell dreht das um. Ein Tool **beschreibt** seine Eingaben in einer Liste von `FieldSpec`. Jede
Beschreibung nennt eine Feld-ID, einen Textschlüssel für die Beschriftung und eine **Feldart**
(`FieldKind`). Alles Weitere leiten andere Stellen aus dieser einen Beschreibung ab:

```mermaid
%% caption: Eine Beschreibung, drei Verbraucher. Das Tool schreibt nur die Liste der FieldSpec.
flowchart TB
  DEF["definition.dart: Liste von FieldSpec"]
  VAL["Kern: validateValues prüft Rohwerte"]
  UI["App: buildField zeichnet je Feldart ein Widget"]
  API["Server: fieldSchema schreibt das OpenAPI-Schema"]
  TOOL["Tool: create liest typisierte FieldValues"]
  DEF --> VAL
  DEF --> UI
  DEF --> API
  VAL --> TOOL
```

Daraus folgen drei Vorteile. Erstens muss kein Tool eine Typprüfung schreiben ([TOOL-039](../../spec/02-tool.md)).
Zweitens sind Fehlercodes im ganzen Projekt gleich, weil nur eine Stelle sie erzeugt
([Q1](../../anforderungen.md)). Drittens zeichnen App und Server immer dasselbe: Weicht die Oberfläche von
der API ab, liegt es nicht an einem vergessenen Feld in einem Tool, sondern an einem Fehler in genau einem
Renderer oder Schema.

Die vier Begriffe, um die es geht, stehen alle in
[`gcw_core/lib/src/fields.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/fields.dart) (304 Zeilen):

| Begriff | Was es ist | Wer erzeugt es |
|---|---|---|
| `FieldSpec` | Beschreibung **eines** Eingabefeldes (ID, Textschlüssel, Art, Startwert) | der Tool-Autor in `definition.dart` |
| `FieldKind` | die Art des Feldes, eine `sealed class` mit neun Untertypen | der Tool-Autor, aus einer festen Liste |
| `validateValues` | prüft rohe Werte gegen die Beschreibungen | nur der Kern, einmal pro Aufruf |
| `FieldValues` | die geprüften, typisierten Werte | nur der Kern, das Tool liest sie |

## 2. `FieldSpec`: ein Feld beschreiben

```dart
// packages/gcw_core/lib/src/fields.dart
final class FieldSpec {
  final String id;
  final String labelKey;
  final FieldKind kind;


  /// Ausdrücklich deklarierter Startwert. Er gilt, wenn der Schlüssel fehlt.
  /// Das ist **kein** stiller Default: Er steht sichtbar in der Definition
  /// und im OpenAPI-Schema.
  final Object? defaultValue;

  const FieldSpec(
    this.id,
    this.labelKey,
    this.kind, {
    this.defaultValue,
  });
}
```

Die drei Pflichtteile stehen als Positionsargumente, die zwei optionalen als benannte:

| Teil | Bedeutung | Regel |
|---|---|---|
| `id` | stabile Feld-ID. Sie steht in Tabs, Verlauf, Links und in der REST-Anfrage. | [TOOL-004](../../spec/02-tool.md), [U2](../../anforderungen.md): `snake_case`, nicht mit `_` beginnen, nicht `member`, `mode`, `format`, `subtype` |
| `labelKey` | Textschlüssel der Beschriftung, immer als Literal | [TOOL-016](../../spec/02-tool.md), [L10N-002](../../spec/07-i18n.md) |
| `kind` | die Feldart (Abschnitt 3) | [UI-023](../../spec/05-ui.md) |
| `defaultValue` | sichtbarer Startwert (Abschnitt 4) | [TOOL-043](../../spec/02-tool.md) |

Ein vollständiges Beispiel aus dem Prototyp ist der Einheiten-Umrechner. Er nutzt vier Felder mit
vier verschiedenen Arten und überall einen Startwert:

```dart
// packages/gcw_core/lib/tools/science/unit_converter/definition.dart (Auszug)
body: FormBody([
  FieldSpec(
    'category',
    'unit_converter.category',
    ChoiceFieldKind([
      for (final category in unitCategories)
        Choice(category.key, category.labelKey),
    ]),
    defaultValue: 'length',
  ),
  const FieldSpec(
    'value',
    'unit_converter.value',
    DecimalFieldKind(),
    defaultValue: 1.0,
  ),
  // `categoryField`: Die erlaubten Einheiten hängen vom Feld `category` ab.
  const FieldSpec(
    'from',
    'unit_converter.from',
    UnitFieldKind(categoryField: 'category'),
    defaultValue: 'kilometer',
  ),
  const FieldSpec(
    'to',
    'unit_converter.to',
    UnitFieldKind(categoryField: 'category'),
    defaultValue: 'mile',
  ),
]),
```

> **`const` oder `final`?** Die meisten Definitionen sind `const`, weil alle Teile Konstanten sind. Die
> Definition des Umrechners ist `final`, weil sie die Kategorien aus der generierten Liste `unitCategories`
> liest ([EXT-041](../../spec/17-erweiterungen.md), [TOOL-002](../../spec/02-tool.md)). Das ist erlaubt,
> solange es reine Daten bleiben. Deshalb stehen hier `const FieldSpec(...)` einzeln: Innerhalb einer
> nicht-konstanten Liste darfst und sollst du `const` an die Teile schreiben, die konstant sind.

## 3. Die neun Feldarten

`FieldKind` ist eine `sealed class` ([Referenz](96-dart-flutter-referenz.md)). Alle Untertypen stehen in
`fields.dart`, kein anderes Paket kann einen zehnten hinzufügen. Dadurch kann der Compiler bei jedem
`switch` über eine Feldart prüfen, ob alle neun behandelt sind. Jede Art bestimmt **drei Dinge**:

1. welchen Dart-Typ der Wert nach der Prüfung hat (Kern),
2. welches Widget die App zeichnet (App),
3. welches JSON-Schema der Server veröffentlicht (Server).

```mermaid
%% caption: Die neun Feldarten. Alle erben von der sealed Klasse FieldKind und stehen in fields.dart.
classDiagram
  class FieldKind
  class TextFieldKind {
    +bool multiline
  }
  class IntegerFieldKind {
    +int min
    +int max
  }
  class ChoiceFieldKind {
    +List options
  }
  class MultiFieldKind {
    +List options
  }
  class UnitFieldKind {
    +String category
    +String categoryField
  }
  FieldKind <|-- TextFieldKind
  FieldKind <|-- IntegerFieldKind
  FieldKind <|-- DecimalFieldKind
  FieldKind <|-- FlagFieldKind
  FieldKind <|-- ChoiceFieldKind
  FieldKind <|-- MultiFieldKind
  FieldKind <|-- CoordinateFieldKind
  FieldKind <|-- UnitFieldKind
  FieldKind <|-- AlphabetFieldKind
```

Die Tabelle fasst alle neun zusammen. Die Spalten „Wertetyp“ und „Getter“ gelten **nach** der Prüfung, die
Spalte „OpenAPI“ stammt aus
[`fieldSchema`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/openapi.dart), die Spalte „Widget“ aus
[`buildField`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/field_renderer.dart):

| Feldart | Wertetyp | Getter in `FieldValues` | Widget (App) | UI-Baustein ([UI-023](../../spec/05-ui.md)) | OpenAPI (Server) |
|---|---|---|---|---|---|
| `TextFieldKind({multiline})` | `String` | `text(id)` | `TextField`, bei `multiline` drei Zeilen | `GcwTextInput` | `{type: string}` |
| `IntegerFieldKind({min, max})` | `int` | `integer(id)` | `TextField` mit Zifferntastatur, Hilfetext `min – max` | `GcwNumberInput` | `{type: integer, minimum, maximum}` |
| `DecimalFieldKind()` | `double` | `decimal(id)` | `TextField` mit Dezimaltastatur | `GcwNumberInput` | `{type: number}` |
| `FlagFieldKind()` | `bool` | `flag(id)` | `SwitchListTile` | `GcwSwitch` | `{type: boolean}` |
| `ChoiceFieldKind(options)` | `String` (eine Option-ID) | `choice(id)` | `GcwChoice` mit `auto`-Regel (Segmente oder Auswahlfeld) | `GcwChoice` | `{type: string, enum: [IDs]}` |
| `MultiFieldKind(options)` | `List<String>` | `choices(id)` | `GcwMultiSelectField` | Mehrfachauswahl | `{type: array, items: {enum: [IDs]}}` |
| `CoordinateFieldKind()` | `String` | `text(id)` | `GcwCoordinateField` (Formatwahl, Teilfelder) | `GcwCoordinateInput` | `{type: string}` plus `format`, `subtype` |
| `UnitFieldKind({category` oder `categoryField})` | `String` (Einheiten-ID) | `unit(id)` | Dropdown mit Symbol | `GcwUnitInput` | `{type: string, enum: [Einheiten]}` |
| `AlphabetFieldKind()` | `String` (Alphabet-ID) | `alphabet(id)` | Dropdown | `GcwAlphabetChoice` | `{type: string, enum: [Alphabete]}` |

Die Bausteine der rechten UI-Spalte sind die Namen aus der UI-Spezifikation. Der Prototyp verwendet für
einige davon direkt Material-Widgets, die Zuordnung steht in
[UI-023](../../spec/05-ui.md). Ein paar Besonderheiten, die man beim ersten Lesen übersieht:

- **`DecimalFieldKind` nimmt auch ganze Zahlen an.** Eine `2` im JSON wird zu `2.0`. So muss ein Client
  nicht zwischen `2` und `2.0` unterscheiden.
- **`IntegerFieldKind` nimmt keine Kommazahl an.** `1.5` ist ein Fehler (`error_field_integer`), nicht
  `1`. Der Kern rundet nie still ([TOOL-041](../../spec/02-tool.md)).
- **`MultiFieldKind` liefert die Auswahl in der Reihenfolge der Anfrage.** Die App sendet sie in der
  Reihenfolge der Optionen, nicht der Klicks, damit die Ausgabe stabil ist (`ToolForm._raw`).
- **`CoordinateFieldKind` ist ein Text.** Die App baut ihn aus den Teilfeldern des gewählten Formats
  zusammen (`'48 12.345 N'` und so weiter). Das Format steht in den zusätzlichen Schlüsseln `format` und
  `subtype` (Abschnitt 5).
- **`UnitFieldKind` und `AlphabetFieldKind` haben keine Optionsliste im Feld.** Ihre Werte kommen aus den
  generierten Listen `unitCategories` und `alphabets`, die jeder Tool-Ordner per `contrib/` erweitern kann
  ([Kapitel 58](58-erweiterungen.md), [EXT-038](../../spec/17-erweiterungen.md) bis
  [EXT-040](../../spec/17-erweiterungen.md)).

### 3.1 Beispiele aus dem Prototyp

Jede Feldart kommt in mindestens einem Tool des Prototyps vor:

| Feldart | Tool und Feld |
|---|---|
| `TextFieldKind` | ROT-13: `FieldSpec('input', 'rotation_rot13.input', TextFieldKind(multiline: true))` |
| `IntegerFieldKind` | Langsamer Zähler: `IntegerFieldKind(min: 1)`; Zahlenfolgen: `IntegerFieldKind(min: 0, max: 100000)` |
| `DecimalFieldKind` | Division: `numerator` und `denominator` |
| `FlagFieldKind` | als Feldart vorhanden und getestet, im Prototyp noch kein Tool mit Schalter (siehe Abschnitt 13) |
| `ChoiceFieldKind` | Zahlenfolgen: `query` mit den Optionen `nth` und `find` |
| `MultiFieldKind` | Multitool: `decoders` mit Startwert `['rot13', 'atbash']` |
| `CoordinateFieldKind` | Koordinatenformat: `FieldSpec('input', 'coordinate_format.input', CoordinateFieldKind())` |
| `UnitFieldKind` | Einheiten-Umrechner: `from` und `to` |
| `AlphabetFieldKind` | Alphabetwerte (`alphabet_values`): `FieldSpec('alphabet', 'alphabet_values.alphabet', AlphabetFieldKind(), defaultValue: 'az')` |

!shots[proto](proto-unit-converter "Einheiten-Umrechner: Auswahl, Dezimalfeld und zwei Einheitenfelder"; proto-coord-dmm "Koordinatenfeld: Teilfelder des gewählten Formats")

### 3.2 Die zehnte Feldart: `FileFieldKind` (R6)
> **Änderung (Review R6):** Zu den neun Feldarten ist `FileFieldKind` hinzugekommen ([TOOL-054](../../spec/02-tool.md) bis [TOOL-057](../../spec/02-tool.md), [ADR-0052](../../adr/ADR-0052-dateien-assetref-teilergebnisse.md)). Die ausführliche Erklärung steht in [Kapitel 26](26-dateien-bilder-teilergebnisse.md); hier nur das, was für `validateValues` gilt.

```dart
FieldSpec('file', 'hex_dump.file', FileFieldKind(extensions: ['bin', 'png'], maxBytes: 1 << 20))
```

| Punkt | Regel |
|---|---|
| Eingabeformen | `FileValue(name, bytes, mime?)` (App, Tool zu Tool) **oder** das JSON-Objekt `{"name", "data": <Base64>, "mime"?}` (Server); alles andere ergibt `error_field_type`, ein fehlender Wert `error_field_missing` ([TOOL-055](../../spec/02-tool.md)) |
| Filter | `extensions` (klein, ohne Punkt) und `mimeTypes` (exakt oder `typ/*`) wirken wie das HTML-Attribut `accept`; Abweichung ergibt `error_file_type` ([TOOL-057](../../spec/02-tool.md)) |
| Größe | `maxBytes` wird **vor** dem Lauf geprüft: `error_file_too_large` mit `ErrorKind.limit`, `LimitKind.size` (Server: `413`, [TOOL-056](../../spec/02-tool.md)) |
| Lesen im Tool | `FieldValues.file(id)` liefert den `FileValue` |

Eine Datei wird **nie** in den Speicher der App serialisiert; sie liegt im Arbeitsspeicher des Tabs (`AssetStore`, [Kapitel 26](26-dateien-bilder-teilergebnisse.md)).

## 4. `defaultValue`: der sichtbare Startwert

Im Bestand ersetzen Tools fehlende Eingaben oft still: ein leeres Feld wird `0`, ein fehlender Text `''`.
Das widerspricht der Fehlerregel [ERR-004](../../spec/06-fehler.md) („kein stiller Default, um einen
Fehler zu verbergen“). Das Feldmodell löst es so ([TOOL-043](../../spec/02-tool.md)):

- Ein Feld **ohne** `defaultValue` ist **Pflicht**. Fehlt es, meldet der Kern `error_field_missing` mit dem
  Feldnamen. Im OpenAPI-Schema steht es unter `required`.
- Ein Feld **mit** `defaultValue` ist optional. Der Startwert steht sichtbar in der Definition, im
  Schema (`default`) und in der App als vorausgefülltes Feld.
- Ein Tool darf einen fehlenden Wert **nie** selbst ersetzen.

```dart
// packages/gcw_core/lib/tools/numbers/number_sequences/definition.dart (Auszug)
FieldSpec(
  'index',
  'number_sequences.index',
  IntegerFieldKind(min: 0, max: 100000),
  defaultValue: 0,
),
```

Zwei Stellen verwenden den Startwert, und beide lesen dieselbe Zahl aus der Definition:

```dart
// packages/gcw_core/lib/src/fields.dart, validateValues
final value = raw.containsKey(field.id)
    ? raw[field.id]
    : field.defaultValue;
if (value == null) return _error('error_field_missing', field.id);
```

```dart
// packages/gcw_app/lib/src/tool_form.dart, Konstruktor von ToolForm
final start = initial[field.id] ?? field.defaultValue;
```

> **Ein ausdrückliches `null` ist kein fehlender Schlüssel.** `raw.containsKey(...)` prüft, ob der
> Schlüssel in der Map steht. Sendet ein Client `{"index": null}`, steht der Schlüssel dort, sein Wert ist
> `null`, und der Startwert greift **nicht**. Das Ergebnis ist `error_field_missing`. Das folgt aus dem
> Quelltext; ein eigener Test dafür steht nicht in `fields_test.dart`.

Es gibt noch zwei „sichtbare Standardwerte“, die nicht an einem `FieldSpec` hängen: `mode` ist `encode`, wenn
nichts gesendet wird, und `format` ist das erste Koordinatenformat. Beide stehen als Kommentar im Kern
(`// sichtbarer Standard: encode`) und im Schema (`'default': 'encode'`).

## 5. Reservierte Schlüssel

Neben den Feld-IDs nimmt der Kern vier feste Schlüssel an. Sie sind Konstanten in `fields.dart`:

```dart
// packages/gcw_core/lib/src/fields.dart
const String memberKey = 'member';
const String modeKey = 'mode';
const String formatKey = 'format';
const String subtypeKey = 'subtype';
```

| Schlüssel | Wann erlaubt | Wert | Getter |
|---|---|---|---|
| `member` | nur bei `FamilyBody` | ID eines Familienmitglieds (Pflicht) | `values.member` |
| `mode` | nur bei `codec: true` | `encode` oder `decode`, Standard `encode` | `values.mode` |
| `format` | nur wenn ein Feld `CoordinateFieldKind` ist | Format-ID, Standard: erstes Format | `values.format` |
| `subtype` | wie `format` | ein Untertyp aus `subtypes` des Formats; fehlt er, gilt der erste, hat das Format keine, `null` | `values.subtype` |

Welche Schlüssel ein bestimmtes Tool annimmt, liefert `ToolDefinition.acceptedKeys`
([Kapitel 12](12-tool-modell.md), Abschnitt 2.1). Er ist **abgeleitet** aus Körper, `codec` und Feldarten und
wird nirgends von Hand gepflegt ([TOOL-041](../../spec/02-tool.md)). Deshalb darf **keine** Feld-ID `member`,
`mode`, `format` oder `subtype` heißen, sonst würde sie mit einem reservierten Schlüssel kollidieren. IDs mit
einem Unterstrich am Anfang sind ebenfalls tabu: `_tab` und `_resume` sind für den Rahmen reserviert
(Kommentar an `FieldSpec`).

> **Wichtig.** Diese beiden ID-Regeln stehen in [TOOL-004](../../spec/02-tool.md), werden im Prototyp aber
> von **keinem** Test und nicht vom Generator geprüft (siehe Abschnitt 13). Bis es einen Test gibt,
> bleibt es eine Review-Aufgabe.

## 6. `validateValues` Schritt für Schritt

`validateValues` ist eine einzelne Funktion in `fields.dart`. Sie bekommt die Feldbeschreibungen und die
rohen Werte und liefert entweder `Ok(FieldValues)` oder `Err` mit **genau einem** Fehler. Der Fehler nennt
in `fields['field']` das beanstandete Feld, damit die UI es markieren kann
([UI-025](../../spec/05-ui.md)). `ToolEntry.runValues` ruft sie als Erstes auf.

```dart
// packages/gcw_core/lib/src/fields.dart (Signatur)
Result<FieldValues> validateValues(
  List<FieldSpec> fields,
  Map<String, Object?> raw, {
  List<String>? members,
  bool codec = false,
})
```

`members` ist die Liste der Mitglieds-IDs (nur bei Familien, sonst `null`). `codec` sagt, ob `mode` erlaubt ist.
Die Funktion arbeitet in fester Reihenfolge, und bei **dem ersten** Fehler kehrt sie sofort zurück:

```mermaid
%% caption: Ablauf von validateValues. Der erste gefundene Fehler beendet die Prüfung.
flowchart TB
  S0["Schritt 1: erlaubte Schlüssel berechnen, unbekannten Schlüssel ablehnen"]
  S1["Schritt 2: member prüfen, nur bei Familien"]
  S2["Schritt 3: mode prüfen, nur bei codec"]
  S3["Schritt 4: format und subtype prüfen, nur bei Koordinatenfeld"]
  S4["Schritt 5: jedes Feld in der Reihenfolge der Definition prüfen"]
  OK["Ok mit FieldValues"]
  ERR["Err mit genau einem AppException"]
  S0 --> S1 --> S2 --> S3 --> S4 --> OK
  S0 -.-> ERR
  S1 -.-> ERR
  S2 -.-> ERR
  S3 -.-> ERR
  S4 -.-> ERR
```

### Schritt 1: erlaubte Schlüssel

```dart
// packages/gcw_core/lib/src/fields.dart
final hasCoordinate = fields.any((f) => f.kind is CoordinateFieldKind);
final accepted = {
  for (final field in fields) field.id,
  if (members != null) memberKey,
  if (codec) modeKey,
  if (hasCoordinate) ...[formatKey, subtypeKey],
};
for (final key in raw.keys) {
  if (!accepted.contains(key)) return _error('error_field_unknown', key);
}
```

Die Menge entspricht `ToolDefinition.acceptedKeys`, wird hier aber aus den Parametern der Funktion
berechnet. So lässt sich `validateValues` in Tests ohne ganze Definition aufrufen (`fields_test.dart` macht
das). Ein unbekannter Schlüssel ist ein Fehler, kein Hinweis: Wer `{"inptu": "x"}` sendet, bekommt
`error_field_unknown` für `inptu` und nicht ein stilles „leer“ ([TOOL-041](../../spec/02-tool.md)).

### Schritt 2 und 3: Mitglied und Richtung

```dart
// packages/gcw_core/lib/src/fields.dart
if (members != null) {
  final member = raw[memberKey];
  if (member is! String) return _error('error_field_missing', memberKey);
  if (!members.contains(member)) {
    return _error('error_member_unknown', memberKey, value: member);
  }
  out[memberKey] = member;
}
if (codec) {
  final mode = raw[modeKey] ?? 'encode'; // sichtbarer Standard: encode
  if (mode != 'encode' && mode != 'decode') {
    return _error('error_field_type', modeKey);
  }
  out[modeKey] = mode;
}
```

Bei einer Familie ist `member` Pflicht und hat keinen Startwert. Bei `mode` gilt `encode`, wenn nichts
gesendet wurde. Jeder andere Text ist `error_field_type` für das Feld `mode`.

### Schritt 4: Koordinatenformat

```dart
// packages/gcw_core/lib/src/fields.dart
if (hasCoordinate) {
  final format = raw[formatKey] ?? coordinateFormats.first.key;
  if (format is! String || !coordinateFormats.any((f) => f.key == format)) {
    return _error('error_coordinate_format', formatKey);
  }
  out[formatKey] = format;
  // Fehlt der Untertyp, gilt der erste des Formats (wie bei `format`).
  final subtypes = coordinateFormats.firstWhere((f) => f.key == format).subtypes;
  final subtype = raw[subtypeKey] ?? (subtypes.isEmpty ? null : subtypes.first);
  if (subtype != null && subtype is! String) {
    return _error('error_field_type', subtypeKey);
  }
  if (subtype != null && !subtypes.contains(subtype)) {
    return _error('error_choice_unknown', subtypeKey, value: subtype);
  }
  out[subtypeKey] = subtype;
}
```

Hier wird auch deutlich, wie sich Kern und Erweiterungspunkt berühren: Die Liste `coordinateFormats` kommt
aus der generierten Datei `format_registry.g.dart` ([Kapitel 15](15-generator.md)). Ein neues Format
ändert diese Funktion nicht. Der Kern prüft den Untertyp gegen die
`subtypes` des Formats: Ein unbekannter Untertyp ergibt `error_choice_unknown` am Schlüssel `subtype`, ein fehlender
wird zum ersten Untertyp des Formats (der Test „Untertyp muss zum Format passen“ in `fields_test.dart`).

### Schritt 5: die Felder

```dart
// packages/gcw_core/lib/src/fields.dart
for (final field in fields) {
  final value = raw.containsKey(field.id)
      ? raw[field.id]
      : field.defaultValue;
  if (value == null) return _error('error_field_missing', field.id);
  // `out` statt `raw`: So sieht ein Einheitenfeld die schon geprüfte (oder
  // per Startwert gesetzte) Kategorie aus einem früheren Feld.
  final checked = _check(field, value, out);
  if (checked case Err(:final error)) return Err(error);
  out[field.id] = (checked as Ok<Object>).value;
}
return Ok(FieldValues._(out));
```

Die Felder werden **in der Reihenfolge der Definition** geprüft. Das ist wichtig (Abschnitt 9). `_check`
ist ein `switch` über `field.kind` ohne `default`. Ein Auszug zeigt das Muster:

```dart
// packages/gcw_core/lib/src/fields.dart, _check (Auszug)
switch (field.kind) {
  case TextFieldKind() || CoordinateFieldKind():
    return value is String ? Ok(value) : _error('error_field_type', id);
  case IntegerFieldKind(:final min, :final max):
    if (value is! num) return _error('error_field_type', id);
    if (value is! int) return _error('error_field_integer', id);
    if ((min != null && value < min) || (max != null && value > max)) {
      return _error('error_field_range', id);
    }
    return Ok(value);
  case DecimalFieldKind():
    return value is num
        ? Ok(value.toDouble())
        : _error('error_field_type', id);
  // … Flag, Choice, Multi, Unit, Alphabet …
}
```

`case IntegerFieldKind(:final min, :final max)` ist ein *Objektmuster*: Es prüft die Art und holt `min` und
`max` in lokale Variablen. Das gehört zu den Dart-3-Sprachmitteln, die in der
[Referenz](96-dart-flutter-referenz.md) erklärt sind. Der Rückgabewert von `_check` ist der **umgewandelte**
Wert: aus einer ganzen Zahl für ein `DecimalFieldKind` wird `2.0`, aus einer JSON-Liste eine
`List<String>`.

> **Zahlen im Web-Build (unverifiziert).** Auf Dart für JavaScript gilt `2.0 is int` als wahr, weil es nur
> einen Zahlentyp gibt. Ein `IntegerFieldKind` würde dort `2.0` annehmen und `1.5` ablehnen. Im Prototyp
> ist das nicht getestet.

### 6.1 Die Fehlercodes

Alle Fehler haben den Typ `AppException` mit Art `ErrorKind.input`. Der Server macht daraus HTTP 422
(`statusFor` in [`json.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/json.dart)). Der Code ist zugleich
der Textschlüssel für die Übersetzung.

| Code | Auslöser | `fields` | Englischer Text im Prototyp |
|---|---|---|---|
| `error_field_unknown` | Schlüssel, den das Tool nicht kennt | `field` = der Schlüssel | Unknown input field. |
| `error_field_missing` | Pflichtfeld fehlt (oder ausdrückliches `null`), `member` fehlt | `field` | Please fill in the highlighted field. |
| `error_field_type` | falscher Typ, auch `mode` ungleich `encode`/`decode` | `field` | Please check the highlighted field. |
| `error_field_integer` | Kommazahl bei `IntegerFieldKind` | `field` | Please enter a whole number. |
| `error_field_range` | Ganzzahl unter `min` oder über `max` | `field` | The number is out of the allowed range. |
| `error_choice_unknown` | Option, Einheit oder Alphabet nicht erlaubt | `field`, `value` | This option is not available. |
| `error_member_unknown` | Familienmitglied nicht in der Liste | `field` = `member`, `value` | Unknown variant. |
| `error_coordinate_format` | unbekanntes Koordinatenformat | `field` = `format` | Unknown coordinate format. |

Die Codes stammen aus [TOOL-039](../../spec/02-tool.md) und stehen in
[`common_en.arb`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/l10n/common_en.arb). Die Fehlerbehandlung in der UI
(Feld markieren, Meldung im Ergebnis) beschreibt [Kapitel 40](40-fehler.md).

!shots[proto](proto-sequence-error "Position 1.5: Der Kern meldet error_field_integer, die UI markiert das Feld"; proto-divide-error "Fehler aus dem Tool, nicht aus der Prüfung: error_divide_by_zero am Feld Denominator")

Der Unterschied zwischen den beiden Bildern ist lehrreich. Beim linken Bild hat **der Kern** die Eingabe
abgelehnt, bevor das Tool lief. Beim rechten Bild hat **das Tool** gerechnet und den fachlichen Fehler
`error_divide_by_zero` zurückgegeben. Beide landen im selben Fehlerweg und werden gleich dargestellt.

## 7. `FieldValues`: typisierte Werte für das Tool

`FieldValues` hat einen privaten Konstruktor (`FieldValues._`). Nur `validateValues` kann also ein Objekt
erzeugen, kein Tool und kein Test kann geprüfte Werte „fälschen“.

```dart
// packages/gcw_core/lib/src/fields.dart (Auszug)
final class FieldValues {
  FieldValues._(this._values);
  final Map<String, Object?> _values;

  String text(String id) => _values[id]! as String;
  int integer(String id) => _values[id]! as int;
  double decimal(String id) => _values[id]! as double;
  bool flag(String id) => _values[id]! as bool;
  String choice(String id) => _values[id]! as String;
  List<String> choices(String id) => (_values[id]! as List).cast<String>();
  String unit(String id) => _values[id]! as String;
  String alphabet(String id) => _values[id]! as String;

  String get member => _values[memberKey]! as String;
  String get mode => _values[modeKey]! as String;
  String get format => _values[formatKey]! as String;
  String? get subtype => _values[subtypeKey] as String?;

  Map<String, Object?> toMap() => Map.of(_values);
}
```

Die Getter casten mit `as` ohne neue Prüfung, weil `validateValues` den Typ bereits sichergestellt hat.
`!` heißt „dieser Wert ist nicht `null`“. Das ist hier sicher, denn jeder Schlüssel eines deklarierten
Feldes hat nach der Prüfung einen Wert. Zwei Fehler kann der Autor trotzdem machen, und beide werfen
sofort beim ersten Test:

| Fehler | Folge |
|---|---|
| `values.text('inptu')` (Tippfehler im Feldnamen) | `Null check operator used on a null value`, der Test ist rot |
| `values.integer('input')` bei einem `TextFieldKind` | `type 'String' is not a subtype of type 'int'`, der Test ist rot |
| `values.member` bei einem Tool ohne `FamilyBody` | `Null check operator used on a null value` |

Das ist bewusst ein **Programmierfehler**, kein Nutzerfehler. Er soll in der Entwicklung laut werden und
nicht als „stiller Defaultwert“ in die Produktion kommen. Deshalb führt jeder Logiktest über
`runOk`/`runErr` ([`test/support/run_tool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/support/run_tool.dart))
durch `ToolEntry.runValues`, also auch durch `create` ([Kapitel 60](60-tests.md)).

## 8. `Choice`: auswählbare Werte

Eine Auswahl braucht zwei Dinge: eine **stabile ID**, die in Links, Verlauf und REST steht, und einen
**Textschlüssel**, der übersetzt wird. `Choice` bündelt beides:

```dart
// packages/gcw_core/lib/src/fields.dart
final class Choice {
  final String id;
  final String labelKey;
  const Choice(this.id, this.labelKey);
}
```

`Choice` wird an drei Stellen benutzt ([TOOL-044](../../spec/02-tool.md)):

| Verwendung | Beispiel aus dem Prototyp |
|---|---|
| Optionen eines `ChoiceFieldKind` oder `MultiFieldKind` | `Choice('nth', 'number_sequences.query_nth')` |
| Mitglieder einer Familie (`FamilyBody(members, …)`) | `Choice('fibonacci', 'member.fibonacci')` in `members_data.dart` |
| Decoder des Multitools | `Choice('rot13', …)` in `multi_tool/members_data.dart` |

Die **ID ist der Vertrag**, die Beschriftung ist Darstellung. Ändert jemand den Text, brechen keine
Links. Benennt jemand die ID um, brechen alte Tabs und Verlaufseinträge; dafür gibt es im Zielbild
Aliase ([TOOL-003](../../spec/02-tool.md)).

```dart
// FALSCH: die Beschriftung als Wert verwenden
Choice('Fibonacci', 'member.fibonacci')   // ID ändert sich mit der Sprache oder dem Text

// RICHTIG: kurze, stabile snake_case-ID
Choice('fibonacci', 'member.fibonacci')   // packages/gcw_core/lib/tools/numbers/number_sequences/members_data.dart
```

## 9. Abhängige Felder: `UnitFieldKind(categoryField)`

Im Einheiten-Umrechner hängt die Liste der erlaubten Einheiten von der gewählten Kategorie ab: Für „Länge“
gibt es Meter und Meilen, für „Temperatur“ Celsius und Kelvin. `UnitFieldKind` hat deshalb zwei
Möglichkeiten, die Kategorie festzulegen:

| Form | Bedeutung |
|---|---|
| `UnitFieldKind(category: 'length')` | feste Kategorie, immer Längeneinheiten |
| `UnitFieldKind(categoryField: 'category')` | Kategorie steht im Feld mit der ID `category` |

Mindestens eine der beiden Angaben ist Pflicht (`assert(category != null || categoryField != null)`). Der Kern
löst die Kategorie bei der Prüfung auf:

```dart
// packages/gcw_core/lib/src/fields.dart, _check
case UnitFieldKind(:final category, :final categoryField):
  if (value is! String) return _error('error_field_type', id);
  final categoryKey = category ?? checked[categoryField];
  final units = unitCategories
      .where((c) => c.key == categoryKey)
      .expand((c) => c.units);
  return units.any((u) => u.key == value)
      ? Ok(value)
      : _error('error_choice_unknown', id, value: value);
```

`checked` ist die Map `out` aus Schritt 5: die **schon geprüften** Werte der vorangehenden Felder.
Daraus folgt eine Regel, die man leicht übersieht:

> **Das Kategorie-Feld muss in `fields` vor dem Einheitenfeld stehen.** Steht es dahinter, ist
> `checked['category']` noch leer, `categoryKey` ist `null`, und **jede** Einheit wird als
> `error_choice_unknown` abgelehnt. Es gibt dafür keine eigene Fehlermeldung. Im Prototyp stehen
> `category`, `value`, `from`, `to` in dieser Reihenfolge.

Der Test in [`fields_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/fields_test.dart) belegt das Verhalten:

```dart
// packages/gcw_core/test/fields_test.dart
test('Einheit passt nicht zur Kategorie -> error_choice_unknown', () async {
  final error = await runErr('unit_converter', {
    'category': 'temperature',
    'from': 'kilometer',
    'to': 'kelvin',
  });
  expect(error.code, 'error_choice_unknown');
  expect(error.fields['field'], 'from');
});
```

Beachte: `value` fehlt in der Anfrage, trotzdem lief die Prüfung bis zu `from`. Das liegt am Startwert
`1.0` des Feldes `value`.

Auch die App kennt die Abhängigkeit. Wechselt die Nutzerin die Kategorie, setzt `ToolForm.pick` alle
abhängigen Einheitenfelder auf die erste Einheit der neuen Kategorie zurück:

```dart
// packages/gcw_app/lib/src/tool_form.dart
void pick(FieldSpec field, Object? value) {
  _picked[field.id] = value;
  // Kategorie gewechselt → abhängige Einheitenfelder auf die erste Einheit.
  for (final other in definition.body.fields) {
    if (other.kind case UnitFieldKind(:final categoryField)
        when categoryField == field.id) {
      _picked[other.id] = unitsFor(other).first.key;
    }
  }
  notifyListeners();
}
```

```mermaid
%% caption: Kategorie wechseln im Umrechner. Die Abhängigkeit liegt in ToolForm, die Prüfung im Kern.
sequenceDiagram
  participant U as Nutzerin
  participant R as buildField
  participant F as ToolForm
  participant K as Kern
  U->>R: wählt Kategorie Temperatur
  R->>F: pick(category, temperature)
  F->>F: abhängige Felder from und to auf erste Einheit
  F-->>R: notifyListeners, Felder neu zeichnen
  U->>R: tippt Run
  R->>F: values()
  F->>K: runValues mit category, value, from, to
  K->>K: validateValues prüft category zuerst, dann from und to
  K-->>R: Ok oder error_choice_unknown
```

!shot[proto](proto-unit-converter "100 Grad Celsius ergeben 212 Grad Fahrenheit. Die Einheiten gehören zur Kategorie Temperatur.")

> **Grenze im OpenAPI-Schema.** Hängt die Kategorie an einem anderen Feld, kann das JSON-Schema nur „alle
> Einheiten sind erlaubt“ ausdrücken. Die genaue Prüfung macht der Kern und meldet 422
> `error_choice_unknown` (Kommentar in `openapi.dart`). Das ist eine bewusste Vereinfachung.

## 10. Wie die App und der Server die Beschreibung lesen

Beide Verbraucher haben **einen** `switch` über `FieldKind`, ohne `default`. Beide stehen in einer Datei
je Paket.

```dart
// packages/gcw_app/lib/src/fields/field_renderer.dart (Auszug)
Widget buildField(FieldRenderContext c) => switch (c.field.kind) {
  TextFieldKind(:final multiline) => _textInput(c, singleLine: !multiline), // GcwTextInput
  IntegerFieldKind(:final min, :final max) => _textInput(c, type: GcwInputType.decimal, /* … */),
  DecimalFieldKind() => _textInput(c, type: GcwInputType.decimal),
  FlagFieldKind() => _withError(c, SwitchListTile(/* … */)),
  ChoiceFieldKind(:final options) => GcwChoice<String>(/* Optionen, Wert, auto-Regel */),
  MultiFieldKind(:final options) => GcwMultiSelectField(/* … */),
  CoordinateFieldKind() => GcwCoordinateField(/* … */),
  UnitFieldKind() => _dropdown(c, [/* Einheiten mit Symbol */]),
  AlphabetFieldKind() => _dropdown(c, [/* Alphabete */]),
};
```

```dart
// packages/gcw_server/lib/src/openapi.dart (Auszug)
Map<String, Object?> fieldSchema(FieldSpec field) => {
  ...switch (field.kind) {
    TextFieldKind() || CoordinateFieldKind() => {'type': 'string'},
    IntegerFieldKind(:final min, :final max) => {
      'type': 'integer',
      'minimum': ?min,
      'maximum': ?max,
    },
    DecimalFieldKind() => {'type': 'number'},
    FlagFieldKind() => {'type': 'boolean'},
    ChoiceFieldKind(:final options) => _enum([for (final o in options) o.id]),
    // … Multi, Unit, Alphabet …
  },
  'default': ?field.defaultValue,
};
```

Das Zeichen `?` vor `min` ist ein *Null-aware-Element*: Das Schlüssel-Wert-Paar wird nur aufgenommen, wenn
der Wert nicht `null` ist. Warum `switch` und keine `Map<Type, ...>`? Bei einem `switch` über eine `sealed`
Klasse bricht der **Build**, wenn eine Art fehlt. Eine `Map` würde erst zur Laufzeit scheitern
([ARC-029](../../spec/01-architektur.md)). Mehr zur App-Seite steht in [Kapitel 55](55-ui.md), mehr zum
Server in [Kapitel 65](65-server.md).

Der Zustand der Eingabefelder (Texte in den Controllern, die gewählte Option) liegt **nicht** im Kern,
sondern in `ToolForm` ([`tool_form.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_form.dart)). Das ist
ein `ChangeNotifier` der App. Er wandelt Controller und Auswahl über `values()` in die Rohwerte um und
prüft **nichts**. Der Kommentar dort sagt es deutlich: `1,5` wird zu `1.5`, `abc` bleibt Text, und der Kern
meldet dann `error_field_type` für genau dieses Feld.

## 11. Neue Feldart hinzufügen: vier Stellen, der Compiler führt dich

Eine neue Feldart ist selten und absichtlich breit ([ARCH-014](../../spec/18-architekturqualitaet.md),
Checkliste CHK-040): Sie ändert, wie *alle* Tools Eingaben sehen können. Der Prototyp nennt in
[DELTA-032](../../spec/13-ui-delta.md) als Kandidaten `dateTime`, `stringList` und `keyValues`. Sie folgen
mit dem ersten Tool, das sie braucht. Das folgende Beispiel ist eine **Skizze** und steht so nicht im
Prototyp:

```mermaid
%% caption: Die vier Stellen einer neuen Feldart. Nach Schritt 1 zeigt der Compiler die übrigen drei als Fehler.
flowchart TB
  A["1. fields.dart: Klasse und Fall in _check"]
  B["2. tool_form.dart: Startwert und Rohwert"]
  C["3. field_renderer.dart: Widget in buildField"]
  D["4. openapi.dart: Schema in fieldSchema"]
  E["Tests: fields_test und field_renderer_test"]
  A --> B
  A --> C
  A --> D
  B --> E
  C --> E
  D --> E
```

**Stelle 1, Kern.** Neue `final class` in `fields.dart`, dazu ein Fall in `_check` und, wenn der Wertetyp neu
ist, ein Getter in `FieldValues`:

```dart
// Skizze, nicht im Prototyp: packages/gcw_core/lib/src/fields.dart
final class DateFieldKind extends FieldKind {
  const DateFieldKind();
}

// in _check:
case DateFieldKind():
  return value is String && DateTime.tryParse(value) != null
      ? Ok(value)
      : _error('error_field_type', id);

// in FieldValues:
DateTime date(String id) => DateTime.parse(_values[id]! as String);
```

Sobald die Klasse existiert, melden alle Stellen mit einem `switch` über `FieldKind` einen Fehler (`The
type 'FieldKind' is not exhaustively matched`). Das sind in der App `ToolForm` (zwei `switch`, Konstruktor und
`_raw`), `buildField` und im Server `fieldSchema`.

**Stelle 2, App-Zustand.** `ToolForm`: Startwert im Konstruktor, Rohwert in `_raw`.

**Stelle 3, App-Widget.** Ein Fall in `buildField`, möglichst mit einer eigenen kleinen Datei unter
`gcw_app/lib/src/fields/`, damit `field_renderer.dart` kurz bleibt. Die Tool-Seite selbst darf dabei nicht
angefasst werden, das prüft [`architecture_app_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/architecture_app_test.dart).

**Stelle 4, Server.** Ein Fall in `fieldSchema`.

Danach sind **Tests** nötig: ein Fall in der Tabelle von `fields_test.dart` (gültiger und ungültiger Wert),
und der generische Test in `field_renderer_test.dart` deckt jedes Tool mit der neuen Art automatisch ab,
sobald eines sie benutzt ([Kapitel 60](60-tests.md)). Ein Tool-Ordner wird für die neue Feldart nicht
angefasst. Ein Tool, das sie braucht, schreibt einfach `FieldSpec('start', 'x.start', DateFieldKind())`.

> **Achtung beim Compiler-Schutz.** Er greift nur dort, wo ein `switch` **ohne** `default` oder `_`
> geschrieben ist ([ARC-029](../../spec/01-architektur.md), [ARCH-015](../../spec/18-architekturqualitaet.md)).
> Ein `_ =>` am Ende verschluckt die neue Art stillschweigend. Im Prototyp hat der Test
> `registry_coverage_test.dart` so einen Joker (Abschnitt 13).

## 12. Warum kein `ValueNotifier` im Kern (ADR-0042)

Die UI-Spezifikation schlägt für Eingabefelder vor, dass jedes Feld ein eigenes Objekt ist, das sich selbst
beobachtbar macht: `ToolField<T> extends ValueNotifier<T>` (FW-9 und FW-11 in der UI-Spezifikation). Das
klingt bequem, denn ein Widget kann das Feld direkt beobachten. [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)
hat drei Optionen verglichen:

| Option | Deckt ab | Problem |
|---|---|---|
| a) `FieldSpec` + sealed `FieldKind`, zentrale Prüfung im Kern (gewählt) | T1, T5, U2, Q1, P2 | Eingabezustand muss in der App liegen |
| b) `ToolField<T> extends ValueNotifier` | U2, Q1 | **P2 verletzt:** `ValueNotifier` ist ein Flutter-Typ, der Server baut nicht mehr |
| c) wie bisher `parse` je Tool | T1, P2 | 800 Typprüfungen von Hand, Fehlercodes driften |

`ValueNotifier` und `ChangeNotifier` kommen aus `package:flutter/foundation.dart`. Ein Kern, der sie
importiert, braucht das Flutter-SDK, und ein reines Dart-Programm wie `gcw_server` könnte ihn nicht mehr
laden ([Kapitel 10](10-architektur.md), Abschnitt 5). Das ist ein K.-o.-Kriterium nach der Bewertungsreihenfolge
in AGENTS 5.1. Eine eigene Mini-Beobachter-Klasse im Kern (so hatte es der frühere Entwurf in
[ADR-0021](../../adr/ADR-0021-kern-infrastruktur.md) vorgesehen) wäre zusätzlicher Code ohne Nutzen, denn der
Kern braucht keine Beobachtung: Er bekommt fertige Werte und rechnet.

Was die Nutzerin sieht, bleibt dasselbe. Die Widgets sind die der UI-Spezifikation, nur der Ort des
Zustands ist ein anderer: nicht im Feld, sondern in `ToolForm` der App. Diese Abweichung ist als
[DELTA-032](../../spec/13-ui-delta.md) festgehalten. `ToolForm` ist dabei **ohne Widget testbar**
([`tool_form_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/tool_form_test.dart)). Das war auch ein Ziel
([Q2](../../anforderungen.md)).

## 13. Wo Spezifikation und Prototyp auseinanderlaufen

| Stelle | Befund |
|---|---|
| [TOOL-004](../../spec/02-tool.md): Feld-IDs dürfen nicht mit `_` beginnen und nicht `member`, `mode`, `format`, `subtype` heißen | Erfüllt: Der Test „Feld-IDs: kein _ am Anfang, keine reservierten Namen (TOOL-004)“ in `fields_test.dart` prüft alle Definitionen. `validateValues` und der Generator prüfen es nicht. |
| `FlagFieldKind` | Rendert (`SwitchListTile`), prüft (`fields_test.dart`) und hat ein OpenAPI-Schema, wird aber von keinem der elf Tools benutzt. |
| Koordinaten-Untertyp | Erfüllt: `validateValues` prüft `subtype` gegen `subtypes` des Formats (`error_choice_unknown`), fehlt er, gilt der erste Untertyp. |
| [ARC-029](../../spec/01-architektur.md) / [ARCH-015](../../spec/18-architekturqualitaet.md): `switch` über `sealed` ohne `default` | `registry_coverage_test.dart` nutzt in einem `switch` über `field.kind` den Joker `_ => const <String>[]`. Eine neue Feldart bräuchte dort nur Optionen, wenn sie welche hat; der Joker verschweigt aber den Fall. Der Test ist kein Produktivcode, die Regel gilt dort laut Prüfweg („`dart analyze`“) trotzdem. |
| [UI-026](../../spec/05-ui.md): Kern und Server liefern den ungerundeten Wert | Entspricht dem Prototyp: `NumberOutput` trägt ein `num`, `formatNumber` kürzt nur die Anzeige. |
| [DELTA-032](../../spec/13-ui-delta.md): FW-9 kennt `dateTime`, `stringList`, `keyValues` | Fehlen im Prototyp absichtlich (A-24). |

Weiter mit [Kapitel 15](15-generator.md): Wie aus den Ordnern die Listen `toolDefinitions`, `unitCategories`
und die übrigen generierten Dateien entstehen.
