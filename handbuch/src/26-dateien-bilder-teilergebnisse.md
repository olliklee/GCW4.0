# 26 · HowTo: Dateien, Bilder und Teilergebnisse
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Review R6, Schritt 6b-B) · Datum: 2026-12-09 · Betrifft: T1, U2, U3, U7, Q1, Q2, Q4, P2, P4
Verbindlich: [`spec/02-tool.md`](../../spec/02-tool.md) (TOOL-054–057), [`spec/20-ausgabe-body.md`](../../spec/20-ausgabe-body.md) (OUT-010–012), [`spec/04-navigation.md`](../../spec/04-navigation.md) (NAV-029, NAV-035–039), [`spec/19-lauf.md`](../../spec/19-lauf.md) (RUN-006, RUN-029, RUN-031–033), [`spec/09-build-server.md`](../../spec/09-build-server.md) (BUILD-029, BUILD-030), [`spec/05-ui.md`](../../spec/05-ui.md) (UI-029), [`spec/08-tests.md`](../../spec/08-tests.md) (TEST-041), [`spec/12-checklisten.md`](../../spec/12-checklisten.md) (CHK-046), [ADR-0052](../../adr/ADR-0052-dateien-assetref-teilergebnisse.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md), [ADR-0044](../../adr/ADR-0044-einheitlicher-lauf-vertrag.md), [ADR-0046](../../adr/ADR-0046-ausgabe-anzeige-und-kopierwert.md), [ADR-0048](../../adr/ADR-0048-navigation-von-tool-zu-tool.md), [ADR-0030](../../adr/ADR-0030-server-katalog.md)

> **Änderung (Review R6):** Neues Kapitel. Bisher gab es Texte, Zahlen und Auswahlfelder. Jetzt kann ein Tool auch eine **Datei** als Eingabe bekommen, ein **Bild** (oder andere Bytes) als Ausgabe liefern und **Teilergebnisse** melden, solange es noch rechnet. Der Prototyp belegt alle drei Wege mit zwei kleinen Tools: `hex_dump` und `checker_image`.

**Worum es geht und was du danach kannst.** Viele Geocaching-Aufgaben haben mit Dateien zu tun: ein Foto, in dem etwas versteckt ist, ein Bild, das erzeugt werden soll, eine lange Suche, die zwischendurch „bisher drei Treffer“ meldet. Das sind Daten, die nicht in ein Textfeld passen. Nach diesem Kapitel weißt du,

- warum Dateien **nie** im gespeicherten Zustand eines Tabs liegen, sondern nur ein kleiner Verweis,
- was `FileValue`, `AssetRef`, `AssetStore`, `FilePickerPort`, `BinaryOutput` und `ctx.partial` sind und wie sie zusammenarbeiten,
- wie du ein Tool mit Dateieingabe baust (mit dem echten Code von `hex_dump`),
- wie du ein Bild als Ausgabe lieferst (mit `checker_image`) und es an ein anderes Tool weitergibst,
- wie du Teilergebnisse meldest und was bei „Abbrechen“ damit passiert,
- wie der Server mit Dateien und Teilergebnissen umgeht,
- was mit den Dateien beim Schließen eines Tabs und beim App-Neustart geschieht,
- welche Fehler häufig sind und wie du sie vermeidest.

Pfade stehen relativ zu `refactoring/arc/prototype/packages/`, Befehle sind für **Windows PowerShell** geschrieben. Kapitel [13](13-feldmodell.md) (Feldarten), [35](35-navigation.md) (Navigation) und [45](45-jobs.md) (Läufe und Jobs) sind nützliche Nachbarn; dieses Kapitel setzt sie nicht voraus, verweist aber darauf.

## 1. Warum ein eigenes Konzept für Dateien?

Bis hierher war jede Eingabe eines Tools klein und textähnlich: ein Wort, eine Zahl, ein Schalter. Solche Werte können wir bedenkenlos überall hin kopieren. Wir speichern sie für jeden Tab in `shared_preferences`, hängen sie in einen Link, zeigen sie im Verlauf und vergleichen sie in Tests mit `==`.

Eine Datei ist anders. Ein Foto hat leicht mehrere Megabyte. Würden wir diese Bytes wie einen Text behandeln, passierte Folgendes:

| Wenn die Datei wie ein Text behandelt würde | Folge |
|---|---|
| Sie landet im gespeicherten Tab-Zustand | `shared_preferences` wird zum Datenspeicher; im Web läuft der Browserspeicher voll (`QuotaExceededError`) |
| Sie landet im Verlauf oder in der Tab-Vorschau | jede Vorschau wird riesig, das Tabs-Sheet wird langsam |
| Sie landet in einem Deeplink | der Link ist zu lang, und private Dateiinhalte stünden in einer URL |
| Sie wird bei jeder Änderung verglichen oder kopiert | die Oberfläche ruckelt |
| Sie wird beim Neustart wiederhergestellt | der Nutzer hat nie zugestimmt, dass die App seine Datei dauerhaft behält |

Die Lösung ist, die Datei und ihren **Verweis** zu trennen. Der Verweis (`AssetRef`) ist winzig: eine ID, ein Name, eine Größe. Er darf überallhin, auch ins JSON. Die Datei selbst (`FileValue`) lebt nur im Arbeitsspeicher, und zwar in einem Speicher (`AssetStore`), der genau einem Tab gehört. Schließt der Nutzer den Tab, ist die Datei weg. Startet die App neu, bleibt der Verweis, die Datei nicht. Das Feld sagt dann ruhig „Datei nicht mehr da“, und der Nutzer wählt sie neu.

