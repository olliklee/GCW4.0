# ADR-0030: Server-Katalog statt 501 für alle

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag (Job-Abbildung: ADR-0044, `longRunning` entfällt)   Klasse: C   Datum: 2026-12-01
Betrifft: P2
Ersetzt teilweise: ADR-0010, ADR-0025

## Entscheidung

Der Server hat einen **kuratierten Katalog**, nicht „alle Tools mit 501 für Rester“:

```dart
sealed class ServerExposure {}
final class Exposed extends ServerExposure {}
final class Omitted extends ServerExposure {
  final String reasonKey; // z. B. 'symbolTable', 'map', 'painter', 'file', 'uiOnly'
}
```

- `ToolDefinition.server` ist `exposed` oder `omitted(reasonKey)`.
- Default nach Body-Typ: `FormBody` → `exposed`; `MapBody`/`PainterBody`/`FileBody`/`EditorBody`/
  `CustomBody`/Symboltabellen → `omitted` (Grund). Ein Tool KANN `exposed` überschreiben, wenn sein
  `run()` fachlich sinnvoll ist.
- `GET /tools` und `GET /openapi.json` listen **nur exponierte** Tools.
- Ein nicht exponiertes Tool ist **nicht Teil der API**: direkter Aufruf → **404**, nicht 501.
- Es gibt keine 501-Liste mehr; der Generator erzeugt `server_catalog.g.dart` (exponiert + Begründung
  für intern).
- Symboltabellen, Karte, Painter, Datei-/UI-Tools sind damit **vollständig aus dem Server**.
- Der Server bleibt synchron mit Timeout; lange exponierte Tools → Job-Endpunkt (ADR-0034).

## Kontext

Der Review zählt 42,0 % 501 (372 Symboltabellen + 72 Ausnahmen). Symboltabellen haben keine echte
Encode/Decode-Logik, die Karte ist UI, Painter/Dateien sind nicht sinnvoll als JSON. Ein 501 für
Hunderte Tools ist keine API, sondern eine Fehlerliste. Der Maintainer will, dass ungeeignete Tools
gar nicht auftauchen.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. Alle Tools + 501 (bisher) | P2 teilweise | 42 % Fehlerliste | – | – | – |
| 2. **Kuratierter Katalog, omitted = 404** | P2 | klare API, kleiner | – | Definitionen markieren | kleiner Server |
| 3. Nur 5 Mapper (Status quo) | P2 nein | – | – | – | – |

## Begründung

Option 2 macht die API ehrlich: Was nicht sinnvoll ist, ist nicht Teil. Der Katalog ist generiert und
testbar; die 501-Diskussion entfällt. Der Server deckt die Rechen-/Text-Tools ab, nicht die
UI-Werkzeuge.

## Konsequenzen und Risiken

- **P2-Umfang:** Der Server erreicht nicht „alle 1.056 Tools“, sondern den sinnvollen Katalog
  (Schätzung ~600; wird generiert und gezählt). Das ist eine bewusste Scope-Entscheidung.
- **Discovery:** `GET /tools` listet nur exponierte; Nutzer sehen keine 404-Kandidaten.
- **Tests:** Jedes exponierte Tool hat ein Schema und einen Contract-Test; omitted wird auf 404 geprüft.
- **Symboltabellen:** ADR-0025 (Textausgabe) entfällt für den Server; Ordner/Config bleiben.
- **Map/Painter/Dateien:** UI-only; `omitted` mit Grund.
- **OpenAPI:** nur exponierte Tools; keine 501-Einträge.
- **Bytes:** erlaubt nur bei `exposed`, ohne Größenobergrenze (ADR-0043); streaming-Dateien sind omitted.

## Umkehrbarkeit / Überprüfen, wenn

Hoch: `server` ist ein Feld je Definition; ein Tool kann später exponiert werden. Überprüfen, wenn ein
UI-Tool doch eine sinnvolle JSON-Ausgabe bekommt (dann `exposed` + Schema).

## Annahmen

Q-17 (Server-Katalog), P2, A-20. Review M1.

## Nachtrag Runde 5.2 (ADR-0034)

longRunning: true Tools sind exponiert, laufen aber über den Job-Endpunkt statt im Request.
omitted bleibt 404; failed wird als problem+json ausgegeben.

