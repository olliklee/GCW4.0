# 40 · Fehler: melden, zeigen, abfangen
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: Q1, Q2, P2
Verbindlich: [`spec/06-fehler.md`](../../spec/06-fehler.md) (ERR-001 bis ERR-021), [`spec/19-lauf.md`](../../spec/19-lauf.md) (RUN-005, RUN-015, RUN-018, RUN-019; ERR-018), [`spec/09-build-server.md`](../../spec/09-build-server.md) (BUILD-010), [ADR-0007](../../adr/ADR-0007-fehlerkonzept.md), [ADR-0010](../../adr/ADR-0010-varianten-server.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

Fehler gehören zum Alltag eines Rätsel-Werkzeugs: Jemand teilt durch null, fügt kaputtes Base64 ein oder tippt eine
Koordinate falsch. Dieses Kapitel erklärt, wie die Logik solche Fehler **meldet**, wie die Oberfläche sie **zeigt**
und wie die App echte Programmfehler **abfängt**, damit nie ein roter oder grauer Bildschirm erscheint. Du lernst
`Result`, `Ok` und `Err`, die Klasse `AppException` mit `ErrorKind`, die Regel „keine stillen Defaults“, die
zentralen Fehlercodes der Feldprüfung, den Weg eines Fehlers bis zum markierten Feld, den globalen Fang mit
`installErrorHandlers` und `showErrorDialog`, den Opt-in-Bericht und die Abbildung auf HTTP im Server. Danach
kannst du in einem neuen Tool einen Fehler richtig melden und testen. Das Prüfen der Felder erklärt
[Kapitel 13](13-feldmodell.md), den Lauf-Vertrag [Kapitel 45](45-jobs.md), den Server [Kapitel 65](65-server.md).

> Stand im Prototyp: Das Kapitel beschreibt, was der Prototyp **tatsächlich** tut. Die Spezifikation und die
> UI-Spezifikation sehen mehr vor (`ErrorBoundary`, `ErrorCenter`, `AppLog`, eine Hierarchie von
> Fehlerklassen). Das sind **Zielbild**-Teile, die im Prototyp fehlen. Sie sind im Text gekennzeichnet, die Liste
> steht in Abschnitt 11.

## 1. Zwei Sorten von Fehlern
Es gibt zwei grundverschiedene Arten, und fast alle Fehler im Alltag gehören zur ersten:

| | **Erwarteter Fehler** | **Programmfehler (Bug)** |
|---|---|---|
| Beispiel | Division durch 0, kaputtes Base64, fehlende Symboltabelle | `RangeError`, ein `null`, wo keines sein darf |
| Wer ist schuld | die Eingabe oder die Umgebung | der Code |
| Wie wird er gemeldet | als Wert: `Err(AppException(…))` | gar nicht; er „fliegt“ (Dart: wird **geworfen**) |
| Wer entscheidet über die Anzeige | die Oberfläche, pro Fehlerart | der globale Fang |
| Regel | [ERR-001](../../spec/06-fehler.md), [ERR-002](../../spec/06-fehler.md) | [ERR-008](../../spec/06-fehler.md), [ERR-009](../../spec/06-fehler.md) |

Der Grundsatz dahinter ist Q1: Die Logik **meldet** typisiert, sie schluckt nichts und erfindet nichts. Sie weiß
nicht, wie ein Fehler aussieht. Die Oberfläche **entscheidet** über die Darstellung (am Feld, im Ergebnis, als
Dialog). Dieselbe Logik läuft im Server, wo ein Fehler ein HTTP-Status mit JSON ist, nicht ein Widget. Wer in der
Logik einen Text wie „Bitte Eingabe prüfen“ erzeugte, hätte beides vermischt.

## 2. `Result`, `Ok`, `Err` und `AppException`
Die Typen stehen in einer einzigen Datei im Kern, ohne Flutter-Import:
[`result.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/result.dart).

```dart
// packages/gcw_core/lib/src/result.dart
/// Art des Fehlers. Die UI entscheidet daraus, wie sie ihn zeigt.
enum ErrorKind {
  /// Eingabe des Nutzers ist ungültig (z. B. Division durch 0).
  input,

  /// Das Gerät/die Plattform kann etwas nicht (z. B. eine fehlende Plattformfähigkeit).
  capability,

  /// Datei, Netzwerk oder Speicher haben versagt.
  io,

  /// Ein Limit wurde erreicht (Zeit oder Größe).
  limit,

  /// Fehler im Programm, kein Nutzerfehler.
  internal,
}

/// Welche Art Limit erreicht wurde.
enum LimitKind { time, size }
```

`ErrorKind` hat fünf Werte, wie [ERR-003](../../spec/06-fehler.md) sie nennt. Die Fehlerklasse selbst:

```dart
// packages/gcw_core/lib/src/result.dart
final class AppException implements Exception {
  /// Stabiler Schlüssel für die Übersetzung, z. B. `error_divide_by_zero`.
  final String code;

  /// Grobe Kategorie; steuert HTTP-Status und UI-Darstellung.
  final ErrorKind kind;

  /// Nur bei `ErrorKind.limit` gesetzt: Zeit oder Größe?
  final LimitKind? limitKind;

  /// Zusatzdaten für die Anzeige (z. B. Feldname). Bewusst klein halten.
  final Map<String, Object?> fields;

  const AppException(
    this.code, {
    this.kind = ErrorKind.input,
    this.limitKind,
    this.fields = const {},
  });

  factory AppException.limit({required LimitKind kind}) =>
      AppException('error_limit', kind: ErrorKind.limit, limitKind: kind);
}
```

Jedes Feld hat eine Aufgabe:

- **`code`** ist ein stabiler Schlüssel wie `error_divide_by_zero`. Er ist zugleich der Textschlüssel für die
  Übersetzung ([Kapitel 50](50-i18n.md)). Die Logik schreibt nie einen Satz, nur diesen Code.
- **`kind`** ordnet den Fehler grob ein. Daraus folgt später die Darstellung und im Server der HTTP-Status
  (Abschnitt 9). Der Standard ist `input`, denn die meisten Fehler sind Eingabefehler.
- **`fields`** trägt Zusatzdaten. Der wichtigste Schlüssel ist `field` mit der Feld-ID, auf die sich der Fehler
  bezieht. Das ist der Hebel, der in Abschnitt 5 das richtige Feld markiert.

Zwei Dart-Mittel kommen hier vor, die du im Detail in [Kapitel 96](96-dart-flutter-referenz.md) findest:
`const` an einem Konstruktor erlaubt konstante Instanzen, und ein `factory`-Konstruktor ist ein Konstruktor, der
ein fertiges Objekt zurückgibt, statt Felder selbst zu setzen. `AppException.limit` ist so ein Konstruktor: Code und
Art gehören beim Limit fest zusammen, man kann sie nicht vergessen.

Das Ergebnis einer Funktion, die scheitern kann, heißt `Result<T>`. Es ist entweder ein `Ok` mit Wert oder ein `Err` mit
Fehler:

```dart
// packages/gcw_core/lib/src/result.dart
sealed class Result<T> {
  const Result();
}

/// Erfolg mit Wert.
final class Ok<T> extends Result<T> {
  final T value;
  const Ok(this.value);
}

/// Fehlschlag mit typisiertem Fehler.
final class Err<T> extends Result<T> {
  final AppException error;
  const Err(this.error);
}
```

```mermaid
%% caption: Fehlertypen im Kern (gcw_core/lib/src/result.dart). Ein Result ist entweder Ok oder Err, ein Err trägt eine AppException mit ErrorKind.
classDiagram
  class Result
  class Ok {
    +T value
  }
  class Err {
    +AppException error
  }
  class AppException {
    +String code
    +ErrorKind kind
    +LimitKind limitKind
    +Map fields
  }
  class ErrorKind {
    input
    capability
    io
    limit
    internal
  }
  Result <|-- Ok
  Result <|-- Err
  Err --> AppException
  AppException --> ErrorKind
```

`sealed` heißt: Alle Untertypen stehen in derselben Datei, deshalb kennt der Compiler sie alle. Ein `switch` über ein
`Result` muss beide Fälle behandeln, sonst kompiliert der Code nicht. Das Vorbild dafür ist das Ende von `ToolEntry.runValues` in
[`tool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/tool.dart):

```dart
// packages/gcw_core/lib/src/tool.dart
// am Ende von ToolEntry.runValues (Stream<RunEvent>)
switch (result) {
  case Ok(:final value):
    yield RunDone(value);
  case Err(:final error):
    yield RunError(error);
}
```

`case Ok(:final value)` ist ein Pattern aus Dart 3: Es prüft, ob das Ergebnis ein `Ok` ist, und legt gleich die
Variable `value` mit dem Inhalt an. Der Vergleich mit Ausnahmen (`try`/`catch`) und mit einem Rückgabewert `null`
steht im Kapitel 96. Der Grund für `Result` statt `throw`: Ein geworfener Fehler lässt sich übersehen. Ein `Result`
kann man nicht benutzen, ohne beide Fälle zu behandeln.

> [ERR-001](../../spec/06-fehler.md) beschreibt `AppException` jetzt wie der Prototyp: eine `final class` mit `code`,
> `ErrorKind` und `fields` (die UI-Spezifikation [ERR-11](../../../ui/doc/spec/06-fehlerbehandlung.md) will dagegen eine
> Hierarchie von Untertypen wie `InvalidInputException`). Eine Abweichung bleibt: Das Beispiel in ERR-005 benutzt `AppException.validation(code:, fields: {'b'})`; diese Fabrik gibt es im Prototyp
> nicht, `fields` ist dort eine Map.

### 2.1 Ein vollständiges Beispiel: Division
Die Division zeigt alles auf einmal. Ein Fehler ist hier ein Rückgabewert mit dem Feld, das ihn ausgelöst hat:

```dart
// packages/gcw_core/lib/tools/math/divide/run.dart
@override
Result<ToolOutput> run(DivideModel model, RunContext ctx) {
  if (model.denominator == 0) {
    return const Err(
      AppException('error_divide_by_zero', fields: {'field': 'denominator'}),
    );
  }
  return Ok(NumberOutput(model.numerator / model.denominator));
}
```

Der Fehler steht als `const`, weil er immer gleich ist. Der Text steht **nicht** im Code, sondern in der Textquelle
des Tools ([`l10n/en.arb`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/math/divide/l10n/en.arb)):

```json
{
  "tool.divide": "Division",
  "divide.numerator": "Numerator",
  "divide.denominator": "Denominator",
  "error_divide_by_zero": "Division by zero is not allowed."
}
```

### 2.2 Keine stillen Defaults (ERR-004)
Der häufigste Einsteigerfehler beim Umgang mit Fehlern ist, sie zu **verstecken**. Man liefert `0`, einen leeren Text
oder `null`, damit „nichts passiert“. Das ist gefährlich, weil das Ergebnis dann falsch aussieht, aber richtig wirkt.
Eine geteilte Rätselantwort „0“ ist schlimmer als eine Fehlermeldung.

```dart
// FALSCH: Der Fehler verschwindet, der Nutzer sieht ein erfundenes Ergebnis.
double divide(double a, double b) => b == 0 ? 0 : a / b;

// RICHTIG: Der Fehler ist ein Wert, die Oberfläche entscheidet über die Anzeige.
Result<ToolOutput> run(DivideModel model, RunContext ctx) {
  if (model.denominator == 0) {
    return const Err(
      AppException('error_divide_by_zero', fields: {'field': 'denominator'}),
    );
  }
  return Ok(NumberOutput(model.numerator / model.denominator));
}
```

Die Regel gilt bis in die Oberfläche. `ToolForm.values()` setzt bei einem leeren Zahlenfeld keine `0` ein, sondern lässt
den Schlüssel weg ([Kapitel 30](30-zustand.md), Abschnitt 3). Der Kern meldet dann `error_field_missing`, oder es gilt
ein ausdrücklich in der `FieldSpec` stehender `defaultValue`. Der Unterschied: Ein `defaultValue` steht sichtbar in der
Definition und im OpenAPI-Schema des Servers, ein stiller Default nirgends.

## 3. Fehler fangen, ohne sie zu schlucken (ERR-005)
Manchmal wirft eine Bibliothek eine Ausnahme, die man erwartet. Dart-Funktionen wie `base64.decode` werfen eine
`FormatException`, wenn die Eingabe kein Base64 ist. Der Kern fängt **genau diese** Ausnahme und macht daraus einen
Fehlercode ([`codec.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/base64/codec.dart)):

```dart
// packages/gcw_core/lib/tools/crypto/base64/codec.dart
  } on FormatException {
    // Gezielt die erwartete Ausnahme fangen und in einen Fehlercode übersetzen.
    return const Err(AppException('error_base64_invalid'));
  }
```

`on FormatException` fängt nur diesen Typ. Jede andere Ausnahme (ein Programmfehler) fliegt weiter bis zum globalen Fang
(Abschnitt 6). Ein leeres `catch (e) {}` ist unzulässig ([ERR-005](../../spec/06-fehler.md)): Es würde auch Bugs
verschlucken.

```dart
// FALSCH: fängt alles und sagt nichts. Auch ein Bug wird unsichtbar.
try {
  return Ok(TextOutput(decode(input)));
} catch (_) {}
return Ok(TextOutput(''));

// RICHTIG: nur die erwartete Ausnahme, mit einem Code.
try {
  return Ok(TextOutput(decode(input)));
} on FormatException {
  return const Err(AppException('error_base64_invalid'));
}
```

Eine bewusste Ausnahme von „nur den erwarteten Typ fangen“ steht im Flaggen-Tool
([`flag_lookup/run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/symbols/flag_lookup/run.dart)). Es lädt eine
Symboltabelle aus den Assets. Die Quelle kann je nach Plattform eine `FileSystemException` oder ein `FlutterError`
(ein `Error`!) werfen. Der Code fängt hier breit und sagt es im Kommentar, damit das keine Gewohnheit wird:

