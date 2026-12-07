# 21 · HowTo: Familien und Zahlenfolgen
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: T1, T3, T4, U2, P3
Verbindlich: [`spec/02-tool.md`](../../spec/02-tool.md) (TOOL-013, TOOL-034, TOOL-044), [`spec/17-erweiterungen.md`](../../spec/17-erweiterungen.md) (EXT-014, EXT-015, EXT-025, EXT-033, EXT-036, EXT-037), [ADR-0017](../../adr/ADR-0017-zahlenfolgen.md), [ADR-0036](../../adr/ADR-0036-erweiterungspunkte.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

**Worum es geht und was du danach kannst.** Viele Tools des Geocaching-Alltags sind eigentlich *eine* Bedienung
mit vielen Varianten: Es gibt Dutzende Zahlenfolgen (natürliche Zahlen, Fibonacci, Primzahlen, Quadratzahlen …),
und für jede möchte man dasselbe wissen: „Welche Zahl steht an Position n?“ und „An welcher Position kommt
dieser Wert vor?“. Das Projekt will, dass eine **neue Folge eine einzige Definition** ist und die beiden Abfragen
dann von selbst entstehen (Anforderung [T4](../../anforderungen.md)). Dieses Kapitel erklärt, wie das gebaut ist,
und führt dich Schritt für Schritt durch eine neue Folge, die **Quadratzahlen**. Danach weißt du, was eine
Familie ist, warum ihre Daten und ihre Funktionen in zwei Dateien stehen, welcher Test dich vor Vergesslichkeit
schützt und wie ein Deeplink wie `/tool/number_sequences/fibonacci` zustande kommt. Begriffe wie `sealed`,
`typedef` oder Record erklärt die [Dart- und Flutter-Referenz](96-dart-flutter-referenz.md).

Pfade stehen relativ zu `refactoring/arc/prototype/`, Befehle sind für **Windows PowerShell** geschrieben.

## 1. Was ist eine Familie?

Eine **Familie** ist ein Tool mit **Mitgliedern**. Das Tool hat eine feste ID (`number_sequences`), feste
Eingabefelder und eine feste Oberfläche. Welches Mitglied (welche Zahlenfolge) gerechnet wird, bestimmt ein
zusätzlicher Wert mit dem reservierten Schlüssel `member`. Jedes Mitglied hat eine stabile `id` (zum Beispiel
`fibonacci`) und einen Textschlüssel für die Anzeige. Das Mitglied ist **kein eigener Ordner und kein eigener
Registry-Eintrag** ([TOOL-001](../../spec/02-tool.md), [TOOL-034](../../spec/02-tool.md)).

In der App sieht die Nutzerin zuerst die Liste der Mitglieder und tippt eines an. Danach erscheinen die Felder, die
für alle Mitglieder gleich sind:

!shots[proto](proto-family-members "Zahlenfolgen: erst die Liste der Mitglieder"; proto-family-result "Fibonacci mit n = 10 ergibt 55")

Warum so und nicht ein Tool je Folge? Der Bestand von GC Wizard hat 185 solcher Mitglieder in der Registry
(Quelle: [TOOL-034](../../spec/02-tool.md)). Bei einem Tool je Folge müsste jede neue Folge Seite, Felder,
Texte und Tests selbst mitbringen, und eine kleine Änderung an der Oberfläche würde 185 Dateien betreffen. Mit
einer Familie steht die Oberfläche **einmal** da, und ein Mitglied ist ein Datensatz plus eine Funktion.

```mermaid
%% caption: Eine Familie: ein Tool, eine Oberfläche, viele Mitglieder
flowchart TB
  tool["Tool number_sequences"] --> members["Mitglieder als Daten"]
  tool --> fields["Gemeinsame Felder: query, index, value"]
  members --> m1["natural_numbers"]
  members --> m2["fibonacci"]
  members --> m3["primes"]
  members --> m4["squares neu"]
  fields --> nth["Abfrage n-te Zahl"]
  fields --> find["Abfrage Vorkommen suchen"]
  m1 --> run["Eine Rechenstelle: run.dart"]
  m2 --> run
  m3 --> run
  m4 --> run
  nth --> run
  find --> run
```

Es gibt **keine Familie für alles**. Gleichartige Bedienung ist die Bedingung. Hätte eine Gruppe von Folgen
eine andere Bedienung (zum Beispiel „Bereich ausgeben“ statt „n-te Zahl“), wäre das eine **zweite Familie**
und kein Sonderfall in der ersten ([EXT-015](../../spec/17-erweiterungen.md)). Mehr zur Abgrenzung in
[Kapitel 58](58-erweiterungen.md).

## 2. Wie es gebaut ist: Daten und Funktionen in getrennten Dateien

Der Ordner [`tools/numbers/number_sequences/`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/numbers/number_sequences/run.dart)
enthält die üblichen Dateien eines Tools (siehe [Kapitel 20](20-neues-tool.md)) und zwei zusätzliche:

| Datei | Inhalt | Darf importieren |
|---|---|---|
| `definition.dart` | Metadaten, `FamilyBody`, die gemeinsamen Felder | nur Daten (`members_data.dart`) |
| `members_data.dart` | `const List<Choice>`: ID und Textschlüssel je Mitglied | `src/fields.dart` |
| `members.dart` | `Map<String, SequenceFunction>`: ID → Rechenfunktion | `src/sequence_family.dart` |
| `model.dart`, `run.dart` | Modell und die **eine** Rechenstelle | alles im Tool-Ordner |
| `l10n/en.arb` | Titel, Mitgliedsnamen, Feldbeschriftungen, Fehlertexte | – |

Zuerst die **Daten**. Ein Mitglied ist ein `Choice(id, labelKey)`: eine stabile ID und ein Textschlüssel
([TOOL-044](../../spec/02-tool.md)). Die ID steht später in Links, im Verlauf, in gespeicherten Tabs und im REST-Aufruf.
Darum darf sie sich nie ändern.

```dart
// packages/gcw_core/lib/tools/numbers/number_sequences/members_data.dart
import '../../../src/fields.dart';

const List<Choice> numberSequenceMembers = [
  Choice('natural_numbers', 'member.natural_numbers'),
  Choice('fibonacci', 'member.fibonacci'),
  Choice('primes', 'member.primes'),
];
```

Dann die **Funktionen**. Eine Zahlenfolge ist nichts weiter als eine Funktion von der Position `n` (beginnend bei 0)
zum Wert. Dafür gibt der Kern einen Typnamen vor:

```dart
// packages/gcw_core/lib/src/sequence_family.dart
typedef SequenceFunction = num Function(int n);
```

`typedef` gibt einem Funktionstyp einen Namen. `num` ist der gemeinsame Oberbegriff von `int` und `double`; so
darf eine Folge ganze Zahlen oder Kommazahlen liefern. Die Zuordnung ID → Funktion steht in `members.dart`:

```dart
// packages/gcw_core/lib/tools/numbers/number_sequences/members.dart (Ausschnitt)
const Map<String, SequenceFunction> numberSequenceFunctions = {
  'natural_numbers': naturalNumber,
  'fibonacci': fibonacciNumber,
  'primes': nthPrime,
};

/// Natürliche Zahlen: Position 0 -> 1.
num naturalNumber(int n) => n + 1;
```

Warum zwei Dateien für etwas, das zusammengehört? `definition.dart` wird beim App-Start geladen, damit die
Tool-Liste und die Suche sofort stehen. Die Rechenfunktionen werden erst gebraucht, wenn jemand das Tool öffnet.
Würde `definition.dart` die Funktionen importieren, müsste die App beim Start den Code **aller** Tools laden und
die Lazy-Loading-Idee ([P4](../../anforderungen.md)) wäre dahin. Deshalb darf eine Definition nur Daten importieren
([TOOL-023](../../spec/02-tool.md), [ADR-0026](../../adr/ADR-0026-tool-begriff-shared-code.md)). Die Trennung kostet
eine zweite Datei und eine Regel: **Jede ID aus den Daten braucht genau eine Funktion.** Das prüft ein Test
(Abschnitt 6).

```mermaid
%% caption: Warum zwei Dateien: die Definition lädt nur Daten, die Funktionen kommen erst beim Öffnen
flowchart TB
  def["definition.dart"] --> data["members_data.dart Daten"]
  startup["App-Start: Liste und Suche"] --> def
  open["Tool öffnen"] --> run["run.dart"]
  run --> funcs["members.dart Funktionen"]
  run --> def
  test["members_consistency_test.dart"] --> data
  test --> funcs
```

Die **Definition** bindet die Mitglieder mit `FamilyBody` ein. `FamilyBody(members, fields)` ist, wie `FormBody`, eine
Variante von `ToolBody` ([Kapitel 12](12-tool-modell.md)). Die Felder darin gelten für alle Mitglieder:

```dart
// packages/gcw_core/lib/tools/numbers/number_sequences/definition.dart (Ausschnitt)
const numberSequencesDefinition = ToolDefinition(
  id: 'number_sequences',
  titleKey: 'tool.number_sequences',
  category: 'numbers',
  body: FamilyBody(numberSequenceMembers, [
    FieldSpec(
      'query',
      'number_sequences.query',
      ChoiceFieldKind([
        Choice('nth', 'number_sequences.query_nth'),
        Choice('find', 'number_sequences.query_find'),
      ]),
      defaultValue: 'nth',
    ),
    FieldSpec('index', 'number_sequences.index',
        IntegerFieldKind(min: 0, max: 100000), defaultValue: 0),
    FieldSpec('value', 'number_sequences.value', IntegerFieldKind(), defaultValue: 0),
  ]),
  keywords: ['number_sequences.keywords'],
  groups: ['group.numbers'],
  order: 10,
);
```

Drei Dinge fallen auf. Erstens hat jedes Feld einen `defaultValue`. Das ist sichtbar so gewollt: Ein Startwert
steht in der Definition und im OpenAPI-Dokument, kein Tool ersetzt fehlende Werte heimlich
([TOOL-043](../../spec/02-tool.md)). Zweitens hat die Abfrage `query` genau zwei Optionen, und die gelten **für
jede** Folge, weil sie hier stehen und nicht beim Mitglied. Drittens akzeptiert der Kern bei einer Familie den
zusätzlichen Schlüssel `member`: `acceptedKeys` leitet ihn aus `FamilyBody` ab, und ein unbekanntes Mitglied
meldet er als `error_member_unknown` ([TOOL-041](../../spec/02-tool.md)).

## 3. Wie eine Abfrage läuft

Die **eine** Rechenstelle ist `run.dart`. Sie kennt kein einziges Mitglied beim Namen. Sie schlägt die Funktion
des gewählten Mitglieds nach und wendet je nach Abfrage entweder die Funktion an (n-te Zahl) oder durchsucht sie
(Vorkommen):

```dart
// packages/gcw_core/lib/tools/numbers/number_sequences/run.dart (Ausschnitt)
@override
Result<ToolOutput> run(NumberSequenceModel model, RunContext ctx) {
  final sequence = numberSequenceFunctions[model.memberId]!;
  switch (model.query) {
    case SequenceQuery.nth:
      return Ok(NumberOutput(sequence(model.index)));
    case SequenceQuery.find:
      final position = findInSequence(sequence, model.value);
      if (position == null) {
        return const Err(
          AppException('error_value_not_in_sequence', fields: {'field': 'value'}),
        );
      }
      return Ok(NumberOutput(position));
  }
}
```

`numberSequenceFunctions[model.memberId]!` ist eine Nachschlage-Operation in einer `Map`. Das Ausrufezeichen
(`!`) sagt dem Compiler: „Das ist hier garantiert nicht `null`.“ Es stimmt, weil der Kern die Mitglieds-ID schon
geprüft hat und der Konsistenztest jede ID mit einer Funktion belegt. `SequenceQuery` ist ein `enum`. Ein `switch`
über ein Enum **muss** alle Fälle behandeln, sonst meldet der Compiler einen Fehler.

Das Suchen steckt in `findInSequence` im Familienvertrag `src/sequence_family.dart`, also **einmal** für alle
Folgen ([TOOL-013](../../spec/02-tool.md)):

```dart
// packages/gcw_core/lib/src/sequence_family.dart
int? findInSequence(SequenceFunction sequence, num value, {int limit = 10000}) {
  for (var n = 0; n < limit; n++) {
    final current = sequence(n);
    if (current == value) return n;
    if (current > value) return null;
  }
  return null;
}
```

Die Funktion geht Position für Position durch. Findet sie den Wert, gibt sie die Position zurück. Wird der Wert
**überschritten**, hört sie auf und gibt `null` zurück, weil sie bei einer steigenden Folge nie wieder darunter
kommt. Diese Abkürzung setzt voraus, dass die Folge **monoton steigt** (jeder Wert ist mindestens so groß wie
der davor). Das ist eine Pflicht jedes Mitglieds ([EXT-025](../../spec/17-erweiterungen.md)). Eine Folge, die
springt (zum Beispiel 1, 3, 2, 5), würde bei der Suche nach 2 fälschlich „nicht gefunden“ melden. Der Rückgabetyp
`int?` heißt „eine ganze Zahl oder `null`“. Das `limit` von 10 000 Positionen verhindert, dass die Suche bei
einem nie erreichten Wert endlos läuft. `null` wird in `run.dart` zum typisierten Fehler
`error_value_not_in_sequence` am Feld `value` (kein stiller Default, [ERR-004](../../spec/06-fehler.md)).

```mermaid
%% caption: Ablauf einer Abfrage Vorkommen suchen: Prüfung im Kern, eine Rechenstelle
sequenceDiagram
  participant U as Nutzerin oder Client
  participant E as ToolEntry
  participant V as validateValues
  participant R as NumberSequenceTool
  participant F as findInSequence
  U->>E: member squares, query find, value 49
  E->>V: Schlüssel und Feldarten prüfen
  V-->>E: FieldValues mit member
  E->>R: create(values), run(model, ctx)
  R->>F: Funktion des Mitglieds und Wert 49
  F-->>R: Position 7 oder null
  R-->>E: Ok(NumberOutput 7) oder Err
  E-->>U: RunDone oder RunError
```

## 4. Schritt für Schritt: eine neue Zahlenfolge „Quadratzahlen“

Ziel: Die Folge 0, 1, 4, 9, 16, … (Position n liefert n²). Danach funktionieren „n-te Zahl“ und „Vorkommen
suchen“, ohne dass du eine zweite Stelle anfasst.

**Schritt 1: das Mitglied als Daten eintragen.** Eine Zeile in `members_data.dart`. Die Reihenfolge der Liste ist
die Reihenfolge in der Auswahl ([T3](../../anforderungen.md)): Du hängst am Ende an, damit sich bestehende
Positionen nicht verschieben.

```dart
// packages/gcw_core/lib/tools/numbers/number_sequences/members_data.dart
const List<Choice> numberSequenceMembers = [
  Choice('natural_numbers', 'member.natural_numbers'),
  Choice('fibonacci', 'member.fibonacci'),
  Choice('primes', 'member.primes'),
  Choice('squares', 'member.squares'), // neu
];
```

**Schritt 2: die Funktion schreiben und eintragen.** Zwei Stellen in `members.dart`: die Funktion und der Eintrag
in der Map. Die ID `'squares'` muss in beiden Dateien **buchstabengleich** sein.

```dart
// packages/gcw_core/lib/tools/numbers/number_sequences/members.dart
const Map<String, SequenceFunction> numberSequenceFunctions = {
  'natural_numbers': naturalNumber,
  'fibonacci': fibonacciNumber,
  'primes': nthPrime,
  'squares': squareNumber, // neu
};

/// Quadratzahlen: 0, 1, 4, 9, ... (Position n -> n * n). Steigt monoton (EXT-025).
int squareNumber(int n) => n * n;
```

Die Funktion hat den Rückgabetyp `int`. Das passt zu `SequenceFunction`, weil `int` ein Untertyp von `num` ist. Bei
Position 100 000 (dem größten erlaubten Index) kommt 10 000 000 000 heraus. Das passt in einen 64-Bit-Integer
der Dart-VM; im Web rechnet Dart mit JavaScript-Zahlen, die bis 2⁵³ genau sind, und auch das reicht.

**Schritt 3: die Texte.** Der Name des Mitglieds ist ein Textschlüssel. Er steht in der englischen Quelle des
Tool-Ordners und, freiwillig, in der Übersetzung:

```json
{
  "tool.number_sequences": "Number sequences",
  "member.natural_numbers": "Natural numbers",
  "member.fibonacci": "Fibonacci",
  "member.primes": "Prime numbers",
  "member.squares": "Square numbers",
  "number_sequences.query": "Query"
}
```

Datei: `packages/gcw_core/lib/tools/numbers/number_sequences/l10n/en.arb` (die Zeile mit `member.squares` ist neu, der Rest
steht schon da). Deutsch kommt als eine Zeile ans Ende von `packages/gcw_core/lib/l10n/app_de.arb`:

```json
  "member.squares": "Quadratzahlen",
```

Denke an das Komma an der bisher letzten Zeile der Datei und an die schließende Klammer. Du kannst die Zeile
auch bei den anderen `member.`-Schlüsseln einfügen, die Reihenfolge ist egal (der Generator sortiert).

**Schritt 4: Generator.** Die Mitgliederliste ist kein generierter Teil. Die **Texte** aber stehen im
generierten Katalog, und ohne Neulauf kennt er `member.squares` nicht:

```powershell
cd refactoring\arc\prototype\packages\gcw_core
dart run tool/gen.dart
```

Die Ausgabe nennt weiterhin dieselbe Zahl Tools, aber ein Text mehr je Sprache. Hättest du Schritt 4
vergessen, zeigte die App das Label `member.squares` im Klartext, und der Test
`registry_coverage_test.dart` (jeder Schlüssel hat einen Text) wäre rot.

**Schritt 5: Tests.** Eine Falltabelle als Records ([TEST-026](../../spec/08-tests.md)), jeder Fall ein eigener
Test ([TEST-027](../../spec/08-tests.md)). Der Prototyp hat eine solche Tabelle schon in
[`family_coords_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/family_coords_test.dart); du ergänzt dort Zeilen
oder legst eine eigene Datei an:

```dart
// packages/gcw_core/test/squares_test.dart
import 'package:gcw_core/gcw_core.dart';
import 'package:test/test.dart';

import 'support/run_tool.dart';

typedef SquareCase = ({String query, int arg, num expected});

void main() {
  final cases = <SquareCase>[
    (query: 'nth', arg: 0, expected: 0),
    (query: 'nth', arg: 7, expected: 49),
    (query: 'find', arg: 49, expected: 7),
    (query: 'find', arg: 0, expected: 0),
  ];
  for (final c in cases) {
    test('squares ${c.query}(${c.arg}) -> ${c.expected}', () async {
      final output = await runOk('number_sequences', {
        'member': 'squares',
        'query': c.query,
        if (c.query == 'nth') 'index': c.arg else 'value': c.arg,
      });
      expect((output as NumberOutput).value, c.expected);
    });
  }

  test('50 ist keine Quadratzahl -> error_value_not_in_sequence', () async {
    final error = await runErr('number_sequences', {
      'member': 'squares',
      'query': 'find',
      'value': 50,
    });
    expect(error.code, 'error_value_not_in_sequence');
    expect(error.fields['field'], 'value');
  });
}
```

Der Name jedes Tests nennt Fall und Erwartung, nicht die ganze Eingabe ([TEST-028](../../spec/08-tests.md)). Der
UI-Test zeigt zwei Dinge: Das Mitglied steht **von selbst** in der Liste, und beide Abfragen laufen:

```dart
// packages/gcw_app/test/squares_ui_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'support/pump.dart';

void main() {
  testWidgets('Quadratzahlen stehen in der Mitgliederliste', (tester) async {
    await pumpTool(tester, 'number_sequences'); // ohne member: Liste zeigen
    expect(find.text('Square numbers'), findsOneWidget);
  });

  testWidgets('Quadratzahlen: Vorkommen von 144 -> Position 12', (tester) async {
    await pumpTool(tester, 'number_sequences', values: {'member': 'squares'});
    await tester.tap(find.text('Find value'));
    await tester.pumpAndSettle();
    await enter(tester, 'value', '144');
    await run(tester);
    expect(find.text('12'), findsOneWidget);
  });
}
```

Ausführen:

```powershell
cd refactoring\arc\prototype
dart test packages/gcw_core/test/squares_test.dart
dart test packages/gcw_core
cd packages\gcw_app
flutter test test/squares_ui_test.dart
```

**Schritt 6: ausprobieren.** App und Server starten (Befehle in [Kapitel 02](02-prototyp.md)). In der App steht
„Square numbers“ in der Mitgliederliste. Per REST braucht der Server keinen eigenen Code, nur einen Neustart:

```powershell
'{"member":"squares","query":"nth","index":12}' | curl.exe -s -X POST http://127.0.0.1:8080/tools/number_sequences -H "Content-Type: application/json" --data-binary "@-"
```

Antwort: `{"type":"number","value":144}`. Das OpenAPI-Dokument listet `squares` jetzt im Enum von `member`.

## 5. Beide Abfragen entstehen automatisch

Der entscheidende Punkt: Du hast **keine Zeile** für „n-te Zahl“ oder „Vorkommen suchen“ geschrieben. Beide
kommen aus dem gemeinsamen Teil: die Felder `query`, `index` und `value` aus der Definition, die Berechnung aus
`run.dart` und `findInSequence`. Drei Bilder zeigen die Ansichten am Prototyp:

!shots[proto](proto-sequence-find "Primzahlen mit Find value 11 ergibt Position 4"; proto-sequence-error "Position 1.5 ergibt die Meldung Please enter a whole number am Feld")

| Eingabe | Ergebnis | Wer entscheidet |
|---|---|---|
| Quadratzahlen, n-te Zahl, Position 7 | 49 | `squareNumber(7)` |
| Quadratzahlen, Vorkommen, Wert 49 | 7 | `findInSequence` |
| Quadratzahlen, Vorkommen, Wert 50 | Fehler `error_value_not_in_sequence` am Feld „Value to find“ | `run.dart` |
| Position 1.5 | Fehler `error_field_integer` am Feld „Position (n)“ | der Kern, **bevor** `run.dart` läuft |
| Position −1 | Fehler `error_field_range` (aus `min: 0`) | der Kern |
| unbekannte Mitglieds-ID | Fehler `error_member_unknown` | der Kern |

Die Prüfung der Feldwerte macht der Kern in `validateValues` ([TOOL-039](../../spec/02-tool.md)). Er rundet nie
still: `1.5` als `IntegerFieldKind` ist ein Fehler und wird nicht zu `1` ([TOOL-041](../../spec/02-tool.md)).

## 6. Der Konsistenztest: Daten und Funktionen bleiben gleich

Zwei Dateien für eine Sache bergen ein Risiko: Man trägt die ID in der einen ein und vergisst die andere. Dagegen
gibt es [`members_consistency_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/members_consistency_test.dart)
([EXT-037](../../spec/17-erweiterungen.md)). Er prüft für jede Familie zwei Dinge:

1. Die IDs in den Daten sind eindeutig, und die Funktionen-Map hat **genau dieselben** IDs.
2. Jedes Label der Mitglieder steht im englischen Textkatalog.

```dart
// packages/gcw_core/test/members_consistency_test.dart (Ausschnitt)
test('${family.name}: Daten und Funktionen haben dieselben IDs', () {
  final ids = family.data.map((choice) => choice.id).toList();
  expect(ids.toSet().length, ids.length, reason: 'IDs eindeutig');
  expect(family.functions.toSet(), ids.toSet());
});
```

Der Test liest die Listen selbst. Dein neues Mitglied ist damit **ohne eine Zeile Testcode** abgedeckt. Was passiert,
wenn du Schritt 2 vergisst? `dart test packages/gcw_core` meldet bei „Zahlenfolgen: Daten und Funktionen haben
dieselben IDs“ einen Mengenvergleich: Links fehlt `squares`, rechts steht es (sinngemäß, die genaue
Formatierung stammt von `package:test`). Ohne den Test würde erst die laufende App beim Öffnen von „Square numbers“
mit einem Fehler abstürzen, und zwar am `!` in `run.dart`.

> Der Test führt die Familien in einer Liste von Hand (`families`). Eine **neue Familie** (nicht ein neues
> Mitglied) trägst du dort ein. Das ist eine bekannte Lücke im Prototyp: Die Liste ist eine zentrale Handarbeit. Ein
> Mitglied in einer vorhandenen Familie braucht sie nicht.

## 7. Deeplink: `/tool/number_sequences/fibonacci`

Jedes Mitglied ist ohne eigenen Eintrag per Link erreichbar ([EXT-033](../../spec/17-erweiterungen.md),
[P3](../../anforderungen.md)). Der zweite Pfadabschnitt hinter der Tool-ID **ist** das Mitglied. Alle weiteren
Felder stehen als Query-Parameter:

| Link | Wirkung |
|---|---|
| `/tool/number_sequences` | Tool mit Mitgliederliste |
| `/tool/number_sequences/fibonacci` | Fibonacci ist gewählt |
| `/tool/number_sequences/fibonacci?index=10` | zusätzlich Position 10 im Feld |
| `/tool/number_sequences?member=primes&index=4` | gleichwertige Query-Schreibweise |
| `/tool/number_sequences/squares?query=find&value=144` | Quadratzahlen, Abfrage „Vorkommen“, Wert 144 |

Der Code dahinter ist eine kleine reine Funktion, die ohne Oberfläche testbar ist:

```dart
// packages/gcw_app/lib/src/deeplink.dart (Ausschnitt)
DeepLinkTarget? parseToolLink(Uri uri) {
  final segments = uri.pathSegments;
  final index = segments.indexOf('tool');
  if (index < 0 || index + 1 >= segments.length) return null;
  final toolId = segments[index + 1];
  final member = index + 2 < segments.length
      ? segments[index + 2]
      : uri.queryParameters['member'];
  final values = <String, Object?>{
    for (final entry in uri.queryParameters.entries) entry.key: entry.value,
  }..remove('member');
  if (member != null && member.isNotEmpty) values['member'] = member;
  return DeepLinkTarget(toolId, member, values);
}
```

Lies es von oben: Gesucht wird das Pfadstück `tool`. Das Stück danach ist die Tool-ID, das übernächste (falls
vorhanden) das Mitglied, sonst gilt der Parameter `?member=`. Alle anderen Query-Parameter werden zu Feldwerten.
Beachte: Werte aus einem Link sind **Text** (`'10'`, nicht `10`). Der Rahmen (`tab_host.dart`) ruft die Funktion mit
`Uri.base` auf, öffnet das Tool und übergibt die Werte als Startwerte. Ein Link auf eine unbekannte Tool-ID wird im
Prototyp ohne Meldung ignoriert. Der Test dazu ist
[`deeplink_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/deeplink_test.dart).

```mermaid
%% caption: Deeplink auf ein Familienmitglied: von der URL zur offenen Tool-Seite
sequenceDiagram
  participant B as Browser
  participant H as tab_host.dart
  participant P as parseToolLink
  participant T as TabsController
  B->>H: Start mit URL /tool/number_sequences/fibonacci
  H->>P: Uri.base
  P-->>H: toolId number_sequences, member fibonacci
  H->>T: openById(toolId, initial values)
  T-->>B: Tool-Seite mit gewähltem Mitglied
```

Im Zielbild kommen **Aliase** dazu: Alte Mitglieds-IDs und die Schreibweise `<familie>_<member>` führen
automatisch auf dasselbe Ziel ([TOOL-034](../../spec/02-tool.md)). Die Suche findet dort jedes Mitglied mit
zusammengesetztem Titel („Zahlenfolgen · Quadratzahlen“, [EXT-034](../../spec/17-erweiterungen.md)). Im Prototyp
findet die Suche das **Tool** über Titel und `keywords`, nicht das einzelne Mitglied. Willst du, dass „quadrat“ das
Tool findet, ergänzt du ein Stichwort im Text `number_sequences.keywords` der `en.arb` des Tool-Ordners (die Definition nennt nur den Schlüssel). Mehr zu Links und Navigation in
[Kapitel 35](35-navigation.md).

## 8. Liste der angefassten Dateien

| Datei | Änderung |
|---|---|
| `packages/gcw_core/lib/tools/numbers/number_sequences/members_data.dart` | eine Zeile `Choice('squares', …)` |
| `packages/gcw_core/lib/tools/numbers/number_sequences/members.dart` | Funktion `squareNumber` und ein Map-Eintrag |
| `packages/gcw_core/lib/tools/numbers/number_sequences/l10n/en.arb` | Schlüssel `member.squares` |
| `packages/gcw_core/lib/l10n/app_de.arb` | Übersetzung (freiwillig) |
| `packages/gcw_core/test/squares_test.dart`, `packages/gcw_app/test/squares_ui_test.dart` | neue Tests |

**Nicht** angefasst: `definition.dart`, `run.dart`, `model.dart`, eine Registry, die App, der Server. Das ist der
Sollwert aus Szenario 3 („neue Zahlenfolge“) und entspricht [EXT-008](../../spec/17-erweiterungen.md) (nur
Eintragsdatei, Textschlüssel und Test). Die Checkliste dazu steht in
[`spec/12-checklisten.md`](../../spec/12-checklisten.md) ([CHK-010](../../spec/12-checklisten.md) bis
[CHK-013](../../spec/12-checklisten.md)). Die Checkliste nennt dort noch Grenzen (`maxIndex`, `maxDigits`) als
Mitgliedsdaten; im Prototyp stehen die Grenzen am gemeinsamen Feld `index` (`max: 100000`), weil sie für alle
Mitglieder gleich sind. Bei Widerspruch gilt die Spezifikation.

## 9. Typische Fehler

| Symptom | Ursache | Behebung |
|---|---|---|
| Test „Daten und Funktionen haben dieselben IDs“ rot | ID nur in einer der beiden Dateien oder mit Tippfehler | beide Dateien abgleichen |
| App zeigt `member.squares` im Klartext | Text fehlt in `en.arb` oder Generator nicht neu gelaufen | `en.arb` ergänzen, `dart run tool/gen.dart` |
| „Vorkommen suchen“ findet vorhandenen Wert nicht | Folge steigt nicht monoton | Folge prüfen oder eigene Familie mit anderer Abfrage ([EXT-015](../../spec/17-erweiterungen.md)) |
| `error_member_unknown` über REST | Server noch mit alter Liste gestartet | Server neu starten |
| Position 100 000 dauert lange | Funktion rechnet iterativ (zum Beispiel Primzahlen) | Funktion schneller machen oder größere Listen als Asset laden ([EXT-026](../../spec/17-erweiterungen.md)) |

**Richtig und falsch** (der häufigste Einsteigerfehler ist, das Mitglied wie ein eigenes Tool zu behandeln):

```dart
// FALSCH: neuer Ordner tools/numbers/squares/ mit eigener Definition (TOOL-001, TOOL-034)
const squaresDefinition = ToolDefinition(id: 'squares', ...);

// FALSCH: Fallunterscheidung über Mitglieds-IDs in run.dart (EXT-005)
if (model.memberId == 'squares') return Ok(NumberOutput(n * n));

// RICHTIG: Daten in members_data.dart und Funktion in members.dart
Choice('squares', 'member.squares')
'squares': squareNumber
```

## 10. Zielbild und Grenzen

Der Prototyp zeigt von der Familie nur den Kern. Das Zielbild ergänzt:

- eine **Quelle je Mitglied** (Liste, Formel oder iterativ, [EXT-014](../../spec/17-erweiterungen.md)). Sehr große
  Wertelisten (über 100 KB oder 20 000 Werte) kommen als Asset, nicht als Dart-Literal
  ([EXT-026](../../spec/17-erweiterungen.md), [TOOL-021](../../spec/02-tool.md));
- weitere **Ansichten** je Familie (Bereich, Prüfen), jeweils als eigene Familie
  ([EXT-015](../../spec/17-erweiterungen.md));
- Suchtreffer **je Mitglied** und automatische Aliase ([EXT-034](../../spec/17-erweiterungen.md),
  [TOOL-034](../../spec/02-tool.md));
- keine `subRoutes` bei Familien, weil der zweite Pfadabschnitt das Mitglied ist
  ([EXT-036](../../spec/17-erweiterungen.md)).

Weiter geht es mit dem Überblick aller Erweiterungspunkte in [Kapitel 58](58-erweiterungen.md) und mit dem zweiten
Familienmuster in [Kapitel 23](23-coord-multitool.md) (Multitool).
