# 22 · HowTo: Symboltabellen und Assets
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: T1, T6, P2, Q1
Verbindlich: [`spec/02-tool.md`](../../spec/02-tool.md) (TOOL-014, TOOL-015, TOOL-019, TOOL-021, TOOL-032, TOOL-037), [`spec/01-architektur.md`](../../spec/01-architektur.md) (ARC-025), [`spec/06-fehler.md`](../../spec/06-fehler.md) (ERR-002, ERR-004), [ADR-0003](../../adr/ADR-0003-tool-modell.md), [ADR-0021](../../adr/ADR-0021-kern-infrastruktur.md), [ADR-0025](../../adr/ADR-0025-symboltabellen-ausgabe.md), [ADR-0030](../../adr/ADR-0030-server-katalog.md)
Sichtbares Verhalten: [UI-Handbuch: Symboltabellen und Gruppen](ui/spec-09b-familien-und-gruppen.html).

**Worum es geht und was du danach kannst.** Viele Tools brauchen Daten aus Dateien: Bilder einer Symbolschrift,
eine Tabelle mit Ländercodes, eine lange Zahlenliste. Dieses Kapitel erklärt zwei Dinge. Erstens zeigt es, wie der
Prototyp Dateien liest, ohne dass die Logik weiß, woher sie kommen (der **Asset-Port** `AssetSource`), und wie
das Tool `flag_lookup` dabei zwei Fehlerarten sauber trennt. Zweitens beschreibt es das **Zielbild** für die über
300 Symboltabellen des Bestands: ein Ordner je Tabelle, nichts von Hand in der `pubspec.yaml`
(Anforderung [T6](../../anforderungen.md)), und was Flutter dabei erlaubt und was nicht. Du weißt danach, wo eine Datei
liegen muss, wie du sie aus Logik liest, wie du sie im Test ersetzt und welche Fehlermeldungen was bedeuten.

Pfade stehen relativ zu `refactoring/arc/prototype/`, Befehle sind für **Windows PowerShell** geschrieben. Ein
**Asset** ist eine Datei, die mit der App ausgeliefert wird und zur Laufzeit lesbar ist (Bilder, JSON, Texte).

## 1. Ausgangslage
!shot[proto](proto-flag-lookup "Flaggen-Nachschlagen: Die Tabelle kommt aus dem Tool-Ordner, das Ergebnis steht in der Festbreitenschrift Courier Prime")

Der Bestand hat **374 Symboltabellen-Ordner** (372 davon als Registry-Eintrag) mit 377 ZIP-Dateien. Die
`pubspec.yaml` führt **386 Asset-Einträge** von Hand, davon rund 374 für Symboltabellen (Quelle:
[Bestandsaufnahme](../../bestand.md), Zählbefehle dort). Nur 85 Tabellen haben eine `config.file`. Jede neue Tabelle
bedeutet heute: Ordner anlegen, Zeile in der `pubspec.yaml`, Eintrag in der Registry, Texte in zentralen Dateien.
Gewünscht ist „alle Dateien aus Ordner XYZ“ und **keine Änderung an zentralen Dateien** ([T1](../../anforderungen.md),
[T6](../../anforderungen.md), [TOOL-015](../../spec/02-tool.md)).

!shot[ui](symboltabellen-raster-handy "Zielbild: Symboltabellen im Raster, ein generischer Renderer für alle Tabellen")

## 2. Das Zielbild: ein Ordner je Tabelle

Für Nutzer ist eine Symboltabelle ein **Tool** wie jedes andere: Sie steht in Liste und Suche, lässt sich als Favorit
merken, in einem Tab öffnen und per Link `/tool/symboltables_<key>` aufrufen; alte IDs sind Aliase. Technisch ist sie
aber ein Ordner mit Daten ohne eigenen Code: Der Generator erzeugt ihre `ToolDefinition` (Kategorie `symbolTables`,
`body: SymbolTableView`, `server: omitted`) für `toolDefinitions`; in `toolEntries` steht sie nicht, weil es nichts
auszuführen gibt ([TOOL-037](../../spec/02-tool.md), ui:TL-45–47).

