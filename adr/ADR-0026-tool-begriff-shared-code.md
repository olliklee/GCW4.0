# ADR-0026: Tool-Begriff, geteilte Logik, Metadaten ohne Daten

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag (Paketschnitt verfeinert durch ADR-0045)   Klasse: C   Datum: 2026-12-01
Betrifft: T1, T2, T4, T6, P5
Ersetzt teilweise: ADR-0003, ADR-0021

## Entscheidung

**Begriffe:**
- **Einzeltool:** ein Ordner mit `definition`, `model`, `logic`, `run`, Texten, Assets (~309).
- **Familienmitglied:** ein **Datensatz** in einer Familienquelle (25 Familien, 375 Mitglieder); kein
  eigener Ordner, die Familie hat eine View, ein Modell und eine Mitgliedertabelle.
- **Symboltabelle:** ein Ordner `symbol_tables/<key>/` (Assets, Config, Texte), 372 Stück.
- **Selection/App-Seite:** kein Tool; 118 Selections + 8 App-Seiten werden nicht als Tools gezählt.

**Geteilte Logik:** Cross-Tool-Importe sind verboten. Vor der Migration wird gemeinsam genutzter Code
aus 214 Wurzeln (638 Importzeilen, 157 Ziele) in `<kategorie>/_common/` oder `core/domain/<thema>/`
extrahiert. Übergaben zwischen Tools laufen nur über `ToolLink`/`ToolHost.extra`.

**Metadaten ohne Daten:** `definition.dart` enthält nur Metadaten und importiert **keine** Logik- oder
Datendatei. `run` wird über einen generierten Lader gebunden (ADR-0028); der Generator-Bootstrap importiert nur
Definitionen. So zieht er keine 7-MB-Primzahllisten in den Metadaten-Lauf.

## Kontext

Der Review zählt 747 von 1.056 Tools als Familien-/Symboltabellen, nur ~309 als echte Einzeltools.
214 von 506 Tool-Wurzeln importieren aus 157 anderen Wurzeln (638 Zeilen; 186 auf fremde `widget/`).
TOOL-001 verlangt heute für jedes Tool einen Ordner – für 747 Tools unmöglich. Der Generator importiert
heute Definitionen, die über `run` Daten und Logik erreichen (23 Dateien > 100 KB).

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. Cross-Importe erlauben | T1/P5 nein | Kopplung wächst | – | – | – |
| 2. **Begriffe trennen + Shared-Extraktion + Metadaten ohne Daten** | T1, T4, P5 | klar, testbar | – | Vorstufe nötig | Generator schnell |
| 3. Kopieren je Tool | T1 teilweise | Duplikate | – | hoch | – |

## Begründung

Option 2 macht die Zählung ehrlich und die Migration planbar: Familien und Symboltabellen werden
generiert, Einzeltools migriert, geteilte Logik vorher extrahiert. Metadaten ohne Daten halten den
Generator schnell und die App-Bundles schlank.

## Konsequenzen und Risiken

- **Migrationsvorstufe** (Runde 7): Liste der 157 Ziele, Extraktion, Tests; ohne sie bricht die
  familienweise Migration.
- **TOOL-001** wird in Einzeltool/Familie/Symboltabelle getrennt; die Layout-Tests prüfen je Typ.
- **Generator** importiert nur `definition.dart`; `run`-Lader werden generiert und deferred geladen.
- **S-4b** wiederholt den Generator-Test mit echten Datendateien; Ziel < 30 s.
- **Zählung** in [`bestand.md`](../bestand.md): 1.182 Einträge = 1.056 Tools + 118 Selections + 8 App-Seiten.

## Umkehrbarkeit / Überprüfen, wenn

Mittel: Die Begriffe sind Dokumentation + Generator; die Shared-Extraktion ist umkehrbar, aber
aufwändig. Überprüfen, wenn ein Tool ohne eigenen Ordner nicht abbildbar ist (dann Ausnahme).

## Annahmen

A-18, Review M2/M3/M5. Die 157 Ziele werden in Runde 7 erhoben.
