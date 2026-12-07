# ADR-0053: Server führt Tool-Läufe in einem Isolate aus
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: C   Datum: 2026-12-10   [R6-S6b-C]
Betrifft: P2, Q1, Q4 (keine neue Abhängigkeit), U3 (Abbruch), RUN-009/019/029/033
Verfeinert: ADR-0044 (Lauf-Vertrag, Zeitlimit RUN-019), ADR-0034/ADR-0010 (Server und Jobs), ADR-0052 (Teilergebnisse im Job). Ersetzt keinen ADR. Beleg: Spike S-12 ([`spikes/s12-run-contract/README.md`](../spikes/s12-run-contract/README.md)).

## Entscheidung
1. **Jeder Tool-Lauf im Server läuft in einem eigenen Isolate** (`Isolate.spawn` aus `dart:isolate`, keine neue Abhängigkeit). Das Zeitlimit (RUN-019) und `DELETE /jobs/<id>` beenden den Isolate mit `kill(priority: Isolate.immediate)`. Damit endet auch ein **synchrones** Tool ohne `checkpoint()`, und der Server bleibt währenddessen ansprechbar (RUN-034/035).
2. **Genau eine Regel, kein Schalter je Tool:** Isolate **immer**, solange der Betreiber `GCW_ISOLATE` nicht auf `0`/`false`/`off` setzt (Standard an, BUILD-031). Kein Pool, keine Heuristik nach `runMode` oder `timeLimit`.
3. **Der Tool-Code bleibt unverändert.** Im Isolate läuft derselbe `ToolEntry.runValues` mit demselben `RunContext`; zurück gehen `RunProgress`, `RunPartial` und genau ein `RunDone`/`RunError` (ohne `cause`/`stack`). Der Server verarbeitet sie wie bisher in `JobRegistry._apply` (RUN-036). Status und HTTP-Antworten ändern sich nicht (`failed` + `limit/time` → 504, `cancelled`).
4. **Web bleibt kooperativ.** In der App (Web: keine Isolates im selben Sinn, S-12) und bei `GCW_ISOLATE` aus gilt weiter RUN-009: Tools, die ≥ 500 ms synchron blockieren können, brauchen `checkpoint()` (RUN-037). Das wird spezifiziert, nicht geändert.
5. **Test-Haken (minimal):** `GcwApi(config, {catalog})` und `JobRegistry(config, {catalog})` nehmen eine Top-Level-Funktion `CatalogLoader` (Standard `productCatalog`). Der Isolate baut die Tool-Liste damit neu auf. Ein Test registriert so ein Endlos-Tool (`test_hang`), das nie im Produktkatalog steht. Öffentliche API (`startServer`, `ServerConfig`-Konstruktor) bleibt abwärtskompatibel (nur ein neuer optionaler Parameter `useIsolate`, ein neuer Parameter `catalog`).
6. **Architekturregel präzisiert, nicht abgeschwächt:** ARCH-019 erlaubt `dart:isolate` **im Server**. Im Kern bleibt es durch ARCH-017 verboten (der Kern muss im Web gleich laufen). Selbsttests für beide Richtungen ergänzt.

## Kontext
- Heute wirkt das Zeitlimit nur am Zustand (ADR-0044 Schritt 4c): Der Job wird `failed`, das Tool selbst hält erst an `checkpoint()` (RUN-009). Ein synchrones Tool rechnet weiter und **blockiert den Event-Loop des Servers**; alle anderen Anfragen warten. Das ist ein Denial-of-Service-Risiko (P2).
- S-12 hat gemessen: `Isolate.run` kostet leer ≈ 0,28 ms, mit 1 MB Nutzlast ≈ 1,84 ms. Synchroner Code ist im selben Isolate nirgends unterbrechbar (Timer-Versatz 2048 ms bei 2-s-Block).
- Eigene Messung dieses Schritts (Windows, Dart 3.14, `JobRegistry` mit Isolate, ROT-13, 50 Läufe nach Warmlauf): **≈ 0,4–0,6 ms je Lauf** inklusive Spawn, Nachrichten und Exit. Der Test `isolate_test.dart` („Startkosten“) gibt die Zahl aus und fordert nur < 100 ms. Die Wartezeit für `200` vs. `202` ist 500 ms (RUN-028): Der Aufschlag ist zwei Größenordnungen kleiner.
- Alle Eingaben sind sendbar (JSON-Werte, `Uint8List`, `FileValue`-Daten als Bytes); alle `ToolOutput`-Varianten bestehen aus Texten, Zahlen, Listen, Records, `Uint8List` und Maps (ADR-0046, ADR-0052).

