# ADR-0036: Erweiterungspunkte (Plugin-Konzept)

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: C   Datum: 2026-12-01
Teilweise ersetzt durch ADR-0042: Mitgliederdaten als Choice, neue Punkte Einheiten/Konstanten/Alphabete.
Betrifft: T1, T2, T3, T4, U1, P2

## Entscheidung

Die Architektur hat **Erweiterungspunkte** (Extension Points). Ein Erweiterungspunkt ist eine
fachliche Sammlung mit **gleichartiger Interaktion**; die Darstellung wird einmal generisch gebaut.
„Gleichartig“ ist die entscheidende Bedingung – deshalb gibt es **Beitragsarten**:

| Beitragsart | Was der Autor tut | UI-Aufwand |
|---|---|---|
| **A – Daten** | Eintrag mit Werten/Parametern ergänzen | **keiner** |
| **B – Schema** | Eintrag mit **Teilfeldern** (`parts`) ergänzen; die UI rendert sie generisch | **keiner** (neue Maske entsteht aus Daten) |
| **C – Verhalten** | Parser/Formatter/Decoder + Eintrag | **keiner** (UI ruft die Funktion) |
| **D – Eigene Interaktion** | **kein** Erweiterungspunkt: eigenes Tool mit eigener View (EXT-018) | Code im Tool (App), nicht im Kern |

Damit gilt: „keine UI-Änderung“ ist **nicht** absolut. Ein Koordinatenformat mit neuen Teilfeldern
ist B (datengetrieben, keine UI-Datei); ein Format mit Karte/Picker ist D (Widget im Eintrag). In
**keinem** Fall entsteht ein zentraler Sonderfall in der Tool-Seite.

**Verbindliche Regeln (Kurzfassung, Details in [`spec/17-erweiterungen.md`](../spec/17-erweiterungen.md)):**

1. Jeder Erweiterungspunkt hat **einen Vertragstyp** im Kern (z. B. `CoordinateFormatInfo`,
   `SequenceMember`, `MultiToolMember`).
2. Einträge liegen **im Ordner des Erweiterungspunkts**, nicht in einer zentralen Liste.
3. Die Registrierung wird **generiert** (TOOL-031); die UI liest eine **Provider-Funktion**
   (z. B. `coordinateFormats()`), nie eine eingebaute Liste.
4. Die UI enthält **kein `switch` über Format-/Mitgliedsschlüssel**; UI-Code gehört nicht in den Kern.
5. Schlüssel sind **stabile Strings** (Persistenz, Deeplinks, Server). Ein Enum darf die
   **Implementierungsart** beschreiben (`SequenceKind`), nie die Identität.
6. Ein Eintrag berührt **nur** seine Datei, Texte und Tests; eigene Interaktion ⇒ eigenes Tool.
7. Jeder Erweiterungspunkt testet: Schlüssel eindeutig, jeder Eintrag erreichbar, „Hinzufügen“-Diff.

**Erweiterungspunkt ≠ Domäne.** Wenn zwei Varianten **unterschiedliche Interaktion** brauchen, sind
sie zwei Erweiterungspunkte (oder ein eigenes Tool), nicht ein Punkt mit Sonderfällen. Genau deshalb
hat die Altapp fünf Zahlenfolgen-Familien (n-te Zahl, Bereich, Prüfen, Ziffern, Suche) statt einer
Familie mit fünf Bedienmustern (TL-42).

## Die drei Leitbeispiele

### 1. Koordinatenformate (`GcwCoordinateInput`)

Heute: ein Dropdown, das je Auswahl eine **andere Eingabemaske** aufbaut – die Formate stecken in
UI-Code und einem Enum.

Künftig: `CoordinateFormatInfo` (Schlüssel, Titel, **`parts` = Teilfelder**, `parse`, `format`,
ohne `builder`). Das Widget rendert die `parts` **generisch** (Zahl/Text/Richtung, Labels aus dem
Vertrag). Drei Fälle:

- **Neues Format, bekannte Teilfelder** (z. B. ein weiteres Gitter mit Ost/Nord): Art B – nur Eintrag,
  keine UI-Datei.