```dart
// packages/gcw_core/lib/tools/symbols/flag_lookup/run.dart
const _assetError = AppException('error_symbol_asset', kind: ErrorKind.io);
// …
final String raw;
try {
  raw = await source.loadString(flagTablePath);
} on Object {
  // Bewusst breit: `rootBundle` meldet eine fehlende Datei als
  // `FlutterError` (ein `Error`), das Dateisystem als `FileSystemException`.
  return const Err(_assetError);
}
```

Der Fehler ist `ErrorKind.io`: Die Tabelle fehlt, der Nutzer kann nichts dafür. Der UI-Test „Flaggen: Asset fehlt →
IO-Fehler sichtbar“ prüft die Meldung.

## 4. Die Fehlercodes der Feldprüfung
Bevor ein Tool überhaupt läuft, prüft der Kern die Eingaben (`validateValues`, [Kapitel 13](13-feldmodell.md)). Die
Prüfung liefert **genau einen** Fehler mit dem Feldnamen in `fields.field`. Ein Tool muss diese Fälle nicht selbst
behandeln.

| Code | Wann | Englischer Text (`common_en.arb`) |
|---|---|---|
| `error_field_unknown` | ein Schlüssel in der Werte-Map gehört zu keinem Feld | „Unknown input field.“ |
| `error_field_missing` | Wert fehlt und es gibt keinen `defaultValue` | „Please fill in the highlighted field.“ |
| `error_field_type` | falscher Typ, zum Beispiel Text in einem Zahlenfeld | „Please check the highlighted field.“ |
| `error_field_integer` | Dezimalzahl in einem Ganzzahlfeld | „Please enter a whole number.“ |
| `error_field_range` | Zahl außerhalb von `min` oder `max` | „The number is out of the allowed range.“ |
| `error_choice_unknown` | gewählte Option gibt es nicht (Auswahl, Einheit, Alphabet) | „This option is not available.“ |
| `error_member_unknown` | unbekanntes Familienmitglied | „Unknown variant.“ |
| `error_coordinate_format` | unbekanntes Koordinatenformat | „Unknown coordinate format.“ (in der Textquelle des Koordinaten-Tools) |

