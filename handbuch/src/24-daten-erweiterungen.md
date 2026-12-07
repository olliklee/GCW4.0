# 24 · HowTo: Einheiten, Konstanten, Alphabete
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: T1, T3, T4, U7, P2
Verbindlich: [`spec/17-erweiterungen.md`](../../spec/17-erweiterungen.md) (EXT-038, EXT-039, EXT-040, EXT-041, EXT-003, EXT-007, EXT-008, EXT-032), [`spec/02-tool.md`](../../spec/02-tool.md) (TOOL-023, TOOL-035, TOOL-043), [`spec/03-zustand.md`](../../spec/03-zustand.md) (STATE-029), [ADR-0036](../../adr/ADR-0036-erweiterungspunkte.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

**Worum es geht und was du danach kannst.** Drei Arten von Wissen kommen in sehr vielen Tools vor: **Einheiten**
(Meter, Meile, Grad Celsius), **Konstanten** (π, Lichtgeschwindigkeit) und **Alphabete** (A bis Z, aber auch Ä, Ö, Ü, ß
oder Æ, Ø, Å). Im Bestand stecken sie als Listen mitten im Code einzelner Tools und werden von über zehn Tools
mitbenutzt. Im Neubau sind sie **reine Daten** in einer Beitragsdatei `contrib/<punkt>.dart`. Der Generator sammelt alle
Beiträge, und jedes Tool nutzt sie über eine **Feldart** (`UnitFieldKind`, `AlphabetFieldKind`) oder über die
generierte Liste. Dieses Kapitel zeigt für jeden der drei Punkte, wie du einen Eintrag ergänzt, und erklärt dabei die
Umrechnung mit `factor` und `offset` einschließlich Fahrenheit. Du lernst: eine **Einheit** ergänzen (Yard), eine
**Kategorie** in einem *anderen* Tool-Ordner anlegen (Geschwindigkeit) und sie in einem eigenen Tool nutzen, eine
**Konstante** ergänzen (goldener Schnitt), ein **Alphabet** ergänzen (Dänisch) und nachsehen, wie das Ganze im
OpenAPI-Dokument des Servers ankommt.

Pfade stehen relativ zu `refactoring/arc/prototype/`, Befehle sind für **Windows PowerShell** geschrieben.

## 1. Das gemeinsame Muster

Alle drei Punkte funktionieren gleich. Ein Beitrag ist eine Liste in einer Datei mit festem Namen. Der Generator
liest alle Dateien dieses Namens unter `tools/**/contrib/` und baut eine Liste:

| Erweiterungspunkt | Beitragsdatei | Liste in der Datei | Generierte Liste | Typ im Kern | Regel |
|---|---|---|---|---|---|
| Einheiten | `contrib/unit_categories.dart` | `unitCategoriesContributions` | `unitCategories` | `UnitCategory`, `UnitInfo` | [EXT-038](../../spec/17-erweiterungen.md) |
| Konstanten | `contrib/constants.dart` | `constantsContributions` | `constants` | `ConstantInfo` | [EXT-039](../../spec/17-erweiterungen.md) |
| Alphabete | `contrib/alphabets.dart` | `alphabetsContributions` | `alphabets` | `AlphabetInfo` | [EXT-040](../../spec/17-erweiterungen.md) |

Die Namensregel ist ein Vertrag mit dem Generator ([`tool/gen.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/tool/gen.dart)):
Aus `unit_categories` wird `unitCategories` und mit angehängtem `Contributions` der Name der Liste. Fehlt die Liste, bricht
der Generator mit `<datei>: Liste unitCategoriesContributions fehlt` ab.

```mermaid
%% caption: Einheiten, Konstanten und Alphabete: Beiträge aus mehreren Ordnern, eine generierte Liste, viele Nutzer
flowchart TB
  c1["unit_converter/contrib/unit_categories.dart"] --> gen["tool/gen.dart"]
  c2["average_speed/contrib/unit_categories.dart neu"] --> gen
  gen --> reg["unit_registry.g.dart: unitCategories"]
  reg --> val["Kern: validateValues prüft UnitFieldKind"]
  reg --> ui["App: Auswahl mit Symbol"]
  reg --> api["Server: Enum im OpenAPI"]
  reg --> def["unit_converter: Kategorien als Auswahl"]
```

**Warum ist das eine Definition `final` und manchmal `const`?** Eine `const`-Definition darf nur Konstanten enthalten.
Eine Liste, die der Generator zur Laufzeit zusammensetzt (`for (final c in unitCategories) …`), ist keine Konstante.
Darum ist `unitConverterDefinition` ein `final` ([TOOL-002](../../spec/02-tool.md)), `averageSpeedDefinition`
weiter unten aber ein `const`, weil es nur den **Namen** einer Kategorie (`'speed'`) kennt. Eine
`definition.dart` darf diese **reinen Datenlisten** über `<punkt>_registry.g.dart` importieren, **Listen mit Funktionen**
(Multitool-Decoder) aber nicht ([EXT-041](../../spec/17-erweiterungen.md), [TOOL-023](../../spec/02-tool.md)).

**Nach jedem Eintrag** gilt die Definition of Done für Beiträge ([`spec/17-erweiterungen.md`](../../spec/17-erweiterungen.md), Abschnitt 3):
Eintrag im richtigen Ordner, stabiler und eindeutiger Schlüssel ([EXT-007](../../spec/17-erweiterungen.md)), Texte in `en.arb`,
ein Test, `dart run tool/gen.dart --check` grün, und im Diff **keine** Datei der Oberfläche, des Routers oder der
`pubspec.yaml` ([EXT-008](../../spec/17-erweiterungen.md)).

## 2. Einheiten

### 2.1 Wie die Umrechnung funktioniert: `factor` und `offset`

Jede Kategorie hat eine **Basiseinheit**. Länge: der Meter. Temperatur: das Grad Celsius. Jede andere Einheit der Kategorie
beschreibt nur, wie man **in die Basiseinheit** umrechnet:

> `basis = wert · factor + offset`

Zwischen zwei Einheiten der Kategorie wird immer **über die Basis** gerechnet. Das spart Paarvergleiche: Bei 5 Einheiten
braucht man 5 Beschreibungen statt 20 Umrechnungsformeln. Der Code ist die Funktion `convertUnit`
([`src/units.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/units.dart)):

```dart
// packages/gcw_core/lib/src/units.dart
double convertUnit(double value, UnitInfo from, UnitInfo to) {
  final base = value * from.factor + from.offset;   // Quelle -> Basis
  return (base - to.offset) / to.factor;            // Basis -> Ziel
}
```

Die zweite Zeile ist die **Umkehrung** der Formel: Aus `basis = wert · factor + offset` folgt
`wert = (basis − offset) / factor`.

```mermaid
%% caption: convertUnit: über die Basiseinheit, erst in die Basis, dann ins Ziel
flowchart TB
  v["Wert 100 in Grad Celsius"] --> b1["basis = 100 mal 1 plus 0 = 100"]
  b1 --> b2["Wert im Ziel = (basis minus offset) durch factor"]
  b2 --> r["Fahrenheit: (100 plus 160/9) durch (5/9) = 212"]
```

**Lineare Einheiten** haben nur `factor` und `offset: 0` (Standard). Meter sind `factor: 1`, Kilometer `factor: 1000`,
die Meile `factor: 1609.344` („1 Meile sind 1609,344 Meter“). Bei **verschobenen Skalen**, die ihren Nullpunkt anderswo haben,
kommt der `offset` ins Spiel. Hier die Temperaturen aus
[`unit_categories.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/science/unit_converter/contrib/unit_categories.dart):

| Einheit | `factor` | `offset` | Herleitung |
|---|---|---|---|
| Grad Celsius (Basis) | 1 | 0 | ist die Basis |
| Kelvin | 1 | −273,15 | °C = K − 273,15 |
| Grad Fahrenheit | 5/9 | −160/9 | °C = (°F − 32) · 5/9 = °F · 5/9 − 32 · 5/9 = °F · 5/9 − 160/9 |

Fahrenheit ist die Stelle, an der viele stolpern. Die bekannte Formel lautet `(°F − 32) · 5/9`. Sie hat die Form
`(wert − 32) · 5/9`, das Modell will aber `wert · factor + offset`. Du multiplizierst die Klammer aus: `wert · 5/9 − 32 · 5/9`.
Damit ist `factor = 5/9` und `offset = −32 · 5/9 = −160/9`. Im Code steht das als `factor: 5 / 9, offset: -160 / 9`,
also **als Bruch**, nicht als gerundete Kommazahl. So bleibt die Rechnung so genau, wie `double` es erlaubt.

Zwei Beispiele zum Nachrechnen:

| Rechnung | Schritte | Ergebnis |
|---|---|---|
| 100 °C nach °F | Basis = 100 · 1 + 0 = 100; Ziel = (100 − (−160/9)) / (5/9) = (1060/9) / (5/9) | 212 °F |
| 0 °C nach K | Basis = 0; Ziel = (0 − (−273,15)) / 1 | 273,15 K |
| 100 °F nach °C | Basis = 100 · 5/9 + (−160/9) = 500/9 − 160/9 = 340/9 | 37,78 °C |

!shot[proto](proto-unit-converter "Einheiten umrechnen: 100 °C ergibt 212 °F")

Zwei Hinweise zur Genauigkeit und zu Grenzen:

- **Gleitkomma.** `100 °C → °F` ergibt in `double` `212.00000000000003`. Der Kern und der Server liefern den
  **ungerundeten** Wert; die App zeigt höchstens 12 gültige Stellen ohne Endnullen ([UI-026](../../spec/05-ui.md), `formatNumber`). Darum steht im UI-Test `'212'`,
  im Logiktest ein Vergleich mit `closeTo`.
- **Punkte statt Differenzen.** Das Modell rechnet **Punktwerte** (die Temperatur *ist* 37 °C). Eine **Differenz** (es ist 10 Grad
  wärmer) rechnet man ohne `offset`: 10 °C Unterschied sind 18 °F Unterschied, nicht 50 °F. Temperaturdifferenzen sind im Prototyp nicht modelliert.

### 2.2 Eine neue Einheit: das Yard

Ein Yard sind 0,9144 Meter. Das ist **eine Zeile** in der vorhandenen Länge-Kategorie.

**Schritt 1: die Zeile in die Beitragsdatei.** Hänge sie ans Ende der Länge-Liste, damit sich die Reihenfolge der
bestehenden Einheiten nicht verschiebt:

```dart
// packages/gcw_core/lib/tools/science/unit_converter/contrib/unit_categories.dart
UnitCategory('length', 'unit.length', [
  UnitInfo('meter', 'unit.meter', 'm', factor: 1),
  UnitInfo('kilometer', 'unit.kilometer', 'km', factor: 1000),
  UnitInfo('foot', 'unit.foot', 'ft', factor: 0.3048),
  UnitInfo('mile', 'unit.mile', 'mi', factor: 1609.344),
  UnitInfo('nautical_mile', 'unit.nautical_mile', 'sm', factor: 1852),
  UnitInfo('yard', 'unit.yard', 'yd', factor: 0.9144), // neu
]),
```

Die Parameter von `UnitInfo(key, labelKey, symbol, {factor, offset})`: `key` ist die stabile ID (Link, Verlauf, REST,
**eindeutig** in der Kategorie und besser im ganzen Punkt, weil das OpenAPI-Enum alle Einheiten sammelt), `labelKey` der
Textschlüssel des Namens, `symbol` das Kürzel, das die Oberfläche in Klammern anzeigt („Foot (ft)“).

**Schritt 2: die Texte.** In `packages/gcw_core/lib/tools/science/unit_converter/l10n/en.arb`:

```json
  "unit.yard": "Yard",
```

und deutsch am Ende von `packages/gcw_core/lib/l10n/app_de.arb`:

```json
  "unit.yard": "Yard",
```

**Schritt 3: Generator** (wegen des neuen Texts):

```powershell
cd refactoring\arc\prototype\packages\gcw_core
dart run tool/gen.dart
```

**Schritt 4: Tests.** Du ergänzt eine Falltabelle. Jede Zeile ist ein eigener Test:

```dart
// packages/gcw_core/test/units_yard_test.dart
import 'package:gcw_core/gcw_core.dart';
import 'package:test/test.dart';

import 'support/run_tool.dart';

typedef UnitCase = ({String from, String to, double value, double expected});

void main() {
  final cases = <UnitCase>[
    (from: 'yard', to: 'meter', value: 1, expected: 0.9144),
    (from: 'yard', to: 'foot', value: 1, expected: 3),
    (from: 'mile', to: 'yard', value: 1, expected: 1760),
  ];
  for (final c in cases) {
    test('${c.value} ${c.from} -> ${c.expected} ${c.to}', () async {
      final output = await runOk('unit_converter', {
        'category': 'length',
        'value': c.value,
        'from': c.from,
        'to': c.to,
      });
      expect((output as NumberOutput).value, closeTo(c.expected, 1e-9));
    });
  }
}
```

Die Kategorie `length` ist auch der Startwert der Definition. Du schreibst sie trotzdem hin, damit der Test seine Annahme zeigt.
Die Oberfläche braucht **keinen** neuen Test: Das Yard erscheint in den Auswahlen „From“ und „To“, weil `UnitFieldKind`
die Liste der Kategorie liest.

### 2.3 Eine neue Kategorie in einem anderen Tool-Ordner: Geschwindigkeit

Der Beitrag muss nicht in der Datei des Umrechners stehen. Im Beispiel entsteht ein neues Tool
`average_speed` (Durchschnittsgeschwindigkeit). Sein Ordner **steuert** die Kategorie `speed` bei und **nutzt** sie.
Der Umrechner bekommt die Kategorie dadurch, ohne dass du ihn anfasst.

Der Ordner (die Struktur eines Tools ist in [Kapitel 20](20-neues-tool.md) beschrieben):

```text
packages/gcw_core/lib/tools/science/average_speed/
├─ definition.dart
├─ model.dart
├─ run.dart
├─ contrib/
│  └─ unit_categories.dart     der Beitrag: die Kategorie speed
└─ l10n/
   └─ en.arb
```

**Der Beitrag.** Basis der Kategorie ist Meter pro Sekunde:

```dart
// packages/gcw_core/lib/tools/science/average_speed/contrib/unit_categories.dart
library;

import '../../../../src/units.dart';

/// Name ist Vertrag mit tool/gen.dart (<camelCase(punkt)>Contributions).
const List<UnitCategory> unitCategoriesContributions = [
  UnitCategory('speed', 'unit.speed', [
    UnitInfo('meter_per_second', 'unit.meter_per_second', 'm/s', factor: 1),
    UnitInfo('kilometer_per_hour', 'unit.kilometer_per_hour', 'km/h', factor: 1000 / 3600),
    UnitInfo('mile_per_hour', 'unit.mile_per_hour', 'mph', factor: 0.44704),
    UnitInfo('knot', 'unit.knot', 'kn', factor: 1852 / 3600),
  ]),
];
```

Wie kommen die Faktoren zustande? Ein Kilometer pro Stunde sind 1000 m in 3600 s, also `1000 / 3600` m/s. Ein Knoten ist
eine Seemeile (1852 m) pro Stunde, also `1852 / 3600`. Eine Meile pro Stunde sind exakt 0,44704 m/s. Alle haben
`offset: 0`, weil jede Geschwindigkeit bei 0 beginnt. Der Ausdruck `1000 / 3600` ist in Dart eine Konstante; die Liste darf
also `const` sein.

**Das Tool mit eigener Feldart.** `UnitFieldKind(category: 'length')` fordert eine Einheit **genau dieser** Kategorie, im
Unterschied zum Umrechner, der mit `categoryField` die Kategorie in einem anderen Feld wählen lässt:

| Variante | Bedeutung | Beispiel |
|---|---|---|
| `UnitFieldKind(category: 'length')` | die Kategorie steht fest | alle Längeneinheiten, im eigenen Tool |
| `UnitFieldKind(categoryField: 'category')` | die Kategorie steht im Feld `category` | Umrechner: die Einheiten folgen der Auswahl |

```dart
// packages/gcw_core/lib/tools/science/average_speed/definition.dart
library;

import '../../../src/fields.dart';
import '../../../src/tool.dart';

const averageSpeedDefinition = ToolDefinition(
  id: 'average_speed',
  titleKey: 'tool.average_speed',
  category: 'science',
  body: FormBody([
    FieldSpec('distance', 'average_speed.distance', DecimalFieldKind(), defaultValue: 100.0),
    FieldSpec(
      'distance_unit',
      'average_speed.distance_unit',
      UnitFieldKind(category: 'length'),
      defaultValue: 'kilometer',
    ),
    FieldSpec('hours', 'average_speed.hours', DecimalFieldKind(), defaultValue: 2.0),
    FieldSpec(
      'speed_unit',
      'average_speed.speed_unit',
      UnitFieldKind(category: 'speed'),
      defaultValue: 'kilometer_per_hour',
    ),
  ]),
  keywords: ['average_speed.keywords'],
  groups: ['group.science'],
  order: 30,
);
```

Die Definition importiert **nichts** aus dem Erweiterungspunkt. `UnitFieldKind(category: 'speed')` ist nur ein Name. Die
Liste braucht erst `run.dart`. Darum bleibt die Definition `const`.

```dart
// packages/gcw_core/lib/tools/science/average_speed/model.dart
library;

final class AverageSpeedModel {
  final double distance;
  final String distanceUnit;
  final double hours;
  final String speedUnit;
  const AverageSpeedModel(this.distance, this.distanceUnit, this.hours, this.speedUnit);
}
```

```dart
// packages/gcw_core/lib/tools/science/average_speed/run.dart
library;

import '../../../src/fields.dart';
import '../../../src/job.dart';
import '../../../src/result.dart';
import '../../../src/tool.dart';
import '../../../src/units.dart';
import '../../../unit_registry.g.dart';
import 'definition.dart';
import 'model.dart';

final class AverageSpeedTool extends CalcTool<AverageSpeedModel> {
  const AverageSpeedTool();

  @override
  ToolDefinition get definition => averageSpeedDefinition;

  @override
  AverageSpeedModel create(FieldValues values) => AverageSpeedModel(
    values.decimal('distance'),
    values.unit('distance_unit'),
    values.decimal('hours'),
    values.unit('speed_unit'),
  );

  @override
  Result<ToolOutput> run(AverageSpeedModel model, RunContext ctx) {
    if (model.hours <= 0) {
      return const Err(
        AppException('error_average_speed_time', fields: {'field': 'hours'}),
      );
    }
    // Die Einheiten sind vom Kern geprüft; firstWhere findet sie sicher.
    final length = unitCategories.firstWhere((c) => c.key == 'length');
    final speed = unitCategories.firstWhere((c) => c.key == 'speed');
    final meters = convertUnit(
      model.distance,
      length.unitByKey(model.distanceUnit),
      length.unitByKey('meter'),
    );
    final metersPerSecond = meters / (model.hours * 3600);
    return Ok(NumberOutput(convertUnit(
      metersPerSecond,
      speed.unitByKey('meter_per_second'),
      speed.unitByKey(model.speedUnit),
    )));
  }
}

ToolEntry createEntry() => const ToolEntry(AverageSpeedTool());
```

Die Rechnung in Worten: Strecke in Meter umrechnen, durch die Zeit in Sekunden teilen (das ergibt Meter pro Sekunde, die
Basis der Kategorie `speed`) und von dort in die gewünschte Einheit umrechnen. Die Zeit null oder negativ ist ein
**erwarteter Eingabefehler** mit dem Feld `hours` ([ERR-002](../../spec/06-fehler.md), [UI-025](../../spec/05-ui.md)),
keine Ausnahme und keine stille `0`. Das Tool importiert `unit_registry.g.dart`, nicht den Beitrag eines anderen Ordners. Der
Architekturtest erlaubt das, weil die generierte Datei kein Tool-Ordner ist.

**Texte.** Alle Schlüssel des Beitrags stehen im `l10n/en.arb` desselben Ordners:

```json
{
  "tool.average_speed": "Average speed",
  "average_speed.keywords": "speed tempo average velocity",
  "average_speed.distance": "Distance",
  "average_speed.distance_unit": "Distance unit",
  "average_speed.hours": "Time (hours)",
  "average_speed.speed_unit": "Speed unit",
  "error_average_speed_time": "The time must be greater than zero.",
  "unit.speed": "Speed",
  "unit.meter_per_second": "Meter per second",
  "unit.kilometer_per_hour": "Kilometer per hour",
  "unit.mile_per_hour": "Mile per hour",
  "unit.knot": "Knot"
}
```

Deutsch an `packages/gcw_core/lib/l10n/app_de.arb` anhängen (Komma an der bisher letzten Zeile beachten):

```json
  "tool.average_speed": "Durchschnittsgeschwindigkeit",
  "average_speed.distance": "Strecke",
  "average_speed.distance_unit": "Einheit der Strecke",
  "average_speed.hours": "Zeit (Stunden)",
  "average_speed.speed_unit": "Einheit der Geschwindigkeit",
  "error_average_speed_time": "Die Zeit muss größer als null sein.",
  "unit.speed": "Geschwindigkeit",
  "unit.meter_per_second": "Meter pro Sekunde",
  "unit.kilometer_per_hour": "Kilometer pro Stunde",
  "unit.mile_per_hour": "Meile pro Stunde",
  "unit.knot": "Knoten"
```

**Generator.**

```powershell
cd refactoring\arc\prototype\packages\gcw_core
dart run tool/gen.dart
```

Die Ausgabe zeigt jetzt `unit_categories=2` (zwei Beitragsdateien) und ein Tool mehr. Der Generator hat zwei neue Zeilen
in `unit_registry.g.dart` (die zweite Beitragsdatei) und je einen Eintrag in `tool_summaries.g.dart` und
`tool_entries.g.dart` erzeugt.

**Reihenfolge beachten.** Der Generator sammelt Beiträge in **Pfadreihenfolge** ([TOOL-035](../../spec/02-tool.md)).
`average_speed` steht alphabetisch **vor** `unit_converter`. Die Kategorie „Speed“ erscheint daher in der
Kategorie-Auswahl des Umrechners **vor** „Length“. Der Startwert (`length`) bleibt davon unberührt. Eine ausdrückliche
Reihenfolge (`order`) kennt der Prototyp für Einheiten nicht ([EXT-032](../../spec/17-erweiterungen.md) fordert sie im Zielbild).
Willst du „Speed“ hinten, gibst du dem Ordner einen Namen, der später im Alphabet kommt. Das ist ein Behelf, kein Ziel.

**Tests.**

```dart
// packages/gcw_core/test/average_speed_test.dart
import 'package:gcw_core/gcw_core.dart';
import 'package:test/test.dart';

import 'support/run_tool.dart';

void main() {
  test('100 km in 2 h -> 50 km/h (Startwerte der Einheiten)', () async {
    final output = await runOk('average_speed', {'distance': 100, 'hours': 2});
    expect((output as NumberOutput).value, closeTo(50, 1e-9));
  });

  test('1 Meile in 1 h -> 1 mph', () async {
    final output = await runOk('average_speed', {
      'distance': 1,
      'distance_unit': 'mile',
      'hours': 1,
      'speed_unit': 'mile_per_hour',
    });
    expect((output as NumberOutput).value, closeTo(1, 1e-9));
  });

  test('0 Stunden -> error_average_speed_time am Feld hours', () async {
    final error = await runErr('average_speed', {'distance': 1, 'hours': 0});
    expect(error.code, 'error_average_speed_time');
    expect(error.fields['field'], 'hours');
  });

  test('Meter ist keine Geschwindigkeit -> error_choice_unknown', () async {
    final error = await runErr('average_speed', {'speed_unit': 'meter'});
    expect(error.code, 'error_choice_unknown');
    expect(error.fields['field'], 'speed_unit');
  });

  test('der Umrechner kennt die neue Kategorie ohne Änderung', () async {
    final output = await runOk('unit_converter', {
      'category': 'speed',
      'value': 36,
      'from': 'kilometer_per_hour',
      'to': 'meter_per_second',
    });
    expect((output as NumberOutput).value, closeTo(10, 1e-9));
  });
}
```

Der letzte Test ist der Beweis für das Muster: Du hast den Umrechner **nicht** angefasst, und er rechnet bereits
Geschwindigkeiten. Er prüft auch die Feldprüfung der Einheit: Eine Einheit aus der falschen Kategorie
lehnt der Kern ab. Der UI-Test ist der generische aus `field_renderer_test.dart`, der jedes Tool öffnet und für jedes Feld
ein Widget sucht ([TEST-006](../../spec/08-tests.md)). Ein fachlicher UI-Test ist optional.

**REST und OpenAPI.** Nach dem Neustart des Servers:

```powershell
'{"distance":100,"hours":2}' | curl.exe -s -X POST http://127.0.0.1:8080/tools/average_speed -H "Content-Type: application/json" --data-binary "@-"
```

Antwort: `{"type":"number","value":50}` (oder eine Zahl mit Rundungsrest wie `50.00000000000001`: Der Server rundet nicht).

### 2.4 Das Enum im OpenAPI

Der Server kennt die Feldart und baut daraus das Schema ([`openapi.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/openapi.dart), `fieldSchema`).
Jede Einheit wird so zu einem erlaubten Wert eines Enums. Du schreibst dafür **nichts**:

