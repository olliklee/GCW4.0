# 12 · Das Tool-Modell: Definition, Tool-Arten, Eintrag
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: T1, T2, T5, U1, U2, Q1, Q2, P2
Verbindlich: [`spec/02-tool.md`](../../spec/02-tool.md) (TOOL-001 bis TOOL-057), [`spec/19-lauf.md`](../../spec/19-lauf.md), [ADR-0044](../../adr/ADR-0044-einheitlicher-lauf-vertrag.md), [ADR-0003](../../adr/ADR-0003-tool-modell.md), [ADR-0028](../../adr/ADR-0028-metadaten-runner.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

Ein Tool besteht aus drei kleinen Teilen: einer **Definition** (nur Daten), einem **Tool** (Verhalten) und
einem **Eintrag** (der Aufruf für alle). Dieses Kapitel erklärt jeden Teil, zeigt die drei Tool-Arten
(`CalcTool`, `CodecTool`) mit vollständigem Code aus dem Prototyp und begründet, warum die Art
ein Typ ist und kein Schalter. Ob ein Tool schnell oder langsam ist, ist **keine** Art: Alle Tools haben denselben Lauf-Vertrag ([Kapitel 45](45-jobs.md)). Danach kannst du ein bestehendes Tool lesen, seine Art bestimmen und
erklären, warum es keinen eigenen Prüf- und Richtungscode enthält. Das Schreiben eines neuen Tools
übst du in [Kapitel 20](20-neues-tool.md). Die Eingabefelder und ihre zentrale Prüfung folgen in
[Kapitel 13](13-feldmodell.md).

## 1. Die Bausteine auf einen Blick

Alles Wichtige steht in einer Datei, [`gcw_core/lib/src/tool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/src/tool.dart)
(205 Zeilen). Ein Tool-Ordner liefert dazu seine eigenen Dateien:

| Baustein | Wo | Was er enthält | Wird beim App-Start geladen? |
|---|---|---|---|
| `ToolDefinition` | `<tool>/definition.dart` | nur Daten: ID, Titelschlüssel, Felder, Gruppen, Suchbegriffe | ja (für Liste und Suche) |
| Modell `M` | `<tool>/model.dart` | unveränderliche Klasse mit den geprüften Eingaben | nein |
| `Tool<M>` | `<tool>/run.dart` | `create` (Modell bauen) und die Fachfunktion(en) | nein, erst beim Öffnen |
| `ToolEntry` | `createEntry()` in `run.dart` | Adapter, der prüft und das Tool aufruft | nein, erst beim Öffnen |
| Fachfunktionen | `<tool>/codec.dart` oder `logic/` | reine Funktionen ohne Wissen über Felder oder Widgets | nein |

```mermaid
%% caption: Klassen des Tool-Vertrags in gcw_core/lib/src/tool.dart. Hohle Pfeile bedeuten „ist eine Art von“.
classDiagram
  class ToolDefinition {
    +String id
    +String titleKey
    +ToolBody body
    +bool codec
    +RunMode runMode
    +Duration timeLimit
    +acceptedKeys
  }
  class ToolBody
  class FormBody
  class FamilyBody
  class Tool
  class CalcTool
  class CodecTool
  class ToolEntry {
    +runValues(values, ctx)
  }
  ToolBody <|-- FormBody
  ToolBody <|-- FamilyBody
  ToolDefinition --> ToolBody
  Tool <|-- CalcTool
  Tool <|-- CodecTool
  Tool --> ToolDefinition
  ToolEntry --> Tool
```

Eine grobe Merkregel: Die **Definition** sagt, *was* ein Tool braucht. Das **Tool** sagt, *wie* es rechnet.
Der **Eintrag** verbindet beides mit der Außenwelt.

## 2. Die Definition: Daten, keine Logik

`ToolDefinition` ist eine `final class` mit `const`-Konstruktor. Das heißt: Sie kann als Konstante im
Quelltext stehen und kostet zur Laufzeit nichts. Sie enthält **keine Funktionen**
([TOOL-002](../../spec/02-tool.md)), denn die App lädt alle Definitionen beim Start für Liste und Suche,
die Tool-Module aber erst beim Öffnen. Enthielte eine Definition Logik, müsste die Logik mitgeladen werden
(P4, [Kapitel 15](15-generator.md)).

```dart
// packages/gcw_core/lib/src/tool.dart (Auszug)
final class ToolDefinition {
  final String id;          // Stabile ID (snake_case). Steht in Links, Verlauf, Tabs und REST.
  final String titleKey;    // Statischer Textschlüssel des Titels, nie 'tool.' + id (L10N-002).
  final String category;
  final ToolBody body;
  final bool codec;         // true = Codec-Tool: Umschalter, Schlüssel `mode` erlaubt
  final RunMode runMode;    // auto (Standard) oder manual = „bekannt langsam“ (RUN-020)
  final Duration? timeLimit; // null = 30 s (RUN-019)
  final ServerExposure server;
  final List<String> keywords;
  final List<String> groups;
  final int order;

  const ToolDefinition({
    required this.id,
    required this.titleKey,
    required this.category,
    required this.body,
    this.codec = false,
    this.runMode = RunMode.auto,
    this.timeLimit,
    this.server = ServerExposure.exposed,
    this.keywords = const [],
    this.groups = const [],
    this.order = 0,
  });
  // …
}
```

| Feld | Wozu | Regel |
|---|---|---|
| `id` | stabile Kennung, `snake_case`, eindeutig | [TOOL-003](../../spec/02-tool.md) (U2) |
| `titleKey` | Schlüssel des übersetzten Titels | [TOOL-016](../../spec/02-tool.md), L10N-002 |
| `category` | Kategorie des Tool-Ordners (`crypto`, `math` …) | [TOOL-001](../../spec/02-tool.md) |
| `body` | Beschreibung der Eingaben | [TOOL-005](../../spec/02-tool.md) |
| `codec` | Tool hat zwei Richtungen | [TOOL-006](../../spec/02-tool.md), [TOOL-030](../../spec/02-tool.md) |
| `runMode` | `auto` (live rechnen) oder `manual` (Knopf), nur ein Hinweis, keine Art | [RUN-020](../../spec/19-lauf.md) |
| `timeLimit` | höchste Laufzeit; ohne Angabe 30 s | [RUN-019](../../spec/19-lauf.md) |
| `server` | `exposed` (Standard) oder `omitted` | [TOOL-007](../../spec/02-tool.md) |
| `keywords` | Suchbegriffe, direkt beim Tool | [TOOL-018](../../spec/02-tool.md) (T1) |
| `groups`, `order` | Auswahlgruppen und feste Reihenfolge | [TOOL-012](../../spec/02-tool.md) (T3) |
| `descriptionKey`, `exampleKey`, `tipKey`, `placement` | optional (Zielbild, nicht im Prototyp): Beschreibung und Beispiel in der Listenzeile, Tipp-Karte, Platzierung `catalog` (Standard), `appMenu` oder `linkOnly` | [TOOL-002, TOOL-016](../../spec/02-tool.md), ui:APP-97 |

Ein Beispiel aus dem Prototyp, die Definition von ROT-13
([`rotation_rot13/definition.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/definition.dart)):