Diese Codes stehen zentral in [`fields.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/fields.dart), ihre Texte in
[`common_en.arb`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/l10n/common_en.arb) (Rahmentexte), der Koordinatenfehler im
Koordinaten-Tool. Tool-eigene Fehler wie `error_divide_by_zero` oder `error_value_not_in_sequence` stehen in der
`en.arb` des jeweiligen Tool-Ordners.

Ein Beispiel für die Wirkung ist die Zahlenfolgen-Suche. Gibt die Nutzerin als Position „1,5“ ein, wird der Text zu
`1.5`, ist keine ganze Zahl, und der Kern meldet `error_field_integer` am Feld „Position“:

!shot[proto](proto-sequence-error "Zahlenfolgen: Position 1.5 ergibt die Meldung Please enter a whole number am Feld")

Wichtig für Tool-Autoren: Alles in dieser Tabelle ist schon erledigt. Eine eigene Prüfung „ist das eine Zahl?“ im Tool
wäre doppelt und würde bei den Fehlercodes vom Rest abweichen.

## 5. Der Weg eines Logikfehlers bis zur Oberfläche
Wenn die Nutzerin „Run“ drückt, durchläuft der Fehler vier Stationen. Das Diagramm zeigt sie am Beispiel der Division
durch null.

```mermaid
%% caption: Logikfehler bis zur Oberfläche. Der Kern gibt Err zurück, der RunController speichert ihn, die Tool-Seite markiert das Feld und GcwResultView zeigt die Meldung.
sequenceDiagram
  participant N as Nutzerin
  participant P as ToolPage
  participant J as RunController
  participant E as ToolEntry
  participant T as DivideTool
  N->>P: tippt oder drückt Berechnen
  P->>J: start mit entry und values
  J->>E: runValues
  E->>E: validateValues ok
  E->>T: run
  T-->>E: Err error_divide_by_zero
  E-->>J: RunError als Stream-Ereignis
  J->>J: Zustand error setzen
  J-->>P: neu bauen
  P->>P: errorField ist denominator
  P-->>N: Fehlertext am Feld und Karte im Ergebnis
```

**Station 1: der Kern.** `ToolEntry.runValues` prüft, baut das Modell und ruft `run`. Das `Err` wird über
`runValues` zu einem `RunError`-Ereignis (siehe Abschnitt 2). So ist für App und Server ein Fehler immer ein
Ereignis im selben Datenstrom, egal ob das Tool schnell oder langsam ist ([Kapitel 45](45-jobs.md)).

**Station 2: der `RunController`.** Er führt den Lauf aus, hört auf den Strom und merkt sich Ergebnis oder Fehler als `RunState`
([`run_contract.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/run_contract.dart)):

```dart
// packages/gcw_core/lib/src/run_contract.dart (RunController._onEvent, gekürzt)
switch (e) {
  case RunProgress():
    _set(_state._copyWith(progress: e));
  case RunPartial(:final output):
    _set(_state._copyWith(partial: output));
  case RunDone(:final output):
    _finish(RunState(RunPhase.done, output: output));
  case RunError(:final error, :final cause, :final stack):
    if (cause != null) onInternalError?.call(cause, stack);
    _finish(RunState(RunPhase.error, error: error));
}
```