```powershell
(Invoke-RestMethod http://127.0.0.1:8080/openapi.json).paths.'/tools/average_speed'.post.requestBody.content.'application/json'.schema.properties.speed_unit | ConvertTo-Json
```

```json
{
  "type": "string",
  "enum": ["meter_per_second", "kilometer_per_hour", "mile_per_hour", "knot"],
  "default": "kilometer_per_hour"
}
```

(Die tatsächliche Ausgabe von `ConvertTo-Json` ist mehrzeilig eingerückt; der Inhalt ist derselbe.) Beim Umrechner ist das
Feld `from` ein `UnitFieldKind(categoryField: …)`. Weil die Kategorie erst zur Laufzeit feststeht, listet das Enum
**alle** Einheiten **aller** Kategorien, auch `yard` und `knot`. Die genaue Prüfung (passt die Einheit zur gewählten
Kategorie?) macht der Kern und antwortet sonst mit HTTP 422 und `error_choice_unknown`. Deshalb sollen Einheiten-Schlüssel auch
**kategorieübergreifend eindeutig** sein, sonst enthält das Enum Dubletten.

### 2.5 Angefasste Dateien

| Fall | Dateien |
|---|---|
| Yard (nur Einheit) | `unit_converter/contrib/unit_categories.dart` (eine Zeile), `unit_converter/l10n/en.arb`, `lib/l10n/app_de.arb`, ein Test |
| Geschwindigkeit (Kategorie + Tool) | neuer Ordner `tools/science/average_speed/` (mit `contrib/unit_categories.dart` und `l10n/en.arb`), `lib/l10n/app_de.arb`, ein Test; `unit_converter` **unverändert** |

