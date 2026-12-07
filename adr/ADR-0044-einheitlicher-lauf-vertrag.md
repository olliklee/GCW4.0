# ADR-0044: Einheitlicher Lauf-Vertrag (ein `run` für jedes Tool)

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: C   Datum: 2026-12-07   [R6-S3]
Betrifft: Q1, Q2, U3, P2, P4, T5
Ersetzt: ADR-0024 (vollständig), ADR-0034 (vollständig; die Server-Job-Endpunkte bleiben als Abbildung, siehe 6), ADR-0042 Abschnitt 2 (Tool-Art `JobTool`).
Belege: [`spikes/s12-run-contract/README.md`](../spikes/s12-run-contract/README.md) (9 Tests, VM und Edge), Review R6 Punkte 2, 3, 10, 17.

## Entscheidung

1. **Ein Vertrag für jedes Tool.** `run(model, RunContext ctx)` liefert `FutureOr<Result<ToolOutput>>` **oder** optional `Stream<RunEvent>`.
   Der Controller unterscheidet synchronen Wert, `Future` und `Stream` zur Laufzeit. „Lang laufend“ ist **keine Tool-Art** und **keine Eigenschaft,
   die der Autor deklariert**: `JobTool`, `ToolDefinition.longRunning`, `runJob`, `JobEvent`, `JobController` entfallen.
2. **Ein zentraler `RunController` je Tab-Sitzung** (Kern, flutterfrei) führt jeden Lauf aus. Er zeigt Fortschritt und Abbrechen **erst nach 500 ms**;
   ein schneller Lauf hat keinen sichtbaren Zwischenzustand. Fortschritt ist bestimmt `(done, total)` oder unbestimmt (`total == null`; Material 3:
   `LinearProgressIndicator` ohne `value`). Abbrechen braucht keine Fortschrittsschritte.
3. **Kooperativer Abbruch** über `await ctx.checkpoint()`: yieldet zeitbasiert (alle ca. 8 ms Arbeit, auch im Web) und wirft nach `cancel()` `RunCancelled`.
4. **Der Lauf gehört dem Tab (der Sitzung), nicht dem Widget.** Ein Tab-Wechsel bricht **nie** ab; das Ergebnis steht beim erneuten Anzeigen da.
   **Tab schließen** bricht ab. (Review-Punkt 17: Es gibt keinen technischen Grund, beim Wechsel abzubrechen; der frühere Handbuch-Satz „Tab-Wechsel bricht den Job ab“ ist zurückgezogen, NAV-011/JOB-015 ENTFALLEN.)
5. **`runMode: auto | manual`** in der Definition (Standard `auto`). `auto`: live mit 250 ms Debounce, neue Eingabe bricht den laufenden Lauf ab, kein Button (ROT-13).
   `manual`: Button von Anfang an, Ergebnis wird bei Eingabeänderung als **veraltet** (`stale`) markiert (bekannte langsame Tools). **Sicherheitsnetz** unter `auto`:
   zwei Läufe in Folge ≥ 500 ms oder ein Lauf ≥ 2 s schalten **diese Sitzung** automatisch auf `manual` (reine Funktion `shouldSwitchToManual`).
   Schwellen sind **Startwerte, nicht kalibriert (ANNAHME A-27)**. Wird ein Algorithmus langsamer oder schneller, ändert sich weder Signatur noch Definition;
   `manual` ist ein Hinweis, keine Tool-Art.
6. **Server:** dieselbe Funktion. `POST /tools/<id>` antwortet bei Ende innerhalb der Wartezeit synchron `200`; überschreitet der Lauf sie, wird er zum Job
   (`202` + `id` + `statusUrl`, `GET /jobs/<id>`, `DELETE /jobs/<id>`, wie ADR-0034), ohne dass der Autor etwas tut (Standard 500 ms, **ANNAHME A-28**).

## Ehrliche Grenzen (S-12, gemessen, Windows, Dart 3.14)

| Befund | Wert | Folge |
|---|---|---|
| Synchroner Code ist nirgends unterbrechbar | Timer-Versatz 2048 ms (VM, 2-s-Block), 1001 ms (Edge, 1-s-Block) | Fortschritt und Abbrechen erscheinen bei Sync-Blockade nicht; der Rahmen sagt das nicht zu |
| Web hat keine Isolates | `compute` läuft im Event-Loop | langsame Tools **müssen** `checkpoint()`/`progress()` in ihrem Körper rufen |
| `Isolate.run` | 0,28 ms leer, 1,84 ms mit 1 MB, **nicht abbrechbar** | harter Abbruch nur mit `Isolate.spawn` + `kill` (0,06 ms), nur VM: optionaler Adapter, nicht im Vertrag |
| Kooperativ, VM / Edge | Timer-Versatz 62 / 59 ms; Abbruch greift an `checkpoint()` | Latenz = Slice (8 ms) + Länge eines Rechenschritts |
| Schwellen 500 ms / 2 s / 250 ms | ein Rechner, kein Gerätemix | Startwerte (A-27) |