Das ist ein `switch` über eine `sealed` Klasse (`RunEvent`): Fehlt ein Fall, kompiliert die Datei nicht. Ein Strom,
der endet, ohne `RunDone` oder `RunError` zu melden, gilt als interner Fehler (`error_internal`), damit die
Oberfläche nicht ewig auf ein Ergebnis wartet ([RUN-005](../../spec/19-lauf.md)). Die Tool-Seite liest den Zustand
über die `ToolSession` ([Kapitel 45](45-jobs.md)).

**Station 3: die Tool-Seite markiert das Feld.** Die Seite liest aus `fields['field']`, welches Feld gemeint ist, und
gibt dem Renderer dieses Feldes den Fehlercode (UI-Regel [UI-025](../../spec/05-ui.md)):

```dart
// packages/gcw_app/lib/src/tool_page.dart
// Welches Feld hat der Kern beanstandet? Nur dieses wird markiert.
final errorField = _job.error?.fields['field'];
// …
buildField(
  FieldRenderContext(
    field: field,
    form: _form,
    locale: locale,
    errorCode: errorField == field.id ? _job.error!.code : null,
  ),
),
```

Im Renderer macht `FieldRenderContext.errorText` aus dem Code den übersetzten Text und reicht ihn an das
Eingabe-Widget (`errorText:`), das ihn unter dem Feld zeigt:

```dart
// packages/gcw_app/lib/src/fields/field_renderer.dart
String text(String key) => tr(locale, key);
String? get errorText => errorCode == null ? null : text(errorCode!);
```

**Station 4: die Ergebniskarte.** `GcwResultView` zeigt den Fehler zusätzlich im Ergebnisbereich, in der Fehlerfarbe der
Theme-Palette:

```dart
// packages/gcw_app/lib/src/result_view.dart
if (error != null) {
  final message = tr(locale, error!.code);
  return Card(
    color: Theme.of(context).colorScheme.errorContainer,
    child: Padding(
      padding: const EdgeInsets.all(GcwMetrics.space16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline),
          const SizedBox(width: GcwMetrics.space8),
          Expanded(
            child: Text(
              message == error!.code ? error!.code : message,
```