## 3. Konstanten

Eine **Konstante** ist ein Datensatz `ConstantInfo` ([`src/constants.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/constants.dart)):

| Feld | Bedeutung |
|---|---|
| `key` | stabile ID (Positionsargument 1) |
| `labelKey` | Textschlüssel des Namens (Positionsargument 2) |
| `group` | Gruppe zur Anzeige, im Prototyp `mathematical` oder `physical` |
| `symbol` | Zeichen (π, c, N_A) |
| `value` | der Wert **als Text**, damit keine Stelle verloren geht |
| `unit` | Einheit als Text, leer bei einheitenlosen Konstanten |

Der Wert ist Text und keine Zahl, weil eine `double`-Zahl nur etwa 15 bis 17 Stellen genau ist. π mit 21 Stellen oder
`6.02214076 × 10^23` lässt sich damit nicht darstellen. Als Text bleibt jede Stelle erhalten ([EXT-039](../../spec/17-erweiterungen.md)).

!shot[proto](proto-constants "Konstanten: Auswahl und Anzeige mit Symbol, Wert und Einheit")

### 3.1 Eine neue Konstante: der goldene Schnitt

**Schritt 1: der Datensatz.** In `packages/gcw_core/lib/tools/science/constants/contrib/constants.dart` ans Ende der Liste:

```dart
// packages/gcw_core/lib/tools/science/constants/contrib/constants.dart
const List<ConstantInfo> constantsContributions = [
  // ... pi, e, speed_of_light, avogadro (unverändert) ...
  ConstantInfo(
    'golden_ratio',
    'constant.golden_ratio',
    group: 'mathematical',
    symbol: 'φ',
    value: '1.61803398874989484820',
  ),
];
```

**Schritt 2: die Texte.** `constants/l10n/en.arb`: `"constant.golden_ratio": "Golden ratio",`, in `app_de.arb`:
`"constant.golden_ratio": "Goldener Schnitt",`.

**Schritt 3: Generator.** Die Konstanten-Definition liest `constants` aus der generierten Liste. Nach dem Lauf ist
`golden_ratio` in der Auswahl, im Kern (die Option ist gültig) und im OpenAPI-Enum:

```powershell
cd refactoring\arc\prototype\packages\gcw_core
dart run tool/gen.dart
```

**Schritt 4: Tests.**

```dart
// packages/gcw_core/test/constant_golden_ratio_test.dart
import 'package:gcw_core/gcw_core.dart';
import 'package:test/test.dart';

import 'support/run_tool.dart';

void main() {
  test('golden_ratio -> φ = 1.61803398874989484820', () async {
    final output = await runOk('constants', {'constant': 'golden_ratio'});
    expect((output as TextOutput).value, 'φ = 1.61803398874989484820');
  });
}
```

UI-Test (wie der vorhandene „Konstanten: Auswahl zeigt Wert“):

```dart
// packages/gcw_app/test/constant_golden_ratio_ui_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'support/pump.dart';

void main() {
  testWidgets('Konstanten: goldener Schnitt', (tester) async {
    await pumpTool(tester, 'constants');
    await choose(tester, 'constant', 'Golden ratio');
    await run(tester);
    expect(find.text('φ = 1.61803398874989484820'), findsOneWidget);
  });
}
```

### 3.2 Konstanten aus einem anderen Tool-Ordner

Ein anderes Tool (zum Beispiel ein künftiges Tool „Irrationale Zahlen“) kann **eigene** Konstanten beisteuern, ohne die Datei
des Konstanten-Tools anzufassen. Es legt in seinem Ordner eine Datei `contrib/constants.dart` mit derselben Listenform an:

```dart
// packages/gcw_core/lib/tools/numbers/irrational_numbers/contrib/constants.dart (Beispiel)
library;

import '../../../../src/constants.dart';

const List<ConstantInfo> constantsContributions = [
  ConstantInfo('sqrt2', 'constant.sqrt2', group: 'mathematical', symbol: '√2', value: '1.41421356237309504880'),
];
```

Der Generator sammelt beide Dateien in `constants`, das Konstanten-Tool zeigt alle. Bei sehr langen Werten (Pi mit Millionen
Stellen) ist ein Dart-Literal falsch: Daten über 100 KB gehören als Asset geladen ([TOOL-021](../../spec/02-tool.md),
[Kapitel 22](22-symboltabellen.md)).

## 4. Alphabete

Ein **Alphabet** ist ein `AlphabetInfo(key, labelKey, values, {caseSensitive})` ([`src/alphabets.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/alphabets.dart)):
eine Abbildung von Zeichen auf Zahlenwerte. Das Tool „Buchstabenwerte“ nutzt ein Feld `AlphabetFieldKind()`, die App zeigt dafür eine
Auswahl, und der Kern prüft, dass die gewählte ID existiert.

