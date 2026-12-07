# 58 · Erweiterungspunkte im Überblick
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: T1, T2, T3, T4, U1
Verbindlich: [`spec/17-erweiterungen.md`](../../spec/17-erweiterungen.md) (EXT-001 bis EXT-041), [`spec/02-tool.md`](../../spec/02-tool.md) (TOOL-001, TOOL-005, TOOL-028, TOOL-029, TOOL-031), [ADR-0036](../../adr/ADR-0036-erweiterungspunkte.md), [ADR-0033](../../adr/ADR-0033-body-varianten.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

**Worum es geht und was du danach kannst.** Issue #130 verlangt das Plugin-Prinzip „auch im Kleinen“: Eine neue Zahlenfolge,
ein neues Koordinatenformat, ein neuer Multitool-Eintrag, eine neue Einheit oder eine weitere Konstante soll **eine
Definition** sein und keine Änderung an vielen Stellen ([T1](../../anforderungen.md), [T4](../../anforderungen.md)). Dieses Kapitel
ist die Landkarte dazu. Es hilft dir bei der Frage „Wohin gehört das, was ich hinzufügen will?“, nennt alle Erweiterungspunkte
des Prototyps in einer Tabelle, erklärt die vier Beitragsarten A bis D und sagt ehrlich, was **keine** Erweiterung für
Beitragende ist (neue Feldarten, neue Body-Varianten). Die Schritt-für-Schritt-Anleitungen stehen in den Kapiteln
[20](20-neues-tool.md), [21](21-familien.md), [22](22-symboltabellen.md), [23](23-coord-multitool.md) und
[24](24-daten-erweiterungen.md). Hier findest du nur den Weg dorthin.

## 1. Entscheidungsbaum

Beantworte die Fragen von oben nach unten. Der erste Treffer ist deine Antwort.

```mermaid
%% caption: Entscheidungsbaum: Wohin gehört das, was ich hinzufügen will
flowchart TB
  start["Ich will etwas hinzufügen"] --> q1{"Braucht es eine eigene Seite mit eigener Bedienung"}
  q1 -->|"ja"| q2{"Genügen die vorhandenen Feldarten"}
  q1 -->|"nein"| q4{"Gehört es zu einer bestehenden Sammlung"}
  q2 -->|"ja"| tool["Neues Tool: Kapitel 20"]
  q2 -->|"nein"| q3{"Fehlt eine Eingabeart oder eine ganze Darstellung"}
  q3 -->|"Eingabeart"| field["Neue Feldart: Kern, App, Server gemeinsam"]
  q3 -->|"Darstellung"| custom["CustomBody oder neue Body-Variante"]
  q4 -->|"Zahlenfolge oder anderes Mitglied"| fam["Familienmitglied: Kapitel 21"]
  q4 -->|"Decoder oder Koordinatenformat"| dec["Decoder und Format: Kapitel 23"]
  q4 -->|"Einheit, Konstante, Alphabet"| data["Datenbeitrag: Kapitel 24"]
  q4 -->|"Symboltabelle"| sym["Tabellenordner: Kapitel 22"]
  q4 -->|"keine passt"| newpt["Neuer Erweiterungspunkt: erst EXT-021"]
```

Die Zweige im Einzelnen:

| Ergebnis | Wann | Wohin | Wie viele zentrale Dateien |
|---|---|---|---|
| **Neues Tool** | eigene Eingaben und eigene Seite; jede Eingabe lässt sich mit einer vorhandenen Feldart beschreiben | ein Ordner `tools/<kategorie>/<tool_id>/` ([Kapitel 20](20-neues-tool.md)) | keine |
| **Familienmitglied** | gleiche Bedienung wie ein vorhandenes Familien-Tool (Zahlenfolgen) | `members_data.dart` und `members.dart` dieses Tools ([Kapitel 21](21-familien.md)) | keine |
| **Beitrag zu einem Erweiterungspunkt** | Format, Decoder, Einheit, Konstante, Alphabet (Abschnitt 2) | Beitragsdatei oder Mitgliederdateien ([Kapitel 23](23-coord-multitool.md), [Kapitel 24](24-daten-erweiterungen.md)) | keine |
| **Symboltabelle** | Daten und Bilder, keine eigene Logik | Ordner `symbol_tables/<key>/` (Zielbild, [Kapitel 22](22-symboltabellen.md)) | keine |
| **Neue Feldart** | eine Eingabeart, die es nicht gibt (zum Beispiel ein Datum) | `src/fields.dart` plus Renderer und OpenAPI (Abschnitt 4) | **drei**, bewusst |
| **CustomBody / neue Body-Variante** | eine Bedienung, die als Daten nicht abbildbar ist (Karte, Zeichenfläche) | Zielbild: View in `gcw_app`, Eintrag in der Ausnahmenliste (Abschnitt 4) | einzeln, bewusst |
| **Neuer Erweiterungspunkt** | eine Sammlung mit gleichartiger Interaktion, die noch keine ist | zuerst Tabelle und ADR ([EXT-021](../../spec/17-erweiterungen.md)), dann Code | Generator plus Typdatei, selten |

Wenn du zwischen „neues Tool“ und „Familienmitglied“ schwankst, hilft die Faustregel: **Gleiche Bedienung heißt Mitglied, andere
Bedienung heißt eigenes Tool** ([EXT-015](../../spec/17-erweiterungen.md), [EXT-018](../../spec/17-erweiterungen.md)). „n-te Zahl“ und „Vorkommen
suchen“ sind für alle Zahlenfolgen gleich. Eine Folge, bei der man einen Bereich ausgeben will, bräuchte eine andere Bedienung, also eine
zweite Familie oder ein eigenes Tool.

## 2. Alle Erweiterungspunkte des Prototyps

Ein **Erweiterungspunkt** ist eine fachliche Sammlung mit **gleichartiger Interaktion**. Die Darstellung wird einmal generisch gebaut,
und ein Eintrag ist nur noch Daten, Schema oder eine Funktion. „Gleichartig“ ist die Bedingung, nicht „gleiche Domäne“
([`spec/17-erweiterungen.md`](../../spec/17-erweiterungen.md), Entscheidung [ADR-0036](../../adr/ADR-0036-erweiterungspunkte.md)).

| Erweiterungspunkt | Vertragstyp im Kern | Eintrag liegt in | Wer sammelt | Art | Im Prototyp | Anleitung |
|---|---|---|---|---|---|---|
| Koordinatenformate | `CoordinateFormatInfo` (`key`, `titleKey`, `parts`, `subtypes`, `parseMode`, `parse`, `format`) | `tools/**/contrib/coordinate_formats.dart` | **Generator** (`coordinateFormats`) | B, C | ja | [Kapitel 23](23-coord-multitool.md) |
| Zahlenfolgen | `Choice` und `SequenceFunction` (`n` zu Wert); Abfragen im Vertrag | `number_sequences/members_data.dart` + `members.dart` | Definition liest die Daten (`numberSequenceMembers`, `numberSequenceFunctions`) | A, C | ja | [Kapitel 21](21-familien.md) |
| Multitool-Decoder | `Choice` und `Decoder` (`String` zu `String`) | `multi_tool/members_data.dart` + `members.dart` | Definition liest die Daten (`multiToolMembers`, `multiToolDecoders`) | A, C | ja | [Kapitel 23](23-coord-multitool.md) |
| Einheiten | `UnitCategory`, `UnitInfo` (`factor`, `offset`) | `tools/**/contrib/unit_categories.dart` | **Generator** (`unitCategories`) | A | ja | [Kapitel 24](24-daten-erweiterungen.md) |
| Konstanten | `ConstantInfo` | `tools/**/contrib/constants.dart` | **Generator** (`constants`) | A | ja | [Kapitel 24](24-daten-erweiterungen.md) |
| Alphabete | `AlphabetInfo` (Zeichen zu Wert) | `tools/**/contrib/alphabets.dart` | **Generator** (`alphabets`) | A | ja | [Kapitel 24](24-daten-erweiterungen.md) |
| Symboltabellen | Ordner mit `config.file` | `symbol_tables/<key>/` | Generator (`symbol_tables.g.dart`, Zielbild) | A | nur Asset-Port und Fehlerarten | [Kapitel 22](22-symboltabellen.md) |
| Irrationale Zahlen | `IrrationalConstant` (Name, Symbol, Wert, Stellen) | Familienquelle | Familienliste | A | nein (Zielbild) | siehe [Kapitel 80](80-spezial.md) |
| Prüfziffern und Basen | `CheckDigitMember`, `BaseMember` (Parameter) | Familienquelle | Familienliste | A | nein (Zielbild) | siehe [Kapitel 80](80-spezial.md) |

Die ersten sechs Zeilen kannst du am Prototyp ausprobieren. Dass **Tools** selbst ebenfalls so gesammelt werden (Ordner mit `run.dart`
zählt, `toolDefinitions` und `toolEntries` entstehen im Generator), ist die Grundform dieses Prinzips ([Kapitel 15](15-generator.md)).

Zwei Muster, wie eine Sammlung ihre Einträge findet:

| Muster | Beispiel | Vorteil | Preis |
|---|---|---|---|
| **Beitragsdateien**, vom Generator gesammelt | Formate, Einheiten, Konstanten, Alphabete | Beiträge aus mehreren Tool-Ordnern; die Reihenfolge folgt dem Pfad ([TOOL-035](../../spec/02-tool.md)) | der Generator muss laufen (nach jedem Eintrag wegen der Texte) |
| **Datendatei** im Tool | Zahlenfolgen, Decoder | die Mitglieder gehören zu einem Tool, die Definition bleibt logikfrei ([TOOL-023](../../spec/02-tool.md)) | zwei Dateien müssen gleiche IDs führen; ein Test prüft das ([EXT-037](../../spec/17-erweiterungen.md)) |

```mermaid
%% caption: Zwei Wege zur Sammlung: Generator für Beiträge aus Ordnern, Datendatei für Mitglieder eines Tools
flowchart TB
  b1["Weg 1: contrib/unit_categories.dart"] --> g["tool/gen.dart"]
  b2["Weg 1: contrib/constants.dart"] --> g
  g --> reg["Weg 1: registry.g.dart je Punkt"]
  d1["Weg 2: members_data.dart Daten"] --> def["definition.dart"]
  d2["Weg 2: members.dart Funktionen"] --> run["run.dart"]
  t["members_consistency_test"] --> d1
  t --> d2
  reg --> use["Tools, Renderer, Server"]
  def --> use
  run --> use
```

## 3. Die Beitragsarten A bis D

Die Beitragsart sagt, **wie viel** du mit einem Eintrag beschreibst. Je weiter nach unten, desto mehr Verhalten steckt dahinter
([`spec/17-erweiterungen.md`](../../spec/17-erweiterungen.md), Abschnitt 1):

| Art | Was ergänzt wird | Beispiel | Darf die Oberfläche geändert werden? | Regel |
|---|---|---|---|---|
| **A · Daten** | ein Eintrag mit Werten und Parametern | eine Einheit, eine Konstante, ein Alphabet, eine Zahlenfolge als Liste | nein | [EXT-008](../../spec/17-erweiterungen.md) |
| **B · Schema** | `parts` (Teilfelder) im Eintrag; die Maske entsteht aus Daten | ein Koordinatenformat mit Teilfeldern | nein | [EXT-009](../../spec/17-erweiterungen.md), [EXT-013](../../spec/17-erweiterungen.md) |
| **C · Verhalten** | eine Funktion (`parse`, `format`, `run`, `compute`) plus Eintrag | ein Decoder, eine Folgenfunktion, `parse` eines Formats | nein | [EXT-010](../../spec/17-erweiterungen.md) |
| **D · eigene Interaktion** | **kein** Erweiterungspunkt: ein eigenes Tool | Karte, Formelrechner, Zeichenfläche | Code im Tool, nicht im Kern | [EXT-018](../../spec/17-erweiterungen.md), [EXT-020](../../spec/17-erweiterungen.md) |

Die Spalte „Art“ in der Tabelle aus Abschnitt 2 ist genau diese Einteilung. Ein Format ist B und C (Teilfelder **und** `parse`), eine
Zahlenfolge A (als Liste) oder C (als Funktion, wie im Prototyp). Entscheidend ist die Folge: Bei A bis C **bleibt die Oberfläche
unverändert**. Braucht ein Eintrag etwas, das sich nicht als `parts` oder Funktion beschreiben lässt, ist es **Art D**, also ein eigenes
Tool, dessen View in `gcw_app` liegt ([EXT-018](../../spec/17-erweiterungen.md)). Ein `builder` mit Widget-Code **in** den flutterfreien Kern zu
legen, ist verboten ([EXT-019](../../spec/17-erweiterungen.md), [EXT-020](../../spec/17-erweiterungen.md)).

## 4. Die eine Regel

> Ein neuer Eintrag berührt nur seine Eintragsdateien, seine Texte und seine Tests, nie die Oberfläche, den Router, eine zentrale
> Liste oder die `pubspec.yaml`. Die Oberfläche unterscheidet nie per `switch` über Eintragsschlüssel.

(Sinngemäß aus [EXT-005](../../spec/17-erweiterungen.md), [EXT-008](../../spec/17-erweiterungen.md) und [EXT-030](../../spec/17-erweiterungen.md).) Drei Mechanismen setzen sie durch:

1. **Der Generator** für alles, was über Ordner verteilt ist (Tools, Formate, Einheiten, Konstanten, Alphabete, Texte).
2. **Eine Datendatei je Sammlung** für alles, was in einem Tool gebündelt ist (`members_data.dart`).
3. **Konsistenztests**, die eine vergessene Seite sofort rot machen (`registry_coverage_test.dart`, `members_consistency_test.dart`,
   `architecture_test.dart`, [Kapitel 60](60-tests.md)).

**Warum ist das kein „versteckter Generator“?** Der Autor von Issue #130 sieht einen Generator, der nur eine versteckte Registry
erzeugt, nicht als Lösung („aus den Augen, aus dem Sinn“). Der Generator hier ist anders gebaut: Er läuft im Setup und vor jedem Test
automatisch, seine Ausgabe wird **nicht eingecheckt** ([TOOL-010](../../spec/02-tool.md), [ADR-0040](../../adr/ADR-0040-generierte-dateien.md)),
und er ersetzt Pflegearbeit (keine Liste von 800 Tools, keine 386 Asset-Zeilen). Wo er nicht nötig ist, gibt es ihn nicht:
Die Mitglieder einer Familie stehen in einer Datei, die das Tool selbst liest.

### Was ein Eintrag automatisch bekommt

| Fähigkeit | Format | Zahlenfolge/Mitglied | Decoder | Einheit, Konstante, Alphabet | Tool |
|---|---|---|---|---|---|
| in der Oberfläche auswählbar | ja | ja | ja | ja | ja (Liste und Suche) |
| REST und OpenAPI-Enum | ja (`format`) | ja (`member`) | ja (`decoders`) | ja (Feld mit Enum) | ja (Pfad `/tools/<id>`) |
| Fehler bei unbekanntem Schlüssel | `error_coordinate_format` | `error_member_unknown` | `error_choice_unknown` | `error_choice_unknown` | 404 `unknown_tool` |
| Test, der Vergessenes findet | `registry_coverage_test` | `members_consistency_test` | `members_consistency_test` | `registry_coverage_test` | `registry_coverage_test` |

(Die Fehlercodes stammen aus `validateValues` in [`fields.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/fields.dart), das 404 aus
[`server.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/lib/server.dart).) Deeplinks zu Familienmitgliedern stehen in [Kapitel 21](21-familien.md).

## 5. Grenzen: was **keine** Erweiterung ist

### 5.1 Neue Feldarten

Die Feldarten (`TextFieldKind`, `IntegerFieldKind`, …) sind eine **geschlossene** Liste: `FieldKind` ist `sealed`. Eine neue Feldart ist
keine Beitragsdatei. Sie ändert den Kern und die Außenschichten **gemeinsam**, und das ist Absicht ([ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)):
Der Compiler findet jede Stelle, die einen `switch` über `FieldKind` hat, und bricht den Build, bis jeder Fall behandelt ist. Eine
vergessene Stelle kann nicht mehr passieren. Du fasst bewusst drei Orte an:

| Ort | Datei | Aufgabe |
|---|---|---|
| Kern | `packages/gcw_core/lib/src/fields.dart` | neue Klasse und ein Fall in der Prüfung (`_check`) |
| App | `packages/gcw_app/lib/src/fields/field_renderer.dart` | der Fall im `switch` von `buildField` |
| Server | `packages/gcw_server/lib/src/openapi.dart` | der Fall in `fieldSchema` |

Dazu kommen Tests und die Spezifikation ([UI-023](../../spec/05-ui.md)); weitere `switch` über `FieldKind` (etwa die Wertesammlung
in `tool_form.dart`) meldet der Compiler selbst. Das Gleiche gilt für eine neue `ToolOutput`-Variante:
UI, Server-JSON, Tests und Handbuch gemeinsam anpassen, `switch` **ohne** `default` ([CHK-040](../../spec/12-checklisten.md)). Der Aufwand ist
absichtlich spürbar, damit Feldarten selten wachsen.

### 5.2 CustomBody und neue Body-Varianten

Der Prototyp kennt nur zwei Bodies: `FormBody` und `FamilyBody` ([Kapitel 12](12-tool-modell.md)). Das Zielbild ergänzt Datenvarianten für
Karte, Zeichenfläche, Tabelle, Datei und Editor ([TOOL-005](../../spec/02-tool.md)) und für den **Rest** einen `CustomBody` mit eigener View in
`gcw_app`. Er muss in einer Ausnahmenliste stehen, die höchstens 15 Tools lang sein darf und im Test geprüft wird
([TOOL-028, TOOL-029](../../spec/02-tool.md), Zielbild). Jedes Tool, das du als `CustomBody` baust, ist ein Antrag an die Maintainer, weil es die
einheitliche Oberfläche verlässt ([ADR-0033](../../adr/ADR-0033-body-varianten.md)).

### 5.3 Ein neuer Erweiterungspunkt

Wenn **keiner** der Punkte passt und mehrere gleichartige Einträge zu erwarten sind, wird ein neuer Punkt angelegt. Die Spezifikation verlangt
zuerst die Dokumentation: Tabelle und ADR zuerst, **dann** Code ([EXT-021](../../spec/17-erweiterungen.md)). Im Prototyp kostet der Code vier Dinge:

1. eine Zeile in der Tabelle `_extensionPoints` in [`tool/gen.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/tool/gen.dart) (Typname, Typdatei, Listenname, Ausgabedatei);
2. die Typdatei in `packages/gcw_core/lib/src/`;
3. ein Export der generierten Liste in `packages/gcw_core/lib/gcw_core.dart`;
4. eine Zeile in der Punktetabelle von [`registry_coverage_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/registry_coverage_test.dart).

Ein neuer **Eintrag** braucht keinen dieser Schritte. Das ist der Unterschied zwischen Erweitern und Umbauen.

### 5.4 Große Daten

Sammlungen mit sehr großen Daten (Primzahltabellen, Stellen von π) gehören als **Asset** in den Tool-Ordner und nicht als Dart-Literal
([EXT-026](../../spec/17-erweiterungen.md), [TOOL-021](../../spec/02-tool.md), [Kapitel 22](22-symboltabellen.md)). Der Bestand hat Konstantenlisten von
rund einem Megabyte als Quelltext ([Bestandsaufnahme](../../bestand.md)); im Neubau gilt die Grenze von 100 KB je Datei.

### 5.5 Unterschiede zwischen Prototyp und Spezifikation

Der Prototyp setzt nicht jede Zeile der Vertragstabelle um. Maßgeblich für den Prototyp ist der Code, für das Zielbild die Spezifikation:

| Stelle | Spezifikation | Prototyp |
|---|---|---|
| Koordinatenformat | `priority`, `exclusive`, typisierte Teilfelder ([EXT-022](../../spec/17-erweiterungen.md)) | `parts` mit `numeric: true/false`, kein `priority`, kein `exclusive` |
| Reihenfolge der Beiträge | explizit über `order` ([EXT-032](../../spec/17-erweiterungen.md)) | nur Pfadreihenfolge ([TOOL-035](../../spec/02-tool.md)); `UnitCategory` und `ConstantInfo` haben kein `order` |
| Decoder | liefert `ToolOutput`, Optionen, Presets ([EXT-027, EXT-028, EXT-035](../../spec/17-erweiterungen.md)) | `String` zu `String`, nur Standardoptionen |
| Mitglieder in der Suche | ein Treffer je Mitglied ([EXT-034](../../spec/17-erweiterungen.md)) | die Suche findet das Tool über Titel und `keywords` |

## 6. Wie es weitergeht

Willst du etwas bauen, gehst du in das Kapitel aus der Tabelle in Abschnitt 1. Willst du verstehen, **warum** die Architektur so
gebaut ist, liest du [Kapitel 10](10-architektur.md) und [Kapitel 16](16-architektur-qualitaet.md). Die Reihenfolge, in der du vorgehen
solltest, wenn du noch kein Tool kennst: zuerst [Kapitel 20](20-neues-tool.md) (ein Tool von null), dann der passende Beitrag.