Fehlt zu einem Code eine Übersetzung, zeigt die Karte den Code selbst (`message == error!.code`). Ein fehlender Text
ist so sichtbar und nicht leer ([Kapitel 50](50-i18n.md)). Der Test „Division: Fehler markiert das Feld“
([`field_renderer_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/field_renderer_test.dart)) erwartet den Text
**zweimal**: einmal am Feld „Nenner“, einmal in der Ergebniskarte.

!shots[proto](proto-divide-error "Division durch 0 auf Englisch: Fehlertext am Feld Denominator und in der Ergebniskarte"; proto-divide-error-de "Dieselbe Seite auf Deutsch")

Dass die Oberfläche entscheidet, zeigt auch die Zahlenanzeige ([UI-026](../../spec/05-ui.md)): `100 °C` in Fahrenheit
ergibt im Kern `212.00000000000003`. Der Kern liefert den exakten Wert (der Server gibt ihn so als JSON aus), und
`formatNumber` in `result_view.dart` kürzt für die Anzeige auf höchstens 12 gültige Stellen. Dasselbe Prinzip, andere
Stelle: Die Logik rechnet, die Oberfläche formatiert.

### 5.1 Welche Fehlerart wird wie gezeigt?
Der Prototyp zeigt jeden `AppException` gleich: Karte im Ergebnisbereich, und am Feld, wenn `fields['field']` gesetzt
ist. Die UI-Spezifikation will je Fehlerart eine feste Darstellung ([ERR-4 und Abschnitt 5](../../../ui/doc/spec/06-fehlerbehandlung.md)).
Die Entscheidungstabelle des Zielbilds:

| Situation | Darstellung | UI-Regel |
|---|---|---|
| Eingabefehler mit Feld | Text unter dem Feld, Symbol zusätzlich zur Farbe | ERR-31 |
| leeres Pflichtfeld | nichts (neutral), Platzhalter im Ergebnis | ERR-32 |
| Berechnung scheitert (Limit, Datenformat, Eingabe ohne Feld) | Fehlerkarte im Ergebnisbereich, Eingabe bleibt bedienbar | ERR-33 |
| Nebenaktion scheitert (Kopieren, Teilen) | Snackbar | ERR-34 |
| Entscheidung nötig (Berechtigung, Überschreiben) | Dialog | ERR-35 |
| Tool kann nicht starten (Fähigkeit fehlt, Ladefehler) | Vollfläche | ERR-36 |
| `CancelledException` | keine Anzeige | ERR-37 |
| globaler, nicht zuordenbarer Fehler | Snackbar „Unerwarteter Fehler“ mit „Details“; „Details“ öffnet den Dialog mit Opt-in-Bericht | ERR-38 ([ERR-020](../../spec/06-fehler.md)) |

```mermaid
%% caption: Fehlerart und Darstellung im Zielbild der UI-Spezifikation. Der Prototyp zeigt alle Eingabe- und Ladefehler als Karte, am Feld nur mit fields.field.
flowchart TB
  A["AppException kommt an"] --> B{"kind"}
  B -->|"input mit Feld"| C["Text am Feld"]
  B -->|"input ohne Feld oder limit"| D["Fehlerkarte im Ergebnis"]
  B -->|"io oder capability"| E["Karte oder Vollflaeche, ggf. Erneut versuchen"]
  B -->|"internal"| F["Hinweis mit Bericht senden"]
  B -->|"Abbruch"| G["keine Anzeige"]
```

Die Zuordnung erfolgt an **einer** Stelle der Oberfläche, nicht im Tool: Ein Tool wählt nie selbst, wie sein Fehler
aussieht ([ERR-4 der UI-Spezifikation](../../../ui/doc/spec/06-fehlerbehandlung.md)). Das macht Tools einfacher und den Rahmen
austauschbar (Szenario 13).

## 6. Der globale Fang: kein roter, kein grauer Bildschirm
Programmfehler lassen sich nicht vorhersagen. Wirft ein Widget beim Zeichnen eine Ausnahme, zeigt Flutter im
Debug-Modus einen roten Fehlerbildschirm und im Release-Modus eine graue Fläche. Beides ist für Nutzer unbrauchbar.
Darum richtet die App beim Start globale **Hooks** (Einhängepunkte) ein. Das passiert in
[`main.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/main.dart):

```dart
// packages/gcw_app/lib/main.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  runApp(PrototypeApp(services: AppServices.standard()));
}

/// Setzt die globalen Fehler-Hooks. Eigene Funktion, damit Tests sie nutzen.
void installErrorHandlers() {
  // An der Stelle eines kaputten Widgets: ruhiger, übersetzter Hinweis.
  ErrorWidget.builder = errorPlaceholder;
  FlutterError.onError = (details) {
    FlutterError.presentError(details); // Konsole/Log wie gewohnt
    showErrorDialog();
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    showErrorDialog();
    return true; // „behandelt“ – die App läuft weiter
  };
}
```

Drei Hooks, drei Fehlerquellen:

- **`FlutterError.onError`** wird bei Fehlern im Framework gerufen: beim Bauen, Layouten und Zeichnen von Widgets.
  `FlutterError.presentError` schreibt sie wie gewohnt in die Konsole, danach zeigt die App den Hinweis.
- **`PlatformDispatcher.instance.onError`** fängt alles, was sonst unbemerkt bliebe, vor allem Fehler in `Future`s und
  asynchronem Code. Der Rückgabewert `true` bedeutet „behandelt“, die App läuft weiter.
- **`ErrorWidget.builder`** bestimmt, was **an der Stelle** des kaputten Widgets erscheint. Statt der roten Fläche zeigt
  `errorPlaceholder` einen ruhigen, übersetzten Hinweis.

`WidgetsFlutterBinding.ensureInitialized()` muss vor Flutter-Diensten laufen, die vor `runApp` benutzt werden. Die
Hooks stehen deshalb vor `runApp`. Weil `installErrorHandlers` eine eigene Funktion ist, kann ein Test sie aufrufen,
ohne `main` zu starten ([ERR-009](../../spec/06-fehler.md)).

```mermaid
%% caption: Widget-Fehler. Ein Fehler beim Bauen ruft FlutterError.onError, der Platzhalter ersetzt das Widget, nach dem Frame erscheint höchstens eine Snackbar, der Dialog erst über Details.
sequenceDiagram
  participant W as Widget
  participant F as Flutter
  participant H as installErrorHandlers
  participant D as showErrorDialog
  participant N as Navigator
  W->>F: wirft Ausnahme in build
  F->>H: FlutterError.onError
  H->>H: presentError schreibt ins Log
  H->>D: showErrorDialog
  F->>W: ErrorWidget.builder liefert errorPlaceholder
  D->>D: weniger als 10 s seit dem letzten Hinweis dann Ende
  D->>F: addPostFrameCallback und scheduleFrame
  F->>D: nach dem Frame
  D->>N: Snackbar mit key error.notice über messengerKey
  N-->>D: Nutzerin tippt Details
  D->>N: showDialog mit key error.dialog, höchstens einer
  N-->>D: Nutzerin tippt Schließen
```

### 6.1 `showErrorDialog`: Snackbar zuerst, Sperre und `scheduleFrame`

!shot[proto](proto-error-dialog "Unerwarteter Fehler: unten die Snackbar mit Details, darüber der Dialog mit Bericht senden (Opt-in) und Schließen")
Sichtbar wird zuerst nur eine **Snackbar** „Unerwarteter Fehler“ mit der Aktion „Details“. Erst „Details“ öffnet den
Dialog mit dem optionalen Bericht. So unterbricht ein Fehler nie die Arbeit ([ERR-020](../../spec/06-fehler.md),
[ERR-38](../../../ui/doc/spec/06-fehlerbehandlung.md)). Der Name `showErrorDialog` ist geblieben. Er hat drei Besonderheiten,
alle durch Fehler im Test entdeckt:

```dart
// packages/gcw_app/lib/main.dart (gekürzt)
/// Für Snackbars ohne eigenen `context` (globaler Fehlerhinweis).
final messengerKey = GlobalKey<ScaffoldMessengerState>();

/// Zeitpunkt des letzten Hinweises: höchstens einer je 10 s (ui:ERR-38).
DateTime? _lastNotice;

/// Ist gerade der Detail-Dialog offen? Dann keinen zweiten öffnen (ERR-020).
bool _dialogOpen = false;

void showErrorDialog({String code = 'error_internal', DateTime? now}) {
  final at = now ?? DateTime.now();
  final last = _lastNotice;
  if (last != null && at.difference(last) < const Duration(seconds: 10)) return;
  _lastNotice = at;
  // Erst nach dem Frame: Ein Build-Fehler darf den Baum nicht weiter stören.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final messenger = messengerKey.currentState;
    // … SnackBar(key: 'error.notice', action: Details → _showDetails(code))
  });
  WidgetsBinding.instance.scheduleFrame();
}

Future<void> _showDetails(String code) async {
  final context = navigatorKey.currentContext;
  if (context == null || _dialogOpen) return;
  _dialogOpen = true;
  await showDialog<void>(/* … AlertDialog, key 'error.dialog' */);
  _dialogOpen = false;
}
```

1. **Höchstens ein Hinweis je 10 Sekunden (`_lastNotice`).** Ein Fehler in `build` wiederholt sich oft in jedem Frame,
   60-mal pro Sekunde. Ohne Sperre stapelten sich Hinweise. Weitere Fehler innerhalb der 10 Sekunden werden nur im Log
   sichtbar ([ERR-020](../../spec/06-fehler.md), ui:ERR-38).
2. **Höchstens ein Dialog (`_dialogOpen`).** „Details“ öffnet den Dialog nur, wenn nicht schon einer offen ist.
3. **`addPostFrameCallback` und `scheduleFrame`.** Der Hinweis erscheint erst nach dem aktuellen Frame, ein Dialog oder
   eine Snackbar mitten im fehlerhaften Bauvorgang würde den kaputten Baum weiter stören. Ein Fehler in einem `Future`
   geschieht aber oft zwischen zwei Frames, und ein Callback „nach dem Frame“ läuft nur, wenn überhaupt ein Frame
   kommt. Ohne `scheduleFrame()` erschiene der Hinweis erst beim nächsten Tippen, scheinbar zufällig.

Dass kein `BuildContext` im Hook zur Verfügung steht, lösen zwei globale Schlüssel: `messengerKey`
(`GlobalKey<ScaffoldMessengerState>` am `MaterialApp`) zeigt die Snackbar ohne Kontext, `navigatorKey.currentContext`
liefert den Kontext für den Dialog.

Der Test „Widget-Fehler: ruhiger Hinweis und genau ein Dialog“ in
[`app_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/app_test.dart) setzt die Sperre mit `resetErrorNoticeForTest()`
zurück, ruft `showErrorDialog()` zweimal auf (der zweite Aufruf innerhalb von 10 Sekunden zeigt keinen zweiten Hinweis)
und erwartet genau **eine** Snackbar (`ValueKey('error.notice')`) und noch keinen Dialog. Nach dem Tippen auf „Details“
steht genau **ein** Dialog (`ValueKey('error.dialog')`) mit „Send report“, und nach „Close“ ist er weg. Danach prüft der
Test, dass `errorPlaceholder` den übersetzten Text „This part of the screen could not be drawn.“ zeigt
([ERR-021](../../spec/06-fehler.md)).

```dart
// packages/gcw_app/lib/main.dart
Widget errorPlaceholder(FlutterErrorDetails details) => Builder(
  builder: (context) {
    final locale = AppScope.maybeOf(context)?.locale ?? 'en';
    return Material(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(GcwMetrics.space24),
          child: Text(tr(locale, 'error_widget'), textAlign: TextAlign.center),
        ),
      ),
    );
  },
);
```

`AppScope.maybeOf` liefert `null` statt eines Fehlers, wenn der Platzhalter außerhalb des `AppScope` gezeichnet wird.
Der Platzhalter muss selbst frei von Fehlern sein, sonst kippt der Fehlerfang in eine Schleife. Er fällt deshalb auf
Englisch zurück, wenn keine Sprache bekannt ist.

### 6.2 Was der Prototyp nicht hat
Der globale Fang des Prototyps ist die einfachste Fassung. Die Spezifikation und die UI-Spezifikation beschreiben
mehr, das noch nicht gebaut ist:

- **`ErrorBoundary`** um jede Tool-Seite ([ERR-007](../../spec/06-fehler.md)): Ein Fehler in einem Tool soll nur dieses
  Tool durch eine Fehleransicht ersetzen und „Erneut versuchen“ anbieten, statt den globalen Dialog zu öffnen.
- **`ErrorCenter`** ([ERR-009](../../spec/06-fehler.md), UI-Spezifikation Abschnitt 8): ein zentraler Sammler mit
  Ringpuffer, Dedupe und Scope, der die Hooks setzt, statt dass sie direkt den Hinweis zeigen.
- **`AppLog`** ([ERR-011](../../spec/06-fehler.md)).

Im Prototyp werden Fehler aus `PlatformDispatcher.onError` nicht protokolliert (der Hook ruft nur `showErrorDialog` auf);
nur `FlutterError.presentError` schreibt in die Konsole. Wer später den `ErrorCenter` baut, ersetzt genau die zwei
Zeilen `showErrorDialog()` in `installErrorHandlers`.

## 7. Der Fehlerbericht: Opt-in und ohne Nutzerdaten
Der Dialog enthält zwei Knöpfe. „Schließen“ beendet ihn. „Bericht senden“ ist die **Opt-in**-Entscheidung: Es wird
nichts gesendet, solange die Nutzerin den Knopf nicht tippt. Der Hinweistext sagt das ausdrücklich
(`error_report_hint`: „Only sent if you tap the button. Contains no inputs.“). Im Prototyp schließt der Knopf nur den
Dialog:

```dart
// packages/gcw_app/lib/main.dart (im AlertDialog)
// Opt-in: Ohne Tippen wird nichts gesendet. Der Prototyp hat keinen
// Empfänger; der echte Versand ist ein Adapter (ADR-0007).
TextButton(
  onPressed: () => Navigator.of(dialog).pop(),
  child: Text(tr(locale, 'error_report')),
),
```

Ein Bericht läuft über die Schnittstelle `ReportSink` im Kern
([`report.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/report.dart), [ERR-010](../../spec/06-fehler.md),
[ERR-016](../../spec/06-fehler.md)). Der Prototyp setzt sie so um: Der Standard `NoopReportSink` sendet nichts; erst der
Tipp auf „Bericht senden“ im Detail-Dialog ruft `send(ErrorReport(code))` auf, und der Bericht enthält nur den
Fehlercode. `installErrorHandlers(reports: …)` in `main.dart` ist die Stelle für einen echten Adapter; er wird als Parameter an
`showErrorDialog` weitergereicht, nicht in einer globalen Variable abgelegt. Der Test
„Widget-Fehler: ruhiger Hinweis und genau ein Dialog“ in `app_test.dart` prüft beides: ohne Tippen kein Bericht,
nach dem Tippen genau einer. **Zielbild** bleibt: Der Bericht wird **vor dem Senden angezeigt** und redigiert. Die UI-Spezifikation legt fest, was nie enthalten sein
darf: Eingaben, Feldwerte, Dateinamen, Koordinaten, URLs mit Parametern, die Textform fremder Ausnahmen
([ERR-71](../../../ui/doc/spec/06-fehlerbehandlung.md)). Erlaubt sind die App-Version, die Plattform, die Locale, der Fehlercode und
eine gekürzte Stackspur. Es gibt keinen Crash-Reporter eines Drittanbieters
([ERR-10](../../../ui/doc/spec/06-fehlerbehandlung.md)). Das schützt Nutzer, denn gerade bei Rätseln stehen in den Eingaben oft
Orte und Lösungen.

