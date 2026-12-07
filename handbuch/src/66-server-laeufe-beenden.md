# 66 · Wie der Server Läufe beendet
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Review R6, Schritt 6b-C) · Datum: 2026-12-10 · Betrifft: P2, Q1, U3
Verbindlich: [`spec/19-lauf.md`](../../spec/19-lauf.md) (RUN-009, RUN-019, RUN-028–030, RUN-034–037), [`spec/09-build-server.md`](../../spec/09-build-server.md) (BUILD-013, BUILD-031), [`spec/18-architekturqualitaet.md`](../../spec/18-architekturqualitaet.md) (ARCH-017, ARCH-019), [ADR-0053](../../adr/ADR-0053-server-isolate.md), [ADR-0044](../../adr/ADR-0044-einheitlicher-lauf-vertrag.md), [Spike S-12](../../spikes/s12-run-contract/README.md)

> **Änderung (Review R6):** Neues Kapitel. Bisher wirkte das Zeitlimit eines Laufs nur am Zustand des Jobs. Ein Tool, das nie anhält, rechnete im Server weiter und hielt alle anderen Anfragen auf. Jetzt rechnet jeder Lauf im Server in einem eigenen **Isolate**, den der Server hart beenden kann.

**Worum es geht und was du danach kannst.** Du weißt danach,
- warum ein einziger langer Rechenschritt einen ganzen Server anhalten kann (der Event-Loop),
- was ein Isolate ist und warum es ein guter Schalter zum Ausschalten ist,
- wie Zeitlimit und Abbruch (`DELETE /jobs/<id>`) damit zusammenarbeiten,
- warum die App im Web **nicht** dasselbe kann und was Tool-Autoren deshalb weiter tun müssen,
- wie du es konfigurierst, testest und was häufig schiefgeht.

Pfade stehen relativ zu `refactoring/arc/prototype/packages/`. Das Kapitel setzt [45 · Läufe und Jobs](45-jobs.md) und [65 · Server](65-server.md) nicht voraus, ergänzt sie aber.

## 1. Das Problem: ein Thread, ein Event-Loop
Dart führt Code in einem **Isolate** aus. Ein Isolate hat genau einen Thread und einen **Event-Loop**. Der Event-Loop ist eine Warteschlange: Eine HTTP-Anfrage, ein Timer, eine Antwort aus einer Datei, alles landet dort als „Ereignis“ und wird **nacheinander** abgearbeitet. Solange ein Ereignis läuft, wartet jedes andere.

Das ist bei `await` unproblematisch, denn `await` gibt den Loop frei. Eine Schleife ohne `await` gibt ihn **nicht** frei:

```dart
// Ein Tool, das nie anhält (nur Beispiel, so etwas gehört nicht ins Produkt)
Result<ToolOutput> run(Object? model, RunContext ctx) {
  while (true) {} // kein await, kein ctx.checkpoint()
}
```

Solange diese Schleife läuft, kann der Server **nichts** anderes tun: keine Anfrage annehmen, keinen Timer auslösen, kein `DELETE` verarbeiten. Auch das Zeitlimit ist ein Timer, er kommt nie dran. Das haben wir in [Spike S-12](../../spikes/s12-run-contract/README.md) gemessen: Ein Block von 2 s verschob einen Timer um 2048 ms.

Für ein Tool, das `await ctx.checkpoint()` aufruft ([RUN-007](../../spec/19-lauf.md)), gilt das nicht: `checkpoint()` gibt dem Loop alle paar Millisekunden Luft, und ein Abbruch kommt an. Aber nicht jedes Tool tut das, und ein Tool, das heute schnell ist, kann mit einer unerwarteten Eingabe plötzlich minutenlang rechnen. Darum reicht „Tool-Autoren müssen daran denken“ auf einem Server nicht aus.

```mermaid
%% caption: Ohne Isolate blockiert eine Endlosschleife den einzigen Event-Loop. Alle anderen Ereignisse warten.
flowchart LR
  A["Anfrage A: Tool mit Endlosschleife"] --> L["Event-Loop des Server-Isolate"]
  B["Anfrage B: GET /health"] -.wartet.-> L
  T["Timer: Zeitlimit"] -.wartet.-> L
  D["DELETE /jobs/id"] -.wartet.-> L
  L --> X["Schleife läuft: nichts anderes kommt dran"]
```
*Eine Aussage: Im selben Isolate kann niemand die Schleife von außen stoppen.*

## 2. Was ein Isolate ist
Ein **Isolate** ist wie ein kleines, abgeschirmtes Programm im Programm: eigener Speicher (Heap), eigener Thread, eigener Event-Loop. Isolates teilen **keinen** Speicher. Sie sprechen über **Nachrichten** (`SendPort`/`ReceivePort`): Eine Nachricht wird kopiert (oder bei `Isolate.exit` übergeben).