```dart
// packages/gcw_core/lib/tools/crypto/rotation_rot13/definition.dart
import '../../../src/fields.dart';
import '../../../src/tool.dart';

const rot13Definition = ToolDefinition(
  id: 'rotation_rot13', // stabil: Links, Verlauf, Tabs, REST
  titleKey: 'tool.rotation_rot13', // statischer Schlüssel (L10N-002)
  category: 'crypto',
  codec: true,
  body: FormBody([
    FieldSpec('input', 'rotation_rot13.input', TextFieldKind(multiline: true)),
  ]),
  keywords: ['rotation_rot13.keywords'],
  groups: ['group.letter_codes'],
  order: 10,
);
```

Wichtig ist, was **nicht** drinsteht: kein Widget, keine Prüfung, keine Übersetzung, kein Eintrag in einer
Liste. Die Zeile `groups: ['group.letter_codes']` reicht, damit ROT-13 in der Gruppe erscheint, und
`order: 10` legt die Position fest. Der Generator findet die Datei von allein.

> **Warum `titleKey` nicht aus der ID abgeleitet wird.** `'tool.' + id` wäre kürzer, aber ein Suchlauf
> nach `tool.rotation_rot13` fände die Stelle dann nicht. Statische Schlüssel sind auffindbar
> ([L10N-002](../../spec/07-i18n.md)).

### 2.1 `acceptedKeys`: welche Schlüssel ein Tool annimmt

Der Getter `acceptedKeys` liefert die Menge aller Schlüssel, die ein Tool in `runValues` annimmt
([TOOL-041](../../spec/02-tool.md)). Er ist **abgeleitet**, nie von Hand gepflegt:

```dart
// packages/gcw_core/lib/src/tool.dart
Set<String> get acceptedKeys {
  final fields = body.fields;
  return {
    for (final field in fields) field.id,
    if (body is FamilyBody) memberKey,
    if (codec) modeKey,
    if (fields.any((f) => f.kind is CoordinateFieldKind)) ...[
      formatKey,
      subtypeKey,
    ],
  };
}
```

