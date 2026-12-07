# 45 · Lauf-Vertrag: ein `run` für jedes Tool
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Review R6, Schritt 7b-1) · Datum: 2026-12-11 · Betrifft: U3, P2, P4, Q1, Q2, T5
Verbindlich: [`spec/19-lauf.md`](../../spec/19-lauf.md) (RUN-001 bis RUN-037), [`spec/20-ausgabe-body.md`](../../spec/20-ausgabe-body.md) (OUT-001 ff.), [`spec/08-tests.md`](../../spec/08-tests.md) (TEST-031 bis TEST-036), [ADR-0044](../../adr/ADR-0044-einheitlicher-lauf-vertrag.md), [ADR-0053](../../adr/ADR-0053-server-isolate.md), [Spike S-12](../../spikes/s12-run-contract/README.md)
> **Änderung (Review R6):** Dieses Kapitel ist grundlegend neu gefasst. Der Dateiname `45-jobs.md` bleibt, damit alte Links gültig bleiben. Es gibt **keine** Tool-Art „Job“ mehr (`JobTool`, `longRunning`, `runJob`, `JobEvent`, `JobController` und `GcwJobArea` sind entfallen). Jedes Tool hat denselben Lauf-Vertrag; ob ein Lauf „lang“ ist, merkt der Rahmen zur Laufzeit.

**Worum es geht und was du danach kannst.** Du weißt danach,
- warum es keine eigene Tool-Art für langsame Tools mehr gibt und was stattdessen gilt,
- was du als Tool-Autor tust, wenn dein Tool langsam sein kann (`async`, `ctx.checkpoint()`, `ctx.progress`, `ctx.partial`),
- welche Ereignisse (`RunEvent`) ein Lauf melden kann und wie `RunController` und `ToolSession` daraus Zustand machen,
- wann die App live rechnet (`auto`), wann sie einen Knopf zeigt (`manual`) und warum sie nie zurück auf live schaltet,
- wie Tab-Wechsel, Tab-Schließen und das 30-Sekunden-Limit zusammenspielen,
- warum Web und App-VM anders abbrechen als der Server,
- wie der Server mit `200` und `202` antwortet und wie du Läufe testest.

Pfade stehen relativ zu `refactoring/arc/prototype/packages/`. Wer Dateien und Teilergebnisse als Bild oder Bytes ausgeben will, liest zusätzlich [Kapitel 26](26-dateien-bilder-teilergebnisse.md); wer wissen will, wie der Server einen hängenden Lauf hart beendet, liest [Kapitel 66](66-server-laeufe-beenden.md).

## 1. Motivation: warum es kein `JobTool` mehr gibt
Die erste Fassung des Prototyps kannte drei Tool-Arten: `CalcTool`, `CodecTool` und `JobTool`. Ein `JobTool` lieferte einen `Stream<JobEvent>`, hatte `longRunning: true` und bekam eine eigene Oberfläche. Das hatte drei Nachteile:

| Problem | Folge |
|---|---|
| **Die Art ist eine Vorhersage.** Der Autor muss beim Schreiben wissen, ob sein Tool „lang“ ist. | Ein Tool, das mit einer anderen Eingabe plötzlich langsam wird, hat die falsche Art. Wird ein Algorithmus schneller, muss die Art geändert werden. |
| **Zwei Wege durch den Rahmen.** Kurze und lange Tools liefen über verschiedene Pfade (`resultEvents` hier, `runJob` dort). | Mehr Code im Rahmen, mehr Tests, mehr Stellen, an denen sie auseinanderlaufen. |
| **Der Lauf gehörte dem Widget.** Wer die Seite verließ, verlor den Lauf. | Tab-Wechsel und Tabs ([Kapitel 35](35-navigation.md)) passten nicht dazu. |

Die Entscheidung ([ADR-0044](../../adr/ADR-0044-einheitlicher-lauf-vertrag.md), [RUN-001](../../spec/19-lauf.md), [RUN-002](../../spec/19-lauf.md)): **Es gibt einen Vertrag für alle.** Ein Tool rechnet mit `run(model, ctx)` (`CalcTool`) bzw. `encode`/`decode` (`CodecTool`). Ob das schnell oder langsam ist, entscheidet nicht die Art, sondern die **Zeit**, die der Rahmen misst.