## 8. Die Abbildung auf HTTP im Server
Der Server hat kein Widget, aber dieselbe Logik und dasselbe `AppException`. Die Abbildung auf HTTP steht an **einer**
Stelle, in [`gcw_server/lib/src/json.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/json.dart). Der Kern kennt kein
HTTP ([ERR-012](../../spec/06-fehler.md), [BUILD-010](../../spec/09-build-server.md)).

```dart
// packages/gcw_server/lib/src/json.dart
/// Fehlerart → HTTP-Status.
int statusFor(AppException error) => switch (error.kind) {
  ErrorKind.input => HttpStatus.unprocessableEntity,
  ErrorKind.capability => HttpStatus.badRequest,
  ErrorKind.io => HttpStatus.badGateway,
  ErrorKind.limit => HttpStatus.gatewayTimeout,
  ErrorKind.internal => HttpStatus.internalServerError,
};

/// `AppException` → problem+json (RFC 9457). Keine Stacktraces, keine Interna.
Map<String, Object?> problemJson(AppException error) => {
  'type': 'about:blank',
  'title': error.code,
  'code': error.code,
  'kind': error.kind.name,
  if (error.limitKind != null) 'limit': error.limitKind!.name,
  if (error.fields.isNotEmpty) 'fields': error.fields,
};
```

`switch` als Ausdruck über ein `enum` heißt: Kommt ein sechster `ErrorKind` dazu, kompiliert die Datei erst, wenn er
hier eine Zeile hat. Der Aufruf `POST /tools/divide` mit `{"numerator": 1, "denominator": 0}` ergibt (Test „Fehlerpfad:
Division durch Null → 422 + problem+json“ in [`api_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/test/api_test.dart)):