Die App nutzt ihn, damit `ToolForm.values()` nur Schlüssel sendet, die das Tool kennt. Der Server nutzt ihn
für das Eingabe-Schema (`additionalProperties: false`). Die Prüfung im Kern leitet dieselbe Menge noch
einmal selbst her (siehe [Kapitel 13](13-feldmodell.md), Abschnitt 5).

## 3. `ToolBody`: Form oder Familie

`ToolBody` ist eine `sealed class`. Das heißt: Alle Untertypen stehen in derselben Datei, und der
Compiler kennt sie alle. Der Prototyp hat zwei:

```dart
// packages/gcw_core/lib/src/tool.dart
sealed class ToolBody {
  const ToolBody();
  List<FieldSpec> get fields;
}

final class FormBody extends ToolBody {
  @override
  final List<FieldSpec> fields;
  const FormBody(this.fields);
}

final class FamilyBody extends ToolBody {
  final List<Choice> members;
  @override
  final List<FieldSpec> fields;
  const FamilyBody(this.members, this.fields);
}
```

`FormBody` ist der Regelfall: Felder untereinander, darunter das Ergebnis. `FamilyBody` ist für Familien
wie die Zahlenfolgen gedacht: Erst wählt man ein Mitglied (`member`), dann gelten dieselben Felder für
alle ([Kapitel 21](21-familien.md)). Weitere Varianten (`MapBody`, `PainterBody`, `TableBody` und andere)
nennt die Spezifikation für das Zielbild ([TOOL-005](../../spec/02-tool.md)). Eine neue Variante ist
absichtlich breit: Kern, Renderer, Server und Tests müssen sie behandeln, und der Compiler zeigt jede
Stelle, die fehlt (Checkliste CHK-040, [ARCH-014](../../spec/18-architekturqualitaet.md)).

## 4. Die drei Tool-Arten

`Tool<M>` ist ebenfalls `sealed`. `M` ist das **Modell**: die unveränderliche Klasse, die `create` aus den
geprüften Werten baut. Genau drei Arten erben davon:

```dart
// packages/gcw_core/lib/src/tool.dart
sealed class Tool<M> {
  const Tool();

  ToolDefinition get definition;

  /// Baut das Modell aus **bereits geprüften** Werten. Hier steht keine
  /// Typprüfung mehr – die hat der Kern erledigt (ADR-0042).
  M create(FieldValues values);
}

abstract class CalcTool<M> extends Tool<M> {
  const CalcTool();
  FutureOr<Result<ToolOutput>> run(M model, RunContext ctx);
}

abstract class CodecTool<M> extends Tool<M> {
  const CodecTool();
  // Gleicher Lauf-Vertrag wie CalcTool.run (ADR-0044): auch eine Richtung
  // allein darf lange laufen, ctx.checkpoint()/progress() stehen bereit.
  FutureOr<Result<ToolOutput>> encode(M model, RunContext ctx);
  FutureOr<Result<ToolOutput>> decode(M model, RunContext ctx);
}
```

| Art | Fachfunktion | Rückgabe | Typisches Beispiel | `definition` setzt |
|---|---|---|---|---|
| `CalcTool<M>` | `run(model, ctx)` | `FutureOr<Result<ToolOutput>>` | Division, Flaggen-Nachschlagen, Langsamer Zähler | nichts Besonderes (langsam? `runMode: manual` ist optional) |
| `CodecTool<M>` | `encode(model)`, `decode(model)` | `Result<ToolOutput>` | ROT-13, Base64 | `codec: true` |

`FutureOr<T>` heißt „entweder ein `T` oder ein `Future<T>`“. Ein einfaches Tool wie Division liefert sofort
ein `Result`, ein Tool mit Asset-Zugriff (`flag_lookup`) ein `Future<Result>`. Beide sind `CalcTool`. Was
`Result`, `Ok` und `Err` sind, steht in [Kapitel 40](40-fehler.md).

### 4.1 Warum die Art ein Typ ist (T5 und Liskov)

Die Anforderung [T5](../../anforderungen.md) verlangt, dass Encode/Decode eine Eigenschaft des Tools ist und
kein `if (switch)` im `build()`. Ein Schalter hätte drei Nachteile:

1. **Man kann ihn vergessen.** Ein Tool mit `bool isEncode` im Modell kann beide Richtungen in *einer*
   Funktion verwursten. Niemand zwingt es, sie zu trennen.
2. **Tools sind nicht unterscheidbar.** Ein Server, der „welche Tools haben zwei Richtungen?“ beantworten
   soll, müsste Quelltext lesen. Mit der Art als Typ steht es in der Definition (`codec: true`) und im
   Typ (`CodecTool`).