Diese Entscheidung steht in [ADR-0052](../../adr/ADR-0052-dateien-assetref-teilergebnisse.md); das Kapitel erklärt sie so, dass du sie beim Bauen eines Tools anwenden kannst.

## 2. Die Begriffe

Alle Namen stammen aus dem Code. Die Kerntypen stehen in [`gcw_core/lib/src/files.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/files.dart) und sind flutterfrei (sie brauchen nur `dart:typed_data` und `dart:convert`). Der Dateidialog gehört zur App.

| Begriff | Wo | Was es ist | Darf gespeichert werden? |
|---|---|---|---|
| `FileValue` | Kern (`files.dart`) | Eine Datei im Arbeitsspeicher: `name`, `bytes`, optional `mime`. `toJson()` liefert **absichtlich nur** Name, Größe und MIME, nie die Bytes. | nein |
| `AssetRef` | Kern (`files.dart`) | Ein Verweis auf eine Datei: `id`, `name`, `size`, optional `mime`. Klein, mit `toJson()`/`tryParse()`. | ja |
| `AssetStore` | Kern (`files.dart`) | Der RAM-Speicher **eines Tabs**: `put`, `resolve`, `keep`, `load`, `adopt`, `clear`. Nie auf der Platte. | nein |
| `FileFieldKind` | Kern (`fields.dart`) | Die Feldart „Datei“ mit `extensions`, `mimeTypes` und `maxBytes`. Das Tool gibt sie in der `FieldSpec` an. | (Definition) |
| `FieldValues.file(id)` | Kern (`fields.dart`) | Liefert dem Tool eine **geprüfte** `FileValue`. | nein |
| `BinaryOutput` | Kern (`output.dart`) | Eine Ausgabe aus Bytes ohne Textform (`bytes`, `mime`, `name`). `copy` ist immer `null`. `toFile()` macht daraus eine `FileValue`. | nein |
| `OpenToolAction` | Kern (`navigation.dart`) | „In einem anderen Tool öffnen“ mit Werten. Die Werte dürfen eine `FileValue` enthalten. | (Aktion) |
| `FilePickerPort` | App (`file_picker_port.dart`) | Die Schnittstelle „Datei auswählen“. Der Dateidialog steckt dahinter. | – |
| `UnwiredFilePicker` | App | Der Standard im Prototyp: Auswahl **nicht verdrahtet**, der Knopf ist gesperrt. | – |
| `FakeFilePicker` | App-Tests (`test/support/`) | Ein Test-Port, der vorgegebene Bytes liefert. | – |
| `ctx.partial(output)` | Kern (`run_contract.dart`) | Das Tool meldet ein **Teilergebnis**. Der Rahmen macht daraus ein `RunPartial`. | nein |

Merke dir einen Satz: **Der Lauf sieht `FileValue`, der Zustand sieht `AssetRef`.** Der Rahmen übersetzt dazwischen; dein Tool muss das nie selbst tun.

```mermaid
%% caption: Wo welcher Typ lebt. Der Lauf bekommt die Bytes, alles Gespeicherte nur den Verweis.

flowchart TB
  Pick["FilePickerPort: Nutzer wählt eine Datei"] --> FV["FileValue: Name und Bytes"]
  FV --> Store["AssetStore des Tabs: RAM"]
  Store --> Ref["AssetRef: ID, Name, Größe"]
  Ref --> Rec["Tab-Record, Verlauf, Frame-Werte: JSON"]
  Rec --> Load["Lauf starten: AssetStore.load"]
  Store --> Load
  Load --> FV2["FileValue im Lauf"]
  FV2 --> Tool["Tool: values.file(id)"]
```

*Eine Aussage: Die Bytes verlassen den Speicher des Tabs nie in Richtung Platte.*

## 3. Schritt für Schritt: ein Tool mit Dateieingabe bauen

Das Beispiel ist `hex_dump`. Das Tool nimmt eine beliebige Datei und zeigt sie als Hex-Dump (Offset, Hexwerte, ASCII). Es hat keine Bibliothek und keinen Dateidialog im Code. Das ist der Punkt: Das Tool bekommt Bytes und rechnet.

Du legst genau **einen** Ordner an: [`gcw_core/lib/tools/files/hex_dump/`](https://github.com/S-Man42/GCW4.0/tree/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/files/hex_dump/) ([T1](../../anforderungen.md)). Keine zentrale Datei wird angefasst.

```text
gcw_core/lib/tools/files/hex_dump/
├─ definition.dart   Metadaten und Felder
├─ model.dart        die geprüfte Eingabe
├─ run.dart          die Logik
└─ l10n/en.arb       Texte
```

### Schritt 1: Die Definition

Die Datei sagt, dass es ein Feld `file` gibt und dass es höchstens 1 MiB groß sein darf ([TOOL-056](../../spec/02-tool.md)):

```dart
const hexDumpMaxBytes = 1048576;

const hexDumpDefinition = ToolDefinition(
  id: 'hex_dump',
  titleKey: 'tool.hex_dump',
  category: 'files',
  // Kein Filter: Ein Hex-Dump zeigt jede Datei.
  body: FormBody([
    FieldSpec(
      'file',
      'hex_dump.file',
      FileFieldKind(maxBytes: hexDumpMaxBytes),
    ),
  ]),
  keywords: ['hex_dump.keywords'],
);
```

`FileFieldKind` hat drei Einstellungen:

| Einstellung | Bedeutung | Hinweis |
|---|---|---|
| `extensions` | erlaubte Endungen (klein, ohne Punkt, z. B. `['png', 'jpg']`) | wirkt wie das HTML-Attribut `accept`: Endung **oder** MIME genügt |
| `mimeTypes` | erlaubte MIME-Typen (z. B. `['image/png']`) | der MIME-Typ wird vom Absender behauptet und nicht geprüft ([TOOL-057](../../spec/02-tool.md)) |
| `maxBytes` | harte Obergrenze in Bytes | größere Dateien lehnt der Kern ab, **bevor** dein Tool läuft |

Ohne Filter ist jede Datei erlaubt. Die Filter sind in erster Linie eine Hilfe für den Dateidialog (er zeigt dann nur passende Dateien). Die **Sicherheit** kommt von `maxBytes` und von der Prüfung im Kern, nicht vom Filter. Setze `maxBytes` immer: Ohne Grenze kann jede Datei bis zur Speichergrenze des Geräts durch.

### Schritt 2: Das Modell

Das Modell ist die geprüfte Eingabe, die dein Tool wirklich braucht ([`model.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/files/hex_dump/model.dart)):