- **Neues Format mit Parser/Formatter**: Art C – Eintrag + zwei Funktionen.
- **Neues Format mit eigener Interaktion** (Karte, Picker): **eigenes Tool** (EXT-018); ein Format
  bleibt ein Datensatz mit `parts`.

Die Reihenfolge der Liste ist die Auto-Erkennung beim Einfügen (TL-114). Untertypen (z. B. Gauß-
Krüger GK1–GK5) sind ein zweites Auswahlfeld aus demselben Vertrag (TL-117).

### 2. Zahlenfolgen (Familie)

Heute: je Folge ein eigenes Tool/eigene View, Registrierung an mehreren Stellen.

Künftig: **eine Familie je Bedienmuster** (n-te Zahl, Bereich, Prüfen …), jeweils mit
`SequenceMember` (ID, Titel, Parameter, **Werteliste _oder_ Berechnungsfunktion**). Die Mitglieder
teilen die Felder der Familie; die Auswahl ist datengetrieben.
Primzahlen = Eintrag mit Liste/Generator; Fibonacci = Eintrag mit Funktion. Ein neues **Mitglied**
ist Art A/B; eine neue **Bedienung** ist eine neue Familie (Art B/C), kein Sonderfall in der View.

### 3. Multitool

Heute: Decoder werden an mehreren Stellen registriert; ein neuer Decoder fasst mehrere Dateien an.

Künftig: `MultiToolMember` wird **im Decoder-Ordner** deklariert; der Generator sammelt die
Einträge (`multi_tool_members.g.dart`); die Multitool-View listet und startet sie generisch.
Ein neuer Decoder = ein Eintrag im eigenen Ordner (+ Logik). Braucht ein Decoder eine **eigene
Eingabemaske**, ist er kein Multitool-Eintrag, sondern ein eigenes Tool (EXT-016).

## Weitere Erweiterungspunkte (gleiches Muster)

| Erweiterungspunkt | Vertrag | Eintrag liegt in | UI generisch |
|---|---|---|---|
| Irrationale Zahlen | `IrrationalConstant` (Name, Symbol, Wert, Nachkommastellen) | Familienquelle | Familien-View |
| Symboltabellen | Ordner + `config.file` | `symbol_tables/<key>/` | `SymbolTableView` |
| Prüfziffern-Familien | `CheckDigitMember` (Parameter) | Familienquelle | Familien-View |
| Basen-/BCD-Familien | `BaseMember` (Parameter) | Familienquelle | Familien-View |

## Verträge aus dem Codeabgleich (30 Formate, 37 Folgen, 50 Decoder)

Die drei Fälle sind **nicht** mit „Werteliste oder Funktion“ erledigt. Die Verträge brauchen:

### Koordinaten

`CoordinateFormatInfo` trägt zusätzlich:

- **typisierte Teilfelder** (`CoordinatePart`): Art (`hemisphere`, `integer`, `decimal`, `text`),
  Grenzen, Zeichensatz, Nachkommastellen, Fokus-Sprung;
- **Untertypen** mit Default (z. B. Gauß-Krüger GK1–GK5, Lambert 14 Varianten);
- **zwei Parse-Modi**: aus Teilfeldern und aus freiem Text (Auto-Erkennung);
- **Priorität** und **exklusive Standardformate** (Reihenfolge = Erkennung, TL-114);
- **Format-Metadaten** (Ellipsoid, Genauigkeit, optionaler API-Schlüssel).

`parts` + `parse`/`format` decken alle 30 Formate; eigene Interaktion ist hier nicht nötig.

### Zahlenfolgen

`SequenceMember.source` ist eine von drei Arten:

1. **Liste** (statisch, ggf. als Asset),
2. **Formel** (geschlossen berechenbar),
3. **iterativ** (Startwerte + Schrittfunktion; Fibonacci, Lucas …).

Dazu: **Index-Basis**, **Grenzen je Bedienmuster**, **Monotonie** (für Bereich/Prüfen). Wertelisten
über der Asset-Schwelle (TOOL-021) MÜSSEN als Datei geliefert werden, nicht als Dart-Literal
(Beispiel Altbestand: `primes` allein ~7 MB).