```text
symbol_tables/<key>/
├─ assets/
│  ├─ config.file  optional: Einstellungen; fehlt sie, gelten Standardwerte
│  ├─ <name>.zip   ein oder mehrere ZIP-Archive mit den Bildern
│  └─ logo.png     Vorschaubild
└─ l10n/en.arb     Titel und Beschriftungen
```

| Teil | Regel | Quelle |
|---|---|---|
| Ordner `symbol_tables/<key>/` mit Texten und `assets/` (`config.file` optional, ZIP(s), `logo.png`) | ein Ort für alles einer Tabelle | [TOOL-019](../../spec/02-tool.md) |
| Darstellung | ein **generischer Renderer**: `TableBody` als Liste, `PainterBody` als Raster; kein Tool-Ordner je Tabelle | [TOOL-032](../../spec/02-tool.md) |
| Asset-Liste | **generierter** Block in der `pubspec.yaml` von `gcw_core`, nie von Hand (im Prototyp umgesetzt) | [TOOL-014, TOOL-015](../../spec/02-tool.md) |
| Server | `omitted`: Bilder sind kein REST-Ergebnis | [TOOL-019](../../spec/02-tool.md), [ADR-0030](../../adr/ADR-0030-server-katalog.md) |
| Standardwerte | fehlende `config.file`: Groß-/Kleinschreibung, Sortierung, keine Sondermappings | [ADR-0025](../../adr/ADR-0025-symboltabellen-ausgabe.md) |

Wie der **Inhalt** einer `config.file` aussieht, legt die Spezifikation nicht fest (ADR-0025 nennt nur die Defaults).
Das ist **offen und im Prototyp nicht ausprobiert**: Der Prototyp hat weder ZIP noch `config.file`.

> Wenn die Spezifikation und dieser Absatz sich unterscheiden, gilt die Spezifikation. Die Punkte oben sind
> **Zielbild**, kein Prototyp-Stand. Was der Prototyp wirklich zeigt, steht in den Abschnitten 3 bis 5.

### Was Flutter bei Assets erlaubt und was nicht