```dart
final class HexDumpModel {
  final FileValue file;
  const HexDumpModel(this.file);
}
```

### Schritt 3: Die Logik

In [`run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/files/hex_dump/run.dart) steht die Tool-Klasse. `values.file('file')` ist sicher eine `FileValue`: Typ, Größe und Filter hat der Kern schon geprüft ([TOOL-055](../../spec/02-tool.md)).

```dart
final class HexDumpTool extends CalcTool<HexDumpModel> {
  const HexDumpTool();

  @override
  ToolDefinition get definition => hexDumpDefinition;

  @override
  HexDumpModel create(FieldValues values) => HexDumpModel(values.file('file'));

  @override
  Result<ToolOutput> run(HexDumpModel model, RunContext ctx) =>
      Ok(TextOutput(hexDump(model)));
}

ToolEntry createEntry() => const ToolEntry(HexDumpTool());
```

Die eigentliche Arbeit steckt in der reinen Funktion `hexDump(model)`: Kopfzeile `name · n B`, dann je 16 Bytes eine Zeile mit Offset, Hexwerten und ASCII. Sie zeigt höchstens `hexDumpShownBytes` (1024) Bytes und hängt bei längeren Dateien `… +n B` an. Weil `hexDump` eine reine Funktion ist, testest du sie ohne Oberfläche und ohne Datei.

Zwei Dinge sind bewusst **nicht** im Tool:

- **Kein Dateidialog.** Woher die Bytes kommen, ist dem Tool gleich: Auswahl in der App, ein anderes Tool oder ein REST-Aufruf mit Base64.
- **Kein Speicher.** Das Tool kennt weder `AssetStore` noch `AssetRef`. Es sieht nur die fertige `FileValue`.

Die Ausgabe ist ein normales `TextOutput` mit Kopierwert, weil ein Hex-Dump eine Textform hat. Hätte das Tool keine Textform (ein Bild, eine ZIP-Datei), wäre es ein `BinaryOutput` (Abschnitt 4).

### Schritt 4: Der Text

In `l10n/en.arb` stehen die Texte (Kapitel [50](50-i18n.md)). Das Feld bekommt seine Beschriftung über den Schlüssel `hex_dump.file`:

```json
{
  "tool.hex_dump": "Hex dump",
  "hex_dump.file": "File",
  "hex_dump.keywords": "hex dump file bytes binary datei"
}
```

### Schritt 5: Generator laufen lassen

```powershell
cd refactoring\arc\prototype\packages\gcw_core
dart run tool/gen.dart          # nimmt den neuen Ordner auf
dart run tool/gen.dart --check  # CI: bricht ab, wenn etwas veraltet ist
```

Mehr ist nicht nötig. Das Tool erscheint in der Liste, in der Suche, im Server-Katalog und im OpenAPI-Schema, ohne dass du eine zentrale Datei geändert hast.

### Schritt 6: Wie das Feld in der App aussieht

Die App zeichnet für `FileFieldKind` ein Dateifeld ([`file_field.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/file_field.dart)): einen Knopf „Datei wählen“, eine Zeile mit Name und Größe (`a.txt · 5 B`) und einen Knopf „Entfernen“. Du schreibst dafür keinen Widget-Code. Der Knopf ruft den `FilePickerPort`, den der Rahmen über `AppServices` bekommt:

```dart
abstract interface class FilePickerPort {
  bool get isWired;
  Future<FileValue?> pick({
    List<String> extensions = const [],
    List<String> mimeTypes = const [],
  });
}
```

Im Prototyp ist der Standard `UnwiredFilePicker` (`isWired == false`). Dann zeigt das Feld den Hinweis „Prototype: file selection is not wired up.“ und sperrt den Knopf. Das ist Absicht: Der Prototyp bindet keine Auswahl-Bibliothek ein ([A-45](../../offene-fragen.md)). Wer später ein Paket wie `file_picker` verwenden will, schreibt **einen** Wrapper, der `FilePickerPort` implementiert, und prüft das Paket vorher nach der Abhängigkeits-Checkliste (Kapitel [75](75-abhaengigkeiten.md)). Kein Tool ändert sich dabei (Szenario 14).

### Schritt 7: Tests

Du brauchst drei Arten von Tests. Alle drei liegen im Prototyp als Vorlage vor.