### Multitool

`MultiToolMember` trägt zusätzlich:

- **Optionsschema** (Name, Typ, Default, Auswahlliste) – die Maske entsteht daraus;
- **Schlüsselmodus** (z. B. Buchstabe/Zahl);
- **`run` liefert `ToolOutput`** inklusive Bild/Bytes (ADR-0020);
- **Reihenfolge**, **Presets** (Voreinstellungen).

Getrennt davon steht das **Instanzmodell** `MultiToolInstance` (Mitglieds-ID + Optionswerte +
stabile Instanz-ID). Nutzer dürfen denselben Decoder **mehrfach** konfigurieren; die Instanzen liegen
im `KeyValueStore`, nicht im Erweiterungseintrag.

## Kontext

#130 nennt als eine der größten Schwachstellen, dass neue Varianten (Format, Folge, Decoder) an
vielen Stellen registriert und je Variante eigene Oberflächen gebaut werden. Der Bestand zeigt das:
Koordinatenformate als Enum + UI-Sonderfälle, Zahlenfolgen als viele Tools, Multitool mit zentraler
Liste. T1 („ein Ordner“) und T4 („Plugin im Kleinen“) verlangen dasselbe Prinzip; die bisherige Spec
hatte es nur verstreut (TOOL-013, TOOL-020, COMP-016/019/021, UI TL-114–119).

## Optionen

| Option | T1/T4 | Wartbarkeit | Aufwand | Risiko |
|---|---|---|---|---|
| 1. Status quo (Fragmente, je Variante UI) | nein | viele Sonderfälle | – | genau die heutige Schwachstelle |
| 2. **Erweiterungspunkte mit Datenvertrag + Provider** | ja | ein Muster, generierte Registrierung | mittel (einmalig) | Abstraktion zu breit |
| 3. Ein universelles Plugin-System (eine API für alles) | ja | sehr generisch | hoch | „Magie“, schwere Einstiegshürde |

## Begründung

Option 2 ist die kleinste gemeinsame Form: pro Fachgebiet ein **kleiner, typisierter Vertrag**
statt einer universalen Plugin-API. Die UI bleibt dumm (liest Liste), die Logik bleibt testbar, die
Registrierung ist generiert. Option 3 wäre mächtiger, aber für ein Hobbyprojekt zu abstrakt und würde
neue Beiträge schwerer machen – genau das Gegenteil des Ziels.

## Konsequenzen und Risiken

- **Ein neues Koordinatenformat** berührt: `logic/coordinate_formats.dart` + Test + ggf. Textschlüssel.
- **Eine neue Zahlenfolge** berührt: Familienquelle (Eintrag) + optional eine Funktion + Text.
- **Ein neuer Multitool-Decoder** berührt: Decoder-Ordner (Eintrag + Logik) + Test.
- **Tests** sichern die Grenze: „Hinzufügen“-Test zählt berührte Dateien; Architekturtests verbieten
  zentrale Listen und `switch` über Schlüssel in der UI.
- **Risiko:** Ein Erweiterungspunkt wird überladen (zu viele Sonderfelder). Dann ist er kein
  Erweiterungspunkt mehr, sondern ein eigenes Tool – das ist erlaubt und muss dokumentiert werden.
- **Risiko:** Generierte Registrierung wird von Hand geändert → Drift-Test schlägt an (TOOL-010).

## Umkehrbarkeit / Überprüfen, wenn

Mittel: Verträge sind additiv; ein Erweiterungspunkt kann später in eigene Bodies/Tools zerfallen.
Überprüfen, wenn ein Eintrag mehr als ~10 Zeilen Konfiguration braucht oder die UI doch verzweigen
muss.

## Annahmen

Die drei Leitbeispiele decken die häufigen Fälle; weitere (Symboltabellen, irrationale Zahlen) folgen
demselben Muster. Details und Prüfwege: [`spec/17-erweiterungen.md`](../spec/17-erweiterungen.md), Handbuchkapitel
[`34-erweiterungen.md`](../handbuch/src/58-erweiterungen.md).
