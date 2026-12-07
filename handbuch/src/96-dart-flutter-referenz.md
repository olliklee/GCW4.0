# 96 · Dart- und Flutter-Referenz für Einsteiger
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: [T5](../../anforderungen.md), [U1](../../anforderungen.md), [U3](../../anforderungen.md), [Q1](../../anforderungen.md), [Q2](../../anforderungen.md), [Q3](../../anforderungen.md)
Verbindlich: Dieses Kapitel enthält keine Regeln. Die Regeln stehen in [`spec/README.md`](../../spec/README.md), zum Beispiel [`spec/06-fehler.md`](../../spec/06-fehler.md) (ERR-001, ERR-002), [`spec/08-tests.md`](../../spec/08-tests.md) (TEST-005, TEST-026) und [`spec/10-abhaengigkeiten.md`](../../spec/10-abhaengigkeiten.md) (DEP-018); zur Begründung der Typen siehe [ADR-0039](../../adr/ADR-0039-validierender-tool-vertrag.md) und [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md).

**Worum es geht und was du danach kannst.** Diese Referenz erklärt jedes Dart-Sprachmittel und jeden Flutter-Baustein, der im Prototyp (`refactoring/arc/prototype/packages/`) tatsächlich vorkommt. Du erfährst bei jedem Begriff, was er ist, wozu er gut ist, wann man ihn nimmt und wann nicht, wie er im Prototyp aussieht und welchen Fehler Einsteiger damit häufig machen. Wo mehrere Sprachmittel dasselbe Problem lösen, steht ein eigener Vergleich (Konstruktorarten, `final` gegen `const` gegen `late`, die Klassenmodifikatoren, Vererbung gegen Komposition gegen Mixin, Enum gegen `sealed`, die Notifier-Familie). Danach kannst du den Prototyp-Code lesen und ein Tool schreiben, ohne bei jedem Schlüsselwort nachzufragen.

Die Versionen sind Dart 3.14 und Flutter 3.50 (`environment: sdk: ^3.14.0` in [`pubspec.yaml`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/pubspec.yaml)). Begriffe der Architektur (Port, Generator, Erweiterungspunkt) stehen im [Glossar](95-glossar.md). Diese Referenz erklärt nur die Sprache und das Framework.

> **Was dieses Kapitel nicht ist.** Es ist kein Dart-Lehrbuch. Es nennt, was GC Wizard benutzt, und erklärt es so, dass ein Einsteiger es anwenden kann. Wer mehr will, findet die Quellen am Ende des Kapitels (Abschnitt 21). Aussagen, die sich auf die Dart- oder Flutter-Version beziehen, sind an der Dokumentation geprüft; was nicht sicher war, steht hier nicht.

## Inhalt