**Logik** ([`gcw_core/test/files_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/files_test.dart)): reine Dart-Tests ohne Flutter. Die Datei kommt direkt als `FileValue`, ohne Dialog:

```dart
final file = FileValue('a.txt', Uint8List.fromList('Hi'.codeUnits));
final out = await runOk('hex_dump', {'file': file});
```

Typische Fälle: leere Datei, Kürzung ab 1024 Bytes, Datei über der Grenze (`error_file_too_large`, das Tool läuft nicht), Verweis ohne Datei (`error_file_gone`).

**Oberfläche** ([`gcw_app/test/files_app_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/files_app_test.dart)): mit `FakeFilePicker`, der beim nächsten `pick()` vorgegebene Bytes liefert:

```dart
final picker = FakeFilePicker(FileValue('a.txt', Uint8List.fromList('Hello'.codeUnits)));
await pumpTool(tester, 'hex_dump', services: inMemoryServices(filePicker: picker));
await tester.tap(find.byKey(const ValueKey('field:file.pick')));
await tester.pumpAndSettle();
await run(tester);
expect(find.textContaining('48 65 6c 6c 6f'), findsWidgets);
```

Der Test belegt auch, was ohne Verdrahtung passiert (Hinweis, Knopf gesperrt, **kein** Fehlerkasten „Bitte Feld ausfüllen“, solange der Nutzer nichts getan hat), dass Abbruch im Dialog nichts ändert und dass die Filter des Feldes an den Port gehen ([TEST-041](../../spec/08-tests.md)).

**Server** ([`gcw_server/test/files_api_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/test/files_api_test.dart)): Datei als Base64 im JSON (Abschnitt 7).

> **Tipp:** Schreibe zuerst den Logiktest. Wenn `hexDump` mit einer `FileValue` stimmt, stimmt es in der App und im Server auch, denn alle drei rufen dieselbe Funktion.

## 4. Schritt für Schritt: ein Tool mit Bildausgabe

Das Beispiel ist `checker_image`: Der Nutzer wählt Felderzahl (`cells`, 1–32) und Pixel je Feld (`scale`, 1–16), das Tool liefert ein Schachbrett als PNG.

### Warum nicht `TextOutput`?

Ein Bild hat keine sinnvolle Textform. Die Kopierregeln der Ausgaben verlangen, dass `copy` exakt das ist, was ein Nutzer weiterverwenden kann ([OUT-006](../../spec/20-ausgabe-body.md)). Bytes als Base64-Text in ein `TextOutput` zu packen, wäre eine Tarnung und ist verboten ([OUT-010](../../spec/20-ausgabe-body.md)). Dafür gibt es `BinaryOutput`:

| Eigenschaft | Wert bei `BinaryOutput` |
|---|---|
| `bytes` | die Daten |
| `mime` | z. B. `image/png` |
| `name` | optional, z. B. `checker-8x8.png` |
| `copy` | immer `null`: Es gibt nichts zu kopieren |
| `display` | `name · 123 B` (ohne Locale), sonst `mime · 123 B` |
| `isImage` | `true`, wenn `mime` mit `image/` beginnt |
| `toFile()` | macht aus der Ausgabe eine `FileValue`, z. B. für ein anderes Tool |

### Die Logik

Die Definition ([`definition.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/images/checker_image/definition.dart)) ist ein normales Formular mit zwei Ganzzahlfeldern. Die `run.dart` füllt ein Graustufen-Raster und gibt ein `BinaryOutput` zurück:

```dart
@override
Result<ToolOutput> run(CheckerImageModel model, RunContext ctx) {
  final size = model.cells * model.scale;
  final pixels = Uint8List(size * size);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final dark = ((x ~/ model.scale) + (y ~/ model.scale)).isOdd;
      pixels[y * size + x] = dark ? 0x20 : 0xe0;
    }
  }
  return Ok(
    BinaryOutput(
      encodeGrayPng(size, size, pixels),
      mime: 'image/png',
      name: 'checker-${model.cells}x${model.cells}.png',
    ),
  );
}
```