Zwei Folgen sind für uns wichtig:
- **Von außen beendbar:** Ein anderer Isolate kann `isolate.kill(priority: Isolate.immediate)` aufrufen. Der Isolate hört auf, auch mitten in einer Schleife. Der Server selbst bleibt unberührt, weil er ein **anderer** Isolate mit eigenem Event-Loop ist.
- **Nur sendbare Daten:** Über die Grenze gehen Zahlen, Texte, Listen, Maps, Records, `Uint8List` und Instanzen von Klassen, deren Felder wieder sendbar sind. **Nicht** sendbar sind Closures, die nicht sendbar sind, und Objekte mit Betriebssystem-Handles (Sockets, Dateien).

Kosten: Spike S-12 maß `Isolate.run` leer mit ≈ 0,28 ms. Die Messung dieses Schritts (`isolate_test.dart`, „Startkosten“, Windows, Dart 3.14, ROT-13) liegt bei ≈ 0,4–0,6 ms je Lauf inklusive Start, Nachrichten und Ende. Verglichen mit 500 ms Wartezeit ([RUN-028](../../spec/19-lauf.md)) fällt das nicht ins Gewicht. Auf anderen Systemen ist es nicht gemessen ([A-50](../../offene-fragen.md)).

## 3. Wie der Server es umsetzt
Der Server hat **eine** Regel ([RUN-034](../../spec/19-lauf.md)): Jeder Lauf bekommt seinen eigenen Isolate. Kein Tool muss etwas davon wissen; sein Code und sein `RunContext` bleiben, wie sie sind. Drei Dateien sind beteiligt:

| Datei | Aufgabe |
|---|---|
| [`gcw_server/lib/src/isolate_run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/isolate_run.dart) | startet den Isolate; dort läuft `ToolEntry.runValues`; Ereignisse zurückschicken |
| [`gcw_server/lib/src/jobs.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/jobs.dart) | `JobRegistry`: Job, Zeitlimit, Abbruch, `kill` |
| [`gcw_server/lib/src/config.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/src/config.dart) | `useIsolate` aus `GCW_ISOLATE` |

Der Ablauf eines normalen Laufs:

1. `POST /tools/<id>` → `JobRegistry.start` legt einen `Job` an und startet den Isolate. Mitgeschickt werden nur **sendbare** Dinge: Tool-ID, Eingabewerte, Asset-Ordner und eine Top-Level-Funktion, die den Tool-Katalog baut ([RUN-036](../../spec/19-lauf.md)). Das `ToolEntry` selbst reist nicht, der Isolate baut es aus dem Katalog nach.
2. Im Isolate: Eingaben prüfen, `run` ausführen. Fortschritt und Teilergebnisse (`ctx.progress`, `ctx.partial`) gehen als `RunProgress`/`RunPartial` zurück.
3. Am Ende schickt der Isolate **genau ein** `RunDone` oder `RunError` und beendet sich im selben Schritt (`Isolate.exit`). `RunError.cause` und `stack` werden nicht gesendet; sie dürften nie ins JSON ([ERR-013](../../spec/06-fehler.md)).
4. Der Server übernimmt die Ereignisse wie bisher: `GET /jobs/<id>` zeigt Fortschritt, `partial` und am Ende `output` oder den Fehler ([RUN-029/033](../../spec/19-lauf.md)).

```mermaid
%% caption: Ein Lauf im Isolate. Nur der Server spricht HTTP, nur der Tool-Isolate rechnet.
sequenceDiagram
  participant C as Client
  participant S as Server-Isolate
  participant W as Tool-Isolate
  C->>S: POST /tools/slow_counter
  S->>W: spawn (Tool-ID, Werte)
  W-->>S: RunProgress, RunPartial
  W-->>S: RunDone (Isolate.exit)
  S-->>C: 200 Ergebnis (oder 202 mit Job-ID)
  C->>S: GET /jobs/id
  S-->>C: Zustand, partial, output
```
*Eine Aussage: Der Server verteilt Anfragen, der Tool-Isolate rechnet; beide reden nur über Nachrichten.*

## 4. Zeitlimit und Abbruch beenden den Isolate
Jetzt kann der Server tun, was vorher nicht ging. Zwei Auslöser führen zum selben Ende ([RUN-035](../../spec/19-lauf.md)):

- **Zeitlimit** ([RUN-019](../../spec/19-lauf.md)): Standard 30 s (`ToolDefinition.timeLimit`), nie mehr als `jobTimeout`. Der Timer läuft im Server-Isolate und kommt dran, weil dort nichts blockiert. Der Job wird `failed` mit `limit: time`; HTTP-Antwort `504`.
- **Abbruch** (`DELETE /jobs/<id>`): Der Job wird `cancelled`; Antwort `200`, ein zweites `DELETE` ergibt `409`.

In beiden Fällen ruft die `JobRegistry` am Ende `kill(priority: Isolate.immediate)` auf. Der Zustand und die Statuscodes sind **dieselben wie vorher**; neu ist nur, dass die Berechnung wirklich aufhört. Ob der Isolate weg ist, meldet der `onExit`-Port; die Registry setzt dann `job.exited` ([RUN-035](../../spec/19-lauf.md)).

```mermaid
%% caption: Beide Wege (Limit und DELETE) enden im selben kill. Der Zustand wird zuerst gesetzt.
stateDiagram-v2
  [*] --> running: POST
  running --> done: RunDone
  running --> failed: Zeitlimit oder Fehler
  running --> cancelled: DELETE
  failed --> exited: kill, onExit
  cancelled --> exited: kill, onExit
  done --> exited: Isolate.exit
  exited --> [*]
```
*Eine Aussage: Egal wie ein Job endet, der Isolate endet mit.*

## 5. Beispielablauf: ein Tool, das nie anhält
Der Test [`isolate_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/test/isolate_test.dart) enthält `test_hang`, ein Tool mit `while (true)` und `timeLimit` von 1 s. Es steht nur in der Testliste (`hangCatalog`), nie im Produktkatalog.