!shot[proto](proto-alphabet-values "Buchstabenwerte: GRÜSSE im deutschen Alphabet")

Zwei Eigenschaften der Methode `valueOf` sind wichtig. Sie schlägt **erst das Zeichen selbst** nach und, wenn
`caseSensitive` falsch ist, danach die Großform. Das Zeichen `ß` bleibt so ein eigener Schlüssel (die Großform wäre
`SS` und stünde nie im Alphabet). Und ein Zeichen, das im Alphabet fehlt, liefert `null`; das Tool zählt es dann nicht, nennt aber
die Anzahl in der Ausgabe, damit nichts unbemerkt verschwindet ([ERR-004](../../spec/06-fehler.md)).

### 4.1 Ein neues Alphabet: Dänisch

Das dänische Alphabet hat nach dem Z noch Æ, Ø und Å. Die Beitragsdatei steht im Ordner von „Buchstabenwerte“. Dort gibt es
die Latein-Basis `_latin` (A = 1 bis Z = 26), die du wiederverwenden kannst, weil sie in **derselben Datei** liegt:

```dart
// packages/gcw_core/lib/tools/crypto/alphabet_values/contrib/alphabets.dart
final List<AlphabetInfo> alphabetsContributions = [
  AlphabetInfo('az', 'alphabet.az', _latin),
  AlphabetInfo('de', 'alphabet.de', {..._latin, 'Ä': 27, 'Ö': 28, 'Ü': 29, 'ß': 30}),
  AlphabetInfo('da', 'alphabet.da', {..._latin, 'Æ': 27, 'Ø': 28, 'Å': 29}), // neu
];
```