3. **Der Aufrufer muss raten.** Wer ein `Tool` aufruft, wüsste nicht, welche Methode gilt.

Mit drei Typen ist die Frage eindeutig. Zusätzlich greift das **Liskovsche Substitutionsprinzip** (das „L“
in SOLID, siehe [Kapitel 16](16-architektur-qualitaet.md)): Jede Art hält denselben Vertrag
ein, den `ToolEntry` erwartet, und kann überall eingesetzt werden, wo ein `Tool<M>` verlangt ist.

```dart
// FALSCH: Richtung als Schalter im Tool (verletzt TOOL-006)
Result<ToolOutput> run(Map<String, Object?> raw) {
  final input = raw['input'] is String ? raw['input'] as String : '';
  return Ok(TextOutput(raw['mode'] == 'decode' ? un(input) : enc(input)));
}

// RICHTIG: zwei Funktionen, der Kern wählt (packages/gcw_core/lib/tools/crypto/rotation_rot13/run.dart)
final class Rot13Tool extends CodecTool<Rot13Model> {
  @override
  Result<ToolOutput> encode(Rot13Model model, RunContext ctx) => encodeRot13(model);
  @override
  Result<ToolOutput> decode(Rot13Model model, RunContext ctx) => decodeRot13(model);
}
```

Die beiden Zeilen im „FALSCH“-Block verletzen auch [TOOL-039](../../spec/02-tool.md) (Typprüfung im Tool) und
[TOOL-043](../../spec/02-tool.md) (stiller Default `''`).

### 4.2 Welche Art wähle ich?

Die Entscheidung hängt nur von der Frage ab, was das Tool dem Nutzer liefert. Du brauchst dafür keinen
Quelltext der anderen Tools zu lesen.

```mermaid
%% caption: Entscheidung für die Tool-Art. Die Antwort steht danach in der Definition (codec) und im Typ; Langsamkeit ist keine Art.
flowchart TB
  Q2["Hat es zwei Richtungen, Encode und Decode?"]
  COD["CodecTool: codec true, encode und decode"]
  CALC["CalcTool: run liefert genau ein Ergebnis"]
  Q2 -->|ja| COD
  Q2 -->|nein| CALC
```

Die frühere Frage „Läuft es so lange, dass Fortschritt und Abbruch nötig sind?“ gibt es nicht mehr
(`TOOL-030` ist ENTFALLEN, [RUN-002](../../spec/19-lauf.md)). Ein langsames Tool ist ein `CalcTool`
(oder `CodecTool`) mit `async` und `await ctx.checkpoint()` ([Kapitel 45](45-jobs.md)). Ein Tool mit zwei
Richtungen **und** langer Laufzeit ist damit auch möglich, weil `encode`/`decode` denselben `ctx` bekommen.
`codec: true` gilt genau bei `CodecTool` ([TOOL-050](../../spec/02-tool.md)).

## 5. Das Modell und `create`

`create(FieldValues values)` ist die einzige Brücke von den Eingabefeldern zur Fachlogik. Es holt die
Werte typisiert heraus (`values.text('input')`, `values.decimal('numerator')`, `values.integer('limit')`)
und baut ein kleines unveränderliches Modell:

```dart
// packages/gcw_core/lib/tools/math/divide/model.dart
final class DivideModel {
  final double numerator;
  final double denominator;
  const DivideModel(this.numerator, this.denominator);
}
```

Das Modell kennt weder Felder noch Richtung noch Widgets. Dadurch lassen sich die Fachfunktionen direkt
testen: `encodeRot13(const Rot13Model('Hallo'))` braucht weder `ToolEntry` noch `FieldValues`. Die Getter von
`FieldValues` (`text`, `integer`, `decimal`, …) casten ohne erneute Prüfung, weil der Kern die Typen
bereits sichergestellt hat. Ein falscher Feldname ist ein Programmierfehler und wirft sofort. Das fällt im
ersten Test auf ([Kapitel 13](13-feldmodell.md), Abschnitt 8).

## 6. Der Eintrag: ein Vertrag für alle Aufrufer

Die Registrierung ist eine Liste von Einträgen, aber jedes Tool hat ein anderes Modell `M`. Damit eine
einheitliche Liste möglich ist, wird `M` weggelassen: `ToolEntry` hält ein `Tool<Object?>`. Das nennt man
*Typlöschung*. App und Server rufen nur `runValues` auf und müssen den Modelltyp nie kennen.