## Optionen (höchstens 3)
| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A: **Immer Isolate** (Standard an, Schalter `GCW_ISOLATE`) | P2, RUN-019 hart, DoS-Schutz | eine Regel, keine Tool-Kenntnis | keine (`dart:isolate`) | kein Tool ändert sich | Server ≈ 0,5 ms je Lauf; Web unberührt |
| B: Isolate nur bei `runMode: manual` oder `timeLimit` am Tool | RUN-019 nur für Tools mit Hinweis | verteilt Verantwortung auf Tool-Autoren; ein vergessener Hinweis = DoS | keine | jedes Tool müsste klassifiziert werden | spart ≈ 0,5 ms bei kurzen Läufen |
| C: Prozess je Lauf oder externer Worker | wie A, stärkere Isolation (Speicher, CPU) | zweite Laufzeit, Prozessverwaltung | keine, aber Orchestrierung | – | ms bis zig ms je Lauf |

## Begründung
- **K.-o.:** B deckt RUN-019 nur, wenn jedes Tool richtig markiert ist; das widerspricht der Grundidee von ADR-0044 („Tool-Autor deklariert nichts“). Ein Tool, das unerwartet langsam wird (ein Eingabewert, den keiner geahnt hat), ist genau der Fall, den der Schutz abdecken muss.
- A und B haben dieselbe Wartungsschwelle, A ist einfacher (eine Regel). Der Mehraufwand (≈ 0,5 ms) verschwindet gegen die 500 ms Wartezeit und gegen Netzlatenz. C ist für ein Freizeitprojekt zu schwer (Standard vor Eigenbau, einfachere Option wählen, AGENTS 5.1).
- Der Schalter `GCW_ISOLATE` ist ein Betreiber-Notausgang (z. B. exotische Plattform, Fehlersuche mit Debugger), keine Tool-Eigenschaft. Standard an, damit der sichere Weg der bequeme ist.
- Die Tool-Liste wird im Isolate neu aufgebaut, statt `ToolEntry` zu senden: Tools sind `const` und enthalten Closures/Instanzen, die nicht sicher sendbar sind. Eine Top-Level-Funktion ist sendbar und braucht kein Mapping.

## Konsequenzen und Risiken
- **Pflichten:** Neue `ToolOutput`-Varianten und neue Eingabetypen MÜSSEN sendbar bleiben (keine Closures, keine Objekte mit Handles). Der Test mit allen Produkt-Tools (`api_test`, `files_api_test`) deckt das ab; ein neuer Typ braucht einen Isolate-Lauf im Test.
- **Speicher:** Jeder Isolate hat einen eigenen Heap. Unbeförderte Läufe (< 500 ms Wartezeit) sind **nicht begrenzt** (nur `GCW_JOB_MAX` für beförderte); viele gleichzeitige Anfragen erzeugen viele Isolates. Ein Server hinter einem Reverse-Proxy mit Rate-Limit bleibt Pflicht (BUILD-014: nicht öffentlich betreiben). Grenze später ggf. über Semaphor, siehe A-51.
- **Fehler:** Ein unbehandelter Fehler im Isolate wird `error_internal` ohne Stacktrace (ERR-013); `cause`/`stack` werden nicht gesendet. Ein Debugger sieht den Fehler nicht im Server-Isolate.
- **`cancel` ohne Rückkehr:** `kill(immediate)` beendet auch Tools mitten in Dateizugriffen; ein Tool, das extern schreibt, ist kein Fall des Prototyps (Tools sind reine Funktionen, ARC-002).
- **Plattform:** Gemessen nur Windows/VM. Auf anderen Betriebssystemen ist die Isolate-Mechanik gleich, die Zeit nicht gemessen (unverifiziert, A-50).
- **Web:** unverändert kooperativ. Die App nutzt `RunController` (Kern) ohne Isolate; `dart:isolate` steht nur im Server-Paket.

## Umkehrbarkeit / Überprüfen, wenn
Leicht umkehrbar: `GCW_ISOLATE=0` stellt das alte Verhalten her; die Isolate-Datei (`gcw_server/lib/src/isolate_run.dart`) ist der einzige Ort. Überprüfen, wenn (a) ein Tool nicht sendbare Daten braucht, (b) die Spawn-Kosten auf einer Zielplattform spürbar sind (> 10 ms), (c) der Speicherverbrauch vieler Isolates ein Problem wird (dann Pool/Semaphor oder Option C).

## Annahmen (→ [`offene-fragen.md`](../offene-fragen.md))
- A-50: Spawn-Kosten ≈ 0,5 ms gelten auch auf den Zielsystemen (nur Windows gemessen).
- A-51: Unbeförderte Läufe brauchen im Prototyp keine Obergrenze; Schutz gegen Überlast ist der Betrieb hinter einem Proxy.
- A-52: Alle `ToolOutput`- und Eingabetypen sind sendbar; der Test deckt die Produkt-Tools ab, nicht künftige Typen.