`{..._latin, 'Æ': 27}` ist ein Map-Literal mit **Spread**: `..._latin` kopiert alle Einträge der Basis, die weiteren Paare kommen
dazu. Die Liste ist `final` und nicht `const`, weil `_latin` mit einer `for`-Schleife gebaut wird, was in einem
konstanten Ausdruck nicht geht.

Texte: `"alphabet.da": "Danish (A–Z, Æ, Ø, Å)"` in `alphabet_values/l10n/en.arb`, `"alphabet.da": "Dänisch (A–Z, Æ, Ø, Å)"` in
`app_de.arb`. Danach den Generator laufen lassen.

Der Test zeigt die zwei Eigenschaften: Das Zeichen zählt nur im dänischen Alphabet, und Kleinbuchstaben werden über die Großform gefunden.

```dart
// packages/gcw_core/test/alphabet_danish_test.dart
import 'package:gcw_core/gcw_core.dart';
import 'package:test/test.dart';

import 'support/run_tool.dart';

void main() {
  test('ÆB mit da = 27 2 = 29', () async {
    final output = await runOk('alphabet_values', {'input': 'ÆB', 'alphabet': 'da'});
    expect((output as TextOutput).value, '27 2 = 29');
  });

  test('klein: æb mit da = 27 2 = 29', () async {
    final output = await runOk('alphabet_values', {'input': 'æb', 'alphabet': 'da'});
    expect((output as TextOutput).value, '27 2 = 29');
  });

  test('Æ zählt nicht im Standardalphabet, der Hinweis nennt es', () async {
    final output = await runOk('alphabet_values', {'input': 'Æ', 'alphabet': 'az'});
    expect((output as TextOutput).value, contains('+1'));
  });
}
```