1. Der Test schickt `POST /tools/test_hang`. Der Server startet einen Isolate; dieser dreht sich in der Schleife.
2. **Währenddessen** ruft der Test `GET /health` und `POST /tools/rotation_rot13` auf. Beide antworten sofort (der Test fordert < 900 ms für beide zusammen). Mit dem alten Verhalten hätten sie bis zum Ende der Schleife gewartet, also ewig.
3. Nach 1 s feuert der Timer: Job `failed`, Antwort `504` mit `code: error_limit`, `limit: time`. `kill` beendet den Isolate.
4. Ein zweiter Test startet `test_hang`, wartet bis zur Antwort `202`, ruft `DELETE /jobs/<id>` (`200`, `cancelled`) und dann `GET /health` (`200`). Ein dritter prüft über `job.exited`, dass der Isolate nach Limit **und** nach Abbruch tatsächlich weg ist.

## 6. Web ist anders (bleibt kooperativ)
Dasselbe gilt **nicht** für die App im Browser. Der Kern ist flutterfrei und läuft auf VM, Web und Server gleich ([RUN-011](../../spec/19-lauf.md)). Im Web gibt es keine Isolates, auf die wir uns verlassen könnten (S-12), und `gcw_core` darf `dart:isolate` ohnehin nicht importieren ([ARCH-017](../../spec/18-architekturqualitaet.md)). Dort bleibt der Abbruch **kooperativ** ([RUN-009](../../spec/19-lauf.md), [RUN-037](../../spec/19-lauf.md)):

| | Server (Standard) | Server mit `GCW_ISOLATE=0` | App, Web |
|---|---|---|---|
| Läuft in | eigenem Isolate | Server-Isolate | UI-Thread |
| Zeitlimit beendet synchrones Tool | **ja** (`kill`) | nein, nur Zustand | nein, nur Zustand |
| Abbruch beendet synchrones Tool | **ja** | nein | nein |
| `checkpoint()` nötig für Tools ≥ 500 ms | empfohlen (Fortschritt, schneller Abbruch) | **ja** | **ja** |

Für Tool-Autoren ändert sich deshalb **nichts**: Wer ein Tool schreibt, das länger als etwa 500 ms rechnen kann, baut weiter `await ctx.checkpoint()` und `ctx.progress(...)` ein. Der Isolate im Server ist ein Sicherheitsnetz für den Server, kein Freibrief.

## 7. Konfiguration
| Einstellung | Wie | Standard |
|---|---|---|
| Läufe im Isolate | `GCW_ISOLATE` (`0`, `false`, `off` = aus; Groß-/Kleinschreibung egal), `ServerConfig.useIsolate`, [BUILD-031](../../spec/09-build-server.md) | an |
| Wartezeit bis `200`/`202` | `GCW_RUN_SYNC_MS` ([RUN-028](../../spec/19-lauf.md)); ersetzt das frühere `GCW_TIMEOUT_MS` | 500 ms |
| Zeitlimit eines Laufs | `ToolDefinition.timeLimit` ([RUN-019](../../spec/19-lauf.md)), begrenzt durch `GCW_JOB_TIMEOUT_MS` | 30 s |
| gleichzeitige beförderte Jobs | `GCW_JOB_MAX` | 2 |