```mermaid
%% caption: Vorher und nachher. Früher bestimmte der Autor mit der Tool-Art den Weg, jetzt gibt es einen Weg und der Rahmen misst.
flowchart LR
  subgraph vorher["Vorher (entfallen)"]
    A1["CalcTool"] --> P1["resultEvents"]
    A2["JobTool"] --> P2["runJob"]
    P1 --> C1["JobController im Widget"]
    P2 --> C1
  end
  subgraph nachher["Jetzt"]
    B1["CalcTool / CodecTool"] --> R1["run(model, ctx)"]
    R1 --> RC["RunController je Tab"]
    RC --> S["ToolSession: auto oder manual"]
  end
```
*Eine Aussage: Zwei Wege wurden zu einem; die Entscheidung „schnell oder langsam“ fällt zur Laufzeit.*

## 2. Die Tool-Autor-Sicht
### 2.1 Ein schnelles Tool ändert sich nicht
Ein Tool wie ROT-13 gibt sein Ergebnis direkt zurück. Es schreibt nichts von `ctx` und braucht nichts zu wissen. Der Rückgabetyp ist `FutureOr<Result<ToolOutput>>`: Das ist „entweder ein Wert oder ein `Future` mit dem Wert“. Ein Tool darf also synchron antworten und später `async` werden, ohne dass sich die Signatur ändert.