Gehört ein Alphabet in den Ordner eines **anderen** Tools, legst du dort `contrib/alphabets.dart` mit der Liste
`alphabetsContributions` an. `_latin` ist dann nicht erreichbar, denn der Unterstrich macht es *privat* für seine Datei. Du schreibst die
Basis neu oder legst gemeinsamen Code nach `tools/crypto/_common/` ([ARC-008](../../spec/01-architektur.md)).

> **Eigene Alphabete der Nutzer sind keine Beiträge.** Ein Alphabet, das jemand in der App selbst anlegt, ist
> Nutzerdatei und liegt im Speicher unter `v1/tool_data/shared/<art>`, nicht im Code ([STATE-029](../../spec/03-zustand.md)). Es ergänzt
> die Liste der Beiträge zur Laufzeit. Das ist im Prototyp nicht umgesetzt (Zielbild).

### 4.2 Angefasste Dateien

| Datei | Änderung |
|---|---|
| `packages/gcw_core/lib/tools/crypto/alphabet_values/contrib/alphabets.dart` | ein `AlphabetInfo` |
| `packages/gcw_core/lib/tools/crypto/alphabet_values/l10n/en.arb` | `alphabet.da` |
| `packages/gcw_core/lib/l10n/app_de.arb` | Übersetzung (freiwillig) |
| `packages/gcw_core/test/alphabet_danish_test.dart` | neuer Test |