```json
{
  "type": "about:blank",
  "title": "error_divide_by_zero",
  "code": "error_divide_by_zero",
  "kind": "input",
  "fields": { "field": "denominator" }
}
```

Das Format ist `application/problem+json` nach RFC 9457, ein Standard für Fehlerantworten. Der Client sieht dieselben
Informationen wie die App (Code, Art, Feld), aber als Daten. Der Text kommt bei Bedarf aus dem Textkatalog.

```mermaid
%% caption: Fehlerart zu HTTP-Status im Server (statusFor in gcw_server/lib/src/json.dart).
flowchart LR
  A["AppException.kind"] --> B["input"]
  A --> C["capability"]
  A --> D["io"]
  A --> E["limit"]
  A --> F["internal"]
  B --> B1["422"]
  C --> C1["400"]
  D --> D1["502"]
  E --> E1["504"]
  F --> F1["500"]
```

Dazu kommen Fehler der **Schnittstelle selbst**, die kein Tool-Fehler sind. Der Server meldet sie über einen kleinen
internen Typ (`_ApiProblem`) und `writeProblem`. Alle diese Antworten sind `problem+json`
(`writeJson` setzt den Inhaltstyp bei Status ab 400):

| Status | Code | Anlass |
|---|---|---|
| 400 | `invalid_json` | der Body ist kein JSON-Objekt |
| 404 | `unknown_tool`, `unknown_job`, `not_found` | Tool oder Job gibt es nicht, oder es ist nicht exponiert ([ADR-0030](../../adr/ADR-0030-server-katalog.md)) |
| 409 | `not_running` | Job schon beendet |
| 413 | `payload_too_large`, `error_file_too_large` | Body oder Datei zu groß ([ADR-0052](../../adr/ADR-0052-dateien-assetref-teilergebnisse.md)) |
| 422 | z. B. `error_divide_by_zero` | Tool-Fehler der Art `input` |
| 429 | `too_many_jobs` | mehr gleichzeitige Jobs als erlaubt, mit `Retry-After` |
| 504 | `error_limit` | Zeitlimit eines Laufs (`LimitKind.time`, 30 s, [RUN-019](../../spec/19-lauf.md)) |
| 500 | `error_internal` | alles Unerwartete |

Der letzte Punkt ist der Server-Gegenstück zum globalen Fang der App. In `GcwApi.handle` steht am Ende ein bewusst
breites `on Object`, weil hier die Grenze zum Netz liegt:

```dart
// packages/gcw_server/lib/server.dart
} on Object {
  // Bewusst breit (Grenze zum Netz): Kein Fehler darf den Prozess beenden
  // oder Interna verraten – 500 ohne Stacktrace (ERR-013).
  writeJson(response, HttpStatus.internalServerError, {
    'type': 'about:blank',
    'title': 'error_internal',
    'code': 'error_internal',
  });
}
```

Dasselbe Prinzip wie in der App: Ein Bug beendet den Prozess nicht, und der Aufrufer bekommt keinen Pfad und keine
Stackspur zu sehen ([ERR-013](../../spec/06-fehler.md)). Das Zeitlimit eines Laufs (`RunController`, [RUN-019](../../spec/19-lauf.md)) wird als
`AppException.limit(kind: LimitKind.time)` gebaut und mit `statusFor` zu 504 gemacht. Mehr zum Server steht in
[Kapitel 65](65-server.md).

## 9. Fehler in Läufen
Ein Fehler eines Tools ist ein Ereignis `RunError` im Strom (siehe [Kapitel 45](45-jobs.md)). **Abbruch ist
kein Fehler**: Ein abgebrochener Lauf endet im Zustand `cancelled`, ohne `RunError` ([ERR-018](../../spec/06-fehler.md),
[RUN-015](../../spec/19-lauf.md)). Zwei Fehlerarten sind seit R6 dazugekommen:

| Fehler | Art | Wann | Darstellung |
|---|---|---|---|
| `AppException.limit(kind: LimitKind.time)` | `limit` | Ein Lauf überschreitet 30 s oder `ToolDefinition.timeLimit` ([RUN-019](../../spec/19-lauf.md)) | Zustand `error`, Meldung „Zeitlimit“; im Server `504` |
| `error_storage_write` | `io` | Der Speicher kann nicht schreiben (Browser-Quota, Platte voll, [STATE-040](../../spec/03-zustand.md)) | läuft bis zum globalen Fang und zeigt den Fehlerdialog; die App setzt kein eigenes Limit, nichts wird verschluckt |

`error_storage_write` entsteht an genau einer Stelle: Der Adapter `PrefsKeyValueStore` fängt **jeden** Fehler des Plugins bei einem Schreibaufruf und macht daraus eine typisierte `AppException` mit `ErrorKind.io`. Die Erklärung der Persistenz steht in [Kapitel 30](30-zustand.md), Abschnitt 15. Ein unerwarteter Fehler im Tool wird zu `RunError(error_internal)`; `cause` und `stack` gehen an den `onInternalError`-Haken des Controllers (im Prototyp noch nicht an den `ErrorCenter` angeschlossen, [RUN-018](../../spec/19-lauf.md)) und nie in die JSON-Antwort.

## 10. So setzt du es um
**Einen Fehler in einem neuen Tool melden.** Du brauchst vier Stellen, alle im Tool-Ordner:

1. In `run.dart` (oder `codec.dart`) gibst du `Err(AppException('error_<tool>_<grund>', fields: {'field': '<feld-id>'}))`
   zurück. Der Code beginnt mit `error_`. `fields.field` nennst du nur, wenn der Fehler zu einem Feld gehört.
2. Bei einem Fehler, der nicht an der Eingabe liegt, setzt du die Art: `kind: ErrorKind.io` für fehlende Dateien,
   `ErrorKind.limit` (über `AppException.limit`) für Grenzen.
3. In `l10n/en.arb` des Tool-Ordners legst du den Text an: `"error_<tool>_<grund>": "…"`. Achtung: Der Test „jeder
   Textschlüssel aus Definitionen und Beiträgen hat einen Text“ ([Kapitel 50](50-i18n.md)) sammelt nur Schlüssel aus
   den Definitionen (Titel, Feldbeschriftungen, Optionen, Gruppen), **nicht** die Fehlercodes in `run.dart`. Fehlt der
   Text, fängt das kein Test; die Oberfläche zeigt dann den Rohcode (`error_…`). Prüfe den Text deshalb im
   UI-Test des Fehlerpfads.
4. Du schreibst einen Test im Kern, der den Fehlerpfad prüft ([ERR-014](../../spec/06-fehler.md)).