```dart
// packages/gcw_core/lib/src/tool.dart
final class ToolEntry {
  final Tool<Object?> tool;
  const ToolEntry(this.tool);

  ToolDefinition get definition => tool.definition;
  String get id => definition.id;

  /// **Einziger** Einstieg für App und Server: prüfen, Modell bauen, ausführen.
  /// Der Strom endet mit genau **einem** `RunDone` oder `RunError` (RUN-005).
  Stream<RunEvent> runValues(Map<String, Object?> values, RunContext ctx) async* {
    final body = definition.body;
    final checked = validateValues(
      body.fields,
      values,
      members: body is FamilyBody ? [for (final m in body.members) m.id] : null,
      codec: definition.codec,
      catalogs: ctx.catalogs,
    );
    final FieldValues valid;
    switch (checked) {
      case Err(:final error):
        yield RunError(error);
        return;
      case Ok(:final value):
        valid = value;
    }
    final Result<ToolOutput> result;
    try {
      final model = tool.create(valid);
      result = switch (tool) {
        CalcTool<Object?> t => await t.run(model, ctx),
        CodecTool<Object?> t =>
          valid.mode == 'decode' ? t.decode(model) : t.encode(model),
      };
    } on RunCancelled {
      return; // Abbruch ist kein Fehler (RUN-015)
    } on Object catch (cause, stack) {
      yield RunError(const AppException('error_internal', kind: ErrorKind.internal),
          cause: cause, stack: stack); // RUN-018
      return;
    }
    // ... Ok -> RunDone(output), Err -> RunError(error)
  }
}
```

Drei Punkte sind wichtig:

- **Es gibt einen einzigen Eingang.** Die Spezifikation ([TOOL-024](../../spec/02-tool.md)) kennt keinen
  `parse`-Schritt und keinen zweiten Weg. Wer ein Tool aufruft, geht immer durch `runValues`: App,
  Server und Tests. Dadurch prüft jeder Test die Felder mit.
- **Der Rückgabetyp ist immer `Stream<RunEvent>`.** Auch ein schnelles Tool liefert einen Strom, der aus
  genau einem Ereignis besteht (`RunDone` oder `RunError`). So behandelt die UI alle Fälle gleich.
  Fortschritt und Teilergebnis meldet das Tool **nicht** über diesen Strom, sondern über `ctx.progress`
  und `ctx.partial`; der Weg dorthin ist der `onEvent` des Hosts ([Kapitel 45](45-jobs.md)).
- **Der `switch` hat keinen `default`.** Weil `Tool` sealed ist, prüft der Compiler, dass beide Arten
  behandelt sind ([ARC-029](../../spec/01-architektur.md)). Käme eine vierte Art hinzu, würde der Build
  hier brechen, nicht erst zur Laufzeit.

```mermaid
%% caption: Ablauf von runValues. Nur ein Fehler aus der Prüfung oder aus dem Tool endet als RunError.
sequenceDiagram
  participant C as Aufrufer
  participant E as ToolEntry
  participant V as validateValues
  participant T as Tool
  C->>E: runValues(values, ctx)
  E->>V: Felder, Rohwerte, members, codec
  alt Prüfung schlägt fehl
    V-->>E: Err(AppException)
    E-->>C: Strom mit RunError
  else Prüfung ok
    V-->>E: Ok(FieldValues)
    E->>T: create(values)
    T-->>E: Modell
    E->>T: run, encode oder decode
    T-->>E: Ok oder Err (Fortschritt über ctx)
    E-->>C: Strom mit RunDone oder RunError
  end
```

> **Was `runValues` nicht tut.** Es fängt keine Ausnahmen. Ein Tool meldet *erwartete* Fehler als `Err`
> ([ERR-002](../../spec/06-fehler.md)). Eine Ausnahme ist ein Programmfehler und wird an der Grenze
> behandelt: In der App von den globalen Fehler-Hooks, im Server vom `catch` in `GcwApi.handle`
> (Kapitel [40](40-fehler.md)).

### 6.1 Wie `Tool<Object?>` zu `Tool<Rot13Model>` passt

Du fragst dich vielleicht, wie `ToolEntry(Rot13Tool())` kompiliert, obwohl `Rot13Tool` ein
`Tool<Rot13Model>` ist und das Feld ein `Tool<Object?>` verlangt. Dart-Generics sind *kovariant*: Ein
`Tool<Rot13Model>` darf überall stehen, wo ein `Tool<Object?>` erwartet wird. Zur Laufzeit liefert
`tool.create(valid)` tatsächlich ein `Rot13Model`, also besteht auch der Cast beim Aufruf von
`t.encode(model)`. Kein Tool-Code muss dafür etwas tun.

## 7. `createEntry`: die Naht zum Generator