Die Fakten zu Flutter-Assets stammen aus der [Flutter-Dokumentation zu Assets](https://docs.flutter.dev/ui/assets/assets-and-images).
Sie bestimmen, wie das Zielbild aussehen muss:

| Fakt | Folge für uns |
|---|---|
| Assets müssen in der `pubspec.yaml` unter `flutter: assets:` stehen. Ein Eintrag ist eine Datei oder ein Ordner mit `/` am Ende. | Ohne Eintrag liest `rootBundle` die Datei nicht. Es gibt keine Auto-Entdeckung. |
| Ein Ordnereintrag nimmt nur die Dateien **direkt** im Ordner auf. Unterordner brauchen einen eigenen Eintrag (die Dokumentation führt `directory/` und `directory/subdirectory/` getrennt auf). | „Alle Dateien unter `symbol_tables/`“ in einem Eintrag gibt es nicht. Ein Eintrag je Tabellenordner ist das Minimum. |
| Die Reihenfolge der Einträge ist egal. | Ein generierter Block ist stabil und diff-freundlich. |

Daraus folgt die Entscheidung des Zielbilds: Der Generator `tool/gen_assets.dart` erzeugt **einen Eintrag je
Asset-Ordner** (nicht je Datei) in einem markierten Block ([TOOL-014](../../spec/02-tool.md),
[ADR-0003](../../adr/ADR-0003-tool-modell.md)). Die Zahl der Zeilen wächst mit der Zahl der Tabellen, nicht der Bilder, und kein
Mensch pflegt sie. Eine Laufzeitliste der Assets (`AssetManifest`) ohne Generator wurde verworfen, weil sie
keine Typisierung und kein Tree-Shaking bietet (ADR-0003, Optionen).

Noch **nicht belegt** ist, ob Assets in einem reinen Dart-Paket (`gcw_core`, ohne Flutter-SDK) mit Flutter-Workspaces
zuverlässig geladen werden. ADR-0003 führt das als Risiko und nennt den Rückfall: die Assets im App-Paket
ablegen. Genau das tut der Prototyp (Abschnitt 5). Wer das Zielbild umsetzt, probiert es einmal am echten Build aus.

## 3. Der Asset-Port: Logik liest Daten, ohne die Quelle zu kennen

Der Kern darf weder `rootBundle` (Flutter) noch `dart:io` (Dateisystem) importieren ([ARC-025](../../spec/01-architektur.md),
geprüft von `architecture_test.dart`). Wie kommt die Logik dann an eine Datei? Über einen **Port**: eine kleine
Schnittstelle im Kern, die die Umgebung umsetzt.

```dart
// packages/gcw_core/lib/src/assets.dart
abstract interface class AssetSource {
  Future<String> loadString(String path);
}
```

`abstract interface class` bedeutet: Diese Klasse beschreibt nur, **was** möglich ist (`loadString`), und hat keinen Code. Wer sie
verwendet, hängt nicht von einer Plattform ab. Drei Umgebungen liefern je eine Umsetzung:

```mermaid
%% caption: Asset-Port: das Tool fragt AssetSource, App, Server und Test liefern die Daten auf ihre Art
flowchart TB
  tool["FlagLookupTool run"] --> ctx["RunContext assets"]
  ctx --> port["AssetSource loadString"]
  port --> app["App: RootBundleAssetSource"]
  port --> srv["Server: FileAssetSource"]
  port --> tst["Test: InMemoryAssetSource"]
  app --> bundle["Flutter-Asset-Bundle"]
  srv --> disk["Ordner GCW_ASSET_ROOT"]
  tst --> map["Map im Testcode"]
  bundle --> file["flagTablePath"]
  disk --> file
  map --> file
```

| Umsetzung | Datei | Wie sie liest |
|---|---|---|
| `RootBundleAssetSource` | [`gcw_app/lib/src/root_bundle_asset_source.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/root_bundle_asset_source.dart) | `rootBundle.loadString('packages/gcw_core/$path')` |
| `FileAssetSource` | [`gcw_server/lib/file_asset_source.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/file_asset_source.dart) | `File('$root/$path').readAsString()` |
| `InMemoryAssetSource` | [`gcw_core/lib/src/assets.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/assets.dart) | eine `Map<String, String>` aus dem Test |

Das Tool nennt immer denselben Pfad (`flagTablePath = 'lib/tools/symbols/flag_lookup/assets/flags.json'`, relativ zur Paketwurzel von `gcw_core`) und bekommt über `RunContext.assets` die Quelle der
jeweiligen Umgebung. Das ist das Prinzip der **Abhängigkeitsumkehr** (Dependency Inversion): Der Kern definiert,
was er braucht, und die Außenschichten erfüllen es. Wie die Quelle in `RunContext` kommt, zeigt der
Composition Root `AppServices` in der App und `GcwApi` im Server ([Kapitel 10](10-architektur.md)).

```dart
// packages/gcw_core/lib/src/job.dart (Ausschnitt)
final class RunContext {
  final Future<void> Function() pause;
  final AssetSource? assets; // null = keine Assets
  const RunContext({Future<void> Function()? pause, this.assets})
    : pause = pause ?? _noop;
  static Future<void> _noop() async {}
}
```

Der Typ `AssetSource?` ist **nullable**: Eine Umgebung ohne Assets gibt `null` mit. Das Tool muss damit umgehen
(Abschnitt 4).

## 4. `flag_lookup`: zwei Fehlerarten sauber getrennt

Das Tool [`flag_lookup`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/symbols/flag_lookup/run.dart) sucht zu einem
ISO-Ländercode den Namen und das Flaggen-Emoji. Die Tabelle ist eine JSON-Liste:

```json
[
  { "code": "DE", "name": "Germany" },
  { "code": "FR", "name": "France" }
]
```

Datei im Tool-Ordner: [`packages/gcw_core/lib/tools/symbols/flag_lookup/assets/flags.json`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/symbols/flag_lookup/assets/flags.json) (10 Einträge im Prototyp).
Die Logik ist ein `CalcTool`. Sie darf asynchron sein, weil `run` ein `FutureOr` liefert ([Kapitel 12](12-tool-modell.md)):

```dart
// packages/gcw_core/lib/tools/symbols/flag_lookup/run.dart (Ausschnitt)
const _assetError = AppException('error_symbol_asset', kind: ErrorKind.io);

@override
Future<Result<ToolOutput>> run(FlagLookupModel model, RunContext ctx) async {
  final needle = model.code.trim().toUpperCase();
  if (needle.isEmpty) {
    return const Err(AppException('error_symbol_missing', fields: {'field': 'code'}));
  }
  final source = ctx.assets;
  if (source == null) return const Err(_assetError);
  final String raw;
  try {
    raw = await source.loadString(flagTablePath);
  } on Object {
    return const Err(_assetError); // Datei fehlt oder nicht lesbar
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return const Err(_assetError); // Datei kaputt
  }
  if (decoded is! List) return const Err(_assetError);
  for (final item in decoded.whereType<Map<String, Object?>>()) {
    final entry = SymbolEntry.fromJson(item);
    if (entry != null && entry.code == needle) {
      return Ok(TextOutput('${_flagEmoji(needle)} ${entry.name} ($needle)'));
    }
  }
  return const Err(AppException('error_symbol_not_found', fields: {'field': 'code'}));
}
```

Der Datensatz selbst ist ein kleiner Wertetyp in [`src/symbols.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/symbols.dart):
`SymbolEntry.fromJson` liefert `null`, wenn ein Pflichtfeld fehlt, und der Aufrufer entscheidet, was das heißt (hier:
der Eintrag wird übersprungen).

Warum **zwei** Fehlerarten? Es sind verschiedene Ereignisse mit verschiedenen Folgen:

| Ereignis | Code | Art (`ErrorKind`) | HTTP | Wer kann es beheben |
|---|---|---|---|---|
| Eingabe leer | `error_symbol_missing` | `input` | 422 | die Nutzerin (Code eintippen) |
| Code steht nicht in der Tabelle | `error_symbol_not_found` | `input` | 422 | die Nutzerin (anderen Code probieren) |
| Tabelle fehlt, nicht lesbar, kaputt, keine Quelle | `error_symbol_asset` | `io` | 502 | der Betreiber oder das Team (Build/Installation) |

Die Logik verwechselt beides nie ([Q1](../../anforderungen.md)): Ein fehlender Ordner wird **nicht** als „Code
unbekannt“ gemeldet, sonst suchte die Nutzerin den Fehler bei sich. Die Oberfläche entscheidet, wie sie beides
zeigt, der Server bildet `ErrorKind` auf den Status ab ([Kapitel 40](40-fehler.md), [Kapitel 65](65-server.md)).

```mermaid
%% caption: flag_lookup: welcher Zweig welche Fehlerart liefert
flowchart TB
  start["run mit Code"] --> empty{"Code leer"}
  empty -->|"ja"| e1["Err input: error_symbol_missing"]
  empty -->|"nein"| src{"Quelle vorhanden"}
  src -->|"nein"| e2["Err io: error_symbol_asset"]
  src -->|"ja"| load{"Datei lesbar und gültig"}
  load -->|"nein"| e2
  load -->|"ja"| find{"Code in der Tabelle"}
  find -->|"nein"| e3["Err input: error_symbol_not_found"]
  find -->|"ja"| ok["Ok TextOutput mit Emoji und Name"]
```

Warum fängt `on Object` so breit? Der Kommentar im Code nennt den Grund: `rootBundle` meldet eine fehlende
Datei als `FlutterError` (ein `Error`), das Dateisystem als `FileSystemException`, `InMemoryAssetSource` als
`StateError`. Der Kern kennt diese Typen nicht und darf sie auch nicht importieren. Das breite `catch` ist hier
eine **Grenze zur Umgebung** und wird sofort in einen typisierten Fehler übersetzt. Es ist **kein**
leeres `catch`: Der Fehler wird nicht verschluckt, sondern als `error_symbol_asset` gemeldet
([CHK-020](../../spec/12-checklisten.md)).

> **Sicherheitshinweis.** Der Pfad ist im Tool fest (`flagTablePath`). `FileAssetSource` prüft den Pfad
> nicht auf `..`. Ein Tool, das einen Pfad aus **Nutzereingaben** zusammensetzt, müsste das selbst
> absichern, sonst könnte jemand über den Server beliebige Dateien lesen. Im Prototyp kommt kein Pfad aus einer
> Eingabe.

### Tests ohne echte Datei

Der Logiktest füllt `InMemoryAssetSource` mit dem Inhalt, den er braucht ([`flag_asset_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/flag_asset_test.dart)):

```dart
// packages/gcw_core/test/flag_asset_test.dart (Ausschnitt)
test('fehlendes Asset -> error_symbol_asset (io)', () async {
  const empty = RunContext(assets: InMemoryAssetSource());
  final events = await createEntry().runValues({'code': 'DE'}, empty).toList();
  final error = (events.single as RunError).error;
  expect(error.code, 'error_symbol_asset');
  expect(error.kind, ErrorKind.io);
});

test('kaputtes Asset -> error_symbol_asset', () async {
  const broken = RunContext(
    assets: InMemoryAssetSource({flagTablePath: '{kaputt'}),
  );
  final events = await createEntry().runValues({'code': 'DE'}, broken).toList();
  expect((events.single as RunError).error.code, 'error_symbol_asset');
});
```

Vier Tests decken Treffer, unbekannten Code, fehlende und kaputte Datei ab. Für den UI-Test nimmst du
`inMemoryServices(assets: …)` und reichst es an `pumpTool(..., services: …)` weiter (Beispiel in
[Kapitel 20](20-neues-tool.md), Variante C). Ohne eigene Quelle zeigt die Oberfläche
„The symbol table could not be loaded.“ (vorhandener Test in `field_renderer_test.dart`).

## 4a. Stand R6: `SymbolTableBody`, Hooks und Maler
> **Änderung (Review R6):** Symboltabellen sind jetzt ein eigener Body ([ADR-0047](../../adr/ADR-0047-body-varianten-komplexe-ein-ausgabe.md), [ADR-0051](../../adr/ADR-0051-generierte-views-und-symbolmaler.md), [BODY-011](../../spec/20-ausgabe-body.md) bis [BODY-014](../../spec/20-ausgabe-body.md)). Die ausführliche Erklärung, auch zur Frage, wie ein neues Tool dazukommt, steht in [Kapitel 25](25-views-und-maler.md); hier nur die Punkte, die diese Anleitung ändern.

| Neu | Was es ist |
|---|---|
| `SymbolTableBody(tablePath, fields, config)` | Body-Variante für Nachschlage-Tabellen. `tablePath` zeigt auf das JSON im Tool-Ordner, `config` trägt Schalter wie `case_sensitive` und `ignore`. |
| `parseSymbolTable(json)` | liest `[{"code", "name", "image"?}]`; kaputte Einträge fehlen, kaputtes JSON wirft `FormatException`. |
| `SymbolEntry.image` | optionaler **relativer** Asset-Pfad (`isRelativeAssetPath`); im Prototyp wird kein Bild angezeigt. |
| Symbol-Hooks (`HasSymbolHooks`, `SymbolTableHooks`) | zwei **optionale** Funktionen am Tool: `sortHook` (Reihenfolge) und `encodeHook` (Kodierung, im Beispiel Zwei-Buchstaben-Paare). Eine schmale Schnittstelle statt eines Feldes in jedem `Tool` (ISP). `sortSymbols` und `encodeSymbols` wenden sie an. |
| `SymbolPainterBuilder` (`painter.dart` in der App) | zeichnet die Symbole (im Beispiel `flag_lookup` ein `CustomPainter`-Kachelstreifen); wird per `deferred`-Import geladen, vom Generator eingetragen ([Kapitel 15](15-generator.md), Schritt 4b). |
| Server | Symboltabellen-Tools sind `omitted` ([BODY-011](../../spec/20-ausgabe-body.md)); `flag_lookup` setzt `server: ServerExposure.omitted`, `POST /tools/flag_lookup` antwortet `404`. Die Server-Teile weiter oben in diesem Kapitel, die `flag_lookup` per REST aufrufen, sind damit überholt; der Asset-Port bleibt im Kern durch `flag_asset_test` belegt. |

## 5. Was im Prototyp vom Zielbild abweicht

| Zielbild | Prototyp | Grund |
|---|---|---|
| Ordner je Tabelle mit ZIP, `logo.png`, `config.file` | eine JSON-Datei | Bilder und ZIP sind Fleißarbeit ohne neue Architekturaussage |
| generischer Renderer (`TableBody`/`PainterBody`) | ein Nachschlage-Tool als `FormBody` | der Renderer gehört zur UI-Arbeit ([Kapitel 80](80-spezial.md), [TOOL-032](../../spec/02-tool.md)) |
| `server: omitted` für Tabellen | **erfüllt** (R6): `flag_lookup` ist `omitted`, `POST /tools/flag_lookup` antwortet `404` | Der Asset-Port ist im Kern durch `flag_asset_test` belegt |

**Wichtig für T1:** Die Asset-Datei liegt im Tool-Ordner (`.../flag_lookup/assets/`), wie [TOOL-014](../../spec/02-tool.md)
es verlangt. `tool/gen.dart` (Abschnitt „4. Assets“) trägt jeden Ordner `lib/tools/**/assets/` in den markierten Block
`# BEGIN GENERATED ASSETS … # END GENERATED ASSETS` der `pubspec.yaml` von `gcw_core` ein, `--check` prüft ihn. Die
`pubspec.yaml` der App enthält keine Tool-Assets ([TOOL-015](../../spec/02-tool.md)). Eine zweite JSON-Datei im
selben `assets/`-Ordner braucht deshalb **keine** Änderung an einer `pubspec.yaml`. Ein neuer Tool-Ordner mit `assets/`
braucht nur einen Lauf von `dart run tool/gen.dart`. Szenario 2 ist damit „nur der Tool-Ordner“. Offen bleibt die
Form „Ordner je Tabelle mit ZIP“ (Tabellenzeile oben).

## 6. Schritt für Schritt

### 6.1 Heute im Prototyp: einen Eintrag ergänzen

Der einfachste Fall ist eine **Datenänderung**: ein weiterer Ländercode.

1. In `packages/gcw_core/lib/tools/symbols/flag_lookup/assets/flags.json` eine Zeile ergänzen, zum Beispiel
   `{ "code": "SE", "name": "Sweden" }` (Komma am vorherigen Eintrag nicht vergessen).
2. Die App neu starten (Assets werden beim Start gebündelt, `flutter run` erneut).
3. Den Server braucht es nicht neu zu starten: `FileAssetSource` liest bei jedem Aufruf neu von der Platte.

Code, Generator und `pubspec.yaml` bleiben unberührt (der Ordnereintrag steht schon im generierten Block).

### 6.2 Heute im Prototyp: ein weiteres Nachschlage-Tool mit eigener Tabelle

1. Neues Tool nach [Kapitel 20](20-neues-tool.md) anlegen (zum Beispiel `tools/symbols/planet_lookup/`), als `CalcTool` mit
   `async` und `ctx.assets` wie oben.
2. Datei `assets/planets.json` im Tool-Ordner anlegen (`lib/tools/symbols/planet_lookup/assets/planets.json`).
3. Im Tool `source.loadString('lib/tools/symbols/planet_lookup/assets/planets.json')` lesen und **beide Fehlerarten** getrennt melden.
4. Logiktest mit `InMemoryAssetSource`, UI-Test mit `inMemoryServices(assets: …)`.
5. `dart run tool/gen.dart` (neues Tool und Asset-Block in `packages/gcw_core/pubspec.yaml`), Tests, fertig.

### 6.3 Zielbild: eine neue Symboltabelle

Szenario 2 der Abnahme („neue Symboltabelle mit Bildern“): **nur der eigene Ordner**.

1. Ordner `symbol_tables/<key>/` anlegen.
2. Bilder als ZIP ablegen, `logo.png` dazu, optional `config.file`.
3. Titel und Beschriftungen in `l10n/en.arb`.
4. `dart run tool/gen.dart` und `tool/gen_assets.dart`: erzeugen den Tabelleneintrag und den Asset-Block.
5. Der generische Test lädt jede Tabelle und prüft ZIP, Anzahl und Pflichtsymbole
   ([TEST-011](../../spec/08-tests.md)); ein eigener Testcode je Tabelle entfällt.

Die Checkliste dazu ist [CHK-015](../../spec/12-checklisten.md) („Symboltabelle: Ordner mit `config.file`, ZIP(s),
`logo.png`, Texte; Generator“) und [CHK-006](../../spec/12-checklisten.md) („Assets nur im Tool-Ordner“).

## 7. Große Datenmengen

Daten über 100 KB pro Datei gehören als Asset geladen, nicht als Dart-Literal ([TOOL-021](../../spec/02-tool.md),
[EXT-026](../../spec/17-erweiterungen.md)). Der Bestand hat Konstantenlisten wie `pi` oder `phi` mit je rund
1 MB als Dart-Quelltext ([Bestandsaufnahme](../../bestand.md)). Als Quelltext würden sie Compiler, Analyzer und das
Web-Bundle belasten. Als Asset lädt sie das Tool erst, wenn jemand es öffnet, über denselben Port wie die Flaggen.

## 8. Typische Fehler

| Symptom | Ursache | Behebung |
|---|---|---|
| App meldet „The symbol table could not be loaded.“ | Datei fehlt im Bundle oder Pfad falsch; neue Datei nach dem Start ergänzt | Pfad prüfen (relativ zur Paketwurzel von `gcw_core`, ohne `packages/gcw_core/`-Präfix), `dart run tool/gen.dart` ausführen, App neu starten |
| Datei liegt in einem **Unterordner** des Asset-Ordners und wird nicht gefunden | Ein Ordnereintrag nimmt Unterordner nicht auf | eigenen Eintrag für den Unterordner (der Generator trägt nur Ordner `assets/` ein, Unterordner prüfen) |
| Server antwortet 502 mit `error_symbol_asset` | `GCW_ASSET_ROOT` (Standard `packages/gcw_core`) zeigt auf den falschen Ordner, oder der Server wurde aus einem anderen Ordner gestartet | im Ordner `refactoring/arc/prototype` starten oder `$env:GCW_ASSET_ROOT` setzen |
| Test meldet `error_symbol_asset` statt Treffer | `RunContext()` ohne `assets` (keine Quelle) | `RunContext(assets: InMemoryAssetSource({...}))` |
| Fehler „Code nicht gefunden“, obwohl die Datei kaputt ist | Tool fängt `jsonDecode` nicht und meldet das als Eingabefehler | Ladefehler immer als `io` melden (Abschnitt 4) |
| `import 'package:flutter/services.dart'` im Tool | Tool greift selbst auf `rootBundle` zu | `ctx.assets` nutzen ([ARC-025](../../spec/01-architektur.md)); der Architekturtest schlägt an |

**Richtig und falsch:**

```dart
// FALSCH: Plattform im Kern (ARC-025), nicht testbar, im Server unbrauchbar
final raw = await rootBundle.loadString('packages/gcw_core/lib/tools/symbols/flag_lookup/assets/flags.json');

// FALSCH: Ladefehler als Eingabefehler tarnen (Q1)
} on Object {
  return const Err(AppException('error_symbol_not_found'));
}

// RICHTIG: Port nutzen, Ladefehler als io melden
final raw = await ctx.assets!.loadString(flagTablePath);
```

## 9. Liste der angefassten Dateien

| Fall | Dateien |
|---|---|
| Eintrag in der bestehenden Tabelle (6.1) | `packages/gcw_core/lib/tools/symbols/flag_lookup/assets/flags.json` |
| Neues Tool mit eigener Tabelle (6.2) | neuer Tool-Ordner (Abschnitt „Neues Tool“ in [Kapitel 20](20-neues-tool.md)), neue JSON-Datei in dessen `assets/`, Tests; der Asset-Block in `packages/gcw_core/pubspec.yaml` wird generiert |
| Neue Symboltabelle im Zielbild (6.3) | nur `symbol_tables/<key>/`; generierte Dateien werden nicht eingecheckt |

Weiter: Familien in [Kapitel 21](21-familien.md), Überblick der Erweiterungspunkte in [Kapitel 58](58-erweiterungen.md).