Ausprobieren in PowerShell (im Ordner `refactoring/arc/prototype`):

```powershell
# Standard: mit Isolate
dart run packages/gcw_server/bin/server.dart
# Ohne Isolate (z. B. zur Fehlersuche mit dem Debugger)
$env:GCW_ISOLATE='0'; dart run packages/gcw_server/bin/server.dart
```

`GCW_ISOLATE=0` ist ein Notausgang des Betreibers, keine Tool-Eigenschaft. Es gibt bewusst **keinen** Schalter je Tool: Ein Tool, das unerwartet langsam wird, wäre genau das, das niemand markiert hat ([ADR-0053](../../adr/ADR-0053-server-isolate.md), Option B verworfen).

## 8. Wie du es testest
- **Tool-Autor:** nichts Besonderes. Alle bestehenden Tools laufen im Isolate durch `api_test.dart` und `files_api_test.dart`. Wenn ein neuer Eingabe- oder Ausgabetyp **nicht sendbar** ist (zum Beispiel eine Closure im Ergebnis), scheitert dort der Lauf mit `error_internal`.
- **Server-Entwickler:** `dart test packages/gcw_server` (Ordner `refactoring/arc/prototype`). Neue Tests mit Endlos-Tools legen das Tool in eine Testliste (`List<ToolEntry> myCatalog()`, **Top-Level**) und übergeben sie mit `GcwApi(config, catalog: myCatalog)`.
- **Architektur:** `dart test packages/gcw_core/test/architecture_rules_test.dart` stellt sicher, dass `dart:isolate` nur im Server steht ([ARCH-019](../../spec/18-architekturqualitaet.md)).

## 9. Häufige Fehler
| Fehler | Folge | Richtig |
|---|---|---|
| Testliste als Closure, die nicht sendbare Werte einfängt (z. B. ein `HttpServer` oder eine lokale Variable mit Handle) | Fehler beim Start des Isolate, Lauf endet mit `error_internal` (nicht gemessen; die Regel „Top-Level“ vermeidet es sicher) | Top-Level-Funktion (`List<ToolEntry> myCatalog() => ...`) |
| Ergebnis enthält eine Funktion oder ein Handle | nicht sendbar, `error_internal` | nur Daten ausgeben (Text, Zahl, Tabelle, Bytes) |
| Annahme „der Isolate hält den Server vor Überlast“ | viele gleichzeitige Läufe belasten CPU und Speicher | Reverse-Proxy mit Rate-Limit, Server nicht öffentlich betreiben (BUILD-014, [A-51](../../offene-fragen.md)) |
| Tool ohne `checkpoint()` mit der Begründung „der Server beendet es ja“ | im Web (App) lässt es die Seite einfrieren | Tools ≥ 500 ms blockierend bleiben `async` mit `checkpoint()` ([RUN-009](../../spec/19-lauf.md)) |
| `GCW_ISOLATE=0` im Betrieb | ein Tool ohne `checkpoint()` blockiert den Server wieder | nur zur Fehlersuche, nicht dauerhaft |
| Tool schreibt selbst Dateien oder öffnet Sockets | `kill` bricht mittendrin ab, nichts wird aufgeräumt | Tools sind reine Funktionen ([ARC-002](../../spec/01-architektur.md)) |

## 10. Grenzen und offene Punkte
- Gemessen nur auf Windows/VM ([A-50](../../offene-fragen.md)).
- Die Zahl gleichzeitiger Isolates ist für Läufe unter 500 ms nicht begrenzt ([A-51](../../offene-fragen.md)).
- Alle heutigen Typen sind sendbar; ein künftiger Typ muss es auch bleiben ([A-52](../../offene-fragen.md)).
- Im Prototyp läuft jeder Lauf in einem **neuen** Isolate. Ein Pool käme erst bei messbarem Problem.

## 11. Regeln auf einen Blick
| Regel | Inhalt |
|---|---|
| [RUN-034](../../spec/19-lauf.md) | jeder Server-Lauf in eigenem Isolate, genau eine Regel |
| [RUN-035](../../spec/19-lauf.md) | Zeitlimit und `DELETE` beenden den Isolate hart, auch synchrone Tools |
| [RUN-036](../../spec/19-lauf.md) | nur sendbare Daten über die Grenze; Tool-Liste per Top-Level-Funktion |
| [RUN-037](../../spec/19-lauf.md) | Kern ohne Isolates; Web und `GCW_ISOLATE` aus bleiben kooperativ |
| [BUILD-031](../../spec/09-build-server.md) | `GCW_ISOLATE`, Standard an |
| [ARCH-019](../../spec/18-architekturqualitaet.md) | `dart:isolate` nur im Server |