Die Definition von „Buchstabenwerte“ bleibt unverändert: Ihr Feld `AlphabetFieldKind()` liest die generierte Liste, und das OpenAPI-Enum
von `alphabet` ist danach `["az", "de", "da"]`.

## 5. Typische Fehler und Meldungen

| Symptom | Ursache | Behebung |
|---|---|---|
| `<datei>: Liste unitCategoriesContributions fehlt` | die Liste in der Beitragsdatei heißt anders | Namen nach dem Schema `<camelCase(punkt)>Contributions` |
| Auswahl zeigt `unit.yard` im Klartext | Text fehlt oder Generator nicht neu gelaufen | `en.arb` ergänzen, `dart run tool/gen.dart` |
| `error_choice_unknown` beim Test | Einheit gehört nicht zur gewählten Kategorie, oder der Schlüssel ist falsch geschrieben | Kategorie im Test mitgeben, Schlüssel prüfen |
| Ergebnis falsch um den Faktor 1000 | `factor` vertauscht (Meter pro Einheit, nicht Einheiten pro Meter) | `factor` heißt „so viele Basiseinheiten ist **eine** Einheit“ |
| Fahrenheit-Ergebnis um 32 verschoben | `offset` ohne den Faktor multipliziert (`-32` statt `-160/9`) | Klammer ausmultiplizieren, Abschnitt 2.1 |
| `registry_coverage_test`: Text fehlt für `unit.knot` | Text der neuen Einheit nur in der deutschen Datei | Quelle ist `l10n/en.arb`, nicht `app_de.arb` |
| Architekturtest „importiert Logik“ | `definition.dart` importiert eine Funktionsdatei | nur `*_registry.g.dart` (reine Daten), Abschnitt 1 |
| Ausdruck in `const`-Liste „ist keine Konstante“ | `for`-Schleife oder Funktionsaufruf in einer Konstante | die Liste `final` statt `const` machen |