Das PNG schreibt [`png.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/images/checker_image/png.dart) in reinem Dart (Signatur, drei Blöcke, unkomprimierte Daten). Das hat einen Grund: Das Beispiel soll keine Bild-Bibliothek brauchen und damit die Abhängigkeitspolitik ([Q4](../../anforderungen.md)) nicht belasten. Für echte Tools suchst du eine Bibliothek nach der Checkliste aus (Kapitel [75](75-abhaengigkeiten.md)) und kapselst sie hinter einem Wrapper.

### Was die App daraus macht

Die App zeichnet `image/*` mit `Image.memory` ([OUT-011](../../spec/20-ausgabe-body.md)):

- Pixelgrafik bleibt scharf (kein Weichzeichnen beim Vergrößern).
- Das Bild hat eine Textalternative (`semanticLabel` = die Beschreibung).
- Der Knopf „Kopieren“ ist **ausgeblendet**, weil `copy == null`.
- Lässt sich das Bild nicht dekodieren, zeigt die App die Beschreibung statt abzustürzen.
- Jedes andere MIME (z. B. `application/zip`) erscheint nur als Beschreibung.

Verlauf und Tab-Vorschau zeigen nur `display` (`checker-8x8.png · 88 B`), nie die Bytes ([OUT-009](../../spec/20-ausgabe-body.md)).

> **Grenze im Prototyp:** „Speichern“ und „Teilen“ für Binärausgaben gibt es noch nicht. Dafür fehlt ein Port zum Schreiben von Dateien ([A-49](../../offene-fragen.md)). Der Nutzer sieht das Bild und kann es in ein anderes Tool weiterreichen (Abschnitt 5).

### Test

```dart
final out = await runOk('checker_image', {'cells': 8, 'scale': 8});
final bin = out as BinaryOutput;
expect(bin.mime, 'image/png');
expect(bin.copy, isNull);
```

Der Test im Prototyp prüft zusätzlich Signatur, Prüfsummen (CRC-32, Adler-32) und große Bilder mit mehreren Blöcken. In der App prüft ein Widget-Test, dass ein Bild erscheint und **kein** Kopierknopf.

## 5. Von Tool zu Tool: das Bild im Hex-Dump öffnen

`checker_image` bietet die Aktion „In Hex-Dump öffnen“ an. Dazu braucht die Definition nur eine Zeile und die `run.dart` eine Methode:

```dart
// definition.dart
opensTools: ['hex_dump'],

// run.dart
@override
List<OpenToolAction> openActions(CheckerImageModel model, ToolOutput output) => [
  if (output is BinaryOutput)
    OpenToolAction('hex_dump', {'file': output.toFile()}),
];
```

Das Tool importiert `hex_dump` **nicht** ([TOOL-051](../../spec/02-tool.md)). Es nennt nur die ID, und der Generator prüft, dass sie existiert (Kapitel [35](35-navigation.md)). Wichtig ist der Wert: Das Tool legt eine `FileValue` in `values`. Es gibt **kein** getrenntes Feld `assets` in der Aktion (das ist die Abweichung von ADR-0048 Nr. 9, begründet in [ADR-0052](../../adr/ADR-0052-dateien-assetref-teilergebnisse.md)): Das Ziel liest die Datei über seine **Feld-ID**, genau wie jede andere Eingabe, nämlich `values.file('file')`.

Was beim Tipp auf „In Hex-Dump öffnen“ passiert:

```mermaid
%% caption: Eine Datei wandert von checker_image nach hex_dump. Zwischen den Tools reist nur der Verweis.

sequenceDiagram
  participant N as Nutzerin
  participant A as checker_image
  participant T as TabsController
  participant S as AssetStore des Tabs
  participant B as hex_dump
  N->>A: tippt In Hex-Dump öffnen
  A->>T: push(OpenToolAction mit FileValue)
  T->>S: keep(values): FileValue wird abgelegt
  S-->>T: AssetRef statt FileValue
  T->>T: neuer Frame mit AssetRef, speichern
  T->>B: Frame wird sichtbar
  B->>S: load(values): AssetRef wird FileValue
  B-->>N: Hex-Dump der Bilddatei
```

*Eine Aussage: `keep` macht aus der Datei den Verweis, `load` aus dem Verweis wieder die Datei.*

Die beiden Übersetzungen sind die Methoden `AssetStore.keep` (Datei → Verweis, beim Weitergeben und Speichern) und `AssetStore.load` (Verweis → Datei, beim Starten des Laufs). Der Tab hält **einen** Speicher für alle seine Frames, deshalb findet `hex_dump` die Datei, obwohl `checker_image` sie erzeugt hat. Die Regeln dazu stehen in [NAV-036](../../spec/04-navigation.md) und [NAV-029](../../spec/04-navigation.md).

> **Frames:** Ein Tab kann mehrere Frames übereinander haben (Tool-zu-Tool-Navigation, Kapitel [35](35-navigation.md)). „Zurück“ entfernt den obersten Frame. Die Datei bleibt im Speicher des Tabs, bis der Tab geschlossen wird.

## 6. Teilergebnisse melden

### Wozu?

Ein langsames Tool braucht oft ein Weilchen. Der Nutzer sieht dann Fortschritt (Kapitel [45](45-jobs.md)). Manche Tools haben aber **schon etwas zu zeigen**, bevor sie fertig sind: „bisher 3 Treffer“, „Zählerstand 12 000“. Dafür gibt es `ctx.partial(output)`.

Im Prototyp nutzt `slow_counter` es ([`run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/jobs/slow_counter/run.dart)):

```dart
final total = model.limit;
for (var i = 0; i < total; i++) {
  if (i % 1000 == 0) {
    ctx.progress(i, total); // Fortschritt melden
    ctx.partial(NumberOutput(i)); // Teilergebnis: bisheriger Zählerstand
    await ctx.checkpoint(); // Luft holen, Abbruch prüfen
  }
  // ... Rechenarbeit ...
}
return Ok(NumberOutput(total));
```

Das ist alles. Die Signatur von `run` bleibt wie bei jedem Tool; ein Tool ohne Teilergebnisse ändert sich nicht. Die Entscheidung gegen einen `Stream` steht in [ADR-0052](../../adr/ADR-0052-dateien-assetref-teilergebnisse.md) Nr. 7: Ein Strom hätte jedes Tool mit Teilergebnis zu `async*` gezwungen.

### Was die Oberfläche daraus macht

Ein Teilergebnis ist **kein Ergebnis zu den Eingaben**. Es kann unvollständig oder für diese Eingaben sogar falsch sein. Darum gelten diese Regeln ([RUN-031–033](../../spec/19-lauf.md)):

| Ereignis | Was der Nutzer sieht |
|---|---|
| Lauf startet, noch unter ca. 500 ms | nichts (wie beim Fortschritt, RUN-026) |
| Lauf ist sichtbar (`runningVisible`), Teilergebnis kommt | das **letzte** Teilergebnis; ein neues ersetzt das alte |
| Lauf endet mit Ergebnis | das Endergebnis **ersetzt** das Teilergebnis |
| Nutzer tippt „Abbrechen“ | Teilergebnis **verschwindet**, die Fläche verhält sich wie vor dem Start |
| Fehler oder Zeitlimit | Teilergebnis verschwindet, der Fehler wird gezeigt |
| Teilergebnis kommt nach dem Ende | wird ignoriert |

```mermaid
%% caption: Lebenslauf eines Teilergebnisses. Nur im Zustand running sichtbar, jedes Ende verwirft es.

stateDiagram-v2
  [*] --> idle
  idle --> running: Lauf startet
  running --> runningVisible: nach ca. 500 ms
  runningVisible --> runningVisible: neues Teilergebnis ersetzt das alte
  runningVisible --> done: Endergebnis ersetzt das Teilergebnis
  runningVisible --> cancelled: Nutzer bricht ab, Teilergebnis weg
  runningVisible --> error: Fehler oder Zeitlimit, Teilergebnis weg
  done --> [*]
  cancelled --> [*]
  error --> [*]
```

*Eine Aussage: Ein Teilergebnis lebt nur, solange der Lauf sichtbar läuft.*

> **Warum verschwindet es bei „Abbrechen“?** Bliebe „bisher 3 Treffer“ nach dem Abbruch stehen, sähe es wie ein Ergebnis aus. Der Nutzer würde es weiterverwenden. Das Verwerfen ist eine Annahme der Prototyp-Runde ([A-47](../../offene-fragen.md)); wenn die Maintainer es anders wollen, ändern sich `RunState` und `GcwRunArea`, kein Tool.

### Wie oft melden?

`ctx.partial` ist **nicht gedrosselt**. Jeder Aufruf erzeugt ein Ereignis, und die Oberfläche zeichnet neu. Das Tool wählt die Häufigkeit: `slow_counter` meldet alle 1000 Schritte, genau wie den Fortschritt. Bei teuren Ausgaben (große Tabellen, lange Texte) melde seltener. Faustregel: höchstens ein paar Teilergebnisse pro Sekunde.

### Test

Im Kern prüft [`run_partial_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/run_partial_test.dart) den Zustand: nur das letzte zählt, das Ende ersetzt es, Abbruch, Fehler und Zeitlimit verwerfen es, ein Teilergebnis nach dem Ende wird ignoriert. In der App prüft `run_area_test.dart` mit einem gefälschten `RunController`, dass die Fläche erst ab `runningVisible` zeigt, durch das Endergebnis ersetzt und nach „Abbrechen“ leer ist.

## 7. Server: Dateien als Base64, Teilergebnisse im Job

Der Server ([P2](../../anforderungen.md)) hat keinen Dateidialog, also schickt der Client die Datei im JSON mit. Eine Datei als Eingabe ist ein Objekt:

```json
{
  "file": { "name": "a.txt", "data": "SGk=", "mime": "text/plain" }
}
```

`data` ist Base64, `mime` ist optional ([BUILD-029](../../spec/09-build-server.md)). Der Aufruf ist wie jeder andere:

```powershell
$body = '{"file":{"name":"a.txt","data":"SGk="}}'
Invoke-RestMethod -Method Post -Uri http://localhost:8080/tools/hex_dump -ContentType 'application/json' -Body $body
```

Der Server prüft die Datei mit **demselben** Kern wie die App (`validateValues`). Darum sind die Fehler dieselben:

| Fall | HTTP | `code` |
|---|---|---|
| Datei fehlt, Pflichtfeld leer | 422 | `error_field_missing` |
| `data` ist kein gültiges Base64, Feld ist kein Objekt | 422 | `error_field_type` |
| Datei über `maxBytes` des Feldes | 413 | `error_file_too_large` (mit `fields.max`) |
| Verweis ohne Datei (`{"asset": …}`) | 422 | `error_file_gone` |
| Body über `GCW_MAX_BODY_BYTES` | 413 | `payload_too_large` |

Die Grenze für den ganzen Body steht in der Konfiguration ([BUILD-030](../../spec/09-build-server.md)): `GCW_MAX_BODY_BYTES`, Standard 2 MiB (2 097 152). Der Server liest einen zu großen Body zu Ende, **ohne ihn zu halten**, bevor er mit 413 antwortet. Sonst schließt Dart die Verbindung, bevor der Client die Antwort sieht (im Test belegt). Beachte: Base64 ist rund ein Drittel größer als die Datei.

**Bilder aus dem Server.** Eine `BinaryOutput` kommt als `{"type":"binary","value":{"name","mime","size","data":<Base64>}}` zurück, ohne `display` ([OUT-012](../../spec/20-ausgabe-body.md)). Dasselbe `value`-Objekt lässt sich wieder als Dateifeld einspeisen. Ein Test belegt diesen Kreislauf: Bild von `checker_image` holen, an `hex_dump` schicken.

**Teilergebnisse im Job.** Ein langsamer Aufruf wird zum Job (`202`, Kapitel [45](45-jobs.md)). `GET /jobs/<id>` liefert das letzte Teilergebnis als **`partial`**, **getrennt** von `output`. `output` steht nur bei `state: done` ([RUN-033](../../spec/19-lauf.md)):

```json
{ "state": "running", "partial": { "type": "number", "value": 12000 } }
```

Anders als in der App bleibt `partial` im Server auch **nach Abbruch** abrufbar. Der Unterschied ist Absicht: Ein Client fragt bewusst ab und kennt den Zustand (`state: cancelled`), das letzte `partial` kann ihm helfen und täuscht niemanden.

> **`flag_lookup` ist im Server nicht erreichbar.** Symboltabellen sind `omitted`: `POST /tools/flag_lookup` antwortet 404 ([BODY-011](../../spec/20-ausgabe-body.md), [ADR-0030](../../adr/ADR-0030-server-katalog.md)). Der Asset-Port des Servers bleibt durch einen eigenen Test belegt (er liest `flags.json`).

```mermaid
%% caption: Dieselbe Datei-Prüfung im Kern für die App und für den Server. Nur die Quelle der Bytes unterscheidet sich.

flowchart TB
  App["App: FilePickerPort liefert FileValue"] --> Val["validateValues im Kern"]
  Srv["Server: JSON mit name, data, mime"] --> Dec["fileFromJson: Base64 lesen"]
  Dec --> Val
  Val -->|ok| Tool["Tool: values.file"]
  Val -->|zu groß| E1["error_file_too_large, HTTP 413"]
  Val -->|Verweis ohne Datei| E2["error_file_gone, HTTP 422"]
  Val -->|falscher Typ| E3["error_field_type, HTTP 422"]
```

*Eine Aussage: Prüfung und Fehlercodes sind für App und Server gleich.*

## 8. Der Lebenszyklus der Dateien im Tab

Eine Datei gehört dem Tab, in dem sie liegt. Das Diagramm zeigt, was mit ihr passiert:

```mermaid
%% caption: Lebenszyklus einer Datei im Speicher eines Tabs. Nur der Verweis überlebt einen Neustart.

stateDiagram-v2
  [*] --> imSpeicher: Auswahl, Aktion oder Server-Base64
  imSpeicher --> imSpeicher: Lauf liest sie über load
  imSpeicher --> kopiert: Tab kopieren (adopt)
  kopiert --> imSpeicher: Kopie hat eigenen Speicher
  imSpeicher --> weg: Tab schließen (clear)
  imSpeicher --> verweisOhneDatei: App-Neustart
  verweisOhneDatei --> imSpeicher: Nutzer wählt neu
  weg --> [*]
```

*Eine Aussage: Die Bytes leben im RAM des Tabs, nach Neustart bleibt nur der Verweis.*

| Ereignis | Was mit der Datei passiert | Regel |
|---|---|---|
| Nutzer wählt eine Datei | Der Port liefert eine `FileValue`, das Formular hält sie | [UI-029](../../spec/05-ui.md) |
| Tool-zu-Tool-Aktion | `keep` legt sie im Speicher des Tabs ab, das Ziel bekommt den `AssetRef` | [NAV-029](../../spec/04-navigation.md), [NAV-036](../../spec/04-navigation.md) |
| Tab speichern | nur Name, Größe, MIME, ID (der `AssetRef`); **nie** Bytes | [NAV-035](../../spec/04-navigation.md) |
| Tab kopieren | `adopt` kopiert die Dateien in den **neuen** Speicher; die Kopie hat eigene IDs | [NAV-036](../../spec/04-navigation.md) |
| Tab schließen | `AssetStore.clear()` gibt alles frei | [NAV-036](../../spec/04-navigation.md) |
| App-Neustart | Der Verweis bleibt im Record, der Speicher ist leer: `resolve` liefert `null` | [NAV-037](../../spec/04-navigation.md) |
| Feld mit Verweis ohne Datei | Feld zeigt „Name · Datei nicht mehr da“, **kein Lauf, kein Fehler-Dialog**, kein roter Kasten | [NAV-037](../../spec/04-navigation.md) |
| Deeplink erzeugen | `FileValue` und `AssetRef` werden **übersprungen**, der Link trägt keine Dateien | [NAV-038](../../spec/04-navigation.md) |

Zwei Sicherheitsnetze verhindern, dass ein alter Verweis auf eine **fremde** Datei zeigt:

1. Der Namensraum: Jeder Speicher bekommt eine eigene Kennung (`<tabId>.<Zeit>`). Ein Verweis aus Tab A löst sich in Tab B nicht auf, und ein Verweis aus der letzten App-Sitzung löst sich in der neuen nicht auf, auch wenn die laufende Nummer gleich ist.
2. Der Abgleich: `resolve` prüft Name **und** Größe. Passt eines nicht, ist es „nicht mehr da“.

> **Der Nutzer wird nie überrascht.** Er hat die Datei in diesem Tab gewählt, sie bleibt in diesem Tab, bis er ihn schließt. Nach einem Neustart sieht er genau, welche Datei fehlt (den Namen), und kann sie neu wählen.

Einen Fehler dieser Runde solltest du kennen, weil er sich leicht wiederholt: `tab_host.dart` las `tab.top.frameId` erst beim Aufruf des Rückrufs `onSnapshot`. Beim Entsorgen der Eltern-Seite schrieb sie ihren Stand deshalb in den **neuen Kind-Frame**. Das blieb unbemerkt, weil Eltern- und Kind-Werte in den Tests gleich waren. Der Frame wird jetzt beim Bauen festgehalten ([NAV-039](../../spec/04-navigation.md)). Merke: In Rückrufen **immer** die ID festhalten, nie die Position oder „oberster Frame“ erst später lesen (siehe auch Kapitel [08 · Tabs](08-ui-tabs-menue.md)).

## 9. Häufige Fehler

| Symptom | Ursache | Abhilfe |
|---|---|---|
| Tool stürzt bei `values.file('file')` ab | Feld ist keine `FileFieldKind` oder die ID stimmt nicht | Definition und `create` müssen dieselbe Feld-ID nutzen |
| Eine große Datei legt die App lahm | `maxBytes` fehlt | Immer eine Grenze setzen ([TOOL-056](../../spec/02-tool.md)) |
| Nutzer wählt `.PNG`, Filter lehnt ab | Filter-Endung groß geschrieben | Endungen klein und ohne Punkt: `['png']`; der Vergleich ist klein |
| Tool prüft den MIME-Typ als Sicherheit | Der MIME-Typ ist nur behauptet | Inhalt selbst prüfen (z. B. Signatur lesen) ([TOOL-057](../../spec/02-tool.md)) |
| Bild als Base64-Text im `TextOutput` | Tarnung statt `BinaryOutput` | `BinaryOutput(bytes, mime: …)` verwenden ([OUT-010](../../spec/20-ausgabe-body.md)) |
| `BinaryOutput` mit Kopierknopf erwartet | `copy` ist `null` | Gewollt. Textform liefern, wenn es eine gibt (z. B. Hex-Dump als `TextOutput`) |
| Datei im Zustand gespeichert: `jsonEncode(values)` enthält Bytes | eigenes `toJson` schreibt Bytes | `FileValue.toJson()` nutzen (nur Metadaten) |
| Aktion öffnet das Ziel, Datei fehlt | Datei als `assets`-Eintrag oder als Pfad übergeben | `values['<feld-id>'] = output.toFile()` ([NAV-036](../../spec/04-navigation.md)) |
| Eine Datei taucht im Deeplink auf | eigener Link-Code | `buildToolLink` nutzen; er überspringt Dateien ([NAV-038](../../spec/04-navigation.md)) |
| Teilergebnis bleibt nach „Abbrechen“ stehen | Test erwartet das Gegenteil von RUN-032 | In der App verschwindet es; im Server bleibt `partial` abrufbar |
| Oberfläche ruckelt bei `ctx.partial` | Aufruf in jeder Schleife | Alle n Schritte melden, nicht jeden |
| Widget-Test: Knopf „Datei wählen“ gesperrt | Standard `UnwiredFilePicker` | `inMemoryServices(filePicker: FakeFilePicker(…))` übergeben |
| Server antwortet 413 `payload_too_large` | Body (Base64!) größer als `GCW_MAX_BODY_BYTES` | Datei verkleinern oder die Grenze bewusst erhöhen |
| Server antwortet 404 für ein Symboltabellen-Tool | Symboltabellen sind `omitted` | Gewollt ([BODY-011](../../spec/20-ausgabe-body.md)) |
| Im Kern `import 'package:flutter/…'` für Bilder | Bild im Kern gezeichnet | Der Kern liefert Bytes; Zeichnen ist Sache der App ([ARCH-017](../../spec/18-architekturqualitaet.md)) |

## 10. Grenzen und offene Punkte

Diese Punkte sind im Prototyp bewusst offen und als Annahmen eingetragen ([`offene-fragen.md`](../../offene-fragen.md)):

- **Keine echte Dateiauswahl** ([A-45](../../offene-fragen.md)): Der Port ist da, ein Paket ist nicht ausgewählt und nach der Checkliste (Kapitel [75](75-abhaengigkeiten.md)) nicht geprüft.
- **Keine Summengrenze je Tab** ([A-46](../../offene-fragen.md)): Nur `maxBytes` je Datei. Bei vielen großen Dateien wächst der RAM bis zum Schließen des Tabs. Im Web wurde Laufzeit und Speicher im Browser **nicht gemessen**.
- **Abbruch verwirft das Teilergebnis in der UI** ([A-47](../../offene-fragen.md)); der Server behält es.
- **Server: Base64 mit 1 MiB je Feld und 2 MiB je Body als Startwerte, kein Streaming** ([A-48](../../offene-fragen.md)). Für größere Dateien wäre `multipart/form-data` oder Streaming nötig.
- **Kein „Speichern“/„Teilen“ für `BinaryOutput`** ([A-49](../../offene-fragen.md)). Es braucht einen Schreib-Port.
- **Verlauf und Tab-Vorschau** zeigen nur `display`, nie Bytes.
- **Deeplinks** tragen keine Dateien. Wer einen Link öffnet, wählt die Datei selbst.

## 11. Regeln auf einen Blick

| Thema | Regel |
|---|---|
| Feldart „Datei“, Prüfung, Filter, `maxBytes`, Base64 | [TOOL-054–057](../../spec/02-tool.md) |
| `BinaryOutput`, Darstellung, Server-JSON | [OUT-010–012](../../spec/20-ausgabe-body.md) |
| `AssetRef`, Speicher je Tab, Neustart, Links, Frame-Fix | [NAV-029](../../spec/04-navigation.md), [NAV-035–039](../../spec/04-navigation.md) |
| `ctx.partial`, Verwerfen, `partial` im Job | [RUN-031–033](../../spec/19-lauf.md) (RUN-006, RUN-029 präzisiert) |
| Dateien und Body-Grenze im Server | [BUILD-029/030](../../spec/09-build-server.md) |
| `FilePickerPort` im Feld | [UI-029](../../spec/05-ui.md) |
| Tests | [TEST-041](../../spec/08-tests.md), Checkliste [CHK-046](../../spec/12-checklisten.md) |
| Entscheidung und Begründung | [ADR-0052](../../adr/ADR-0052-dateien-assetref-teilergebnisse.md) |

Die Checkliste CHK-046 ist die Kurzfassung für Reviews: Eingabe als `FileFieldKind` mit `maxBytes`, Ausgabe ohne Textform als `BinaryOutput`, Weitergabe nur über `OpenToolAction.values` mit `FileValue`, keine Bytes in Definition, Modell-JSON oder Link, Teilergebnisse nur über `ctx.partial` in vernünftiger Häufigkeit.
