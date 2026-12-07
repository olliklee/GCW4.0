# ADR-0048: Navigation von Tool zu Tool (Navigationsstapel je Tab)

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: C   Datum: 2026-12-07   [R6-S3]
Betrifft: U1, U2, U3, P3, P5, T1
Verfeinert: ADR-0005, ADR-0038, ADR-0004 (Tab-Record). Review R6 Punkt 6.

## Entscheidung

Ein Tool kann ein anderes Tool als **Unter-Navigation im selben Tab** öffnen (kein neuer Tab). Beispiele: der Bild-Viewer bietet „in EXIF-Tool öffnen“ / „im Hex-Viewer“;
Farbtools (RAL) reichen einen Farbwert an den Farbformat-Umrechner weiter.

1. **`OpenToolAction(toolId, values, {assets})`** ist ein Datenwert, den ein Tool oder eine Tool-View auslöst (als Aktion einer Ausgabe oder `ToolViewController.openTool`).
   Kein Tool importiert ein anderes. Erlaubte Ziele stehen statisch in `ToolDefinition.opensTools` (Liste von Tool-IDs); der **Generator prüft** sie gegen `toolDefinitions` (unbekannte ID bricht), der Rahmen lehnt
   nicht deklarierte Ziele ab. `values` sind Rohwerte des Ziels (gleiche Schlüssel wie Deeplink, TOOL-039 prüft sie wie jede Eingabe).
2. **Jeder Tab hat einen Navigationsstapel** `List<ToolFrame(frameId, toolId, values)>`; der oberste Frame wird gezeigt. Eine einfache Tab-Hülle ohne Unter-Navigation ist ein Stapel mit einem Frame.
   Die Vorschau (ADR-0038: Tool ohne Tab) ist ein ungespeicherter Tab und darf ebenfalls einen Stapel haben.
3. **Zurück** entfernt den obersten Frame und stellt den Elternzustand wieder her (dessen `values` und, falls noch da, dessen Ergebnis/Lauf). Ist nur ein Frame übrig, verlässt Zurück das Tool wie bisher.
4. **„In neuem Tab öffnen“** beim Kind kopiert **nur das Kind** (Frame mit `values`, ohne Elternstapel); das Original bleibt im alten Tab unverändert (STATE-014: Kopie, keine Synchronisierung).
5. **Neustart:** Tabs werden **mit Stapel** wiederhergestellt. Persistiert werden ausschließlich Tool-IDs und Snapshots (`values`), je Tab ein Record `{"v":2,"data":{"frames":[{"toolId","values"}…]}}`;
   alte `v:1`-Sätze `{toolId, values}` werden als Stapel mit einem Frame gelesen (STATE-011 bleibt: unbekannte Version überspringen).
6. **Link/Teilen/Deeplink** (P3) trägt **nur das oberste Tool** mit seinen Werten (ANNAHME A-36); der Stapel ist lokal.
7. **Läufe:** Der Lauf des Elternframes **läuft beim Öffnen des Kindes weiter** (ADR-0044: Lauf gehört Tab/Sitzung); die Sitzungen sind je Frame (`tabId` + `frameId`). Beim Zurück ist das Ergebnis da.
   Schließen des Tabs bricht alle Läufe des Stapels ab, Pop bricht nur die des entfernten Frames ab.
8. **Verlauf und Favoriten:** Der Verlaufseintrag entsteht **je Frame beim Verlassen** (Push, Pop, Schließen; STATE-015) unter der ID des jeweiligen Tools; ein Kind erscheint also als eigener Eintrag.
   Favoriten und „Zuletzt“/Nutzungszähler beziehen sich auf Tool-IDs; ein per `OpenToolAction` geöffnetes Kind zählt als Nutzung (ANNAHME A-36). Die Tab-Vorschau zeigt den obersten Frame, mit Hinweis auf die Tiefe („2 Ebenen“).
9. **Binärdaten zwischen Tools (Bild, Datei):** nicht serialisiert. `OpenToolAction.assets` enthält **Referenzen** (`AssetRef(id, name, mime, size)`) auf Bytes in einem **Sitzungsspeicher** (Arbeitsspeicher, je Tab gehalten, beim Tab-Schließen freigegeben);
   das Ziel füllt damit seinen Asset-Slot. Nach einem Neustart sind die Bytes weg: nur Name, Typ, Größe bleiben (wie ui:FW-38, `ToolAssetSlot` ist in `refactoring/ui/` beschrieben, **im Prototyp nicht vorhanden**, ANNAHME A-37).

## Kontext

Der Prototyp hat `TabSnapshot(id, entry, values)` und `TabsController` (`open`, `duplicate`, `closeTab`, `select`, `snapshotTab`; `gcw_app/lib/src/tabs_controller.dart`, 241 Zeilen); ein Tab zeigt genau ein Tool, es gibt keinen
Tool-zu-Tool-Weg außer „neuer Tab“. Review R6 will den Weg ohne Tab-Flut und ohne Importe zwischen Tools.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A. Kind immer in neuem Tab | U3 | einfach, Tab-Flut | keine | keine | – |
| B. **Stapel je Tab, Aktion als Daten** | U1, U2, U3, P3 | ein Stapel, Generator prüft Ziele | keine | Record `v2` mit Lesepfad für `v1` | klein |
| C. Tool importiert Zieltool direkt | – | Kopplung, bricht T1/T2 | – | – | Bundle koppelt |

## Begründung

B nutzt, was es gibt (Snapshots, IDs, TOOL-039-Prüfung) und verhindert die Kopplung; ein Pop ist die einzige neue Operation. A zwingt dem Nutzer Tab-Verwaltung auf.

## Konsequenzen: Änderungen im Prototyp (Schritt 4/5)

| Stelle | Änderung |
|---|---|
| `tabs_controller.dart` | `TabSnapshot` → `frames`; `push(tabId, OpenToolAction)`, `pop(tabId)`; `load()` liest `v1` und `v2`; Persistenz `v2` |
| `tab_host.dart` | Zurück-Taste/Pfeil ruft zuerst `pop`; Tabs-Sheet zeigt Tiefe |
| `tool_page.dart` | Callback `onOpenTool`; Sitzung je Frame |
| `gcw_core/lib/src/tool.dart` | `ToolDefinition.opensTools`, `OpenToolAction` (Daten) |
| `tool/gen.dart` | prüft `opensTools` gegen alle IDs |
| neue Tests | `tabs_stack_test` (push/pop/neu starten), `open_tool_ids_test` (Generator), Lauf läuft beim Push weiter |

## Umkehrbarkeit / Überprüfen, wenn

Mittel (Record-Format v2, rückwärts lesbar). Überprüfen, wenn tiefe Stapel (> 3) im Test verwirren oder Nutzer „Kind als Tab“ als Regel erwarten.

## Annahmen (→ [`offene-fragen.md`](../offene-fragen.md))

A-36 Link trägt nur das oberste Tool; Kinder zählen als Nutzung. A-37 Binärdaten per Sitzungsreferenz (`AssetRef`), nicht serialisiert.
