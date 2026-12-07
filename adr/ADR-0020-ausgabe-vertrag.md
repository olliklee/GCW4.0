# ADR-0020: Ausführungs- und Ausgabevertrag (ToolOutput, run)

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag (verfeinert durch ADR-0046 Anzeige-/Kopierwert und ADR-0044 Lauf-Vertrag)   Klasse: C   Datum: 2026-12-01
Betrifft: T5, P2, Q2, U2
Ersetzt teilweise: ADR-0003, ADR-0006

Nachtrag (Runde 4.4): `run()` ist durch ADR-0024 async-fähig; seit ADR-0034 gilt für lange Läufe `runJob` als `Stream<JobEvent>`. Die Ausgabe bleibt `ToolOutput`.
Nachtrag (Runde 4.5): `run`/`codec` liegen in `run.dart`; `definition.dart` ist metadaten-only (ADR-0028).

## Entscheidung

Jede Tool-Definition MUSS Ausführung und Ergebnis beschreiben:

```dart
// definition.dart: nur Metadaten (ADR-0028)
abstract interface class ToolDefinition<M extends ToolModel> {
  String get id;
  ToolSchema describe();                       // Eingabeschema aus ToolField
  ToolBody<M> get body;                        // FormBody-Deskriptor oder CustomBody
  bool get longRunning;                        // true ⇒ runJob (ADR-0034)
}

// run.dart: Ausführung
abstract interface class ToolRunner<M extends ToolModel> {
  FutureOr<Result<ToolOutput>> run(M model, RunContext ctx);   // kurz
  // oder: Stream<JobEvent> runJob(M model, RunContext ctx);   // lang
  ToolCodec<M>? get codec;                     // optional, encode/decode
}
```

`ToolOutput` ist `sealed` und hat genau diese Varianten:
`Text`, `Number`, `Boolean`, `Table(TableData)`, `Coordinate`, `List`, `PainterScene`, `Bytes`, `Empty`.
`ToolCodec` heißt nicht `Codec` (Kollision mit `dart:convert`).

## Kontext

Bisher beschreibt `ToolDefinition` nur Eingaben; `FormBody` liefert kein Ergebnis, `execute(fields,
mode)` im Zielbild ist nirgends definiert. Ohne Ausgabevertrag gibt es kein generisches Rendering,
kein REST-Ausgabeschema (BUILD-009), keine Contract-Tests (TEST-004) und kein `resultSummary`
(Review B2).

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. Ausgabe als Widget (UI-Spec FW-51) | P2 nein | UI und Server getrennt | Flutter | – | – |
| 2. **`run()` + `ToolOutput`** | T5, P2, Q2 | eine Berechnung, zwei Ausgaben | keine | Logik anpassen | klein |
| 3. Nur Server-Ausgabe, UI frei | Q2 nein | zwei Wahrheiten | – | – | – |

## Begründung

`run()` ist die einzige Stelle, die rechnet; UI und Server rendern/serialisieren dasselbe Ergebnis.
`ToolOutput` ist bewusst klein und auf die vorhandenen Ausgaben (Text, Tabelle, Koordinate, Bild)
zugeschnitten. Ein Widget als Ausgabe (Option 1) kann der Server nicht nutzen; Option 3 würde UI und
Server auseinanderlaufen lassen.

## Konsequenzen und Risiken

- **Jedes Tool braucht `run()`**; die bestehende Logik wird dorthin verschoben. Das ist der größte
  mechanische Teil der Migration (familienweise).
- **JSON-Abbildung** ist festgelegt: `{"type":"text","value":"…"}`, `{"type":"table","columns":[…],"rows":[…]}`,
  `{"type":"coordinate","latitude":…,"longitude":…}`, `{"type":"bytes","base64":"…"}`.
- **Bytes:** nur bei explizit `exposed` Tools, ohne Größenobergrenze (ADR-0043); streaming-Dateien sind
  `omitted` (404, ADR-0030).
- **UI:** Der Rahmen rendert `ToolOutput`; `CustomBody` darf zusätzlich eigene Darstellung haben,
  muss aber `run()` liefern (Server).
- **`describe()`** liefert das Eingabeschema; die Feldtypen bleiben Quelle.
- **Tests:** Contract-Test Kern ↔ REST ↔ UI-Harnisch nutzt dieselben `examples`.
- **`PainterScene`/`Bytes`** sind im Server base64 (ohne Größenobergrenze) oder `omitted` (404); siehe BUILD-011/022.

## Umkehrbarkeit / Überprüfen, wenn

Mittel: `ToolOutput` ist eine kleine API; Erweiterungen sind additiv. Überprüfen, wenn ein Tool eine
Ausgabe braucht, die sich nicht auf die Varianten abbilden lässt (dann Variante ergänzen, nicht
`dynamic`).

## Spikergebnis

S-6 (2026-12-01): Schema, `Result`, `ToolOutput` und JSON-Roundtrip bestanden
(`output-contract-ok`).

## Annahmen

Q2 (Testharnisch), P2 (Server). Review B2.

## Nachtrag 2026-12-01: Codec ohne Runner

**Entscheidung:** `ToolCodec` ist **keine** Runner-Eigenschaft. Ein Encode/Decode-Tool stellt in
`run.dart` direkt `encode`/`decode` bereit; die Definition führt nur `codecModeField`. Der Kern
(`ToolEntry.runValues`) wählt die Richtung. Ein `run()` gibt es bei Codec-Tools nicht.

**Grund:** Definitionen werden für Katalog und Suche **eager** geladen. Lägen die Funktionen dort,
wären sie im Startbundle – bei ~800 Tools ein messbarer Web-Nachteil (P4). Im `run.dart` bleiben sie
im nachladbaren Modul (TOOL-031).