Nicht verifiziert: Android/iOS-Geräte, AOT-Release-Zeiten, M3-Alternativen zu `LinearProgressIndicator` (nur diese Seite gelesen), Flutter-Adapter (`ChangeNotifier`) nicht gebaut.

## Typen (Auszug, Namen wie in Spec RUN-…)

```dart
sealed class RunEvent { const RunEvent(); }
final class RunProgress extends RunEvent { final int done; final int? total; } // total null = unbestimmt
final class RunPartial  extends RunEvent { final ToolOutput output; }
final class RunDone     extends RunEvent { final ToolOutput output; }
final class RunError    extends RunEvent { final AppException error; }
// RunContext: assets, catalogs, isCancelled, progress(done,total), progressIndeterminate([done]), checkpoint()
// RunMode { auto, manual };  bool shouldSwitchToManual(List<Duration> lastDurations, {...});
```

Zustände des `RunController` und ihre Darstellung (`stale` führt die `ToolSession`, nicht der Controller):

| Zustand | Bedeutung | UI (zentrale `GcwRunArea`, inline) |
|---|---|---|
| `idle` | nichts gelaufen / abgebrochen | nichts; bei `manual` Button „Berechnen“ |
| `running` | läuft, < 500 ms (still) | nichts Neues; altes Ergebnis bleibt |
| `runningVisible` | läuft ≥ 500 ms | Fortschrittsleiste (bestimmt/unbestimmt) + „Abbrechen“; Teilergebnis, falls geliefert |
| `done` | Ergebnis da | `ToolOutput` (ADR-0046) |
| `error` | `RunError` | Fehler nach ERR-Regeln (UI entscheidet) |
| `cancelled` | Nutzer oder neuer Start | wie `idle`; Eingaben bleiben; **kein** Fehler (ERR-018) |
| `stale` | `manual`, Eingabe geändert | altes Ergebnis abgedimmt mit Hinweis „veraltet“ + Button |

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A. `JobTool` + `run` (ADR-0034) | Q2, U3, P2 | Autor wählt Art, Wechsel ändert Signatur | keine | 23 Jobs | Web chunked |
| B. **ein Vertrag, Rahmen entscheidet** | Q1, Q2, U3, P2, P4 | eine Form, Rahmen zentral | keine | 23 Jobs auf `checkpoint()` | Web nur kooperativ |
| C. alles asynchron + Isolate je Lauf | U3, P2 | Isolate-Zwang | keine | hoch | **Web unmöglich** |

## Begründung

B nimmt dem Autor die Entscheidung „lang oder kurz“ ab und hält sie zentral. C scheitert im Web (keine Isolates) und löst Sync-Blockade nicht
(S-12). A zwingt zu einem Wechsel der Signatur, wenn ein Algorithmus langsamer wird.

## Konsequenzen und Risiken

- Sync-Tools, die Sekunden blockieren, bleiben unterbrechbar nur durch ihr Ende; sie MÜSSEN auf `async` + `checkpoint()` umgestellt werden (Spec RUN-009).
- `CalcTool` (`run`) und `CodecTool` (`encode`/`decode`) bleiben **nur** als Unterscheidung Rechnen vs. Encode/Decode (T5, `mode` im Kern); beide erhalten dieselbe `ctx`
  und denselben Rückgabevertrag. `JobTool` entfällt ersatzlos.
- Prototyp (Schritt 4): `JobTool`, `JobEvent`/`JobProgress/Partial/Done/Failed`, `resultEvents`, `ToolDefinition.longRunning`, `JobController`, `GcwJobArea`, `RunContext.pause` werden
  durch `RunEvent`, `RunController`, `ToolSession`, `GcwRunArea`, `runMode`, `checkpoint()` ersetzt; `ToolEntry.runValues` liefert `Stream<RunEvent>`.
- Zeitlimit (JOB-021) bleibt als `RUN-019` (Rechengrenze, Q-27), wirkt nur an `checkpoint()`.
- Risiko: Auto→Manuell-Umschaltung irritiert, wenn der erste Lauf kalt (JIT) langsam war: S-12 schaltet bei einem Lauf < 2 s nicht um.

## Umkehrbarkeit / Überprüfen, wenn

Mittel. Überprüfen nach Kalibrierung der Schwellen (Nutzertest, Gerätemix) oder wenn ein Tool nur mit hartem Abbruch brauchbar ist (dann Isolate-Adapter, VM).

## Annahmen (→ [`offene-fragen.md`](../offene-fragen.md))

A-27 Schwellen (500 ms/2 s/250 ms) und „nur beendete Läufe zählen“; A-28 Server-Wartezeit 500 ms (`GCW_RUN_SYNC_MS`); A-29 enger typisierter Rückgabetyp `Result<ToolOutput>` statt `Object` im Tool (der Controller bleibt bei `FutureOr<Object>`).