| Abschnitt | Was du dort findest | Typisches Vorkommen im Prototyp |
|---|---|---|
| [1. So liest du dieses Kapitel](#1-so-liest-du-dieses-kapitel) | Aufbau jedes Eintrags, Kennzeichnung „nicht im Prototyp“ | alle |
| [2. Dateien, Bibliotheken, Importe](#2-dateien-bibliotheken-importe) | `library`, `import`, `export`, `show`, `as`, `deferred`, Privatheit | `gcw_core.dart`, `tool_summaries.g.dart` |
| [3. Variablen](#3-variablen) | `var`, `final`, `const`, `late`, Vergleich | `tool_page.dart`, `definition.dart` |
| [4. Funktionen und Parameter](#4-funktionen-und-parameter) | Top-Level-Funktion, Pfeil, Parameterarten, `typedef`, Getter, `static` | `createEntry`, `services.dart` |
| [5. Klassen und Typhierarchie](#5-klassen-und-typhierarchie) | `class`, `abstract`, `sealed`, `final class`, `base`, `interface`, `mixin`, `extension`, Vergleiche | `tool.dart`, `result.dart` |
| [6. Konstruktoren](#6-konstruktoren) | alle Arten, statische Fabrikmethode, Builder-Muster, Vergleich | `result.dart`, `services.dart` |
| [7. Enums und Records](#7-enums-und-records) | `enum` mit Feldern, Records, Enum gegen `sealed` | `app_scope.dart`, `tabs_controller.dart` |
| [8. Pattern Matching](#8-pattern-matching) | `switch`-Ausdruck, Muster, `when`, `if-case` | `fields.dart`, `server.dart` |
| [9. Null-Safety](#9-null-safety) | `?`, `!`, `??`, `??=`, `?.`, `?x`, Promotion | `main.dart`, `prefs_key_value_store.dart` |
| [10. Collections](#10-collections) | Literale, `if`, `for`, Spread, Kaskade | `tool.dart`, `tool_form.dart` |
| [11. Generics](#11-generics) | `<T>`, Kovarianz, Typ-Löschung bei `ToolEntry` | `Result<T>`, `Tool<M>` |
| [12. Asynchrone Programmierung](#12-asynchrone-programmierung) | `Future`, `FutureOr`, `Stream`, `async*`, `unawaited` | `run_contract.dart`, `slow_counter/run.dart` |
| [13. Fehler in Dart](#13-fehler-in-dart) | `Exception` gegen `Error`, `on … catch`, `Never` | `tabs_controller.dart`, `server.dart` |
| [14. Flutter: Widgets und State](#14-flutter-widgets-und-state) | Widget, Stateless, Stateful, Lebenszyklus, Keys, `BuildContext` | `tool_page.dart` |
| [15. Zustand teilen](#15-zustand-teilen) | `ChangeNotifier`, `ValueNotifier`, `InheritedWidget`, `ListenableBuilder` | `app_scope.dart`, `tool_form.dart` |
| [16. Größen, Frames, App-Ereignisse](#16-groessen-frames-app-ereignisse) | `IndexedStack`, `LayoutBuilder`, `MediaQuery`, `addPostFrameCallback` | `tab_host.dart`, `main.dart` |
| [17. Fehler-Hooks, Navigation, Dialoge, Theme](#17-fehler-hooks-navigation-dialoge-theme) | `FlutterError.onError`, `Navigator`, `showDialog`, `Theme` | `main.dart`, `theme.dart` |
| [18. Deferred Loading im Web](#18-deferred-loading-im-web) | `deferred as`, `loadLibrary` | `tool_summaries.g.dart` |
| [19. Tests](#19-tests) | `test`, `testWidgets`, `pump`, `find.byKey` | `pump.dart`, `app_test.dart` |
| [20. Sammlung häufiger Einsteigerfehler](#20-sammlung-haeufiger-einsteigerfehler) | die Fehler aus allen Abschnitten auf einen Blick | alle |
| [21. Wo was erklärt wird](#21-wo-was-erklaert-wird) | Verweise auf Kapitel und offizielle Quellen | alle |

## 1. So liest du dieses Kapitel

Jeder Eintrag folgt demselben Muster: Erst steht, **was** das Sprachmittel ist. Dann steht, **wozu** es gut ist und **wann** man es nimmt. Danach kommt ein Beispiel aus dem Prototyp mit Dateipfad, und zuletzt steht ein **häufiger Fehler**. Die Beispiele sind aus dem Code kopiert, damit du die Namen im Editor wiederfindest.

Manche Sprachmittel kommen im Prototyp **nicht** vor, gehören aber zu den Vergleichen (zum Beispiel `base class`, `ValueNotifier` oder `await for`). Sie sind mit dem Satz „Im Prototyp nicht verwendet“ gekennzeichnet. Ihr Beispiel ist dann ein kurzes, eigens geschriebenes Stück Code und trägt den Hinweis „Beispiel, nicht aus dem Prototyp“.

Ein Wort zu den Dateipfaden: Alle Pfade beginnen bei `refactoring/arc/prototype/packages/`. Der Prototyp besteht aus drei Paketen. `gcw_core` ist reines Dart (Logik, kein Flutter), `gcw_app` ist die Flutter-Oberfläche, `gcw_server` ist der Server nur mit `dart:io`. Wie die Pakete zusammenhängen, erklärt [Kapitel 10](10-architektur.md).

## 2. Dateien, Bibliotheken, Importe

### `library;` und Doc-Kommentare

Eine **Bibliothek** ist in Dart die Einheit für Sichtbarkeit und Import. Im Normalfall ist eine Datei eine Bibliothek. Die Direktive `library;` ohne Namen ist **optional**. Sie dokumentiert, dass die Datei eine eigenständige Bibliothek ist, und der `///`-Kommentar direkt davor wird als Beschreibung der Bibliothek angezeigt. Fast jede Datei des Prototyps beginnt so, weil die Kommentare dort die Einführung für Einsteiger enthalten.

```dart
/// Fehler- und Ergebnistypen des Kerns (ERR-001–003).
library;

/// Art des Fehlers. Die UI entscheidet daraus, wie sie ihn zeigt.
enum ErrorKind {
```

Beispiel aus [`result.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/result.dart). Die Direktive muss vor allen `import`-Zeilen stehen. Drei Schrägstriche (`///`) leiten einen Doc-Kommentar ein, zwei (`//`) einen normalen Kommentar.

**Häufiger Fehler.** Du schreibst `library foo;` mit Namen, weil du es aus alten Anleitungen kennst. Das geht noch, ist aber überholt. Im Projekt steht immer `library;` ohne Namen.

### `import` und `package:`-Pfade

`import` macht Namen einer anderen Bibliothek verfügbar. Innerhalb eines Pakets nutzt der Prototyp relative Pfade (`import 'fields.dart';`). Zwischen Paketen nutzt er `package:`-Pfade (`import 'package:gcw_core/gcw_core.dart';`). Die Regel ist einfach: Was im selben Paket liegt, importierst du relativ. Was aus einem anderen Paket kommt, importierst du über `package:`.

```dart
import 'package:gcw_core/gcw_core.dart';
import 'package:material_ui/material_ui.dart';

import 'fields.dart';
```

Die erste Zeile stammt aus [`run_contract.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/run_contract.dart), die dritte aus [`tool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/tool.dart). Die App importiert Material-Widgets aus `package:material_ui/material_ui.dart`, nicht aus `package:flutter/material.dart` ([DEP-018](../../spec/10-abhaengigkeiten.md)).

**Häufiger Fehler.** Du importierst eine Datei aus `lib/src/` eines anderen Pakets (`package:gcw_core/src/fields.dart`). Dateien unter `src/` gelten als nicht öffentlich. Importiere stattdessen die öffentliche Datei `package:gcw_core/gcw_core.dart`.

### `export`: die öffentliche Oberfläche

`export` reicht Namen einer Datei an jeden weiter, der die exportierende Datei importiert. [`gcw_core.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/gcw_core.dart) ist die einzige Datei, die App und Server importieren, und sie exportiert alle Verträge. Ein neues Tool ändert diese Datei nie, weil Tool-Ordner dort nicht stehen.

```dart
// Verträge
export 'src/fields.dart';
export 'src/job.dart';
export 'src/result.dart';
export 'src/tool.dart';
```

**Wann.** Wenn ein Paket eine kleine, bewusst gewählte öffentliche Oberfläche haben soll. **Häufiger Fehler.** Man exportiert zu viel und macht dadurch Interna zur öffentlichen API. Das Projekt exportiert nur Verträge, Ports und die generierten Listen.

### `show`, `hide`, `as`: Namen auswählen und umbenennen

Mit `show` importiert oder exportiert man nur bestimmte Namen. Mit `hide` schließt man bestimmte aus. Mit `as` gibt man der Bibliothek ein Präfix, damit gleichnamige Namen nicht kollidieren. Im Prototyp gibt es `show` und `as`, aber kein `hide`.

```dart
// gcw_core/lib/catalogs.dart: nur diese Liste weiterreichen
export 'format_registry.g.dart' show coordinateFormats;

// gcw_app/lib/src/services.dart: Präfix für qualifizierte Zugriffe
import 'package:gcw_core/gcw_core.dart' as core;
// ...
      tools: core.toolDefinitions,
      loadTool: core.loadTool,
```

Das Präfix in [`services.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/services.dart) macht beim Lesen sichtbar, dass `toolDefinitions` und `loadTool` aus dem Kern kommen. Im Generator-Ergebnis [`tool_summaries.g.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tool_summaries.g.dart) trägt jede Definition ein Präfix (`s0`, `s1` …), weil viele Dateien denselben Namen `definition` hätten.

**Häufiger Fehler.** Zwei Importe liefern denselben Namen, und der Compiler meldet „ambiguous import“. Lösung: einen mit `as` trennen oder mit `show` einschränken.

### `deferred as`: später laden

`import '…' deferred as d4;` lädt die Bibliothek nicht beim Start, sondern erst, wenn Code `await d4.loadLibrary();` ausführt. Das ist die Grundlage für das Lazy Loading im Web (P4). Der Abschnitt [18](#18-deferred-loading-im-web) zeigt es im Zusammenhang.

### Privatheit mit `_`

Ein Name, der mit `_` beginnt, ist **bibliotheksprivat**: Er ist in der eigenen Datei sichtbar, nirgends sonst. Das gilt nicht nur für Klassenmitglieder, sondern auch für Top-Level-Namen wie `_error` in [`fields.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/fields.dart) oder `_dialogOpen` in [`main.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/main.dart). Es gibt kein `private`-Schlüsselwort.

**Häufiger Fehler.** Man erwartet, dass `_feld` nur innerhalb der Klasse unsichtbar ist. Zwei Klassen in derselben Datei sehen einander. Deshalb stehen im Prototyp zusammengehörige Varianten (`sealed class` und ihre Untertypen) bewusst in einer Datei.

## 3. Variablen

### `var`, `final`, `const`, `late` im Überblick

Dart kennt vier Wege, eine Variable anzulegen. `var` lässt den Compiler den Typ ableiten, die Variable darf neu zugewiesen werden. `final` erlaubt genau **eine** Zuweisung zur Laufzeit. `const` verlangt einen Wert, der schon beim **Kompilieren** feststeht. `late` verschiebt die Initialisierung auf später und verspricht dem Compiler, dass sie vor dem ersten Lesen passiert.

| Schlüsselwort | Wann wird der Wert festgelegt | Neu zuweisbar | Typisches Vorkommen im Prototyp |
|---|---|---|---|
| `var` | Laufzeit | ja | Zähler in Schleifen (`for (var i = 0; …)`), lokale Hilfswerte |
| `final` | Laufzeit, einmal | nein | Felder, lokale Variablen, Parameter von Konstruktoren |
| `const` | Kompilierzeit | nein | Definitionen (`const divideDefinition`), konstante Widgets, Standardwerte |
| `late` | später, vor dem ersten Lesen | bei `late final` einmal | `late final ToolForm _form;` in `initState` |

### `final` gegen `const` gegen `late`: wann welches

**`final`** ist der Normalfall für alles, was sich nach der Zuweisung nicht mehr ändert, aber erst zur Laufzeit bekannt wird (ein Konstruktorparameter, ein Ergebnis von `DateTime.now()`). `final` schützt die **Variable**, nicht den Inhalt: Eine `final List` darf weiter wachsen. Im Prototyp ist das gewollt, zum Beispiel `final List<TabSnapshot> tabs = [];` im [`TabsController`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tabs_controller.dart), der `tabs.add(…)` aufruft.

**`const`** ist strenger. Der Wert muss schon beim Kompilieren feststehen, und er ist **tief unveränderlich**: Auch alle Teile müssen konstant sein. Gleiche konstante Ausdrücke ergeben **dieselbe** Instanz im Speicher (kanonisierte Instanz). Das hat zwei Vorteile. Es kostet zur Laufzeit nichts, und Flutter kann ein `const`-Widget beim Neuaufbau überspringen, weil es dieselbe Instanz ist wie zuvor. Alle Tool-Definitionen des Prototyps sind `const`, siehe [`divide/definition.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/math/divide/definition.dart): `const divideDefinition = ToolDefinition(…)`. Innerhalb einer `const`-Umgebung darf das innere `const` entfallen, deshalb steht vor `FormBody([...])` und `FieldSpec(...)` dort kein eigenes `const`.

**`late`** ist die Ausnahme. Es gilt, wenn der Wert erst nach dem Konstruktor berechnet werden kann, aber nie `null` sein soll. In [`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_page.dart) entstehen `_form` und `_job` in `initState`, weil sie das `widget` brauchen:

```dart
class _ToolPageState extends State<ToolPage> with WidgetsBindingObserver {
  late final ToolForm _form;
  late final ToolSession _session;
```

`late final` heißt: einmal zuweisen, später. Liest man die Variable vorher, wirft Dart einen `LateInitializationError`. `late` mit Initialisierer (`late final x = berechne();`) berechnet den Wert erst beim ersten Zugriff (lazy). Auch Top-Level-Variablen und `static`-Felder werden in Dart erst beim ersten Zugriff initialisiert. Deshalb darf im [Alphabet-Beitrag](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/alphabet_values/contrib/alphabets.dart) eine `final Map` mit `for`-Schleife stehen: Sie wird einmal zur Laufzeit gebaut. Eine `const`-Map erlaubt keine `for`-Schleife.

| Frage | Antwort | Wahl |
|---|---|---|
| Steht der Wert beim Schreiben des Codes fest? | ja | `const` |
| Wird er einmal zur Laufzeit berechnet und nie geändert? | ja | `final` |
| Kann ich ihn erst in `initState` oder nach dem Konstruktor berechnen? | ja | `late final` |
| Ändert er sich im Laufe der Zeit? | ja | `var` (lokal) oder ein Feld ohne `final` |

**Häufiger Fehler.** (1) Man nimmt `late`, um eine Warnung zu unterdrücken, und vergisst dann die Zuweisung. Das Ergebnis ist ein Laufzeitfehler, den Dart bei `T?` mit einer Prüfung vermieden hätte. Nimm `late` nur, wenn die Zuweisung an **einer** Stelle garantiert vor jedem Lesen steht. (2) Man hält `final` für „deep immutable“ und wundert sich über Änderungen an Listen. Dafür gibt es `const` oder eine unveränderliche Kopie (`List.unmodifiable`).

### Typ angeben oder `var`/`final` ohne Typ

Bei lokalen Variablen genügt `final x = …;`, der Typ wird abgeleitet. Bei Feldern und Rückgabetypen von öffentlichen Methoden steht der Typ ausdrücklich, weil er dokumentiert, was gemeint ist. Der Prototyp hält sich daran: `final List<TabSnapshot> tabs = [];` als Feld, `final loaded = <TabSnapshot>[];` lokal.

## 4. Funktionen und Parameter

### Top-Level-Funktionen

Eine Funktion darf direkt in einer Datei stehen, ohne Klasse. Das ist der Normalfall, wenn keine Daten zusammengehören. Der Projektgrundsatz lautet: Eine reine Funktion bleibt eine Funktion (AGENTS.md 5.8). Im Prototyp sind das `parseToolLink` ([`deeplink.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/deeplink.dart)), `buildField` ([`field_renderer.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/field_renderer.dart)) und `createEntry()` in jedem `run.dart`.

```dart
/// Die Naht zum Generator: genau diese Top-Level-Funktion sucht er (TOOL-038).
ToolEntry createEntry() => const ToolEntry(Rot13Tool());
```

Aus [`rotation_rot13/run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/crypto/rotation_rot13/run.dart). **Häufiger Fehler.** Man verpackt eine Funktion in eine Klasse mit nur einer statischen Methode. Das bringt nichts, was die Funktion nicht auch kann.

### Pfeil-Syntax `=>` und Blockkörper

`=> ausdruck;` ist die Kurzform für `{ return ausdruck; }`. Sie passt, wenn der Körper ein einzelner Ausdruck ist. Sobald mehrere Anweisungen nötig sind, nimmt man `{ … }`. Beide sind gleichwertig.

### Parameterarten: positional, benannt, optional, `required`

Dart hat zwei Parameterarten. **Positionale** Parameter erkennt man an der Reihenfolge (`Choice('fibonacci', 'member.fibonacci')`). **Benannte** Parameter stehen in geschweiften Klammern und werden mit Namen übergeben. Ein benannter Parameter ist optional, wenn er einen Standardwert hat oder nullable ist. `required` macht ihn zur Pflicht.

```dart
// gcw_app/lib/src/tool_page.dart
const ToolPage({
  super.key,
  required this.entry,
  required this.services,
  this.initialValues = const {},
  this.defaultCoordinateFormat,
  this.onSaved,
});
```

Pflichtwerte (`entry`, `services`) sind `required`. Optionale haben einen Standardwert (`initialValues = const {}`) oder dürfen `null` sein (`defaultCoordinateFormat`). Standardwerte müssen konstant sein. Benannte Parameter lesen sich am Aufruf von selbst, und sie ersetzen in Dart oft ein ganzes Builder-Muster (Abschnitt [6](#6-konstruktoren)).

**Häufiger Fehler.** Man gibt einem benannten Parameter weder `required` noch einen Standardwert. Dann muss sein Typ nullable sein, sonst meldet der Compiler einen Fehler.

### Funktionstypen, Closures und `typedef`

Funktionen sind Werte. Der Typ `void Function(String locale)` beschreibt „eine Funktion mit einem `String`-Parameter ohne Rückgabewert“. `VoidCallback` ist der Flutter-Name für `void Function()`. Eine **Closure** ist eine Funktion, die Variablen ihrer Umgebung mitnimmt:

```dart
// gcw_app/lib/src/app_scope.dart
final void Function(String locale) onLocaleChanged;
final VoidCallback onThemeToggled;
```

Mit `typedef` gibt man einem Funktionstyp einen Namen. Das macht lange Signaturen lesbar. Aus [`services.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/services.dart):

```dart
typedef Clock = DateTime Function();
typedef IdGenerator = String Function();
typedef ToolLoader = Future<ToolEntry> Function(String id);
```

`typedef` darf seit Dart 2.13 jeden Typ benennen, auch Records. Der Test [`rot13_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/rot13_test.dart) nutzt das für eine typisierte Falltabelle: `typedef Rot13Case = ({String name, String input, String mode, String expected});`.

Ein **Tear-off** übergibt eine vorhandene Methode, ohne sie aufzurufen: `controller.addListener(notifyListeners)` in [`tool_form.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_form.dart) übergibt die Methode `notifyListeners`, nicht ihr Ergebnis. **Häufiger Fehler.** `onPressed: _run()` ruft `_run` sofort auf, gemeint ist `onPressed: _run` oder `onPressed: () => _run()`.

### Getter

Ein **Getter** sieht aus wie ein Feld, ist aber eine Funktion ohne Klammern: `ToolDefinition get definition => rot13Definition;`. Man nimmt ihn für Werte, die sich aus anderen ableiten und billig sind. Das ist hier etwa `ToolDefinition.acceptedKeys` (in [`tool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/tool.dart) aus dem Body berechnet, nie gepflegt) oder `bool get hasInput` in `ToolForm`. Ein Getter darf keine Nebenwirkungen haben und nichts Teures tun. Sonst nimm eine Methode.

Ein abstrakter Getter in einer Oberklasse darf in der Unterklasse durch ein einfaches **Feld** überschrieben werden. `ToolBody` deklariert `List<FieldSpec> get fields;`, `FormBody` überschreibt es mit `@override final List<FieldSpec> fields;`. Für den Aufrufer ist das nicht unterscheidbar.

### `static`

`static` gehört zur Klasse, nicht zur Instanz. Der Prototyp nutzt es für Konstanten (`static const _key = 'v1/favorites';` in [`favorites.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/favorites.dart)), für Zugriffsmethoden (`AppScope.of(context)`) und für Hilfsfunktionen (`static Future<void> _noop() async {}` in [`job.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/job.dart)). Eine `static`-Methode ist von einer Top-Level-Funktion nur durch den Namensraum unterschieden. Nimm `static`, wenn die Funktion eng zur Klasse gehört und unter ihrem Namen gefunden werden soll (`AppScope.of`). Sonst reicht eine Top-Level-Funktion.

## 5. Klassen und Typhierarchie

### Was eine Klasse ist und wie der Prototyp sie schneidet

Eine Klasse bündelt Daten (Felder) und Verhalten (Methoden). Im Prototyp haben fast alle konkreten Klassen den Modifikator `final class`. Das ist eine bewusste Voreinstellung: Eine Klasse, die niemand ableiten soll, wird so geschlossen. Ohne Modifikator (`class`) stehen nur Klassen, die Flutter-Basisklassen erweitern oder von Tests ersetzt werden sollen (`RunController`, `TabsController`, `ToolPage`).

Die Modifikatoren steuern, **was andere Bibliotheken mit einer Klasse tun dürfen**: erben (`extends`), ihre Schnittstelle übernehmen (`implements`) oder sie instanziieren. Innerhalb der eigenen Bibliothek (Datei) gelten die Einschränkungen nicht. Deshalb dürfen `FormBody` und `ToolBody` in derselben Datei stehen.

### `abstract`, `sealed`, `interface`, `final class`, `base` im Vergleich

| Modifikator | Außerhalb der Datei erben | Außerhalb der Datei implementieren | Direkt instanziierbar | `switch` prüft Vollständigkeit | Vorkommen im Prototyp |
|---|---|---|---|---|---|
| `class` | ja | ja | ja | nein | `RunController`, `TabsController`, `ToolPage` |
| `abstract class` | ja | ja | nein | nein | `CalcTool`, `CodecTool` |
| `abstract interface class` | nein | ja | nein | nein | `KeyValueStore`, `AssetSource` |
| `interface class` | nein | ja | ja | nein | im Prototyp nicht verwendet |
| `base class` | ja | nein | ja | nein | im Prototyp nicht verwendet |
| `final class` | nein | nein | ja | nein | `AppException`, `Ok`, `Err`, `ToolEntry`, `ToolDefinition` |
| `sealed class` | nein | nein | nein (implizit abstrakt) | ja | `Result`, `RunEvent`, `FieldKind`, `ToolBody`, `Tool` |

Die Tabelle gilt für Bibliotheksgrenzen. Wie man wählt, zeigt das Diagramm.

```mermaid
%% caption: Entscheidungshilfe für Klassenmodifikatoren
flowchart TB
  A["Neuer Typ"] --> B{"Nur ein Vertrag, keine Implementierung?"}
  B -->|"ja"| C["abstract interface class"]
  B -->|"nein"| D{"Feste Liste von Varianten, switch soll vollständig sein?"}
  D -->|"ja"| E["sealed class mit final class je Variante"]
  D -->|"nein"| F{"Darf eine andere Bibliothek erben?"}
  F -->|"nein"| G["final class"]
  F -->|"ja"| H{"Darf sie auch implementieren?"}
  H -->|"ja"| I["abstract class oder class"]
  H -->|"nein"| J["base class"]
```

**`abstract class`** ist eine Klasse, die man nicht direkt erzeugt, weil sie abstrakte Mitglieder haben darf. Man nimmt sie als gemeinsame Basis mit teilweise fertigem Verhalten. `CalcTool<M>` ist so eine Basis: Sie schreibt `run` vor, das jedes konkrete Tool ausfüllt.

**`sealed class`** ist eine abstrakte Klasse, deren direkte Untertypen alle in **derselben Bibliothek** stehen müssen. Der Compiler kennt dadurch alle Varianten und prüft, dass ein `switch` jede behandelt. Man nimmt sie, wenn eine feste Liste von Fällen gemeint ist und kein Fall vergessen werden darf. Im Prototyp ist das bei `Result` (Ok oder Err), `RunEvent` (vier Ereignisse), `FieldKind` (neun Feldarten) und `ToolBody` der Fall. Fügt man eine Feldart hinzu, bricht der Build an jedem `switch`, der sie noch nicht kennt. Das ist gewollt (siehe [Kapitel 13, Abschnitt 11](13-feldmodell.md)).

```dart
/// `Ok` **oder** `Err` – nie ein stiller Defaultwert (Q1).
sealed class Result<T> {
  const Result();
}

final class Ok<T> extends Result<T> {
  final T value;
  const Ok(this.value);
}

final class Err<T> extends Result<T> {
  final AppException error;
  const Err(this.error);
}
```

Aus [`result.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/result.dart). Die Varianten sind `final class`: Niemand kann sie weiter ableiten, also gibt es keine dritte, unbekannte Variante.

**`abstract interface class`** ist ein reiner Vertrag. Er hat keine Implementierung, und andere Bibliotheken dürfen ihn nur mit `implements` erfüllen, nicht mit `extends`. Das passt zu den Ports des Kerns: `KeyValueStore` in [`key_value_store.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/key_value_store.dart) wird von `InMemoryKeyValueStore` (im Kern, für Tests) und `PrefsKeyValueStore` (in der App, mit `SharedPreferences`) erfüllt.

**`final class`** ist eine Klasse, die niemand ableiten oder nachbauen darf. Man nimmt sie für Werttypen und für Klassen, deren Verhalten nicht ersetzt werden soll.

**`base class`** ist das Gegenstück zum Interface: Eine andere Bibliothek darf erben, aber nicht nur die Schnittstelle nachbauen. Damit bleibt garantiert, dass der Konstruktor und die Logik der Basis immer laufen. Im Prototyp nicht verwendet, weil kein Typ diese Garantie braucht. `interface class` (ohne `abstract`) erlaubt `implements`, aber kein `extends`, und lässt sich im Gegensatz zu `abstract interface class` instanziieren. Im Prototyp ebenfalls nicht verwendet.

**Häufiger Fehler.** Man gibt jeder Klasse den Modifikator `abstract` und `interface`, „weil es sauberer aussieht“. Eine Schnittstelle mit nur einer Implementierung ist Zeremonie, die ein neues Tool teurer macht ([Kapitel 16](16-architektur-qualitaet.md)). Ein Port bekommt `abstract interface class`, weil es **mehrere** Implementierungen gibt (Produktion, Test). Ein Werttyp bekommt `final class`.

### `extends`, `implements`, `with`

`extends` übernimmt Felder und Methoden der Oberklasse und deren Konstruktor-Aufruf (`super`). Eine Klasse hat genau **eine** Oberklasse. `implements` verspricht nur die Schnittstelle: Die Klasse muss jedes Mitglied selbst ausfüllen und erbt keinen Code. Beliebig viele Schnittstellen sind möglich. `with` mischt den Code eines **Mixins** ein.

```dart
// extends: Tool-Arten sind Untertypen des sealed Tool<M> (tool.dart)
abstract class CalcTool<M> extends Tool<M> {
  const CalcTool();
  FutureOr<Result<ToolOutput>> run(M model, RunContext ctx);
}

// implements: AppException erfüllt die Schnittstelle Exception (result.dart)
final class AppException implements Exception {

// with: ein Mixin aus Flutter kommt dazu (tool_page.dart)
class _ToolPageState extends State<ToolPage> with WidgetsBindingObserver {
```

Das dritte Beispiel zeigt alle drei Wörter zusammen: `State<ToolPage>` ist die einzige Oberklasse, `WidgetsBindingObserver` ist ein Mixin. **Häufiger Fehler.** Man schreibt `implements State<ToolPage>` statt `extends` und der Compiler verlangt, jedes Mitglied von `State` selbst zu schreiben. Wer `implements` benutzt, erbt keinen Code.

### `mixin`

Ein **Mixin** ist ein Stück Verhalten, das man in mehrere Klassen einmischen kann, ohne eine gemeinsame Oberklasse zu brauchen. Man nimmt es für ergänzende Fähigkeiten. Im Prototyp definiert niemand ein eigenes Mixin. `WidgetsBindingObserver` ist eines aus Flutter: Es liefert leere Standardmethoden für App-Ereignisse (zum Beispiel `didChangeAppLifecycleState`), und die Klasse überschreibt nur, was sie braucht. Abschnitt [16](#16-groessen-frames-app-ereignisse) zeigt den Einsatz.

**Häufiger Fehler.** Man mischt ein Mixin ein, vergisst aber, es in `initState` mit `WidgetsBinding.instance.addObserver(this)` anzumelden. Das Mixin allein reicht nicht, die Anmeldung gehört dazu, und `dispose` meldet wieder ab.

### Vererbung gegen Komposition gegen Mixin

| Mittel | Bedeutung | Gut für | Kosten | Beispiel im Prototyp |
|---|---|---|---|---|
| Vererbung (`extends`) | Die Unterklasse **ist ein** Untertyp und erbt Code | feste Typfamilien mit klarem Vertrag, besonders mit `sealed` | enge Kopplung an die Oberklasse, nur eine Oberklasse | `CodecTool extends Tool`, `Ok extends Result`, `TabsController extends ChangeNotifier` |
| Komposition (Feld) | Die Klasse **hat ein** Objekt und ruft es auf | Verhalten zusammenstecken und im Test ersetzen | etwas mehr Weiterleitung | `_ToolPageState` hält `ToolForm` und die `ToolSession` des Tabs |
| Mixin (`with`) | Die Klasse **kann auch** etwas und bekommt den Code dazu | Querschnitts-Fähigkeiten, die nicht in eine Hierarchie passen | versteckte Kopplung, wenn Mixins Zustand teilen | `with WidgetsBindingObserver` |

Die Faustregel des Projekts lautet: **Komposition zuerst.** Die Tool-Seite erbt nicht von einem Formular und einer Lauf-Steuerung, sie besitzt das Formular und hört die `ToolSession` ab ([`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_page.dart)). Dadurch lassen sich `ToolForm` und `ToolSession` ohne Widget testen. Vererbung kommt nur dort vor, wo ein Vertrag eine feste Familie bildet (Tool-Arten, Ergebnis, Feldarten) oder wo Flutter eine Basisklasse vorgibt (`State`, `ChangeNotifier`, `InheritedWidget`).

**Häufiger Fehler.** Man baut eine tiefe Vererbungskette für gemeinsamen Code. Das Ergebnis ist die Basisklasse mit allen Optionen, die SOLID „I“ verbietet. Frage stattdessen, ob eine Funktion oder ein Feld reicht.

### Erweiterungen: `extension` und `extension type`

Eine **`extension`** fügt einem vorhandenen Typ Methoden hinzu, ohne ihn zu ändern. Der Prototyp definiert keine eigene, nutzt aber die des SDK: `ThemeMode.values.asNameMap()` in [`main.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/main.dart) und `.firstOrNull` in [`tabs_controller.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tabs_controller.dart) sind Extension-Methoden.

Ein **`extension type`** (Dart 3.3) ist ein neuer statischer Typ um einen bestehenden, ohne Laufzeitkosten. Der Compiler behandelt ihn als eigenen Typ, zur Laufzeit ist es der darunterliegende Wert:

```dart
/// `extension type` macht aus einem `String` einen eigenen Typ ohne
/// Laufzeitkosten: Man kann keine beliebige Zeichenkette übergeben, wo eine
/// Konstanten-ID erwartet wird (Dart 3.3+).
extension type const ConstantsModel(String key) {}
```

Aus [`constants/model.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/science/constants/model.dart). Ein `ConstantsModel` ist **kein** `String` für den Compiler, `.key` liefert den Inhalt. Man nimmt ihn, wenn eine ID oder ein Wert vor Verwechslung geschützt werden soll, aber kein Objekt kosten darf. **Häufiger Fehler.** Man verlässt sich zur Laufzeit auf den Typ: `value is ConstantsModel` prüft in Wahrheit den darunterliegenden `String`.

### `@override`

`@override` kennzeichnet, dass eine Methode, ein Getter oder ein Feld ein Mitglied der Oberklasse oder Schnittstelle ersetzt. Der Analyzer meldet einen Hinweis, wenn nichts überschrieben wird (etwa nach einem Tippfehler im Namen). Im Prototyp steht `@override` bei `build`, `initState`, `dispose`, `definition`, `create` und allen Tool-Methoden. Er ist Pflicht im Stil, auch wenn der Compiler ihn nicht erzwingt.

**Häufiger Fehler.** Man überschreibt `initState` oder `dispose` ohne `super.initState()` beziehungsweise `super.dispose()`. Flutter legt eigene Arbeit in diese Methoden. In `initState` steht `super.initState()` am Anfang, in `dispose` am Ende.

## 6. Konstruktoren

### Alle Arten im Überblick

Ein Konstruktor erzeugt ein Objekt. Dart kennt dafür mehrere Formen, die unterschiedliche Aufgaben haben. Die Tabelle zeigt, wann welche Form gemeint ist.

| Form | Schreibweise | Wozu | Rückgabe | `const` möglich | Beispiel im Prototyp |
|---|---|---|---|---|---|
| generativ | `Choice(this.id, this.labelKey);` | Felder setzen | immer ein neues Objekt dieser Klasse | ja | `Choice`, `FieldSpec` |
| mit Initialisierungsliste | `RunContext(...) : pause = pause ?? _noop;` | Felder berechnen oder prüfen vor dem Rumpf | neues Objekt | ja, wenn alles konstant ist | `RunContext`, `AppServices`, `UnitFieldKind` |
| benannt | `Klasse.name(...)` | mehrere Wege zum Objekt mit sprechendem Namen | neues Objekt (generativ) | ja | im Prototyp nur als `factory` |
| weiterleitend | `Klasse.name() : this(0);` | einen Konstruktor auf einen anderen abbilden | neues Objekt | ja | im Prototyp nicht verwendet |
| `const` | `const Choice(…)` | Compile-Zeit-Konstante | kanonische Instanz | ist selbst `const` | `ToolEntry`, `FieldSpec`, `Choice` |
| `factory` | `factory Klasse.name(...) => …` | ableiten, prüfen, vorhandenes Objekt oder Untertyp liefern | **ein Objekt dieses Typs** (nie `null`) | nein | `AppException.limit`, `AppServices.standard` |
| `this.`-Parameter | `this.id` | Feld direkt aus dem Parameter setzen | | | fast jeder Konstruktor |
| `super.`-Parameter | `super.key` | Parameter an den Oberklassen-Konstruktor durchreichen | | | `ToolPage`, `AppScope` |

### Generativer Konstruktor und `this.`-Parameter

Der Standard. Ein Parameter `this.id` setzt das Feld `id` direkt, ohne Rumpf. Mit `const` davor und nur `final` Feldern entsteht eine Konstante.

```dart
final class Choice {
  final String id;
  final String labelKey;
  const Choice(this.id, this.labelKey);
}
```

Aus [`fields.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/fields.dart). Positionale Parameter können auch optional sein, wenn man sie in eckige Klammern setzt (`const InMemoryAssetSource([this.files = const {}]);` in [`assets.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/assets.dart)). **Häufiger Fehler.** `const` auf einem Konstruktor mit nicht-`final` Feld: Der Compiler meldet das als Fehler, denn eine Konstante darf sich nicht ändern.

### Initialisierungsliste

Nach dem Doppelpunkt stehen Zuweisungen und Prüfungen, die **vor** dem Rumpf laufen. Man nimmt sie, wenn ein Feld aus einem Parameter berechnet wird oder `assert` den Aufruf prüfen soll. Der Rumpf kann dann entfallen.

```dart
// gcw_core/lib/src/job.dart: Standardwert für den Funktionsparameter
const RunContext({Future<void> Function()? pause, this.assets})
  : pause = pause ?? _noop;

// gcw_core/lib/src/fields.dart: Prüfung beim Anlegen
const UnitFieldKind({this.category, this.categoryField})
  : assert(category != null || categoryField != null);
```

`pause ?? _noop` funktioniert hier auch in einem `const`-Konstruktor, weil der Tear-off einer statischen Funktion konstant ist. `assert` läuft nur im Debug-Modus. Im Release ist die Prüfung weg. **Häufiger Fehler.** Man benutzt `this` in der Liste. Das geht nicht, das Objekt gibt es noch nicht. Parameter und andere Initialisierungen sind erlaubt.

### Benannte Konstruktoren

Mehrere Wege zum Objekt mit sprechendem Namen: `Klasse.name(...)`. In Dart ersetzen sie das, was andere Sprachen durch überladene Konstruktoren lösen, denn Dart erlaubt pro Klasse genau **einen** unbenannten Konstruktor.

```dart
// Beispiel, nicht aus dem Prototyp (der Prototyp nutzt hier factory-Konstruktoren)
class Range {
  final int from;
  final int to;
  const Range(this.from, this.to);
  const Range.single(int value) : from = value, to = value;   // benannt, mit Initialisierungsliste
  const Range.zero() : this(0, 0);                            // weiterleitend
}
```

**Häufiger Fehler.** Man überlädt, wie man es aus Java kennt (`Range(int)` und `Range(int, int)`). Dart kennt das nicht, nimm einen benannten Konstruktor oder einen optionalen Parameter.

### `factory`

Ein `factory`-Konstruktor sieht von außen wie jeder andere aus, läuft aber wie eine Funktion: Er darf rechnen, prüfen, ein vorhandenes Objekt wiederverwenden oder einen **Untertyp** liefern. Er muss ein Objekt seines Typs zurückgeben und kann **nicht** `null` oder ein `Future` liefern. Er hat kein `this`, und er ist nicht `const`.

```dart
/// gcw_core/lib/src/result.dart: code und kind gehören fest zum Limit
factory AppException.limit({required LimitKind kind}) =>
    AppException('error_limit', kind: ErrorKind.limit, limitKind: kind);

/// gcw_app/lib/src/services.dart: erst Teile bauen, dann das fertige Objekt
factory AppServices.standard() {
  final storage = PrefsKeyValueStore(prefix: storagePrefix);
  return AppServices(
    history: HistoryStore(storage),
    usage: UsageStore(storage),
    storage: storage,
    // ...
  );
}
```

Der erste Fall schützt vor Vergessen: Wer ein Limit melden will, kann `code` und `kind` nicht falsch kombinieren. Der zweite ist die Verdrahtung der Dienste an einer Stelle, der **Composition Root** ([Kapitel 10, Abschnitt 7](10-architektur.md)). Das dritte Beispiel ist [`ServerConfig.fromEnvironment()`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/config.dart): Es liest Umgebungsvariablen und fällt auf Standardwerte zurück.

**Häufiger Fehler.** Man hält `factory` für „baut später“. Der Factory-Code läuft sofort, beim Aufruf. Wer den Bau verzögern will, übergibt eine Funktion (Builder, siehe unten).

### Statische Fabrikmethode

Eine `static`-Methode, die ein Objekt liefert, sieht beim Aufruf genauso aus wie ein `factory`-Konstruktor (`HistoryEntry.fromJson(json)`). Sie darf aber **jeden** Rückgabetyp haben, auch `null` oder ein `Future`.

```dart
/// gcw_core/lib/src/symbols.dart: `null`, wenn ein Pflichtfeld fehlt.
/// Der Aufrufer entscheidet, ob das ein Fehler ist.
static SymbolEntry? fromJson(Map<String, Object?> json) {
  final code = json['code'];
  final name = json['name'];
  if (code is! String || name is! String) return null;
  return SymbolEntry(code, name);
}
```

Genau das kann ein `factory` nicht: Er müsste ein `SymbolEntry` liefern und könnte „ungültig“ nur durch eine Ausnahme melden. Eine statische Methode mit nullable Rückgabe oder mit `Result<T>` passt besser, wenn der Aufruf **scheitern darf**. Für asynchrone Erzeugung (`static Future<X> create()`) gilt dasselbe, weil ein Konstruktor nie ein `Future` liefert.

### Builder-Muster und warum Dart es selten braucht

In Sprachen ohne benannte Parameter braucht man für Objekte mit vielen optionalen Teilen ein **Builder-Objekt**: `Request.builder().url(…).timeout(…).build()`. Das vermeidet Konstruktoren mit zehn Parametern in fester Reihenfolge. Dart löst dieses Problem schon in der Sprache: **benannte Parameter** mit Standardwerten, `required` für Pflichtfelder, und `const` für Unveränderliches.

```dart
// gcw_server/lib/src/config.dart: ein Aufruf, jeder Wert benannt, alles optional
const ServerConfig({
  this.assetRoot = 'packages/gcw_core',
  this.maxConcurrentJobs = 2,
  this.jobTtl = const Duration(minutes: 10),
  this.runSyncWait = const Duration(milliseconds: 500),
  this.jobTimeout = const Duration(minutes: 10),
});

// Aufruf: nur das ändern, was abweicht
const ServerConfig(maxConcurrentJobs: 4)
```

Für veränderliche Objekte, die man schrittweise einrichtet, gibt es die **Kaskade** `..` (Abschnitt [10](#10-collections)): `_form = ToolForm(…)..addListener(_onFormChanged);`. Für unveränderliche Objekte, von denen man eine leicht geänderte Kopie braucht, hat sich in Flutter `copyWith` eingebürgert: `MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale))` in [`main.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/main.dart).

Ein echter Builder lohnt sich nur, wenn der Bau **mehrere Schritte mit Prüfung** braucht, die man nicht in einem Aufruf ausdrücken kann, zum Beispiel wenn Teile erst nach und nach eintreffen. Im Prototyp gibt es keinen. Flutters `XxxBuilder`-Klassen (`LayoutBuilder`, `FutureBuilder`) sind etwas anderes: Sie sind **Widgets**, die eine Funktion bekommen, die sie später aufrufen (Abschnitt [16](#16-groessen-frames-app-ereignisse)).

### Vergleich: Konstruktor, benannt, `const`, `factory`, statische Methode, Builder

| Du willst … | Nimm | Weil |
|---|---|---|
| ein Objekt aus einigen Werten bauen | generativer Konstruktor mit `this.`-Parametern | einfachste Form, wird vom Compiler geprüft |
| viele optionale Werte setzen | benannte optionale Parameter mit Standardwerten | lesbar am Aufruf, kein Builder nötig |
| eine Konstante ohne Laufzeitkosten | `const`-Konstruktor | gleiche Instanz, schneller Neuaufbau in Flutter |
| ein Objekt aus anderen ableiten und dabei Felder nicht falsch kombinieren lassen | `factory` oder benannter Konstruktor | Aufrufer kann Felder nicht vergessen |
| ein Objekt aus JSON lesen, das **ungültig** sein darf | statische Fabrikmethode mit nullable Rückgabe oder `Result` | ein `factory` kann nicht `null` liefern |
| ein Objekt asynchron erzeugen | statische Methode mit `Future` | ein Konstruktor liefert nie ein `Future` |
| ein Objekt über mehrere geprüfte Schritte zusammensetzen | Builder-Klasse (selten) | nur dann ist die Hilfsklasse ihren Preis wert |
| ein unveränderliches Objekt leicht ändern | `copyWith` | gängige Konvention in Flutter |

## 7. Enums und Records

### `enum` mit Feldern

Ein `enum` ist eine feste Liste benannter Werte. Mit Feldern und `const`-Konstruktor trägt jeder Wert Daten. Der `switch` über ein Enum prüft die Vollständigkeit, genau wie bei `sealed`.

```dart
/// Drei Schriftstufen wie in der UI-Spec (THM-33); kein Schieberegler.
enum FontSizeLevel {
  small(0.875),
  medium(1.0),
  large(1.25);

  const FontSizeLevel(this.factor);
  final double factor;
}
```

Aus [`app_scope.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/app_scope.dart). Jeder Wert hat `.name` (`'medium'`), und `FontSizeLevel.values.asNameMap()[text]` macht aus einem gespeicherten Text wieder den Wert. So legt `main.dart` Einstellungen ab: `value.name` schreiben, `asNameMap()[stored]` lesen. Weitere Enums des Prototyps: `ErrorKind`, `LimitKind`, `ServerExposure`, `JobState`, `AppDestination`.

**Häufiger Fehler.** Man speichert den Index (`.index`) statt des Namens. Fügt jemand einen Wert in der Mitte ein, passt jeder alte Eintrag nicht mehr. Speichere `.name`.

### Records und Destrukturierung

Ein **Record** fasst mehrere Werte zusammen, ohne dass man eine Klasse schreibt. Positionale Felder heißen `$1`, `$2`; benannte Felder stehen in geschweiften Klammern.

```dart
// gcw_app/lib/src/tabs_controller.dart: Rückgabetyp ist (toolId, values) oder null
Future<(String, Map<String, Object?>)?> _readRecord(String key) async {
  // ...
  return (toolId, values.cast<String, Object?>());
}

// Aufrufer
final entry = await services.loadTool(record.$1);
loaded.add(TabSnapshot(id, entry, record.$2));
```

```dart
// gcw_core/lib/src/coords_types.dart: Funktionstyp mit Record-Ergebnis
final (double, double)? Function(String input) parse;
```

Das Muster **Destrukturierung** zerlegt einen Record in Variablen: `final (toolId, values) = record;`. Im Prototyp nicht verwendet, aber gleichwertig zu `record.$1` und `record.$2`. Benannte Records mit `typedef` taugen für Testtabellen, weil ein Tippfehler im Feldnamen sofort auffällt (`typedef Rot13Case = ({String name, String input, String mode, String expected});` in [`rot13_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/rot13_test.dart), [TEST-026](../../spec/08-tests.md)).

**Wann Record, wann Klasse.** Ein Record passt für ein kurzes, lokales Bündel. Sobald der Wert einen Namen, Methoden oder Dokumentation braucht, ist eine Klasse (`TabSnapshot`, `DeepLinkTarget`) richtiger. **Häufiger Fehler.** Man gibt Records mit sieben Positionsfeldern zurück und niemand weiß, was `$5` ist.

### Enum gegen `sealed class`

Beide beschreiben „einer von mehreren festen Fällen“, beide prüft der `switch` auf Vollständigkeit. Der Unterschied liegt darin, **was ein Fall trägt**.

| Kriterium | `enum` | `sealed class` mit Untertypen |
|---|---|---|
| Daten je Fall | gleiche Felder für alle Werte (`factor`) | **jeder** Fall hat eigene Felder (`min`/`max`, `options`, `output`, `error`) |
| Anzahl der Instanzen | genau eine je Wert | beliebig viele |
| Speichern als Text | `.name` und `asNameMap()` | eigener Code nötig |
| `const` Liste der Werte | `values` | nicht vorhanden |
| Vorkommen im Prototyp | `ErrorKind`, `FontSizeLevel`, `ServerExposure`, `JobState`, `AppDestination` | `Result`, `RunEvent`, `FieldKind`, `ToolBody`, `StartResult` |

Die Faustregel: Haben alle Fälle dieselbe Form (nur ein Name, vielleicht eine Zahl), nimm ein Enum. Trägt jeder Fall andere Daten, nimm `sealed`. `RunEvent` kann nicht als Enum gebaut werden, weil `RunProgress` zwei Zahlen und `RunDone` ein Ergebnis trägt. `ErrorKind` könnte nicht sinnvoll `sealed` sein, weil seine Fälle nichts unterscheidet außer dem Namen.

## 8. Pattern Matching

Seit Dart 3 kann man Werte nicht nur vergleichen, sondern ihre **Form prüfen und gleichzeitig zerlegen**. Das ist das Herzstück des Prototyps, weil `sealed` und Muster zusammen den Compiler zum Prüfer machen: Er meldet jeden `switch`, der einen Fall vergisst.

### `switch`-Ausdruck und `switch`-Anweisung

Ein `switch` kann ein **Ausdruck** sein, der einen Wert liefert (`=>` je Fall, Kommas zwischen den Fällen), oder eine **Anweisung** (Doppelpunkt, mehrere Zeilen je Fall). In beiden Formen gibt es kein `break` und kein Durchfallen: Ein Fall endet am Ende seines Rumpfes.

```dart
// gcw_app/lib/tab_host.dart: Ausdruck über ein Enum, jeder Fall ein Widget
Widget _destinationPage() => switch (_destination) {
  AppDestination.start => HomePage(onOpen: _open, tools: _services.tools, usage: _usage),
  AppDestination.tools => ToolsPage(tools: _services.tools, onOpen: _open),
  AppDestination.favorites => FavoritesPage(/* ... */),
  AppDestination.tabs => TabsSheetLauncher(tabs: _tabs), // Tabs: Bottom-Sheet (R6)
};
```

Bei einem Enum oder einem `sealed`-Typ ist der `switch` **erschöpfend** (exhaustive): Fehlt ein Fall, meldet der Compiler einen Fehler und kein `default` ist nötig. Ein `default` ist hier sogar schädlich, weil es den Fehler versteckt, wenn jemand einen Fall hinzufügt. Nur bei offenen Typen (zum Beispiel `String`, wie im Server-Router) braucht man `default`.

**Häufiger Fehler.** Man ergänzt `default:`, damit der Compiler schweigt. Damit verliert man genau den Schutz, den `sealed` bietet.

### Objektmuster: `Ok(:final value)`

Ein **Objektmuster** prüft den Typ und liest Felder in Variablen. `Ok(:final value)` heißt: „Es ist ein `Ok`, nimm sein Feld `value` als neue `final`-Variable `value`“. Der Doppelpunkt vor dem Namen kürzt `value: final value` ab.

```dart
/// gcw_core/lib/src/tool.dart (Ende von ToolEntry.runValues): Result in den Ereignisstrom wandeln
switch (result) {
  case Ok(:final value):
    yield RunDone(value);
  case Err(:final error):
    yield RunError(error);
}
```

Der `switch` hat keinen `default`, und trotzdem ist er vollständig, weil `Result` `sealed` ist und nur `Ok` und `Err` kennt. Dasselbe Muster liest in `buildField` ([`field_renderer.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/field_renderer.dart)) die Grenzen einer Ganzzahl: `IntegerFieldKind(:final min, :final max) => _textInput(…)`.

### Oder-Muster

Mit `||` fasst man mehrere Muster zu einem Fall zusammen: `case TextFieldKind() || CoordinateFieldKind():` in [`fields.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/fields.dart) prüft beide Feldarten gleich (beide sind Text). Ein Beispiel ist `case RunProgress() || RunPartial(): break;` für „dieser Fall ist hier nicht von Belang“ (so würde ein Server-Code, der nur auf das Ende wartet, die Zwischenereignisse zusammenfassen).

### Guard `when`

Ein **Guard** hängt eine zusätzliche Bedingung an ein Muster. Das Muster trifft nur, wenn auch die Bedingung wahr ist.

```dart
// gcw_app/lib/src/tool_form.dart: Kategorie gewechselt, abhängige Einheitenfelder zurücksetzen
if (other.kind case UnitFieldKind(:final categoryField)
    when categoryField == field.id) {
  _picked[other.id] = unitsFor(other).first.key;
}
```

### `if-case` und Null-Muster

`if (wert case muster)` ist ein `switch` mit genau einem Fall. Das Muster darf Variablen binden, die im `if`-Rumpf gelten. Das Muster `final value?` prüft „nicht `null`“ und bindet den Wert ohne `!`.

```dart
// gcw_core/lib/src/fields.dart: Fehler sofort weiterreichen
final checked = _check(field, value, out);
if (checked case Err(:final error)) return Err(error);

// gcw_app/lib/src/tool_form.dart: nur Felder mit Wert aufnehmen (collection if)
for (final field in definition.body.fields)
  if (_raw(field) case final value?) field.id: value,

// gcw_app/lib/tab_host.dart: Vorschau oder Zielseite
if (_tabs.preview case final preview?)
  _toolPage(preview, preview: true)
else
  _destinationPage(),
```

### Record- und Listenmuster: der Server-Router

Muster dürfen verschachtelt werden. Der Server schaltet über **Methode und Pfadsegmente** zugleich. Das erste Element ist ein String, das zweite eine Liste, deren Inhalt das Muster zerlegt (`final id` bindet das zweite Segment).

```dart
// gcw_server/lib/server.dart
switch ((request.method, request.uri.pathSegments)) {
  case ('GET', ['health']):
    writeJson(response, HttpStatus.ok, {'status': 'ok'});
  case ('GET', ['tools', final id]):
    writeJson(response, HttpStatus.ok, _summary(_find(id).definition));
  case ('POST', ['tools', final id]):
    await _run(request, _find(id)); // 200 oder 202
  // ...
  default:
    writeProblem(response, HttpStatus.notFound, 'not_found', request.uri.path);
}
```

Jede Route ist eine Zeile. Hier ist `default` richtig, weil Pfade offene Werte sind.

### Typtest mit `is` und `is!`, Cast mit `as`

`wert is T` prüft den Typ, und danach gilt der Wert im Zweig als `T` (**Typ-Promotion**). `is!` ist die Umkehrung und eignet sich für frühe Rücksprünge, danach ist der Typ gesichert. `wert as T` erzwingt den Typ und wirft einen `TypeError`, wenn es nicht passt.

```dart
// gcw_core/lib/src/symbols.dart
if (code is! String || name is! String) return null;
return SymbolEntry(code, name);   // hier sind code und name sicher String
```

**Häufiger Fehler.** Man benutzt `as`, wo `is` mit Frühausstieg gemeint ist. `json['code'] as String` stürzt bei fehlerhaften Daten ab, `is!` mit Rückgabe `null` meldet sie. Der Prototyp nutzt `as` nur dort, wo vorher geprüft wurde, zum Beispiel in `FieldValues.text`, nachdem `validateValues` den Typ bestätigt hat.

## 9. Null-Safety

In Dart ist ein Typ **nicht nullable**, solange man kein `?` anhängt. `String` kann nie `null` sein, `String?` kann. Der Compiler zwingt dazu, den `null`-Fall zu behandeln, bevor man den Wert benutzt. Das ist der Grund, warum es in Dart kaum `NullPointerException`-Abstürze gibt. Die Sprachmittel:

| Schreibweise | Bedeutung | Beispiel im Prototyp |
|---|---|---|
| `T?` | Wert oder `null` | `String? member;` in `ToolForm`, `AppException? error;` in `RunState` |
| `a ?? b` | `a`, wenn nicht `null`, sonst `b` | `AppScope.maybeOf(context)?.locale ?? 'en'` |
| `a ??= b` | `b` zuweisen, wenn `a` `null` ist | `_prefs ??= await SharedPreferences.getInstance();` |
| `a?.b` | `a.b`, aber `null`, wenn `a` `null` ist | `await _subscription?.cancel();` |
| `a!` | „Ist sicher nicht `null`“, wirft sonst | `return scope!;` nach `assert(scope != null)` |
| `?x` im Literal | Element nur aufnehmen, wenn nicht `null` (Dart 3.8) | im Prototyp nicht verwendet |
| Typ-Promotion | Nach einer Prüfung gilt der Wert als nicht `null` | `if (current == null) return;` |

### `??` und `??=`: Ersatzwert und Lazy Init

`??` liefert einen Ersatz. Es ersetzt `x != null ? x : y` und ist die ehrliche Form eines **sichtbaren Standardwertes**. Das Projekt verbietet stille Defaults, die einen Fehler verstecken (ERR-004), erlaubt aber Standardwerte, die in der Definition stehen. In `main.dart` steht `ThemeMode.values.asNameMap()[theme] ?? _themeMode`: Ist der gespeicherte Name unbekannt, bleibt der aktuelle Wert.

`??=` setzt nur, wenn noch nichts da ist. Im Adapter `PrefsKeyValueStore` ([`prefs_key_value_store.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/prefs_key_value_store.dart)) holt der Getter die `SharedPreferences`-Instanz beim ersten Zugriff und merkt sie sich:

```dart
SharedPreferences? _prefs;
Future<SharedPreferences> get _instance async =>
    _prefs ??= await SharedPreferences.getInstance();
```

### `?.` und `!`

`a?.b` bricht bei `null` ab und liefert `null`. Es passt, wenn „nichts tun“ die richtige Antwort ist: `await _subscription?.cancel();` in `RunController._teardown`. `!` dagegen behauptet, dass der Wert da ist. Im Prototyp steht es nur dort, wo vorher gesichert wurde (`assert(scope != null, …); return scope!;` in `AppScope.of`) oder wo eine Map-Abfrage durch den Aufbau garantiert ist (`_text[field.id]!`).

**Häufiger Fehler.** Man setzt `!` ein, damit der Compiler Ruhe gibt. Das verlagert den Fehler von der Übersetzungszeit in den Laufzeitabsturz. Besser: prüfen und früh zurückkehren oder ein Muster nutzen (`if (x case final v?)`).

### Typ-Promotion und lokale Kopien

Nach `if (x == null) return;` ist `x` bei einer **lokalen Variable** nicht mehr `null`. Bei einem **Feld** gilt das nicht, weil ein anderer Code das Feld zwischen Prüfung und Benutzung ändern könnte. Die Lösung ist eine lokale Kopie:

```dart
// gcw_app/lib/src/tabs_controller.dart
void snapshotPreview(Map<String, Object?> values) {
  final current = preview;          // Feld in eine lokale Variable kopieren
  if (current == null) return;      // danach ist current nicht null
  current.values
    ..clear()
    ..addAll(values);
  _persistPreview();
}
```

### Null-aware Elemente `?x`

Im Prototyp nicht verwendet. Ein `?` vor einem Ausdruck in einem Listen-, Set- oder Map-Literal nimmt das Element nur auf, wenn es nicht `null` ist (ab Dart 3.8). Beispiel, nicht aus dem Prototyp: `final keys = {'input', ?optionalKey};`. Ohne das Mittel schreibt man `if (optionalKey != null) optionalKey`.

### `Object?` statt `dynamic`

`dynamic` schaltet die Typprüfung ab. `Object?` ist der Typ „alles, auch `null`“, und der Compiler verlangt vor jeder Benutzung eine Prüfung. Der Prototyp nutzt durchgängig `Map<String, Object?>` für Rohwerte (Eingaben, JSON) und kein `dynamic`. Das ist die sichere Form.

## 10. Collections

### Literale

`[1, 2]` ist eine Liste, `{1, 2}` ein Set, `{'a': 1}` eine Map. Ein leeres `{}` ist eine **Map**; ein leeres Set braucht den Typ: `<String>{}` (im Prototyp in `ToolForm`). Ohne Kontext hat ein leeres `[]` den Typ `List<dynamic>`. Der Prototyp schreibt deshalb `final loaded = <TabSnapshot>[];`. Mit `const` davor werden Literale unveränderlich: `const {}` ist der übliche Standardwert für Map-Parameter.

### `if` und `for` innerhalb von Literalen, Spread

In einem Collection-Literal dürfen `if`, `for` und `...` (Spread) stehen. So entsteht eine Menge aus Bedingungen ohne Zwischenvariable. `acceptedKeys` in [`tool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/tool.dart) baut die Menge der Schlüssel, die ein Tool annimmt, in einem einzigen Ausdruck:

```dart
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

Das `for` hier ist kein Schleifen-Statement, sondern ein Element. `...[a, b]` fügt mehrere Elemente auf einmal ein. Spread kopiert außerdem Listen unverändert: `[..._ids, id]` in [`favorites.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/favorites.dart) hängt `id` an eine **neue** Liste an, statt die alte zu ändern. Ein null-sicherer Spread heißt `...?liste`.

### Kaskade `..`

Die Kaskade ruft mehrere Methoden auf **demselben** Objekt auf und gibt am Ende das Objekt selbst zurück. Statt `a.x(); a.y();` schreibt man `a..x()..y()`. Sie ersetzt oft ein Builder-Objekt.

```dart
// gcw_app/lib/src/tool_page.dart: Objekt anlegen und Listener anmelden in einem Ausdruck
_form = ToolForm(
  _definition,
  initial: widget.initialValues,
  defaultCoordinateFormat: widget.defaultCoordinateFormat,
)..addListener(_onFormChanged);

// gcw_app/lib/src/tabs_controller.dart: Map leeren und füllen
tab.values
  ..clear()
  ..addAll(values);
```

**Häufiger Fehler.** Man erwartet, dass `a..b()` den Rückgabewert von `b()` liefert. Es liefert `a`.

### Abfragen und Kopien

`where`, `map`, `any`, `firstWhere`, `whereType` und `expand` arbeiten **lazy** und liefern ein `Iterable`. Erst `toList()` oder `toSet()` erzeugt die Sammlung. `firstWhere` wirft einen `StateError`, wenn nichts passt, es sei denn, man gibt `orElse:` an. `firstOrNull` (SDK-Erweiterung) liefert stattdessen `null`. Wer eine Map weitergibt, die ein anderer verändern darf, kopiert sie mit `Map.of(…)`. `TabsController.open` nimmt zum Beispiel `Map.of(initial)`, damit der Tab nicht dieselbe Map teilt wie der Aufrufer.

`cast<T>()` ist eine **Sicht**: Es prüft jedes Element erst beim Zugriff. `whereType<T>()` filtert dagegen. Der Prototyp nutzt `cast<String, Object?>()` auf JSON-Maps, deren Typ nach `jsonDecode` nur `Map<dynamic, dynamic>` ist.

### Strings

Interpolation: `'$name'` oder `'${ausdruck}'`. Beispiel in `tab_host.dart`: `ValueKey('${preview ? 'preview' : 'tab'}-${tab.id}')`. Rohe Strings (`r'\s+'`) ignorieren Escape-Zeichen und eignen sich für reguläre Ausdrücke (`tool_form.dart`).

## 11. Generics

Ein **Typparameter** (`<T>`) macht eine Klasse oder Funktion für viele Typen verwendbar, ohne den Typ zu verlieren. `Result<T>` ist ein Ergebnis mit einem Wert vom Typ `T` oder mit einem Fehler. `Tool<M>` ist ein Tool mit dem Modelltyp `M`. `List<Choice>` ist eine Liste, die nur `Choice`-Objekte enthält.

```dart
// gcw_core/lib/src/fields.dart: generische Funktion, T wird aus dem Zusammenhang abgeleitet
Err<T> _error<T>(String code, String field, {Object? value}) => Err(
  AppException(
    code,
    fields: {'field': field, if (value != null) 'value': value},
  ),
);
```

In `return _error('error_field_missing', field.id);` leitet Dart `T` aus dem Rückgabetyp der umgebenden Funktion ab. Man muss `T` nicht von Hand angeben.

### Kovarianz: `Tool<Rot13Model>` ist ein `Tool<Object?>`

In Dart sind Typargumente **kovariant**: Ist `A` ein Untertyp von `B`, dann ist `Tool<A>` ein Untertyp von `Tool<B>`. `Rot13Model` ist ein `Object?`, also ist `Tool<Rot13Model>` ein `Tool<Object?>`. Deshalb darf `ToolEntry` jedes Tool aufnehmen:

```dart
// gcw_core/lib/src/tool.dart
final class ToolEntry {
  final Tool<Object?> tool;
  const ToolEntry(this.tool);
  // ...
}

// gcw_core/lib/tools/crypto/rotation_rot13/run.dart
ToolEntry createEntry() => const ToolEntry(Rot13Tool());
```

Die Kovarianz ist bequem, aber nicht völlig sicher. Wenn man `t.run(model, ctx)` mit einem `Object?` aufruft, prüft Dart **zur Laufzeit**, ob `model` zum echten Typargument passt. In `ToolEntry.runValues` ist das garantiert, weil `tool.create(valid)` das passende Modell geliefert hat. Ein falsches Modell würde einen `TypeError` auslösen. Das ist der Preis dieser Technik, und er ist an einer einzigen Stelle gekapselt.

### Typ-Löschung bei `ToolEntry`

Im Projekt heißt das Vergessen des Modelltyps **Typ-Löschung** (type erasure). Gemeint ist: Die Liste `toolEntries` ist eine `List<ToolEntry>`, und der Aufrufer sieht nicht mehr, welches Modell jedes Tool hat. App und Server rufen nur `runValues(values, ctx)` auf. Der Begriff ist hier statisch gemeint. Anders als in Java bleiben Typargumente in Dart zur Laufzeit erhalten: `x is List<String>` prüft wirklich den Elementtyp. „Gelöscht“ wird nur, was der Compiler an dieser Stelle über `M` weiß.

**Häufiger Fehler.** Man schreibt `List<Tool>` ohne Typargument und erhält `Tool<dynamic>`. Das schaltet die Typprüfung für `M` ab. Schreibe `Tool<Object?>`.

## 12. Asynchrone Programmierung

### Die Idee: ein Thread, eine Warteschlange

Dart führt Code in einem Thread aus. Wartet der Code auf etwas (Datei, Netz, Timer), gibt er den Thread ab, und die **Ereignisschleife** (Event Loop) arbeitet inzwischen andere Aufgaben ab. `Future` und `Stream` beschreiben Ergebnisse, die erst **später** da sind. Wer lange rechnet, ohne abzugeben, friert die Oberfläche ein. Darum gibt `RunContext.pause()` den Thread kurz ab ([Kapitel 45](45-jobs.md)).

### `Future`, `async`, `await`

Ein `Future<T>` ist das Versprechen auf einen Wert vom Typ `T`. `async` vor dem Funktionsrumpf erlaubt `await` im Rumpf und lässt die Funktion ein `Future` liefern. `await` wartet auf das Ergebnis, ohne den Thread zu blockieren, und gibt den Wert zurück.

```dart
// gcw_app/lib/main.dart: gespeicherte Einstellungen lesen
Future<void> _restore() async {
  final storage = _services.storage;
  final locale = await storage.readString('v1/settings/locale');
  final theme = await storage.readString('v1/settings/theme');
  if (locale != null) await ensureLocale(locale);
  if (!mounted) return;        // nach jedem await prüfen: die App könnte weg sein
  setState(() { /* ... */ });
}
```

Nach jedem `await` kann sich die Welt geändert haben. Darum steht dort `if (!mounted) return;` (Abschnitt [14](#14-flutter-widgets-und-state)).

**Häufiger Fehler.** (1) Man vergisst `await`. Der Code läuft weiter, ohne das Ergebnis, und Fehler im `Future` bleiben unbemerkt. (2) Man benutzt `setState` oder `context` nach einem `await`, ohne `mounted` zu prüfen. (3) Man schreibt `async`, obwohl nichts darin wartet. Das ist harmlos, aber unnötig.

`Future.delayed(duration)` liefert ein `Future`, das nach der Zeit fertig ist. Der Prototyp nutzt es für den Haltepunkt eines Laufs: `Future<void>.delayed(Duration.zero)` in `RunContext.checkpoint` ([`run_contract.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/run_contract.dart)). `Timer(duration, callback)` ruft einen Rückruf nach der Zeit auf und lässt sich vorher mit `cancel()` abbrechen. [`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_page.dart) entprellt damit das Speichern des Tab-Standes (400 ms nach der letzten Eingabe).

In `tab_host.dart` steht für dasselbe auch die Kettenform: `_services.history.load().then((entries) { … })`. `then` und `await` sind gleichwertig. Der Prototyp bevorzugt `await`, weil es linear zu lesen ist.

### `FutureOr<T>`: Wert oder Future

`FutureOr<T>` heißt: „entweder ein `T` oder ein `Future<T>`“. Der Aufrufer macht `await`, und das funktioniert für beide. `CalcTool.run` hat diesen Rückgabetyp, damit die meisten Tools synchron bleiben (Division) und trotzdem ein Tool ein Asset laden darf (Flaggen).

```dart
abstract class CalcTool<M> extends Tool<M> {
  FutureOr<Result<ToolOutput>> run(M model, RunContext ctx);
}
```

### `Stream`, `async*`, `yield`

Ein `Stream<T>` liefert **viele** Werte über die Zeit. `async*` macht aus einer Funktion einen Stream, und jedes `yield` schickt einen Wert an den Zuhörer. Die Funktion läuft erst, wenn jemand zuhört.

```dart
// Beispiel (nicht aus dem Prototyp): eine Funktion, die über die Zeit Werte liefert
Stream<int> countTo(int total) async* {
  for (var i = 1; i <= total; i++) {
    yield i; // schickt einen Wert an den Zuhörer
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
```

> **Änderung (Review R6):** Der langsame Zähler ist kein `Stream` mehr. Er ist ein normales `CalcTool` mit `async`, `ctx.progress(...)` und `await ctx.checkpoint()` ([Kapitel 45](45-jobs.md)). Einen `Stream` nutzt der Kern nur noch für `ToolEntry.runValues` (`Stream<RunEvent>`, endet mit genau einem `RunDone` oder `RunError`) und für den Zustandsstrom des `RunController` (`states`).

Ein Stream aus `async*` hat **einen** Zuhörer (Single-Subscription). Wer ihn zweimal abonniert, erhält einen `StateError`. Der `RunController.states` ist dagegen ein **Broadcast-Stream** (mehrere Zuhörer, kein Fehler beim zweiten Abonnement), weil Widgets sich später anhängen und wieder lösen.

### `listen` und `StreamSubscription`

`stream.listen(onEvent, onDone: …)` abonniert einen Stream und liefert eine `StreamSubscription`. `subscription.cancel()` beendet das Abonnement. Der `RunController` hält sie als Feld und beendet sie, wenn ein neuer Lauf startet oder der Tab geschlossen wird.

```dart
// gcw_core/lib/src/run_contract.dart (RunController.start, gekürzt)
_sub = result.listen(
  (e) => _onEvent(id, e),
  onError: (Object e, StackTrace s) => _onEvent(id, _internal(e, s)),
  onDone: () => _onEvent(id, _internal(StateError('Lauf ohne Ende beendet'))),
);

// _onEvent: nur der neueste Lauf schreibt
void _onEvent(int id, RunEvent? e) {
  if (e == null) return; // RunCancelled
  if (id != _runId || _state.isFinished) return; // alter oder fertiger Lauf
  switch (e) {
    case RunProgress():
      _set(_state._copyWith(progress: e));
    case RunPartial(:final output):
      _set(_state._copyWith(partial: output));
    case RunDone(:final output):
      _finish(RunState(RunPhase.done, output: output));
    case RunError(:final error):
      _finish(RunState(RunPhase.error, error: error));
  }
}
```

Die vier `case`-Zweige sind vollständig, weil `RunEvent` `sealed` ist. Die Prüfung `id != _runId` ist das Muster „neuester Lauf gewinnt“: Ereignisse eines alten Laufs, die nach dem Neustart noch eintreffen, werden verworfen.

**`await for`.** Im Prototyp nicht verwendet. `await for (final event in stream) { … }` verarbeitet einen Stream Ereignis für Ereignis in einer `async`-Funktion und ist gleichwertig zu `listen`, nur linear lesbar. Der Server holt das erste passende Ereignis mit `.where(…).first.timeout(…)` statt einer Schleife.

### `unawaited`: bewusst nicht warten

Ohne `await` läuft ein `Future` im Hintergrund. `unawaited(future)` aus `dart:async` macht diese Absicht sichtbar: „Ich warte hier absichtlich nicht“. Der Prototyp nutzt es, wenn das Ergebnis keine Rolle spielt oder die Stelle nicht blockieren darf: Das alte Abo beenden, ohne den neuen Lauf aufzuhalten (`unawaited(_subscription!.cancel());`), oder beim Verlassen speichern (`unawaited(_saveOnLeave());` in `dispose`). `dispose` darf nicht `async` sein, also kann es nicht warten.

**Häufiger Fehler.** Man benutzt `unawaited`, um eine Warnung zu beruhigen, obwohl das Ergebnis oder ein Fehler wichtig ist. Ein Fehler in einem nicht abgewarteten `Future` geht an den globalen Handler (Abschnitt [17](#17-fehler-hooks-navigation-dialoge-theme)).

## 13. Fehler in Dart

### `Exception` gegen `Error`

Dart unterscheidet zwei Arten von Fehlerobjekten. Eine **`Exception`** beschreibt eine Bedingung, die zur Laufzeit vorkommen kann und die Code abfangen darf: eine fehlerhafte Zeichenkette (`FormatException`), ein Zeitlimit (`TimeoutException`), ein unbekanntes Tool. Ein **`Error`** beschreibt einen Programmierfehler: `StateError`, `ArgumentError`, `TypeError`. Man fängt ihn nicht, man behebt ihn.

| Kriterium | `Exception` | `Error` |
|---|---|---|
| Bedeutung | erwartbare Ausnahme | Fehler im Programm |
| Abfangen | ja, an der passenden Stelle | nur an der Grenze zum System, zum Protokollieren |
| Beispiele im Prototyp | `FormatException` bei `jsonDecode`, `UnknownToolException`, `TimeoutException` im Server | `StateError('asset not found')` in `InMemoryAssetSource` |

```dart
/// gcw_core/lib/src/tool.dart: eigener Typ statt StateError (TOOL-042)
final class UnknownToolException implements Exception {
  final String id;
  const UnknownToolException(this.id);

  @override
  String toString() => 'UnknownToolException($id)';
}
```

**Wichtig für dieses Projekt.** Erwartete Fehler der Logik sind **keine** Ausnahmen. Division durch null, eine ungültige Eingabe oder ein fehlendes Asset kommen als `Err(AppException(…))` zurück ([ERR-002](../../spec/06-fehler.md)). Ausnahmen gibt es nur an der Grenze (`jsonDecode`, Zeitlimit, unbekannte ID) und als Programmierfehler. Die Gründe und die Muster zeigt [Kapitel 40](40-fehler.md).

### `try`, `on`, `catch`, `finally`

`try { … } on Typ catch (e) { … }` fängt nur Fehler des genannten Typs. `catch (e, stack)` liefert zusätzlich den Stapel. `on Typ` ohne `catch` füngt, braucht aber das Objekt nicht. `finally` läuft immer.

```dart
// gcw_app/lib/src/tabs_controller.dart: nur den erwarteten Fall abfangen
try {
  final entry = await services.loadTool(record.$1);
  loaded.add(TabSnapshot(id, entry, record.$2));
} on UnknownToolException {
  continue;      // alter Tab, Tool gibt es nicht mehr: überspringen
}
```

Der breiteste Fang ist `on Object`. Der Server nutzt ihn genau einmal, an der Netzgrenze, damit kein Fehler den Prozess beendet und kein Stapel nach außen dringt (`gcw_server/lib/server.dart`, [Kapitel 65](65-server.md)). Davor steht `on _ApiProblem catch (p)` für die erwarteten API-Fehler. Die Reihenfolge ist wichtig: Das Spezielle zuerst, das Allgemeine zuletzt.

**Häufiger Fehler.** (1) `catch (e) {}` ohne Rumpf: Der Fehler verschwindet. (2) `catch (e)` ohne `on` fängt auch `Error`-Objekte, also genau die Programmierfehler, die man sehen will. (3) Ein Fehler wird gefangen und als stiller Standardwert `0` oder `''` zurückgegeben (ERR-004).

### `throw` als Ausdruck

`throw` darf an Stellen stehen, an denen ein Ausdruck erwartet wird, etwa hinter `??`:

```dart
// gcw_server/lib/server.dart
Job _job(String id) =>
    _jobs[id] ?? (throw _ApiProblem(HttpStatus.notFound, 'unknown_job', id));
```

### `Never`

`Never` ist der Rückgabetyp einer Funktion, die **nie normal zurückkehrt**: Sie wirft immer oder beendet das Programm. Der Compiler weiß dann, dass der Code danach nicht erreicht wird, und lässt `Never` überall zu, wo ein Wert erwartet wird.

```dart
// gcw_core/tool/gen.dart
Never _fail(String message) {
  stderr.writeln(message);
  exit(1);
}

// Aufruf in einem Ausdruck: der Zweig ist trotzdem ein String
'$key': value is String ? value : _fail('Nicht-String in $path: $key'),
```

### `assert`

`assert(bedingung, 'Meldung')` prüft eine Annahme, nur im Debug-Modus und in Tests. Im Release-Build entfällt es ganz. Der Prototyp nutzt es für Programmierannahmen (`AppScope fehlt im Widget-Baum`), nie für Eingabeprüfung. Eingaben prüft `validateValues`, das immer läuft.

## 14. Flutter: Widgets und State

### Was ein Widget ist

In Flutter ist **alles auf dem Bildschirm** ein Widget: ein Text, ein Abstand, eine ganze Seite. Ein Widget ist eine **unveränderliche Beschreibung** davon, wie ein Stück Oberfläche aussehen soll. Es ist kein Pixel und kein Objekt, das sich selbst verändert. Flutter baut aus den Beschreibungen einen Baum und zeichnet ihn. Ändert sich etwas, entsteht eine neue Beschreibung, und Flutter vergleicht sie mit der alten. Nur was sich wirklich geändert hat, wird neu gezeichnet. Darum sind Widgets billig, solange `build` keine Nebenwirkungen hat und nicht lange rechnet.

`build(BuildContext context)` ist die Methode, die ein Widget in andere Widgets übersetzt. Sie kann **jederzeit und oft** laufen (bei jedem `setState`, bei jeder Änderung eines `InheritedWidget`, bei jedem Frame einer Animation). Deshalb gilt: kein `await`, keine Dateizugriffe, keine Speicherzugriffe in `build`.

### `StatelessWidget`: Anzeige ohne eigenen Zustand

Ein `StatelessWidget` ist eine reine Funktion seiner Parameter. Gleiche Eingabe ergibt gleiche Anzeige. Man nimmt es für alles, was keine eigene Lebensdauer braucht (kein Controller, kein Timer). Im Prototyp ist die Kopfzeile der Tool-Seite so gebaut:

```dart
/// gcw_app/lib/src/tool_page.dart
/// Ein eigenes kleines Widget statt einer langen `build`-Methode:
/// flache Bäume sind leichter zu lesen und zu testen (U1).
class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.onBack,
    required this.backLabel,
    required this.copyLabel,
    required this.onCopy,
  });

  final String title;
  final VoidCallback? onBack;
  // ...

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (onBack != null)
        IconButton(tooltip: backLabel, onPressed: onBack, icon: const Icon(Icons.arrow_back)),
      Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
      IconButton(tooltip: copyLabel, onPressed: onCopy, icon: const Icon(Icons.content_copy)),
    ],
  );
}
```

Der Konstruktor ist `const`, alle Felder sind `final`. Das ist die Form, an der Flutter erkennt, dass nichts zu tun ist, wenn dieselbe Instanz noch einmal auftaucht. **Häufiger Fehler.** Man baut eine `build`-Methode mit hundert Zeilen. Zerlege sie in kleine Widget-Klassen (nicht in Methoden, die Widgets liefern), weil jede Klasse einzeln neu gebaut und getestet werden kann.

### `StatefulWidget` und `State`

Brauchen Sie etwas, das **länger lebt als ein `build`**, gibt es `StatefulWidget`. Es besteht aus zwei Klassen. Das Widget ist die unveränderliche Beschreibung (mit `createState`). Der `State` lebt, solange das Widget im Baum steht, und hält Dinge mit Lebensdauer: Controller, Timer, Abos, veränderliche Felder. Wird das Widget mit neuen Parametern neu gebaut, bleibt der `State` erhalten.

```dart
// gcw_app/lib/src/tool_page.dart
class ToolPage extends StatefulWidget {
  const ToolPage({super.key, required this.entry, required this.services, /* ... */});
  final ToolEntry entry;
  final AppServices services;
  // ...
  @override
  State<ToolPage> createState() => _ToolPageState();
}
```

Im `State` erreicht man die Parameter des Widgets über `widget` (`widget.entry`). Der Unterstrich vor `_ToolPageState` macht die Klasse bibliotheksprivat: Niemand außerhalb braucht sie.

### Der Lebenszyklus von `State`

```mermaid
%% caption: Lebenszyklus eines State-Objekts
flowchart TB
  A["createState"] --> B["initState: einmal beim Einhängen"]
  B --> C["didChangeDependencies: nach initState und wenn ein InheritedWidget wechselt"]
  C --> D["build"]
  D --> E["setState oder neue Widget-Parameter"]
  E --> F["didUpdateWidget: nur bei neuen Parametern"]
  F --> D
  E --> D
  D --> G["dispose: einmal beim Aushängen"]
```

| Methode | Wann | Wofür | Im Prototyp |
|---|---|---|---|
| `initState` | einmal, vor dem ersten `build` | Controller anlegen, Listener anmelden, Beobachter registrieren | `ToolPage`, `TabHost`, `PrototypeApp` |
| `didChangeDependencies` | nach `initState` und bei Änderung eines `InheritedWidget`, von dem man abhängt | Arbeit, die vom Kontext abhängt (Theme, Sprache) | im Prototyp nicht verwendet |
| `build` | bei jedem Neuaufbau | Widgets beschreiben, ohne Nebenwirkung | alle |
| `didUpdateWidget` | wenn der Elternteil neue Parameter übergibt | auf neue Parameter reagieren (zum Beispiel Controller neu verdrahten) | im Prototyp nicht verwendet |
| `dispose` | einmal beim Entfernen | **alles freigeben**, was `initState` angelegt hat | `ToolPage`, `TabHost`, `HomePage` |

Die Regel dahinter lautet: **Was in `initState` entsteht, muss in `dispose` enden.** Der Prototyp zeigt es vollständig in `ToolPage`:

```dart
@override
void initState() {
  super.initState();
  WidgetsBinding.instance.addObserver(this);
  _form = ToolForm(_definition, initial: widget.initialValues, /* ... */)
    ..addListener(_onFormChanged);
  _session = widget.session ?? createToolSession(widget.services, widget.entry);
}

@override
void dispose() {
  WidgetsBinding.instance.removeObserver(this);
  _snapshotTimer?.cancel();
  unawaited(_saveOnLeave());
  _job
    ..removeListener(_rebuild)
    ..dispose(); // beendet ein laufendes Abo (JOB-013)
  _form
    ..removeListener(_onFormChanged)
    ..dispose();
  super.dispose();
}
```

Jedes `add…` hat ein `remove…`, jeder Controller ein `dispose`, jeder Timer ein `cancel`. **Häufiger Fehler.** Man vergisst `removeListener` oder `dispose`. Das Objekt bleibt im Speicher, und sein Listener ruft weiter `setState` auf einem Widget, das es nicht mehr gibt.

### `setState`

`setState(() { … })` führt die Funktion sofort aus, markiert den `State` als „schmutzig“ und plant einen neuen `build`. Man ruft es auf, **nachdem** sich ein Zustand geändert hat, den `build` liest. Der Prototyp kapselt das in einer kleinen Methode:

```dart
void _rebuild() {
  if (mounted) setState(() {});
}
```

`ToolPage` hängt `_rebuild` als Listener an `ToolForm` und `ToolSession`. Jede Änderung dort baut die Seite neu.

**Häufiger Fehler.** (1) `setState` in `build` aufrufen: das erzeugt eine Endlosschleife. (2) `setState` nach `dispose`, zum Beispiel aus einem `Future` oder Timer. Flutter meldet einen Fehler. Die Gegenmittel sind `mounted` und das Aufräumen in `dispose`. (3) Eine `async`-Funktion an `setState` übergeben. Die Funktion muss synchron sein, `await` gehört davor.

### `mounted`

`mounted` ist `true`, solange der `State` im Baum hängt (nach `initState`, vor `dispose`). Nach jedem `await` kann das Widget schon weg sein, also prüft man es, bevor man `setState` oder den `context` benutzt. Im `State` heißt die Eigenschaft `mounted`, an einem `BuildContext` heißt sie `context.mounted` (so in `settings_page.dart`).

```dart
await onClearHistory();
if (context.mounted) {
  ScaffoldMessenger.of(context).showSnackBar(/* ... */);
}
```

### `BuildContext`

Der `BuildContext` ist die **Position eines Widgets im Baum**. Man fragt ihn nach Dingen oberhalb: `Theme.of(context)`, `MediaQuery.sizeOf(context)`, `AppScope.of(context)`, `Navigator.of(context)`. Zwei Regeln. Erstens: Ein `context` gehört zu **einem** Widget. Hat man ihn in einem Callback, der später läuft, kann das Widget schon weg sein (siehe `mounted`). Zweitens: Ein Kontext sieht nur, was **oberhalb** liegt. `Theme.of(context)` auf einer Ebene, die selbst das Theme erst einfügt, findet es nicht. Darum steht in [`main.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/main.dart) für den Platzhalter eines kaputten Widgets ein `Builder`:

```dart
Widget errorPlaceholder(FlutterErrorDetails details) => Builder(
  builder: (context) {
    final locale = AppScope.maybeOf(context)?.locale ?? 'en';
    return Material(child: Center(/* ... */ child: Text(tr(locale, 'error_widget'))));
  },
);
```

`Builder` ist ein Widget, das eine Funktion `(context) => Widget` aufruft und ihr einen **neuen** Kontext gibt, der unterhalb der aktuellen Position liegt. Die Namen `dialog` und `sheet` für den Parameter in `showDialog` und `showModalBottomSheet` verhindern, dass der äußere `context` verdeckt wird.

### Keys: `ValueKey` und `GlobalKey`

Flutter ordnet beim Neubau jedem neuen Widget ein bestehendes Element zu. Die Regel lautet: Gleicher Typ **und** gleicher Schlüssel an derselben Position, dann wird es wiederverwendet (samt `State`). Ohne Schlüssel zählt nur die Position.

Das ist bei Listen gleichartiger Widgets gefährlich. Der Rahmen des Prototyps zeigt Tabs in einem `IndexedStack`. Schließt man den ersten Tab, rücken die anderen nach. Ohne Schlüssel würde der zweite Tab den `State` des ersten erben. Deshalb trägt jede Seite einen **`ValueKey`**, der aus der Tab-ID besteht:

```dart
// gcw_app/lib/tab_host.dart
ToolPage _toolPage(TabSnapshot tab, {required bool preview}) => ToolPage(
  key: ValueKey('${preview ? 'preview' : 'tab'}-${tab.id}'),
  entry: tab.entry,
  // ...
);
```

Ein `ValueKey` vergleicht nach Wert. Zwei `ValueKey('tab-7')` sind gleich. Der Test [`tabs_close_regression_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/tabs_close_regression_test.dart) sichert, dass das Schließen eines Tabs den Nachbarn nicht verändert (STATE-033).

Ein **`GlobalKey`** ist im ganzen Baum eindeutig und gibt Zugriff auf den `State` oder den `BuildContext` des markierten Widgets von außen. Der Prototyp hat genau einen: `final navigatorKey = GlobalKey<NavigatorState>();` in `main.dart`. Er wird dem `MaterialApp` übergeben und liefert den Kontext des Navigators, damit der globale Fehlerhandler einen Dialog zeigen kann, ohne selbst ein Widget zu sein. Nimm `GlobalKey` selten: Er ist teuer und macht Abhängigkeiten schwer sichtbar.

Schlüssel dienen im Prototyp noch einem zweiten Zweck: Tests finden Widgets damit. Das Eingabefeld hat `key: ValueKey('field:${c.field.id}')`, und ein Test sucht es mit `find.byKey(const ValueKey('field:input'))` (Abschnitt [19](#19-tests)).

**Häufiger Fehler.** Man gibt Listenelementen `UniqueKey()`. Das erzeugt bei jedem Neubau einen neuen Schlüssel, und der `State` geht verloren. Nimm einen stabilen Wert aus den Daten (die ID).

### Layout-Bausteine, die im Prototyp vorkommen

| Widget | Aufgabe | Beispiel |
|---|---|---|
| `Column`, `Row` | Kinder senkrecht oder waagerecht anordnen | `ToolPage.build` |
| `Expanded` | den restlichen Platz in einer `Column` oder `Row` füllen | Kopfzeile, Seitenleiste |
| `Padding`, `SizedBox` | Abstand und feste Größe | `SizedBox(height: 8)` |
| `SingleChildScrollView`, `ListView` | scrollbarer Inhalt | Tool-Formular, Listenseiten |
| `Card` | Fläche mit Rand und Radius (vom Theme gestaltet) | Formularkarte |
| `Scaffold`, `AppBar` | Seitengerüst mit Titelleiste | `TabHost`, Verlauf, Einstellungen |
| `NavigationBar` | untere Leiste mit den fünf Zielen (Prototyp) | `TabHost` auf `compact` |
| `SegmentedButton` | wenige gleichwertige Optionen | Encode/Decode-Umschalter |
| `SwitchListTile` | Schalter mit Beschriftung | `FlagFieldKind` |
| `TextField`, `SafeArea` | Texteingabe, Rand der Systemleisten aussparen | Feldrenderer, Menü-Sheet |

Die Bausteine der echten App sind die `Gcw*`-Widgets des UI-Kits (Kapitel [55](55-ui.md)). Der Prototyp nutzt die Material-Widgets direkt, damit er klein bleibt.

## 15. Zustand teilen

Wenn mehrere Widgets denselben Zustand brauchen, gibt es mehrere Werkzeuge. Welches das richtige ist, hängt davon ab, wie viele Werte es sind und wie weit die Widgets im Baum auseinanderliegen.

### `Listenable`, `ChangeNotifier`, `ValueNotifier`

`Listenable` ist die Schnittstelle „ich kann Hörer benachrichtigen“ (`addListener`, `removeListener`). **`ChangeNotifier`** ist die Standardimplementierung: Er verwaltet die Hörerliste und hat `notifyListeners()`. Man erbt von ihm, hält beliebig viele Felder und ruft `notifyListeners()` nach jeder Änderung. **`ValueNotifier<T>`** ist ein `ChangeNotifier` mit **genau einem** Wert `value`; er benachrichtigt von selbst, wenn man `value` auf einen anderen Wert setzt.

```dart
// gcw_app/lib/src/favorites.dart
final class FavoritesStore extends ChangeNotifier {
  // ...
  Future<void> toggle(String id) async {
    _ids = contains(id) ? [..._ids.where((x) => x != id)] : [..._ids, id];
    notifyListeners();
    await _store.writeStringList(_key, _ids);
  }
}
```

Stern, Favoritenseite und Seitenleiste lesen dieselbe Quelle und bauen sich nach `notifyListeners()` neu: „eine Wahrheit“. Im Prototyp erben drei Klassen von `ChangeNotifier`: `ToolForm`, `TabsController` und `FavoritesStore` (der Lauf nutzt im Kern einen `Stream`, keinen Notifier). Ein `ValueNotifier` kommt im Prototyp nicht vor, weil ein einzelner Wert dort nirgends allein geteilt wird. Warum der Kern bewusst keinen Notifier benutzt, steht in [Kapitel 13, Abschnitt 12](13-feldmodell.md): Der Kern bleibt flutterfrei, die App hält ihre Controller selbst.

**Häufiger Fehler.** (1) Man ändert ein Feld und vergisst `notifyListeners()`. Die Oberfläche bleibt stehen. (2) Man ruft `notifyListeners()` nach `dispose()` auf. Flutter meldet das. (3) Man vergisst `removeListener` oder `dispose` des Notifiers (siehe Lebenszyklus).

### Zuhören: `addListener`, `ListenableBuilder`, `ValueListenableBuilder`

Es gibt zwei Wege, auf einen Notifier zu reagieren. Der **manuelle** Weg meldet sich mit `addListener` an und ruft `setState`. Der **deklarative** Weg nutzt ein Widget, das beim Notifier angemeldet ist und nur seinen Teilbaum neu baut: **`ListenableBuilder`** für jedes `Listenable`, **`ValueListenableBuilder`** für einen `ValueNotifier` mit passend getyptem Wert. `AnimatedBuilder` hat dieselbe Form für Animationen.

Der Prototyp geht den manuellen Weg. Der `TabHost` meldet sich in `initState` bei `TabsController` und `FavoritesStore` an, ruft bei jeder Änderung `_rebuild` und baut die ganze Rahmenseite neu. Das ist für den Prototyp einfach und reicht, weil der Rahmen klein ist. `ListenableBuilder` kommt im Prototyp nicht vor, obwohl der Kommentar in `tab_host.dart` ihn erwähnt. Bei größeren Seiten wäre der Builder die bessere Wahl, weil er nur den betroffenen Teil neu baut.

```dart
// Beispiel, nicht aus dem Prototyp: nur das Zählerfeld wird neu gebaut
ListenableBuilder(
  listenable: tabs,
  builder: (context, _) => Text('${tabs.count}'),
)
```

### `InheritedWidget`: Daten nach unten reichen

Ein `InheritedWidget` ist der eingebaute Weg, Daten im Baum **nach unten** zu geben, ohne sie durch jede Ebene als Parameter zu reichen. Jedes Widget darunter holt sie mit `AppScope.of(context)`. Dabei **meldet** es sich als abhängig an (`dependOnInheritedWidgetOfExactType`), und Flutter baut es neu, wenn `updateShouldNotify` `true` liefert. Wer nur lesen will, ohne neu gebaut zu werden, nutzt `getInheritedWidgetOfExactType`.

```dart
// gcw_app/lib/src/app_scope.dart
final class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.locale, /* ... */ required super.child});
  final String locale;
  // ...

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope fehlt im Widget-Baum');
    return scope!;
  }

  /// Nur neu bauen, wenn sich wirklich etwas Sichtbares ändert.
  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      locale != oldWidget.locale ||
      themeMode != oldWidget.themeMode ||
      fontLevel != oldWidget.fontLevel;
}
```

Ein `InheritedWidget` ist unveränderlich. Ändert sich etwas, baut der Elternteil ein **neues** `AppScope` mit neuen Werten, und das passiert im `State` von `PrototypeApp` per `setState`. Der Zustand selbst liegt also im `State`, der Scope verteilt ihn nur. Für einen Zustand, der von selbst Ereignisse sendet, gibt es `InheritedNotifier` (ein `InheritedWidget`, das auf einen Notifier hört). Das UI-Handbuch zeigt dieses Muster ([UI-Handbuch: Flutter-Grundlagen](ui/30-flutter-grundlagen.html)); der Prototyp nutzt es nicht.

**Häufiger Fehler.** `AppScope.of(context)` im `initState` aufrufen. Dort ist die Abhängigkeit noch nicht möglich. Nutze `didChangeDependencies` oder `build`.

### Vergleich: `ChangeNotifier`, `ValueNotifier`, `InheritedWidget`, `ListenableBuilder`

| Mittel | Was es ist | Gut für | Nicht gut für | Im Prototyp |
|---|---|---|---|---|
| `Listenable` | Schnittstelle „Hörer anmeldbar“ | Parametertyp, wenn es egal ist, was dahintersteckt | nichts selbst speichern | nur indirekt |
| `ChangeNotifier` | Objekt mit mehreren Feldern und `notifyListeners()` | Modelle, Stores, Controller (`ToolForm`, `TabsController`) | genau ein Wert (dafür ist `ValueNotifier` kürzer) | vier Klassen |
| `ValueNotifier<T>` | `ChangeNotifier` mit einem Wert | ein Schalter, ein Zähler, eine Auswahl | mehrere zusammengehörige Felder | nicht verwendet |
| `ListenableBuilder` | Widget, das bei einem `Listenable` neu baut | nur den betroffenen Teilbaum aktualisieren | Zugriff über weite Strecken | nicht verwendet |
| `InheritedWidget` | Daten für alle Nachfahren, ohne Parameter | App-weite Werte (Sprache, Theme) | häufig wechselnde Daten ohne Notifier | `AppScope` |

Die Entscheidung als Diagramm:

```mermaid
%% caption: Welches Mittel für geteilten Zustand
flowchart TB
  A["Zustand, den mehrere Stellen brauchen"] --> B{"Braucht ihn nur ein Widget?"}
  B -->|"ja"| C["State und setState"]
  B -->|"nein"| D{"Ein einzelner Wert?"}
  D -->|"ja"| E["ValueNotifier"]
  D -->|"nein"| F["ChangeNotifier"]
  E --> G{"Liegen die Widgets weit auseinander?"}
  F --> G
  G -->|"ja"| H["InheritedWidget oder InheritedNotifier"]
  G -->|"nein"| I["als Parameter weiterreichen"]
```

Die Architekturregel dazu: Der Kern kennt keinen Notifier ([Kapitel 10](10-architektur.md)). Die App hält Reaktivität in ihren eigenen Klassen (`ToolForm`, `TabsController`), im Kern der `RunController` mit einem Zustandsstrom, und Widgets hören darauf. In der echten App stellt ein `Scope` die Repositories bereit ([Kapitel 30](30-zustand.md)).

## 16. Größen, Frames, App-Ereignisse

### `IndexedStack`: alle Kinder am Leben, eines sichtbar

Ein `IndexedStack` zeigt genau das Kind mit `index`, **baut aber alle Kinder** und behält ihren `State`. Genau das braucht der Tab-Rahmen: Wechselt man den Tab, bleiben Eingaben und Ergebnisse der anderen erhalten ([U3](../../anforderungen.md)). Der Preis: Alle Tabs verbrauchen Speicher, auch unsichtbare. Der Prototyp begrenzt die geladenen Tabs deshalb auf 20 (`loaded.take(20)` in `TabsController.load`).

```dart
// gcw_app/lib/tab_host.dart
final pages = IndexedStack(
  index: _tabs.index,
  children: [
    if (_tabs.preview case final preview?)
      _toolPage(preview, preview: true)
    else
      _destinationPage(),
    for (final tab in _tabs.tabs) _toolPage(tab, preview: false),
  ],
);
```

Die Alternative wäre, nur das sichtbare Kind zu bauen (zum Beispiel mit einem `switch`). Dann verlieren die anderen ihren `State`, solange er nicht außerhalb gespeichert ist. **Häufiger Fehler.** Man benutzt `IndexedStack` mit hundert Kindern und wundert sich über den Speicher.

### `LayoutBuilder` gegen `MediaQuery`

Beide liefern Größen, aber verschiedene. **`MediaQuery`** sagt, wie groß das **Fenster** (der Bildschirm) ist, samt Textskalierung, Ausrichtung und Systemleisten. **`LayoutBuilder`** sagt, wie viel Platz **dieses eine Widget** von seinem Elternteil bekommt. Wenn eine Seitenleiste 248 dp wegnimmt, ist der Platz für den Inhalt kleiner als das Fenster.

| Frage | Mittel | Im Prototyp |
|---|---|---|
| Welche **Fensterklasse** gilt (`compact`, `medium`, `expanded`)? | `MediaQuery.sizeOf(context).width` | `TabHost`: unter 600 dp `compact`, ab 1100 dp `expanded` |
| Wie viel Platz hat **dieser** Bereich? | `LayoutBuilder`, `constraints.maxWidth` | `ToolPage`: ab 600 dp Eingabe und Ergebnis nebeneinander |
| Wie groß ist die **Schrift** laut System? | `MediaQuery.textScalerOf(context)` | `MaterialApp.builder` in `main.dart` |

```dart
// gcw_app/lib/src/tool_page.dart: Platz des Bereichs bestimmt die Spalten
LayoutBuilder(
  builder: (context, constraints) {
    // ...
    final wide = constraints.maxWidth >= 600;
    return SingleChildScrollView(
      child: wide ? Row(/* Eingabe links, Ergebnis rechts */) : Column(/* untereinander */),
    );
  },
)
```

`MediaQuery.sizeOf(context)` reagiert nur auf Änderungen der Größe, nicht auf andere Daten von `MediaQuery`. Das hält Neubauten klein. `LayoutBuilder` baut neu, wenn sich die Constraints ändern. **Warum die Unterscheidung zählt:** Die Tool-Seite entscheidet nach **ihrem** Platz, nicht nach dem Fenster. So bleibt eine einzige GUI für alle Größen richtig, auch wenn die Seitenleiste dazukommt ([U1](../../anforderungen.md), [Kapitel 05](05-ui-ueberblick.md)). **Häufiger Fehler.** Man liest `MediaQuery` für eine Frage, die nur der Platz des Widgets beantwortet.

Die Builder-Familie heißt so, weil sie eine **Funktion** bekommt, die sie später aufruft, sobald sie Informationen hat, die man beim Schreiben noch nicht hatte (Platz, Kontext, Datenstand): `LayoutBuilder`, `Builder`, `ListView.builder`, `FutureBuilder`, `StreamBuilder`, `ListenableBuilder`, und der Parameter `MaterialApp.builder`. Merksatz: `builder:` ist ein **Parameter**, `XxxBuilder` ist ein **Widget**. Die Funktion kann mehrfach laufen, also darf sie keine Nebenwirkungen haben.

### `addPostFrameCallback` und `scheduleFrame`

Flutter zeichnet in **Frames**. `WidgetsBinding.instance.addPostFrameCallback(callback)` ruft den Rückruf **einmal nach dem nächsten fertigen Frame** auf. Er plant selbst keinen Frame. Der Prototyp nutzt das an zwei Stellen. Der `TabHost` öffnet einen Deeplink erst, wenn der Baum steht: `WidgetsBinding.instance.addPostFrameCallback((_) => _openFromLink());`. Der globale Fehlerhandler zeigt einen Dialog erst nach dem Frame, damit ein Fehler in `build` den Baum nicht weiter stört.

Wenn ein Fehler **zwischen** zwei Frames auftritt (typisch bei einem `Future`), läuft ohne weiteren Anlass kein Frame, und der Rückruf würde spät oder nie laufen. Darum fordert `showErrorDialog` (für die Snackbar) mit `WidgetsBinding.instance.scheduleFrame()` ausdrücklich einen an. Der Kommentar in [`main.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/main.dart) nennt den Grund: Der Fehler zeigte sich im Test erst beim nächsten Tippen.

**Häufiger Fehler.** Man ruft `showDialog` direkt in `build` oder in `initState` auf. Das ist während des Baus nicht erlaubt. Erst nach dem Frame (`addPostFrameCallback`) ist der Baum fertig.

### `WidgetsBindingObserver`: App-Ereignisse

Das Mixin `WidgetsBindingObserver` meldet Ereignisse der App und des Systems. Man registriert sich mit `WidgetsBinding.instance.addObserver(this)` in `initState` und meldet sich in `dispose` mit `removeObserver` ab. `ToolPage` überschreibt `didChangeAppLifecycleState`, um beim Pausieren der App den Stand zu speichern. Das System darf die App danach jederzeit beenden ([STATE-015](../../spec/03-zustand.md)).

```dart
@override
void didChangeAppLifecycleState(AppLifecycleState state) {
  if (state == AppLifecycleState.paused ||
      state == AppLifecycleState.hidden) {
    unawaited(_saveOnLeave());
  }
}
```

## 17. Fehler-Hooks, Navigation, Dialoge, Theme

### Globale Fehler-Hooks

Flutter kennt drei Stellen, an denen ein Fehler ankommt. Ohne Eingriff zeigt der Debug-Modus einen roten Bildschirm und der Release-Modus einen grauen. Der Prototyp setzt in `installErrorHandlers()` ([`main.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/main.dart)) alle drei:

| Hook | Fängt | Was der Prototyp tut |
|---|---|---|
| `ErrorWidget.builder` | Fehler beim **Bauen** eines Widgets, ersetzt das kaputte Widget | zeigt einen ruhigen, übersetzten Hinweis (`errorPlaceholder`) |
| `FlutterError.onError` | Fehler, die Flutter selbst meldet (Bauen, Zeichnen, Gesten) | gibt den Fehler in die Konsole aus (`presentError`) und zeigt den Hinweis (Snackbar) |
| `PlatformDispatcher.instance.onError` | alle anderen, etwa aus einem `Future` oder Timer | zeigt den Hinweis und liefert `true`, also „behandelt, die App läuft weiter“ |

```mermaid
%% caption: Wege eines unerwarteten Fehlers zum Fehlerhinweis
flowchart TB
  A["Fehler beim Bauen"] --> B["ErrorWidget.builder: Platzhalter"]
  A --> C["FlutterError.onError"]
  D["Fehler im Future oder Timer"] --> E["PlatformDispatcher.onError"]
  C --> F["showErrorDialog"]
  E --> F
  F --> G["Sperre: höchstens ein Hinweis je 10 s"]
  G --> H["addPostFrameCallback und scheduleFrame"]
  H --> I["Snackbar mit Details"]
  I --> J["showDialog mit Bericht optional"]
```

Die Sperre (`_lastNotice`, höchstens ein Hinweis je 10 Sekunden, dazu `_dialogOpen` für den Dialog) ist nötig, weil ein Fehler in `build` oft in jedem Frame erneut feuert. Ohne sie stünden bald Dutzende Hinweise und Dialoge übereinander. Die Regel und die Begründung stehen in [ERR-008 und ERR-009](../../spec/06-fehler.md) und in [Kapitel 40](40-fehler.md). **Häufiger Fehler.** Man fängt Fehler mit `try/catch` in jedem Widget. Der globale Fang ist das Netz, das Fehler der Logik werden als `Err` behandelt.

### `Navigator` und `MaterialPageRoute`

Der **Navigator** verwaltet einen Stapel von Seiten (Routen). `Navigator.of(context).push(route)` legt eine Seite oben auf, `pop` nimmt sie wieder weg. `MaterialPageRoute` ist die Route mit dem Material-Übergang, ihr `builder` baut die Seite. `push<T>` liefert ein `Future<T?>`, das erst fertig wird, wenn die Seite mit einem Ergebnis geschlossen wurde. Der Prototyp öffnet damit Verlauf und Einstellungen:

```dart
// gcw_app/lib/tab_host.dart
Future<void> _openHistory() async {
  final selected = await Navigator.of(context).push<HistoryEntry>(
    MaterialPageRoute(
      builder: (_) => HistoryPage(entries: _history, titleKeys: { /* ... */ }),
    ),
  );
  if (selected == null || !mounted) return;
  await _tabs.openById(selected.toolId, initial: selected.values);
}
```

Die Seite schließt mit `Navigator.of(context).pop(entry)`, und dieser Wert kommt als `selected` zurück. Der Prototyp nutzt den Navigator nur für diese Nebenseiten. Die Tool-Navigation (Ziele, Tabs, Deeplinks) macht der `TabHost` selbst. Das Zielbild mit Adressleiste und Routen beschreibt [Kapitel 35](35-navigation.md).

### `showDialog` und `showModalBottomSheet`

Beide zeigen eine Ebene über der Seite und liefern ein `Future` mit dem Ergebnis. `showDialog` zeigt einen zentrierten Dialog (`AlertDialog`) für eine Entscheidung oder Mitteilung, `showModalBottomSheet` ein Blatt von unten (im Prototyp das Menü auf `compact`). Das Ergebnis kommt von `Navigator.pop`.

```dart
// gcw_app/lib/tab_host.dart: Menü als Sheet
await showModalBottomSheet<void>(
  context: context,
  builder: (sheet) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: const Icon(Icons.settings_outlined),
          title: Text(tr(locale, 'settings')),
          onTap: () {
            Navigator.of(sheet).pop();
            _openSettings();
          },
        ),
        // ...
      ],
    ),
  ),
);
```

Der Rahmen schließt das Sheet zuerst und öffnet dann die Seite. **Häufiger Fehler.** Man benutzt nach dem `await` den alten `context`. Das Widget kann inzwischen weg sein. Prüfe `mounted`, wie in `_openHistory`.

### `SnackBar`

Eine `SnackBar` ist eine kurze Meldung am unteren Rand. Man zeigt sie über `ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(…)))`. Der Prototyp zeigt so die Bestätigung nach dem Löschen des Verlaufs (`settings_page.dart`).

### `TextEditingController`

Ein `TextEditingController` hält den Text und die Markierung eines `TextField`. Er ist ein `ChangeNotifier`: Jede Eingabe meldet sich bei seinen Hörern. Man legt ihn einmal an (in `initState` oder, wie hier, in einem eigenen Objekt) und gibt ihn mit `dispose()` frei.

```dart
// gcw_app/lib/src/tool_form.dart: ein Controller je Textfeld, angelegt bei Bedarf
TextEditingController _textController(String id) => _text.putIfAbsent(id, () {
  final controller = TextEditingController();
  // Jede Eingabe meldet sich: Die Seite speichert den Tab entprellt.
  controller.addListener(notifyListeners);
  return controller;
});

@override
void dispose() {
  for (final controller in _text.values) {
    controller.dispose();
  }
  super.dispose();
}
```

`putIfAbsent` legt den Controller beim ersten Zugriff an und liefert danach denselben. Das Feld bindet ihn mit `controller: c.form.textController(c.field.id)`. **Häufiger Fehler.** Man legt einen Controller in `build` an. Bei jedem Neubau entsteht ein neuer, und die Eingabe geht verloren.

### `Theme`, `ThemeData`, `ColorScheme`

Das Aussehen kommt aus dem **Theme**: `Theme.of(context)` liefert die `ThemeData`, in der `colorScheme` (Farbrollen wie `primary`, `error`, `surface`), `textTheme` (Schriftstufen wie `titleLarge`) und die Komponenten-Themes (`cardTheme`, `inputDecorationTheme`, `navigationBarTheme`) stehen. Ein Widget fragt nach der **Rolle**, nie nach einem Wert: `Theme.of(context).colorScheme.errorContainer`, nicht `Color(0xFFC62828)`. Dann wechselt die ganze App zwischen hell und dunkel, ohne dass ein Widget davon weiß.

```dart
// gcw_app/lib/main.dart: zwei Themes, der Modus entscheidet
MaterialApp(
  theme: buildTheme(Brightness.light),
  darkTheme: buildTheme(Brightness.dark),
  themeMode: _themeMode,
  // ...
)
```

`buildTheme` in [`theme.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/theme.dart) ist die einzige Stelle mit Farbwerten. Es erzeugt mit `ColorScheme.fromSeed(…)` ein vollständiges Schema, überschreibt danach jede Rolle mit `copyWith` und setzt die Komponenten-Themes. `ThemeExtension` (eigene Theme-Daten) nutzt der Prototyp nicht, das Zielbild schon ([Kapitel 09](09-ui-design.md)). **Häufiger Fehler.** Man schreibt `Color(0xFF…)` oder `Colors.red` in ein Widget ([U6](../../anforderungen.md)).

## 18. Deferred Loading im Web

`import '…' deferred as d4;` lädt eine Bibliothek erst, wenn `await d4.loadLibrary();` läuft. Der Web-Build für JavaScript legt solche Bibliotheken in eigene Teildateien, sodass der Browser nur lädt, was gebraucht wird ([P4](../../anforderungen.md)). Der Generator schreibt die Datei [`tool_summaries.g.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tool_summaries.g.dart), in der jedes Tool-Modul `deferred` importiert wird:

```dart
import 'tools/crypto/rotation_rot13/definition.dart' as s4;
import 'tools/crypto/rotation_rot13/run.dart' deferred as d4;

/// Lädt genau ein Tool-Modul und liefert seinen Eintrag.
Future<ToolEntry> loadTool(String id) async {
  switch (id) {
    case 'rotation_rot13':
      await d4.loadLibrary();
      return d4.createEntry();
    // ... ein Fall je Tool
  }
  throw UnknownToolException(id);
}
```

Drei Dinge sind wichtig. Erstens: `definition.dart` (nur Daten) wird normal importiert, `run.dart` (Logik) verzögert. So kann die App beim Start die Liste und die Suche zeigen, ohne eine Zeile Tool-Logik zu laden. Zweitens: Auf die verzögerte Bibliothek greift man nur über das Präfix zu (`d4.createEntry()`), und erst nach `loadLibrary()`. Die Rückgabe `ToolEntry` stammt aus dem **nicht** verzögerten Kern, deshalb braucht der Aufrufer keine Typen aus `run.dart`. Drittens: Tests und Server importieren die Tools sofort (`tool_entries.g.dart`), weil sie keine Teildateien haben. Die Test-Dienste liegen darum bewusst außerhalb von `lib/` ([`test_services.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/support/test_services.dart)), damit die Produktions-App die sofort geladene Liste nicht benutzt.

Auf Android und iOS liegt der Code ohnehin im App-Paket, dort schadet `loadLibrary()` nicht. Den Nutzen bringt der Web-Build. Die Messung und der Stand des Wasm-Renderers stehen in [Kapitel 15, Abschnitt 5](15-generator.md).

**Häufiger Fehler.** Man importiert dieselbe Datei an anderer Stelle ohne `deferred`. Dann gehört sie wieder zum Startpaket und die Aufteilung ist dahin. Darum benutzt kein App-Code außerhalb der Tests die sofort geladene Liste `toolEntries`.

## 19. Tests

### Zwei Testarten, zwei Pakete

Der Kern ist reines Dart und wird mit `package:test` getestet (`test`, `group`, `expect`). Die App braucht Flutter und nutzt `package:flutter_test` (`testWidgets`, `WidgetTester`, `find`). Beide haben dieselben Matcher (`equals`, `isA<T>()`, `throwsA`, `isNull`). Die Regeln stehen in [`spec/08-tests.md`](../../spec/08-tests.md), die Praxis in [Kapitel 60](60-tests.md).

### Logiktest mit Falltabelle

Eine **Falltabelle** ist eine Liste typisierter Testfälle. Jeder Fall wird ein eigener `test`, nicht eine Schleife in einem Test ([TEST-026, TEST-027](../../spec/08-tests.md)). Ein Record mit benannten Feldern verhindert Tippfehler im Feldnamen:

```dart
// gcw_core/test/rot13_test.dart
typedef Rot13Case = ({String name, String input, String mode, String expected});

final cases = <Rot13Case>[
  (name: 'decode: nop -> abc', input: 'nop', mode: 'decode', expected: 'abc'),
  // ...
];
for (final c in cases) {
  test(c.name, () async => expect(await run(c.input, c.mode), c.expected));
}
```

Die Hilfen `runOk` und `runErr` aus [`run_tool.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/support/run_tool.dart) führen ein Tool über `ToolEntry.runValues` aus, genau wie App und Server. `expect(event, isA<RunDone>())` prüft den Typ des Ereignisses.

### Widget-Test: `testWidgets`, `pump`, `pumpAndSettle`

`testWidgets` baut eine Oberfläche in einer Testumgebung ohne Gerät. Der Parameter `tester` ist ein `WidgetTester`. Mit `tester.pumpWidget(widget)` baut man die Oberfläche. Flutter zeichnet im Test **nicht von selbst**: Man treibt die Zeit voran.

| Aufruf | Wirkung |
|---|---|
| `await tester.pumpWidget(w)` | baut `w` und zeichnet einen Frame |
| `await tester.pump()` | zeichnet einen weiteren Frame |
| `await tester.pump(const Duration(milliseconds: 600))` | lässt die angegebene Zeit vergehen, danach ein Frame (für Timer wie die 400 ms Entprellung) |
| `await tester.pumpAndSettle()` | zeichnet Frames, bis keine Animation und kein Frame mehr ansteht |
| `await tester.tap(finder)` | tippt auf das gefundene Widget |
| `await tester.enterText(finder, 'Hallo')` | schreibt Text in ein `TextField` |
| `tester.takeException()` | holt einen im Test ausgelösten Fehler (zum Prüfen, dass keiner kam) |

Nach jedem `tap` oder `enterText` folgt in der Regel ein `pump` oder `pumpAndSettle`, sonst zeigt die Oberfläche noch den alten Stand.

### Widgets finden: `find.byKey`, `find.text`, `find.byType`, `find.byIcon`

Ein **Finder** sucht Widgets im Baum. Der Prototyp bevorzugt `find.byKey`, weil Schlüssel unabhängig von Übersetzung und Aussehen stabil bleiben. `find.text` hängt am sichtbaren Text, der sich mit der Sprache ändert (Tests laufen daher auf Englisch, [TEST-020](../../spec/08-tests.md)). Das Ergebnis prüft man mit `expect(finder, matcher)`, wobei der Matcher `findsOneWidget`, `findsNothing`, `findsWidgets` oder `findsNWidgets(n)` sein kann.

```dart
// gcw_app/test/support/pump.dart: Hilfen, die jeder UI-Test benutzt
/// Text in ein Feld schreiben (Schlüssel `field:<id>`).
Future<void> enter(WidgetTester tester, String fieldId, String text) =>
    tester.enterText(find.byKey(ValueKey('field:$fieldId')), text);

/// „Berechnen“ drücken und warten, bis alles fertig ist.
Future<void> run(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('run')));
  await tester.pumpAndSettle();
}
```

Ein fachlicher UI-Test sieht dann so aus (aus [`field_renderer_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/field_renderer_test.dart)):

```dart
testWidgets('Division: Fehler markiert das Feld (ERR-006)', (tester) async {
  await pumpTool(tester, 'divide');
  await enter(tester, 'numerator', '1');
  await enter(tester, 'denominator', '0');
  await run(tester);
  // Einmal im Ergebnisbereich, einmal als Fehlertext am Feld „Nenner“.
  expect(find.text('Division by zero is not allowed.'), findsNWidgets(2));
});
```

`pumpTool` zeigt **eine** Tool-Seite ohne Rahmen, `pumpApp` die ganze App ([TEST-005](../../spec/08-tests.md)). Beide nutzen `inMemoryServices()`: Der Speicher liegt im RAM, die Uhr ist fest, die IDs zählen fortlaufend. Dadurch ist jeder Lauf gleich. Die Größe der Testfläche setzt `setSurface` mit `tester.view.physicalSize` und räumt sie mit `addTearDown` wieder auf.

Der Test `jedes Tool rendert jedes Feld` ([`field_renderer_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/field_renderer_test.dart)) läuft über `toolEntries` und prüft für jedes Feld, dass sein Widget (Schlüssel `field:<id>`) existiert. Ein neues Tool ist damit ohne eigenen Testcode abgedeckt, und ein Flutter-Update, das ein zentrales Widget bricht, fällt auf (Q2).

**Häufiger Fehler.** (1) Man vergisst `pump` nach einer Aktion und prüft den alten Stand. (2) `pumpAndSettle` hängt, wenn eine Endlos-Animation läuft (zum Beispiel ein drehender Fortschrittsanzeiger): Es bricht nach einer Zeitüberschreitung ab. Dann nimmt man `pump(duration)`. (3) `find.text('Tools')` trifft mehrere Widgets, und `tap` meldet mehrdeutig. Nimm `.first`, `.last`, `find.descendant` oder besser einen Schlüssel. (4) Man verändert den Zustand zwischen Tests, weil ein Test Speicher teilt. `inMemoryServices()` liefert deshalb in jedem Test einen frischen.

## 20. Sammlung häufiger Einsteigerfehler

Die Tabelle fasst die Fehler zusammen, die in den Abschnitten oben einzeln erklärt sind. Sie ist als Checkliste vor einem Review gedacht.

| Fehler | Folge | Gegenmittel | Abschnitt |
|---|---|---|---|
| `default:` in einem `switch` über `sealed` oder `enum` | neuer Fall wird nicht gemeldet | `default` weglassen, der Compiler prüft | [8](#8-pattern-matching) |
| `!` setzen, damit der Compiler schweigt | Absturz zur Laufzeit | prüfen und früh zurückkehren, Muster `case final v?` | [9](#9-null-safety) |
| `late` für etwas, das manchmal fehlt | `LateInitializationError` | nullable Typ verwenden | [3](#3-variablen) |
| `factory` für etwas, das scheitern darf | nur Ausnahme als Ausweg | statische Methode mit `null` oder `Result` | [6](#6-konstruktoren) |
| `implements` statt `extends` bei einer Flutter-Klasse | alle Mitglieder fehlen | `extends` (oder `with` für Mixins) | [5](#5-klassen-und-typhierarchie) |
| `await` vergessen | Fehler und Ergebnis gehen verloren | `await` setzen, bewusst `unawaited` | [12](#12-asynchrone-programmierung) |
| `setState` oder `context` nach `await` ohne `mounted` | Fehler auf einem entfernten Widget | `if (!mounted) return;` | [14](#14-flutter-widgets-und-state) |
| `initState` ohne passendes `dispose` | Speicherleck, Listener auf totem Widget | jedes `add…` mit `remove…`, jeder Controller mit `dispose` | [14](#14-flutter-widgets-und-state) |
| fehlendes `super.initState()` oder `super.dispose()` | Framework-Arbeit unterbleibt | immer aufrufen | [5](#5-klassen-und-typhierarchie) |
| Controller in `build` anlegen | Eingabe geht bei jedem Neubau verloren | im `State` oder in einem eigenen Objekt halten | [17](#17-fehler-hooks-navigation-dialoge-theme) |
| `UniqueKey()` oder gar kein Schlüssel in Listen | `State` wandert zum falschen Element | `ValueKey` mit stabiler ID | [14](#14-flutter-widgets-und-state) |
| `notifyListeners()` vergessen | Oberfläche bleibt stehen | nach jeder Zustandsänderung aufrufen | [15](#15-zustand-teilen) |
| `MediaQuery` für eine Frage, die der Platz des Widgets beantwortet | falsches Layout neben der Seitenleiste | `LayoutBuilder` | [16](#16-groessen-frames-app-ereignisse) |
| `catch (e) {}` oder `catch` ohne `on` | Fehler verschwinden, Programmierfehler werden verdeckt | `on Typ catch`, erwartete Fehler als `Err` | [13](#13-fehler-in-dart) |
| `Color(0xFF…)` oder feste Maße im Widget | Theme wirkt nicht, Redesign berührt jedes Tool | `Theme.of(context)` und Tokens | [17](#17-fehler-hooks-navigation-dialoge-theme) |
| `pumpAndSettle` bei Endlos-Animation | Test bricht mit Zeitüberschreitung ab | `pump(Duration)` | [19](#19-tests) |
| gleiche Map an mehrere Stellen weitergeben | unbeabsichtigte gemeinsame Änderungen | `Map.of(…)` kopieren | [10](#10-collections) |

## 21. Wo was erklärt wird

| Frage | Wo |
|---|---|
| Was heißt Port, Adapter, Generator, Erweiterungspunkt? | [Glossar](95-glossar.md) |
| Wie hängen die Pakete zusammen, was ist die Abhängigkeitsregel? | [Kapitel 10](10-architektur.md) |
| Was sind `ToolDefinition`, `CalcTool`, `CodecTool`, `ToolEntry`? | [Kapitel 12](12-tool-modell.md) |
| Wie funktionieren `FieldSpec`, `FieldKind`, `validateValues`? | [Kapitel 13](13-feldmodell.md) |
| Was macht der Generator, wie läuft Lazy Loading? | [Kapitel 15](15-generator.md) |
| Wie melde und zeige ich Fehler? | [Kapitel 40](40-fehler.md) |
| Wie funktionieren Jobs, Streams, Abbruch? | [Kapitel 45](45-jobs.md) |
| Wie teste ich Logik und Oberfläche? | [Kapitel 60](60-tests.md), [UI-Handbuch: Testen](ui/70-testen.html) |
| Wie sind Theme, Tokens und Schriftstufen gebaut? | [Kapitel 09](09-ui-design.md) |
| Die Flutter-Bausteine des UI-Kits (`Gcw*`) | [UI-Handbuch: Flutter-Grundlagen](ui/30-flutter-grundlagen.html), [Kapitel 55](55-ui.md) |

Offizielle Quellen zum Nachlesen:

- Dart-Sprachtour: [https://dart.dev/language](https://dart.dev/language), darin Klassenmodifikatoren, Muster, Records, Konstruktoren, Erweiterungstypen, Asynchronität und Fehlerbehandlung.
- Flutter-Einführung in Widgets: [https://docs.flutter.dev/ui/widgets-intro](https://docs.flutter.dev/ui/widgets-intro).
- API-Referenz (Widgets, `State`, Notifier): [https://api.flutter.dev/](https://api.flutter.dev/).
- Themes in Flutter: [https://docs.flutter.dev/cookbook/design/themes](https://docs.flutter.dev/cookbook/design/themes).