Jede `run.dart` endet mit einer Top-Level-Funktion `createEntry()`
([TOOL-038](../../spec/02-tool.md)). Nur über sie bindet der Generator das Tool an. Der Name ist fest, weil
der Generator die Datei per Textsuche nach `ToolEntry createEntry()` prüft:

```dart
// packages/gcw_core/lib/tools/crypto/rotation_rot13/run.dart (letzte Zeilen)
/// Die Naht zum Generator: genau diese Top-Level-Funktion sucht er (TOOL-038).
ToolEntry createEntry() => const ToolEntry(Rot13Tool());
```

Fehlt die Funktion, bricht `dart run tool/gen.dart` mit der Meldung
`<Pfad>: Top-Level-Funktion createEntry() fehlt (TOOL-038)` ab ([Kapitel 15](15-generator.md)).

## 8. Drei vollständige Beispiele

Die drei Tools unten zeigen jeweils alle Dateien, die für die Art nötig sind. Sie liegen unter
`packages/gcw_core/lib/tools/`. Jedes hat zusätzlich `l10n/en.arb` mit seinen Texten.

### 8.1 `CodecTool`: ROT-13

Dateien: [`definition.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/definition.dart) (siehe Abschnitt 2),
[`model.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/model.dart),
[`codec.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/codec.dart),
[`run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/run.dart).

```dart
// packages/gcw_core/lib/tools/crypto/rotation_rot13/model.dart
/// Bewusst **ohne** Modus – die Richtung wählt der Kern (T5), das Modell kennt sie nie.
final class Rot13Model {
  final String input;
  const Rot13Model(this.input);
}
```

```dart
// packages/gcw_core/lib/tools/crypto/rotation_rot13/codec.dart
import '../../../src/output.dart';
import '../../../src/result.dart';
import '../_common/rot13.dart';
import 'model.dart';

Result<ToolOutput> encodeRot13(Rot13Model model) => Ok(_output(model.input));

/// ROT-13 ist symmetrisch: Decode ist dieselbe Funktion.
Result<ToolOutput> decodeRot13(Rot13Model model) => Ok(_output(model.input));

// Zwei Ausgaben: Ergebnis als Text und alle 26 Rotationen als Tabelle.
SectionsOutput _output(String input) => SectionsOutput([
  (labelKey: 'result', output: TextOutput(rotate13(input))),
  (labelKey: 'rotation_rot13.all_rotations', output: allRotations(input)),
]);
```

Die zweite Ausgabe (`TableOutput` mit allen Rotationen) ist eine Demonstration für Tabellen und mehrere Ausgaben; [Kapitel 07, Abschnitt 7.1](07-ui-tool-seite.md) erklärt sie samt Sortieren. Für ein einfaches Codec-Tool genügt `Ok(TextOutput(...))`.

```dart
// packages/gcw_core/lib/tools/crypto/rotation_rot13/run.dart
final class Rot13Tool extends CodecTool<Rot13Model> {
  const Rot13Tool();

  @override
  ToolDefinition get definition => rot13Definition;

  /// Geprüfte Werte → Modell. `values.text('input')` ist sicher ein `String`.
  @override
  Rot13Model create(FieldValues values) => Rot13Model(values.text('input'));

  @override
  Result<ToolOutput> encode(Rot13Model model, RunContext ctx) => encodeRot13(model);

  @override
  Result<ToolOutput> decode(Rot13Model model, RunContext ctx) => decodeRot13(model);
}

ToolEntry createEntry() => const ToolEntry(Rot13Tool());
```

ROT-13 ist *selbstinvers*: Entschlüsseln ist nochmal Verschlüsseln, deshalb sind beide Funktionen gleich.
Ein Morse-Tool hätte zwei verschiedene. Wie die Richtung gewählt wird, steht in `validateValues`: Der Kern
nimmt den Schlüssel `mode` (`encode` oder `decode`, Standard `encode`) an und `ToolEntry` ruft danach
`decode` oder `encode` auf ([TOOL-006](../../spec/02-tool.md)).

!shots[proto](proto-rot13-result "ROT-13: Richtung als Umschalter, Ergebnis rechts"; proto-base64-decode "Base64 im Modus Decode: dasselbe Muster, andere Funktionen")

### 8.2 `CalcTool`: Division mit Fehlerpfad