Der Test nutzt die Hilfsfunktionen aus
[`run_tool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/support/run_tool.dart). `runErr` führt das Tool über
`ToolEntry.runValues` aus, also **genau wie App und Server**, einschließlich der Feldprüfung:

```dart
// packages/gcw_core/test/support/run_tool.dart
/// Erwartet einen erwarteten Fehler und liefert ihn.
Future<AppException> runErr(String id, Map<String, Object?> values) async {
  final event = await runTool(id, values);
  expect(event, isA<RunError>(), reason: '$event');
  return (event as RunError).error;
}
```

```dart
// Test-Skizze nach dem Muster von family_coords_test.dart (dort: runErr('number_sequences', {...}))
test('Division durch Null -> error_divide_by_zero am Feld', () async {
  final error = await runErr('divide', {'numerator': 1, 'denominator': 0});
  expect(error.code, 'error_divide_by_zero');
  expect(error.fields['field'], 'denominator');
});
```

Weil der Test über die Registry läuft, fällt ein Tippfehler in der Feld-ID sofort auf (`error_field_unknown`). Zusätzlich
sollte für jedes Tool mit Fehlerpfad ein UI-Test prüfen, dass der Text sichtbar wird (Vorbild: „Division: Fehler
markiert das Feld“ in `field_renderer_test.dart`; Werkzeuge: `pumpTool`, `enter`, `run`, siehe [Kapitel 60](60-tests.md)).

**Einen unerwarteten Fehler testen.** Der Aufruf `showErrorDialog()` im Test, wie in „Widget-Fehler: ruhiger Hinweis und
genau ein Dialog“, reicht für die Oberfläche. Die Hooks selbst setzt der Test nicht um (der Test-Rahmen setzt eigene).

## 11. Häufige Fehler
| Fehler | Folge | Richtig |
|---|---|---|
| `0` oder `''` zurückgeben, wenn etwas schiefging | falsches Ergebnis wirkt richtig ([ERR-004](../../spec/06-fehler.md)) | `Err(AppException(…))` |
| Fehlertext im Tool schreiben | nicht übersetzbar, Server unbrauchbar | Code, Text steht in der `en.arb` |
| `catch (_) {}` | auch Bugs verschwinden ([ERR-005](../../spec/06-fehler.md)) | `on <Typ>` und `Err` oder neu werfen |
| Programmfehler in `Err` verpacken | der globale Fang sieht den Bug nie | nur erwartete Fehler als `Err` |
| `fields.field` mit falscher ID | das Feld bleibt unmarkiert | Feld-ID aus der `FieldSpec` verwenden |
| Eigene Zahlenprüfung im Tool | doppelt, andere Fehlercodes | der Kern prüft über `FieldSpec` |
| `showDialog` ohne Sperre im Fehlerhook | Dutzende Hinweise und Dialoge ([ERR-020](../../spec/06-fehler.md)) | `showErrorDialog` benutzen |
| Fehler per `StateError` für „Tool unbekannt“ | `Error` heißt Bug ([TOOL-042](../../spec/02-tool.md)) | `UnknownToolException` |
| `Exception('…')` mit Freitext in der Logik | kein stabiler Code, nicht übersetzbar | `AppException` mit `error_…` |

## 12. Wo steht was, und was fehlt
| Thema | Spezifikation | Prototyp | Test |
|---|---|---|---|
| `Result`, `AppException`, `ErrorKind` | [ERR-001 bis ERR-005](../../spec/06-fehler.md) | `result.dart` | `fields_test.dart`, `family_coords_test.dart` |
| Fehler am Feld | [ERR-006](../../spec/06-fehler.md), [UI-025](../../spec/05-ui.md) | `tool_page.dart`, `field_renderer.dart` | `field_renderer_test.dart` (Division) |
| Globaler Fang, Dialog, Platzhalter | [ERR-008, ERR-009, ERR-020, ERR-021](../../spec/06-fehler.md) | `main.dart` | `app_test.dart` (Widget-Fehler) |
| Opt-in-Bericht | [ERR-010, ERR-016](../../spec/06-fehler.md) | Knopf im Dialog, kein Versand | – |
| `ErrorBoundary`, `ErrorCenter`, `AppLog` | [ERR-007, ERR-009, ERR-011](../../spec/06-fehler.md) | **nicht gebaut** | – |
| HTTP-Abbildung | [ERR-012, ERR-013](../../spec/06-fehler.md), [BUILD-010](../../spec/09-build-server.md) | `json.dart`, `server.dart` | `api_test.dart` |
| Fehler in Läufen | [ERR-018](../../spec/06-fehler.md), [RUN-005](../../spec/19-lauf.md), [RUN-015](../../spec/19-lauf.md), [RUN-018](../../spec/19-lauf.md) | `run_contract.dart` | `run_controller_test.dart`, `run_timeout_test.dart` |
| UI-Sicht | [07-fehler.md](../../../ui/doc/spec/06-fehlerbehandlung.md) | [UI-Handbuch: Bildschirme](ui/50-bildschirme.html) | – |

Anforderung: [Q1](../../anforderungen.md). Das Zusammenspiel mit Tests und Fehler-UI erklärt [Kapitel 60](60-tests.md).

## 13. Widersprüche zwischen den Quellen
- Dieser frühere Widerspruch ist aufgelöst: [ERR-020](../../spec/06-fehler.md) folgt jetzt
  [ERR-38](../../../ui/doc/spec/06-fehlerbehandlung.md). Zuerst erscheint eine **Snackbar** „Unerwarteter Fehler“ mit „Details“
  (höchstens eine je 10 s), erst „Details“ öffnet den Dialog. Der Prototyp setzt das so um.
- [ERR-001](../../spec/06-fehler.md) nennt `AppException` als `final class` (`code`, `ErrorKind`, `fields`), wie im
  Prototyp; die UI-Spezifikation ([ERR-11](../../../ui/doc/spec/06-fehlerbehandlung.md)) will eine Hierarchie von Untertypen
  mit `messageKey`, `userAction` und `severity`. Der Prototyp hat eine einzige Klasse mit `kind`.
- Die UI-Spezifikation ([ERR-26](../../../ui/doc/spec/06-fehlerbehandlung.md)) will den Fehlertext aus **einer** Funktion
  `errorMessage(l, e)` mit exhaustivem `switch` beziehen. Der Prototyp übersetzt den Code direkt mit
  `tr(locale, error.code)`.
- Das Beispiel unter [ERR-005](../../spec/06-fehler.md) verwendet `AppException.validation`, das im Prototyp nicht
  existiert.