### 2.2 Ein langsames Tool: vier Zeilen mehr
Der Beispiel-Zähler ([`tools/jobs/slow_counter/run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/jobs/slow_counter/run.dart)) ist ein ganz normales `CalcTool`:

```dart
final class SlowCounterTool extends CalcTool<SlowCounterModel> {
  const SlowCounterTool();
  @override
  Future<Result<ToolOutput>> run(SlowCounterModel model, RunContext ctx) async {
    final total = model.limit;
    for (var i = 0; i < total; i++) {
      if (i % 1000 == 0) {
        ctx.progress(i, total);              // Fortschritt melden
        ctx.partial(NumberOutput(i));        // Teilergebnis (optional)
        await ctx.checkpoint();              // Luft holen, Abbruch prüfen
      }
      // ... Rechenarbeit ...
    }
    return Ok(NumberOutput(total));
  }
}
```

| Aufruf | Wirkung | Regel |
|---|---|---|
| `async` | Das Tool darf warten, ohne den Thread zu blockieren. | [RUN-008](../../spec/19-lauf.md) |
| `await ctx.checkpoint()` | Gibt dem Event-Loop alle ca. 8 ms Arbeit Luft (im Browser zeichnet dann die Seite) und wirft `RunCancelled`, wenn abgebrochen wurde. **Abbrechen kostet das Tool keinen weiteren Code.** | [RUN-007](../../spec/19-lauf.md) |
| `ctx.progress(done, total)` | Bestimmter Fortschritt. | [RUN-004](../../spec/19-lauf.md) |
| `ctx.progressIndeterminate([done])` | Unbestimmt („läuft“, `total == null`). | [RUN-004](../../spec/19-lauf.md) |
| `ctx.partial(output)` | Teilergebnis. Nur das **letzte** zählt; nach Ende, Abbruch oder Fehler verwirft die Oberfläche es. | [RUN-031](../../spec/19-lauf.md), [RUN-032](../../spec/19-lauf.md) |

Die Definition kennt dafür **kein** Langlauf-Feld. Es gibt nur zwei optionale Hinweise:

```dart
const slowCounterDefinition = ToolDefinition(
  id: 'slow_counter',
  runMode: RunMode.manual,          // „bekannt langsam“: gleich einen Knopf zeigen
  timeLimit: Duration(minutes: 2),  // optional; Standard sind 30 s (RUN-019)
  // ...
);
```

> **Wichtig.** `checkpoint()` ist ein **kooperativer** Haltepunkt. Code, der ohne `await` lange rechnet, kann **nirgends** unterbrochen werden ([RUN-009](../../spec/19-lauf.md), gemessen in Spike S-12: ein 2-s-Block verschob einen Timer um 2048 ms). Rechnet dein Tool möglicherweise länger als etwa 100 ms, dann `async` und `checkpoint()` in der äußeren Schleife.

### 2.3 Strom statt Rückgabewert (Hinweis)
Die Spezifikation erlaubt auch `Stream<RunEvent>` als Rückgabe (ein `Stream` ist eine Folge von Ereignissen über die Zeit, hier: Fortschritt, Teilergebnisse, Ende). Der Prototyp nutzt das **nicht**: `Tool.run` liefert dort nur `FutureOr<Result<ToolOutput>>`, Fortschritt und Teilergebnis gehen über `ctx` (ANNAHME [A-29](../../offene-fragen.md)). Der `RunController` kann beides ausführen, weil das die Spezifikation ([RUN-005](../../spec/19-lauf.md)) verlangt; wer einen Strom liefert, muss genau mit einem `RunDone` oder `RunError` enden.

## 3. `RunEvent`: was ein Lauf melden kann
`RunEvent` ist eine `sealed class` (feste Variantenliste, der Compiler prüft jeden `switch` auf Vollständigkeit; [RUN-003](../../spec/19-lauf.md)). Datei: [`gcw_core/lib/src/run_contract.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/run_contract.dart).

| Variante | Felder | Bedeutung |
|---|---|---|
| `RunProgress` | `done` (int), `total` (int?) | Fortschritt; `total == null` heißt unbestimmt. Kein Prozentwert, die UI rechnet `done / total`. |
| `RunPartial` | `output` | Teilergebnis, das schon vor dem Ende angezeigt werden darf. |
| `RunDone` | `output` | Normales Ende mit Ergebnis. |
| `RunError` | `error` (`AppException`), `cause`, `stack` | Ende mit Fehler. `cause`/`stack` sind nur bei unerwarteten Fehlern gesetzt und gehen nie ins JSON. |

**Abbruch ist keine Variante.** Wer abbricht, bekommt den Zustand `cancelled`; `RunCancelled` ist nur die Ausnahme, mit der `checkpoint()` das Tool beendet, und der Rahmen macht daraus nie einen Fehler ([RUN-015](../../spec/19-lauf.md), [ERR-018](../../spec/06-fehler.md)).

Das sind die Zustände des `RunController` (`RunPhase`):

```mermaid
%% caption: Zustände eines Laufs im RunController. stale gehört nicht dazu, das führt die ToolSession.
stateDiagram-v2
  [*] --> idle
  idle --> running: start
  running --> done: RunDone vor 500 ms (kein Zwischenzustand)
  running --> runningVisible: 500 ms vergangen
  runningVisible --> done: RunDone
  running --> error: RunError oder 30-s-Limit
  runningVisible --> error: RunError oder 30-s-Limit
  running --> cancelled: cancel
  runningVisible --> cancelled: cancel
  done --> running: neuer Start
  error --> running: neuer Start
  cancelled --> running: neuer Start
  done --> idle: reset
```
*Eine Aussage: Ein Lauf ist erst nach 500 ms sichtbar; vorher gibt es für die Oberfläche keinen Zwischenzustand ([RUN-013](../../spec/19-lauf.md)).*

## 4. `RunController`: ein Lauf je Tab
Der `RunController` führt **einen** Lauf aus, hält den Zustand als unveränderliches `RunState` (`phase`, `progress`, `partial`, `output`, `error`) und bietet `start`, `cancel`, `reset`, `dispose`, `state` und den Strom `states`.

| Regel | Verhalten | ID |
|---|---|---|
| Neuester Lauf gewinnt | Ein Start bricht den laufenden Lauf ab; nur der neueste schreibt Zustand und Ergebnis. Verspätete Ereignisse des alten Laufs werden verworfen. | [RUN-014](../../spec/19-lauf.md) |
| Gehört dem Tab | Der Controller liegt im Tab (genauer: im Rahmen `ToolFrame`), nicht im Widget. Das Widget hört nur zu. | [RUN-011](../../spec/19-lauf.md), [RUN-016](../../spec/19-lauf.md) |
| Später anhängen | Wer sich anhängt, liest zuerst `state` und hört dann `states`. | [RUN-016](../../spec/19-lauf.md) |
| Unerwarteter Fehler | Wird zu `RunError` mit `error_internal` und an `onInternalError` gemeldet (die App verbindet dort den `ErrorCenter`; im Prototyp noch **nicht** angeschlossen, [RUN-018](../../spec/19-lauf.md)). | [RUN-018](../../spec/19-lauf.md) |
| Laufzeiten | `durations` hält die letzten zehn Laufzeiten, die Grundlage für die Umschaltung `auto` → `manual`. | [RUN-023](../../spec/19-lauf.md) |

## 5. `ToolSession`: Betriebsart und Entprellung
Die `ToolSession` hängt an einem Tab, besitzt den `RunController`, die aktuellen Werte, die Betriebsart (`RunMode`) und das Flag `stale`.

| Betriebsart | Eingabe ändert sich | Knopf | ID |
|---|---|---|---|
| `auto` (Standard) | 250 ms warten (Entprellung), laufenden Lauf abbrechen, neu rechnen | keiner | [RUN-021](../../spec/19-lauf.md) |
| `manual` | Ergebnis wird `stale` („veraltet“), es wird **nicht** gerechnet | „Berechnen“ von Anfang an | [RUN-022](../../spec/19-lauf.md) |

Die Entprellung heißt: Wer „Hallo“ tippt, startet nicht fünf Läufe, sondern einen, 250 ms nach dem letzten Zeichen. Ein leeres Eingabefeld ruft `clear()` und bricht ab, damit nach dem Löschen kein Fehler wie „Feld fehlt“ erscheint.

### 5.1 Wann schaltet die Sitzung auf `manual`?
Unter `auto` entscheidet die reine Funktion `shouldSwitchToManual(lastDurations)` ([RUN-023](../../spec/19-lauf.md)):

| Schwelle | Startwert | Bedeutung |
|---|---|---|
| `slowRunThreshold` | 500 ms | ein Lauf gilt als langsam |
| `slowRunCount` | 2 | so viele langsame Läufe **in Folge** schalten um |
| `slowRunHardLimit` | 2 s | ein einzelner Lauf so lange schaltet **sofort** um |

Die Werte sind Startwerte, **nicht kalibriert** (ANNAHME [A-27](../../offene-fragen.md)). Ein einzelner Ausreißer unter 2 s (z. B. kalter JIT) schaltet nicht um.

```mermaid
%% caption: Entscheidung auto zu manual. Ein sichtbarer Lauf zählt schon vor dem Ende mit mindestens 500 ms.
flowchart TD
  A["Lauf endet oder wird sichtbar"] --> B{"letzter Lauf >= 2 s?"}
  B -- ja --> M["Sitzung wechselt auf manual, Hinweis wird gezeigt"]
  B -- nein --> C{"mindestens 2 Läufe und die letzten 2 je >= 500 ms?"}
  C -- ja --> M
  C -- nein --> K["bleibt auto"]
  M --> N["kein Zurückschalten auf live in dieser Sitzung"]
```
*Eine Aussage: Die Umschaltung trifft die Sitzung, nicht die Definition und nicht dauerhaft.*

**Kein Zurückschalten.** Ein Wechsel zurück auf live innerhalb der Sitzung ist **nicht** vorgesehen ([RUN-024](../../spec/19-lauf.md), Q-33 entschieden). Der Grund ist Verlässlichkeit: Ein Knopf, der mal da ist und mal nicht, verwirrt mehr, als er hilft. Wer ein Tool kennt, das immer langsam ist, setzt `runMode: manual` in der Definition und spart den Umweg.

## 6. Darstellung: `GcwRunArea`
Die App hat **eine** zentrale Fläche im Ergebnisbereich ([`gcw_app/lib/src/run_area.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/run_area.dart)), kein Dialog, kein eigener Balken im Tool ([RUN-025](../../spec/19-lauf.md)):

| Zustand | Anzeige |
|---|---|
| `idle` | nichts (bei `manual`: Knopf „Berechnen“) |
| `running` (< 500 ms) | nichts Neues, das alte Ergebnis bleibt (kein Flackern) |
| `runningVisible` | Fortschrittsleiste (`LinearProgressIndicator`, bei `total == null` unbestimmt), „Abbrechen“ und das letzte Teilergebnis |
| `done` | das Ergebnis |
| `error` | Fehlermeldung nach dem Fehlerkonzept ([Kapitel 40](40-fehler.md)) |
| `cancelled` | wie `idle`, Eingaben bleiben |
| `stale` (`manual`) | Hinweis „veraltet“ am Ergebnis |

Testschlüssel: `run`, `run.stale`, `run.switched`, `run.progress`, `cancel` ([RUN-026](../../spec/19-lauf.md), [RUN-027](../../spec/19-lauf.md)). Mehr zur Tool-Seite: [Kapitel 07](07-ui-tool-seite.md).

## 7. Tab-Besitz und das 30-Sekunden-Limit
| Ereignis | Wirkung auf den Lauf | ID |
|---|---|---|
| Tab-Wechsel | **Kein Abbruch.** Der Lauf rechnet weiter, das Ergebnis ist beim Zurückkommen da. | [RUN-016](../../spec/19-lauf.md) |
| Tab schließen | Lauf abbrechen, Sitzung entsorgen (`dispose`). | [RUN-017](../../spec/19-lauf.md) |
| Kind-Tool öffnen (Tool zu Tool) | Der Lauf des Eltern-Frames läuft weiter. | [RUN-017](../../spec/19-lauf.md), [Kapitel 35](35-navigation.md) |
| Neue Eingabe (`auto`) | Lauf abbrechen, neu starten. | [RUN-021](../../spec/19-lauf.md) |
| 30 s vergangen | Zustand sofort `error` mit `AppException.limit(kind: LimitKind.time)`; das Tool hält an der nächsten `checkpoint()`-Stelle. | [RUN-019](../../spec/19-lauf.md) |

> **Änderung (Review R6):** Die frühere Aussage „Tab-Wechsel bricht laufende Jobs ab“ ist **zurückgenommen**. Der Tab besitzt den Lauf.

Das Limit ist ein Zustand, kein Zwang: Rechnet das Tool ohne `checkpoint()`, läuft die CPU weiter, der Zustand sagt nur „Limit“ ([RUN-009](../../spec/19-lauf.md)). Die Definition kann es mit `timeLimit` anheben oder senken; der Server nimmt das kleinere von `entry.timeLimit` und `GCW_JOB_TIMEOUT_MS`.

## 8. Der Weg vom Tippen zum Ergebnis
```mermaid
%% caption: Sequenz Tippen bis Ergebnis unter auto. Der Controller gehört dem Tab, das Widget hört nur zu.
sequenceDiagram
  participant U as Nutzer
  participant W as ToolPage und GcwRunArea
  participant S as ToolSession
  participant C as RunController
  participant T as Tool.run
  U->>W: tippt
  W->>S: inputChanged(values)
  S->>C: cancel (laufender Lauf)
  S->>S: 250 ms warten
  S->>C: start(run)
  C->>T: run(model, ctx)
  T-->>C: ctx.progress und ctx.partial (optional)
  Note over C: nach 500 ms Zustand runningVisible
  T-->>C: RunDone(output)
  C-->>W: states: done
  W->>U: zeigt Ergebnis
```
*Eine Aussage: Zwischen Tippen und Ergebnis steht die Entprellung; die Oberfläche sieht nur Zustände.*

## 9. Web gegen VM gegen Server
| Umgebung | Wie wird abgebrochen? | Konsequenz für Tool-Autoren |
|---|---|---|
| **Web** | Nur kooperativ: Es gibt einen Thread, `Isolate` gibt es nicht. | `checkpoint()` ist Pflicht für alles, was lange rechnen kann; sonst friert die Seite ein. |
| **App (VM)** | Kooperativ. Ein Isolate-Adapter ist optional und nicht Teil des Vertrags ([RUN-010](../../spec/19-lauf.md)). | wie Web |
| **Server** | Jeder Lauf in einem **eigenen Isolate**; Zeitlimit und `DELETE` beenden ihn hart, auch ohne `checkpoint()` ([RUN-034](../../spec/19-lauf.md) bis [RUN-037](../../spec/19-lauf.md)). | Kein Zusatzcode; Details in [Kapitel 66](66-server-laeufe-beenden.md). |

Für alle gilt: `gcw_core` kennt kein `dart:isolate` ([ARCH-017](../../spec/18-architekturqualitaet.md)). Der Kern ist reines Dart und läuft auf VM, Web und Server gleich.

## 10. Server: `200` oder `202`
`POST /tools/<id>` antwortet, wenn der Lauf innerhalb von `GCW_RUN_SYNC_MS` (Standard 500 ms) endet, mit `200` und dem Ergebnis. Dauert er länger, läuft er als Job weiter und die Antwort ist `202` mit `id` und `statusUrl` ([RUN-028](../../spec/19-lauf.md)). Es gibt keinen eigenen Endpunkt `/tools/<id>/jobs` mehr.

| Aufruf | Antwort |
|---|---|
| `POST /tools/<id>` | `200` mit Ergebnis oder `202` mit `id` und `statusUrl` |
| `GET /jobs/<id>` | Zustand, `done`, `total`, `partial` (letztes Teilergebnis, getrennt von `output`), bei Ende `output` ([RUN-029](../../spec/19-lauf.md), [RUN-033](../../spec/19-lauf.md)) |
| `DELETE /jobs/<id>` | bricht einen laufenden Job ab (zweites `DELETE`: `409`) |

Der Tool-Autor tut dafür **nichts**; es ist derselbe `run` wie in der App. Details zu Konfiguration, Fehlerabbildung und OpenAPI stehen in [Kapitel 65](65-server.md).

## 11. Tests
| Was | Wie | ID |
|---|---|---|
| `RunController` (500 ms, Abbruch, neuester Lauf) | `fake_async`, keine echten Wartezeiten über 50 ms | [TEST-031](../../spec/08-tests.md) |
| Widget-Tests der Läufe | `FakeRunController` ([`test/support/fake_run_controller.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/support/fake_run_controller.dart)): Der Test sagt `emit(...)` oder `becomeVisible`, die Oberfläche zeigt den Zustand. Echte Isolates sind hier unzulässig. | [TEST-032](../../spec/08-tests.md) |
| `GcwRunArea` alle Zustände, Abbruch | Widget-Test; Goldens nur für `runningVisible` | [TEST-033](../../spec/08-tests.md) |
| Server `200`, `202`, `DELETE`, `409` | `api_test`, `isolate_test`, `jobs_timeout_test` | [TEST-034](../../spec/08-tests.md) |
| Kooperativer Abbruch im Web | `dart test -p chrome` | [TEST-036](../../spec/08-tests.md), im Prototyp **nicht gelaufen** (kein passender Browser, siehe Übergabe 4c) |

Ein Beispiel mit dem Fake:

```dart
final fake = FakeRunController();
// ... Seite mit fake bauen, dann:
fake.emit(RunProgress(30, total: 100));
fake.becomeVisible();
await tester.pump();
expect(find.byKey(const ValueKey('run.progress')), findsOneWidget);
```
> Ein bekanntes Testproblem: Unter `pump(Dauer)` laufen Zero-Delay-Timer in der gefälschten Zeit endlos; Tests mit echtem `checkpoint()` nutzen deshalb `pump()` ohne Dauer oder den Fake.

## 12. So setzt du es um (Checkliste)
1. Tool ganz normal als `CalcTool` oder `CodecTool` schreiben ([Kapitel 20](20-neues-tool.md)).
2. Kann ein Lauf länger als ca. 100 ms dauern? Dann `run` `async` machen, in der äußeren Schleife `await ctx.checkpoint()` und `ctx.progress(...)`.
3. Bekannt langsam? `runMode: RunMode.manual` in der Definition.
4. Braucht das Tool mehr als 30 s? `timeLimit` setzen (und im Review begründen).
5. Test mit einem kleinen Eingabewert im Logiktest, UI-Test mit dem `FakeRunController`.

## 13. Häufige Fehler
| Fehler | Folge | Richtig |
|---|---|---|
| `JobTool`, `longRunning`, `runJob` verwenden | verboten ([RUN-002](../../spec/19-lauf.md)), Architekturtest schlägt an | normales `CalcTool` mit `run` |
| Langsame Schleife ohne `await ctx.checkpoint()` | Abbruch, Zeitlimit und Fortschritt wirken nicht; im Web friert die Seite ein | `checkpoint()` in der äußeren Schleife |
| `checkpoint()` in jeder inneren Iteration | unnötiger Aufwand (es yieldet nur alle ca. 8 ms, der Aufruf selbst kostet aber) | in der äußeren Schleife, z. B. alle 1000 Schritte |
| Teilergebnis für das Endergebnis halten | nach Abbruch oder Fehler ist es weg ([RUN-032](../../spec/19-lauf.md)) | Endergebnis nur über `Ok(...)` |
| Eigener Fortschrittsbalken im Tool | verboten ([RUN-025](../../spec/19-lauf.md)) | `ctx.progress` |
| Erwartung „Tab-Wechsel bricht ab“ | stimmt nicht mehr; der Lauf rechnet weiter | gewollt ([RUN-016](../../spec/19-lauf.md)); Schließen bricht ab |
| Erwartung „die App schaltet zurück auf live“ | tut sie nicht ([RUN-024](../../spec/19-lauf.md)) | Tab neu öffnen oder `runMode` in der Definition |
| Unbestimmten Fortschritt als `0` melden | Balken steht bei 0 % | `ctx.progressIndeterminate()` |
| `ctx.cancel()` im Tool rufen | gehört dem Host | nur `checkpoint()` und `isCancelled` |
| Echte Wartezeit (`await Future.delayed`) im Test | langsam, flaky | `fake_async` oder `FakeRunController` |

## 14. Wo steht was
| Thema | Datei |
|---|---|
| Ereignisse, Kontext, Controller, Sitzung | [`gcw_core/lib/src/run_contract.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/run_contract.dart) |
| Ausgabetypen (`ToolOutput`, `copy`, `display`) | [`gcw_core/lib/src/output.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/output.dart) |
| Sitzung je Tab, `GcwRunArea` | [`gcw_app/lib/src/run_session.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/run_session.dart), [`run_area.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/run_area.dart) |
| Server-Jobs und Isolate | `gcw_server/lib/src/jobs.dart`, `isolate_run.dart` |
| Regeln | [`spec/19-lauf.md`](../../spec/19-lauf.md), [`spec/20-ausgabe-body.md`](../../spec/20-ausgabe-body.md) |

## 15. Abweichungen zwischen Spezifikation und Prototyp
| Spezifikation | Prototyp | Stand |
|---|---|---|
| `Stream<RunEvent>` als Rückgabe von `Tool.run` ([RUN-001](../../spec/19-lauf.md)) | nur `FutureOr<Result<ToolOutput>>`; Fortschritt und Teilergebnis über `ctx` | A-29 |
| `RunContext` ohne `cancel` ([RUN-006](../../spec/19-lauf.md)) | `cancel()` ist öffentlich, gedacht nur für den Host | Übergabe 4a |
| `ErrorCenter` an den Controller ([RUN-018](../../spec/19-lauf.md)) | `onInternalError` existiert, die App verbindet ihn noch nicht | offen |
| Kooperativer Abbruch im Web getestet ([TEST-036](../../spec/08-tests.md)) | nicht gelaufen | offen |
| UI-Test der `GcwRunArea` mit dem Fake ([TEST-032](../../spec/08-tests.md)) | der `FakeRunController` und `gcw_app/test/run_area_test.dart` (14 Tests: Balken bestimmt/unbestimmt, Abbrechen, Teilergebnis, Run-Button nur unter `manual`, „veraltet“, Auto→Manuell ohne Rückweg, Tab besitzt die Sitzung, Textskala 3,0 bei 360 dp) liegen vor | erledigt (Schritt 7b-2) |
| Schwellen 250 ms, 500 ms, 2 s, 30 s | Startwerte, nicht kalibriert | A-27 |

## 16. Regeln auf einen Blick
| Regel | Inhalt |
|---|---|
| [RUN-001](../../spec/19-lauf.md), [RUN-002](../../spec/19-lauf.md) | ein Vertrag für alle, keine Tool-Art „Job“ |
| [RUN-003](../../spec/19-lauf.md) bis [RUN-005](../../spec/19-lauf.md) | `RunEvent`, Fortschritt, Ende |
| [RUN-007](../../spec/19-lauf.md) bis [RUN-009](../../spec/19-lauf.md) | `checkpoint()`, Grenze synchroner Code |
| [RUN-011](../../spec/19-lauf.md) bis [RUN-019](../../spec/19-lauf.md) | Controller, Tab-Besitz, 30-s-Limit |
| [RUN-020](../../spec/19-lauf.md) bis [RUN-024](../../spec/19-lauf.md) | `auto`, `manual`, Umschaltung |
| [RUN-025](../../spec/19-lauf.md) bis [RUN-027](../../spec/19-lauf.md) | `GcwRunArea` |
| [RUN-028](../../spec/19-lauf.md) bis [RUN-030](../../spec/19-lauf.md), [RUN-034](../../spec/19-lauf.md) bis [RUN-037](../../spec/19-lauf.md) | Server |
| [RUN-031](../../spec/19-lauf.md) bis [RUN-033](../../spec/19-lauf.md) | Teilergebnisse |
