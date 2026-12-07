# ADR-0014: Tabellenausgabe

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: B   Datum: 2026-12-01
Betrifft: U7

## Entscheidung

`GcwTable` rendert **`TableData`**: Spalten mit `id`, Titel, Typ (Text/Zahl/Icon), Ausrichtung und
Flex-Gewicht; Zeilen als `List<TableCell>`; optional Kopfzeile, Kopieren je Spalte/Zeile/alles,
Sortierung; **ohne Zeilenlimit** (ADR-0043). `TableData` liegt im Kern (reines Dart), `GcwTable`
im Ordner `ui_kit/` (kein eigenes Paket). Kein `List<List<Object?>>`, kein verstecktes `maxRowLimit`.

## Kontext

`GCWColumnedMultilineOutput` nimmt `List<List<Object?>>` (TODO im Code: „Is input data type correctly
defined?"), `flexValues`, `maxRowLimit` 150 und mischt Layout, Kopieren und Daten. Mehrere Tools bauen
darauf; die Typen sind unklar (dynamic).

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. `List<List<Object?>>` behalten | U7 nein | unklare Typen | keine | keine | unverändert |
| 2. **`TableData` + `GcwTable`** | U7 | typisiert, testbar | keine | Tools anpassen | virtualisierbar |
| 3. SDK-`DataTable` | U7 teilweise | begrenzt (Kopieren/Sortieren) | keine | hoch | gleich |

## Begründung

`TableData` macht die Ausgabe typisiert, kopierbar und testbar. Es gibt kein Zeilenlimit und kein
stilles Abschneiden (Maintainer 2026-12-02, ADR-0043); lange Tabellen scrollen. Option 3 deckt Kopieren, Flexibilität
und große Listen nicht ab.

## Konsequenzen und Risiken

- **Migration** aller Tools, die `GCWColumnedMultilineOutput` nutzen; mechanisch, aber breit.
- **Kopieren** braucht Spalten-/Zeilen-/Alles-Varianten (bestehende Anforderungen bleiben).
- **Große Tabellen** (Primzahlen, Elemente) brauchen Virtualisierung; `TableData` liefert die Daten,
  `GcwTable` entscheidet über Rendering.
- **Tests**: Spaltentypen, Kopieren, leere Daten, Überlauf.

## Umkehrbarkeit / Überprüfen, wenn

Hoch: `GcwTable` ist ein UI-Baustein; das Datenmodell ist unabhängig. Überprüfen, wenn Werkzeuge
Zellen mit Widgets mischen (dann Zelltyp `custom` mit enger Schnittstelle).

## Annahmen

Keine neuen.