**Richtig und falsch:**

```dart
// FALSCH: eigene Einheitenliste im Tool (EXT-038)
const speedUnits = {'kmh': 3.6, 'mph': 2.23694};

// FALSCH: factor als gerundete Dezimalzahl, Genauigkeit geht verloren
UnitInfo('fahrenheit', 'unit.fahrenheit', '°F', factor: 0.5555556, offset: -17.77778)

// RICHTIG: Beitrag mit Brüchen
UnitInfo('fahrenheit', 'unit.fahrenheit', '°F', factor: 5 / 9, offset: -160 / 9)
```

## 6. Zusammenfassung

| Aufgabe | Szenario | Dateien |
|---|---|---|
| Einheit ergänzen | Art A (Daten) | eine Zeile in `contrib/unit_categories.dart`, Texte, Test |
| Kategorie in anderem Ordner | Art A + eigenes Tool | `contrib/unit_categories.dart` im Ordner des Nutzers, Texte, Test |
| Konstante ergänzen | Art A | ein Datensatz in `contrib/constants.dart`, Texte, Test |
| Alphabet ergänzen | Art A | ein `AlphabetInfo` in `contrib/alphabets.dart`, Texte, Test |

In keinem Fall änderst du eine Oberfläche, einen Router, eine zentrale Liste oder die `pubspec.yaml`
([EXT-008](../../spec/17-erweiterungen.md)). Den Überblick über alle Erweiterungspunkte mit Entscheidungsbaum gibt
[Kapitel 58](58-erweiterungen.md). Die Teilfelder von Koordinatenformaten und die Multitool-Decoder stehen in
[Kapitel 23](23-coord-multitool.md).