Dateien: [`definition.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/math/divide/definition.dart),
[`model.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/math/divide/model.dart),
[`run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/math/divide/run.dart).

```dart
// packages/gcw_core/lib/tools/math/divide/definition.dart
const divideDefinition = ToolDefinition(
  id: 'divide',
  titleKey: 'tool.divide',
  category: 'math',
  body: FormBody([
    // `DecimalFieldKind`: der Kern nimmt `int` und `double` an und liefert `double`.
    FieldSpec('numerator', 'divide.numerator', DecimalFieldKind()),
    FieldSpec('denominator', 'divide.denominator', DecimalFieldKind()),
  ]),
  keywords: ['divide.keywords'],
  groups: ['group.calculators'],
  order: 10,
);
```

```dart
// packages/gcw_core/lib/tools/math/divide/run.dart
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

Die Division durch Null ist ein *erwarteter* Fehler. Das Tool gibt ihn als `Err` zurück, wirft nicht und
versteckt ihn nicht hinter einer `0` ([ERR-002](../../spec/06-fehler.md), [ERR-004](../../spec/06-fehler.md)).
Der Eintrag `fields: {'field': 'denominator'}` sagt der App, welches Feld sie markieren soll
([UI-025](../../spec/05-ui.md)). Wie das Ergebnis dargestellt wird, entscheidet die UI.

!shot[proto](proto-divide-error "Division durch Null: Fehlertext am Feld Denominator und im Ergebnis")

Ein `CalcTool` darf auch asynchron sein: `FlagLookupTool.run` ist `Future<Result<ToolOutput>>` und lädt
seine Tabelle über `ctx.assets` ([`flag_lookup/run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/symbols/flag_lookup/run.dart)).
Es bleibt ein `CalcTool`, weil es genau ein Ergebnis liefert.

### 8.3 `CalcTool` mit Fortschritt: Langsamer Zähler

> **Änderung (Review R6):** Der Zähler war ein `JobTool`. Jetzt ist er ein ganz normales `CalcTool`; nur der Körper von `run` unterscheidet sich (`async`, `checkpoint`, `progress`). Das ganze Kapitel zum Lauf: [Kapitel 45](45-jobs.md).

Dateien: [`definition.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/jobs/slow_counter/definition.dart),
[`model.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/jobs/slow_counter/model.dart),
[`run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tools/jobs/slow_counter/run.dart).

```dart
// packages/gcw_core/lib/tools/jobs/slow_counter/definition.dart
const slowCounterDefinition = ToolDefinition(
  id: 'slow_counter',
  titleKey: 'tool.slow_counter',
  category: 'jobs',
  runMode: RunMode.manual, // Hinweis „bekannt langsam“, keine Tool-Art
  body: CustomBody(CustomKind.output, [
    // Ganzzahl mit Grenzen: 0 und negative Werte sind Eingabefehler.
    FieldSpec('limit', 'slow_counter.limit', IntegerFieldKind(min: 1)),
  ]),
  keywords: ['slow_counter.keywords'],
);
```

```dart
// packages/gcw_core/lib/tools/jobs/slow_counter/run.dart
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
        ctx.progress(i, total);        // Fortschritt melden
        ctx.partial(NumberOutput(i));  // Teilergebnis
        await ctx.checkpoint();        // Luft holen, Abbruch prüfen
      }
      // … etwas Rechenarbeit …
    }
    return Ok(NumberOutput(total));
  }
}

ToolEntry createEntry() => const ToolEntry(SlowCounterTool());
```

`await ctx.checkpoint()` gibt dem Event-Loop alle ca. 8 ms Luft (im Browser zeichnet dann die Seite) und wirft nach einem Abbruch `RunCancelled`. Der **Abbruch** braucht deshalb keinen weiteren Code im Tool ([RUN-007](../../spec/19-lauf.md)). `CustomBody(CustomKind.output, …)` gibt dem Zähler eine eigene **Ausgabe**-View ([Kapitel 25](25-views-und-maler.md)); die Ausgabe selbst bleibt eine `NumberOutput`.

!shot[proto](proto-job-progress "Langsamer Zähler: Fortschrittsbalken und Abbrechen. Das Tool selbst enthält keinen Abbruchcode.")

### 8.4 Was seit R6 am Tool dazugekommen ist (Überblick)
> **Änderung (Review R6):** Kurzüberblick, jeweils mit Verweis auf das Kapitel, das es erklärt.

| Neu | Was es ist | Wo ausführlich |
|---|---|---|
| `ToolOutput.copy` und `display` | `copy` ist der **exakte** Text für die Zwischenablage, `display` die Anzeige (Zahlen dürfen gerundet erscheinen, kopiert wird exakt, [TEST-037](../../spec/08-tests.md)) | [Kapitel 07](07-ui-tool-seite.md), [Spec 20](../../spec/20-ausgabe-body.md) |
| `CustomOutput` | eigene Ausgabeart für Tools, die keine Standardart passt | [Spec 20](../../spec/20-ausgabe-body.md) (OUT) |
| `BinaryOutput`, `FileFieldKind` | Bilder und Dateien aus- und eingeben | [Kapitel 26](26-dateien-bilder-teilergebnisse.md) |
| `Tool.preview`, `Tool.openActions`, `opensTools` | Tab-Vorschau und „Tool zu Tool“ ([TOOL-052](../../spec/02-tool.md), [TOOL-053](../../spec/02-tool.md)) | [Kapitel 35](35-navigation.md) |
| `CustomBody`, `SymbolTableBody` | eigene Views und Symboltabellen | [Kapitel 25](25-views-und-maler.md), [Kapitel 22](22-symboltabellen.md) |

## 9. Vom Ordner zur Laufzeit

Der Weg einer Tool-ID von der Datei bis zum Aufruf:

```mermaid
%% caption: Vom Tool-Ordner zum Aufruf. Der Generator läuft beim Bauen, alles ab App und Server zur Laufzeit.
flowchart TB
  A["Tool-Ordner: definition.dart und run.dart"]
  B["Generator: dart run tool/gen.dart"]
  C["tool_summaries.g.dart: toolDefinitions und loadTool"]
  D["tool_entries.g.dart: toolEntries"]
  E["App: Liste und Suche aus toolDefinitions"]
  F["App: loadTool(id) beim Öffnen"]
  G["Server und Tests: toolEntries"]
  H["ToolEntry.runValues"]
  A --> B
  B --> C
  B --> D
  C --> E
  C --> F
  D --> G
  F --> H
  G --> H
```

Die App kennt beim Start nur `toolDefinitions` (Daten). Öffnet jemand ein Tool, ruft die App
`loadTool(id)`, die das Modul nachlädt und `createEntry()` aufruft. Server und Tests nutzen
`toolEntries`, weil dort alle Tools sofort da sein dürfen. Eine unbekannte ID führt zu einer
`UnknownToolException` (ein eigener Typ, kein `StateError`, [TOOL-042](../../spec/02-tool.md)).

## 10. Häufige Fehler

| Fehler | Folge | Richtig |
|---|---|---|
| `definition.dart` importiert `run.dart` oder `logic/` | Die Definition zieht beim Start die Logik mit; Test schlägt fehl ([TOOL-023](../../spec/02-tool.md)) | Nur `src/tool.dart`, `src/fields.dart`, `members_data.dart`, `*_registry.g.dart` |
| `createEntry()` fehlt oder ist nicht top-level | Generator bricht ab ([TOOL-038](../../spec/02-tool.md)) | genau eine Top-Level-Funktion in `run.dart` |
| `codec: true`, aber Tool erbt von `CalcTool` | Der Kern nimmt `mode` an, das Tool ignoriert die Richtung | `codec: true` genau bei `CodecTool` ([TOOL-030](../../spec/02-tool.md)) |
| Modell enthält `mode` | Richtung im Tool, kein Typ mehr | Modell ohne Richtung, Funktionen `encode`/`decode` |
| Fehlerfall mit `throw` oder `return Ok(NumberOutput(0))` | Fehler wird verschluckt oder zum Absturz ([ERR-002](../../spec/06-fehler.md), [ERR-004](../../spec/06-fehler.md)) | `return const Err(AppException('error_…', fields: {'field': '…'}))` |
| Typprüfung in `create` (`if (x is! num)`) | doppelte Prüfung, abweichende Fehlercodes ([TOOL-039](../../spec/02-tool.md)) | `FieldSpec` mit der passenden Feldart, `create` nur umwandeln |
| `titleKey: 'tool.' + id` | Schlüssel nicht auffindbar | Literal wie `'tool.rotation_rot13'` |

## 11. Wo Spezifikation und Prototyp auseinanderlaufen

| Stelle | Befund |
|---|---|
| [TOOL-050](../../spec/02-tool.md) verlangt `codec: true` genau bei `CodecTool` (`TOOL-030` mit `longRunning` ist ENTFALLEN). | Seit Schritt 6 prüft [ARCH-027](../../spec/18-architekturqualitaet.md) die Zuordnung für **alle** Tools, im Quelltext und zur Laufzeit (`architecture_rules_test.dart`). |
| [TOOL-002](../../spec/02-tool.md) nennt (außer `timeLimit`, das es jetzt gibt) `subRoutes`, `capabilities`, `licenses`, `examples`, `icon`, `isBeta` für das Zielbild. | `ToolDefinition` im Prototyp hat diese Felder nicht. Sie sind bewusst ausgelassen. |

Weiter mit [Kapitel 13](13-feldmodell.md): Wie `FieldSpec` Eingaben beschreibt und der Kern sie prüft.
