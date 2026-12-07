# 80 · Spezialkomponenten
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: U7, T4, P2, Q2
Verbindlich: [`spec/11-spezialkomponenten.md`](../../spec/11-spezialkomponenten.md) (COMP-001 bis COMP-021), [ADR-0012](../../adr/ADR-0012-koordinaten.md), [ADR-0013](../../adr/ADR-0013-karte.md), [ADR-0014](../../adr/ADR-0014-tabelle.md), [ADR-0015](../../adr/ADR-0015-painter.md), [ADR-0016](../../adr/ADR-0016-formelrechner.md), [ADR-0017](../../adr/ADR-0017-zahlenfolgen.md), [ADR-0018](../../adr/ADR-0018-multitool.md)

Fünf große Bausteine des Bestands sind in der Anforderung [U7](../../anforderungen.md) ausdrücklich „neu zu denken“: die
Koordinateneingabe, die Kartenansicht, die Tabelle, die Zeichen-Basis für `CustomPainter` und der Formelrechner. Jeder
von ihnen ist heute eine große Klasse oder Datei, die Daten, Logik und Oberfläche vermischt, und deshalb weder testbar
noch austauschbar. Dieses Kapitel erklärt für jeden Baustein, was das Problem ist, wie die Architektur es löst und wie du
vorgehst. Du erfährst auch ehrlich, welche Bausteine der Prototyp wirklich zeigt: Die **Koordinateneingabe** ist
umgesetzt, die **Zahlenfolgen** und das **Multitool** ebenso, **Karte, Tabelle, Painter-Basis und Formelrechner** sind
nur auf dem Papier (Spezifikation und ADR) beschrieben. Das Kapitel unterscheidet das an jeder Stelle, damit du keine
Dateien suchst, die es nicht gibt. Die Tool-Arten erklärt [Kapitel 12](12-tool-modell.md), Erweiterungspunkte
[Kapitel 58](58-erweiterungen.md), Familien [Kapitel 21](21-familien.md), das Koordinaten-HowTo
[Kapitel 23](23-coord-multitool.md).

## 1. Das gemeinsame Muster: Daten im Kern, Zeichnen in der Oberfläche
Alle fünf Bausteine bekommen dieselbe Behandlung, die du schon aus den Tools kennst
([Kapitel 10](10-architektur.md)): Die **Daten und Regeln** stehen als reines Dart im Kern (testbar ohne Flutter,
nutzbar im Server), das **Zeichnen** steht in der App, und alles, was ein **Plugin** braucht, steht hinter einem
Adapter. Dadurch lässt sich ein Baustein ersetzen, ohne dass alle Tools ihn berühren.

```mermaid
%% caption: Das Schnittmuster aller Spezialkomponenten. Datenmodell und Regeln im Kern, Zeichnen in der UI, Plugin hinter einem Adapter.
flowchart TB
  T["Tool-Ordner: liefert Daten"] --> M["Kern gcw_core: Datenmodell und Regeln, reines Dart"]
  M --> W["UI-Baustein in der App: zeichnet das Modell"]
  W --> A["Adapter für Plugins, zum Beispiel Kartenbibliothek"]
  M --> S["Server: nutzt dasselbe Modell, ohne UI"]
```

| Baustein | Problem im Bestand ([`bestand.md`](../../bestand.md), U7) | Architekturlösung | Im Prototyp |
|---|---|---|---|
| Koordinaten | 30 Formate als `part` einer Datei (37 `part`-Zeilen), zentrale Liste, Eingabe-Widget und Parsing vermischt | Format als Definition mit Parser, Formatter und Teilfeldern ([ADR-0012](../../adr/ADR-0012-koordinaten.md)) | **ja**, 4 Formate |
| Karte | `GCWMapView`, 1.241 Zeilen: Layer, Standort, Zeichnen, Import, Persistenz in einer Datei | `MapScene` (Daten) + `MapSurface` (Adapter) + `GcwMap` (Widget) ([ADR-0013](../../adr/ADR-0013-karte.md)) | nein |
| Tabelle | `GCWColumnedMultilineOutput` mit `List<List<Object?>>` und verstecktem Limit 150 | typisiertes `TableData` + `GcwTable` ([ADR-0014](../../adr/ADR-0014-tabelle.md)) | nein |
| Painter | Segmentanzeige als „Vorbild für alles“, Painter im Widget verankert | deklarative `PainterScene` + `GcwPainter` ([ADR-0015](../../adr/ADR-0015-painter.md)) | nein |
| Formelrechner | Parser (29 KB), Painter (30 KB), Widget (33 KB) als `part` der Gruppen-Datei | vier Teile: Parser/AST, Evaluator, Renderer, Editor ([ADR-0016](../../adr/ADR-0016-formelrechner.md)) | nein |

## 2. Koordinateneingabe (umgesetzt)
### 2.1 Was ist das Problem?
Ein Geocacher gibt Koordinaten in vielen Schreibweisen an: Dezimalgrad (`50.02057, 8.20575`), Grad und Dezimalminuten
(`N 50 01.234 E 008 12.345`), Gauß-Krüger und mehr. Im Bestand ist jedes Format ein Stück in einer großen Datei, und ein
neues Format erfordert, zentrale Listen zu ändern. Zusätzlich hängt die Eingabe-Oberfläche am Format. Die Architektur
trennt drei Fragen: Wie **erkennt und liest** man den Text (Parser), wie **schreibt** man eine Koordinate (Formatter), und
**aus welchen Feldern** besteht die Eingabe (Teilfelder). Alle drei sind **Daten eines Formats**
([COMP-001](../../spec/11-spezialkomponenten.md)).

### 2.2 Das Datenmodell im Kern
Im Kern steht eine Klasse, die ein Format beschreibt, `CoordinateFormatInfo`. Sie liegt in
[`coords_types.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/coords_types.dart):

```dart
// packages/gcw_core/lib/src/coords_types.dart
/// Wie ein Text erkannt wird: vollständig oder als Präfix (TL-114).
enum CoordinateParseMode { whole, prefix }

/// Ein Teilfeld eines Formats (EXT-022): Art und Label kommen aus Daten.
final class CoordinatePart {
  final String id;
  final String labelKey;
  final bool numeric;
  const CoordinatePart(this.id, this.labelKey, {this.numeric = false});
}

/// Ein Format: Schlüssel, Titel, Teilfelder, Untertypen und Operationen.
final class CoordinateFormatInfo {
  final String key;
  final String titleKey;
  final List<CoordinatePart> parts;     // leer = freie Texteingabe
  final List<String> subtypes;          // z. B. GK1 bis GK5
  final CoordinateParseMode parseMode;
  final (double, double)? Function(String input) parse;
  final String Function(double lat, double lon) format;
  const CoordinateFormatInfo(this.key, this.titleKey, this.parse, this.format,
      {this.parts = const [], this.subtypes = const [],
       this.parseMode = CoordinateParseMode.whole});
}
```

Drei Sprachdetails für Einsteiger: `(double, double)?` ist ein **Record-Typ** mit zwei Zahlen, `?` heißt „kann `null`
sein“, und `null` bedeutet hier „der Text passt nicht zu diesem Format“. Der Parser **wirft nicht**, er meldet ein
Nichtpassen als `null`. Das ist die Konvention für erwartete Fälle ([Kapitel 40](40-fehler.md)). `String Function(double,
double)` ist ein Funktionstyp: Das Feld `format` hält eine Funktion, die aus zwei Zahlen einen Text macht.

Ein Format ist damit eine **Konstante**: `const CoordinateFormatInfo('coords_dmm', 'coord.dmm', _parseDmm, _formatDec,
parts: _dmmParts, parseMode: CoordinateParseMode.prefix)`. Es gibt keine Klasse je Format und keinen `switch`, der alle Formate
kennt.

### 2.3 Wo stehen die Formate? Beitragsdatei und Generator
Die Formate stehen **im Tool-Ordner** des Koordinaten-Tools, in `tools/coords/coordinate_format/contrib/coordinate_formats.dart`.
Die Datei exportiert eine Liste mit einem festen Namen, den der Generator sucht:

```dart
// packages/gcw_core/lib/tools/coords/coordinate_format/contrib/coordinate_formats.dart
/// Name ist Vertrag mit `tool/gen.dart` – nicht umbenennen.
final List<CoordinateFormatInfo> coordinateFormatsContributions = [
  const CoordinateFormatInfo('coords_dec', 'coord.dec', _parseDec, _formatDec),
  const CoordinateFormatInfo(
    'coords_dmm', 'coord.dmm', _parseDmm, _formatDec,
    parts: _dmmParts,
    parseMode: CoordinateParseMode.prefix,
  ),
  // ... coords_dms und coords_gk
];
```

Der Generator ([Kapitel 15](15-generator.md)) sammelt alle Dateien `contrib/coordinate_formats.dart` unter `tools/**` und
erzeugt die Liste `coordinateFormats` in `format_registry.g.dart`. Dadurch gilt: Ein neues Format ist **ein Eintrag** im
Tool-Ordner, auch aus einem anderen Tool-Ordner heraus (eine zweite Beitragsdatei genügt). Die Spezifikation verlangt,
dass diese Registry generiert wird und keine `part`-Kette entsteht ([COMP-003](../../spec/11-spezialkomponenten.md)). Die
Datei `coords.dart` bietet die Suche `coordinateFormatByKey(key)` und `parseCoordinate(format, input)`. Im Präfix-Modus
(`prefix`) probiert `parseCoordinate` immer kürzere Anfänge des Textes, damit ein Zusatztext hinter der Koordinate
(`N 50 01.234 E 008 12.345 Zusatz`) das Lesen nicht verhindert.

```mermaid
%% caption: Klassen der Koordinatenformate im Kern. Ein Format ist eine Konstante mit Parser, Formatter und Teilfeldern.
classDiagram
  class CoordinateFormatInfo {
    +String key
    +String titleKey
    +List parts
    +List subtypes
    +CoordinateParseMode parseMode
    +parse(String)
    +format(double, double)
  }
  class CoordinatePart {
    +String id
    +String labelKey
    +bool numeric
  }
  class CoordinateParseMode {
    <<enumeration>>
    whole
    prefix
  }
  CoordinateFormatInfo --> CoordinatePart
  CoordinateFormatInfo --> CoordinateParseMode
```

### 2.4 Die Oberfläche liest nur die Daten
Das Eingabe-Widget `GcwCoordinateField` in
[`coordinate_field.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/coordinate_field.dart) kennt **kein einziges Format
namentlich**. Es liest `coordinateFormats` und zeigt eine Formatwahl (Dropdown) und, je nach Format, einen Untertyp
und die Teilfelder:

```dart
// packages/gcw_app/lib/src/fields/coordinate_field.dart (Ausschnitt)
if (format.parts.isEmpty)
  TextField(
    key: ValueKey('field:${field.id}'),
    controller: form.textController(field.id),
    /* ... freie Texteingabe ... */
  )
else
  Wrap(
    children: [
      for (final part in format.parts)
        SizedBox(
          width: part.numeric
              ? GcwMetrics.partMinWidth
              : GcwMetrics.partMinWidthText,
          child: TextField(
            key: ValueKey('field:${field.id}.${part.id}'),
            controller: form.textController('${field.id}.${part.id}'),
            keyboardType: part.numeric ? TextInputType.number : TextInputType.text,
            decoration: InputDecoration(labelText: tr(locale, part.labelKey), isDense: true),
          ),
        ),
    ],
  ),
```

Hat ein Format keine Teilfelder, gibt es ein einziges Textfeld (so bei Dezimalgrad). Hat es Teilfelder, entsteht je
`CoordinatePart` ein Feld mit dem Schlüssel `field:<id>.<teil>` (zum Beispiel `field:input.latDeg`). Zahlfelder sind
schmaler (`96` statt `120`) und zeigen die Zifferntastatur. Ein neues Format braucht also **keine Änderung am Widget**
([UI-Spezifikation UI-160](../../../ui/doc/spec/03-objektkatalog.md): Das Widget enthält keine Formatliste).

Die Auswahl der Feldart passiert im Renderer-`switch` über die `sealed`-Klasse `FieldKind`: `CoordinateFieldKind()`
führt auf `GcwCoordinateField` ([Kapitel 55](55-ui.md)). Für den Kern ist die Koordinate nur ein Textfeld mit den
reservierten Schlüsseln `format` und `subtype` (zusätzlich zu `input`); die Teilfelder setzt die Oberfläche zu einem Text
zusammen, bevor sie die Werte übergibt.

!shots[proto](proto-coord-dmm "Koordinatenformat DMM: Teilfelder vorbefüllt, das Format stammt aus den Einstellungen"; proto-coord-gk "Gauß-Krüger (demo): zweite Auswahl für den Untertyp und Felder East und North")

Das Gauß-Krüger-Format ist im Prototyp ein **Demo-Format**: Es zeigt Untertypen und Teilfelder, rechnet aber nicht um, sondern reicht Rechts- und Hochwert unverändert durch (Ergebnis im Bild: `3500000.000000, 5500000.000000`). Der Code kommentiert das: „Die Umrechnung ist bewusst einfach“.

### 2.5 Tests
Die Koordinaten sind an mehreren Stellen abgesichert. In `family_coords_test.dart` prüft eine Falltabelle die Parser
(`coords_dec`, `coords_dmm`, `coords_dms`, ein ungültiger Text liefert `null`), dazu den Präfix-Modus, Untertypen als Daten,
den Standardfall (ohne `format` gilt sichtbar das **erste** Format) und den Fehlercode `error_coordinate_format` für ein
unbekanntes Format. Im UI-Test `field_renderer_test.dart` füllt ein gespeicherter Wert die Teilfelder (`latDeg` zeigt
`50`) und das Ergebnis lautet `50.020567, 8.205750`; ein zweiter Test zeigt, dass Gauß-Krüger das Untertyp-Feld hat. Ein
Test in `app_test.dart` belegt, dass das **Standardformat aus den Einstellungen** beim Öffnen gilt
([STATE-035](../../spec/03-zustand.md)). Die Spezifikation verlangt je Format Roundtrip- und Ungültig-Tests
([COMP-005](../../spec/11-spezialkomponenten.md)).

### 2.6 Was noch fehlt
* **Auto-Erkennung beim Einfügen** ([COMP-004](../../spec/11-spezialkomponenten.md), UI-159): Der Einfügen-Knopf soll das Format
  des Textes erkennen und bei Mehrdeutigkeit mehrere Treffer zur Auswahl anbieten. Der Prototyp hat keinen solchen Knopf.
  Die Spezifikation sieht dafür Erkennungsmuster in der Format-Definition vor.
* **30 Formate:** Der Prototyp hat vier; die übrigen sind Migrationsarbeit ([Kapitel 85](85-migration.md)).
* Das Datenmodell heißt in Spezifikation und ADR `CoordinateFormat` (mit Erkennungsmuster und Eingabe-Deskriptor); der
  Prototyp nennt es `CoordinateFormatInfo` und hat nur Teilfelder, Untertypen und Parse-Modus.

### 2.7 So legst du ein Koordinatenformat an
Das ausführliche HowTo steht in [Kapitel 23](23-coord-multitool.md). Kurzfassung: (1) Schreibe `parse` und `format`
als Funktionen, die nur Dart brauchen. (2) Lege ein `const CoordinateFormatInfo(...)` mit Schlüssel, Titelschlüssel und
Teilfeldern an. (3) Trage es in die Liste `coordinateFormatsContributions` einer Datei `contrib/coordinate_formats.dart` ein.
(4) Ergänze die Texte (`coord.<name>`, Teilfelder `coord.part.<teil>`) in der `en.arb` des Tool-Ordners. (5) Lasse den Generator
laufen und teste Roundtrip und Ungültiges. Angefasste Dateien: nur Dateien im Tool-Ordner.

## 3. Kartenansicht (Zielbild)
### 3.1 Problem und Idee
`GCWMapView` hat im Bestand 1.241 Zeilen und mischt Kartenlayer (OpenStreetMap, Mapbox mit Token aus `assets/tokens/`),
Standortberechtigung, Marker-Popups, Zeichnen, Datei-Import (GPX, KML, KMZ, JSON) und Persistenz. Man kann sie nicht ohne
echtes Karten-Backend testen, und ein Wechsel der Kartenbibliothek berührt jedes Tool, das eine Karte zeigt. Die
Architektur trennt **was auf der Karte ist** (Daten) von **wie sie gezeichnet wird** (Adapter und Widget)
([COMP-006](../../spec/11-spezialkomponenten.md), [ADR-0013](../../adr/ADR-0013-karte.md)):

| Teil | Aufgabe | Wo |
|---|---|---|
| `MapScene` | Punkte, Linien, Polygone, Kamera, Auswahl: **Daten**, reines Dart | Kern |
| `MapSurface` | Schnittstelle (Adapter) für Kacheln, Zoom, Treffer, Zeichnen | `platform/map/`, Umsetzung `FlutterMapSurface` ebenda |
| `GcwMap` | UI-Baustein, der `MapScene` über eine `MapSurface` zeigt | `ui_kit` |

```mermaid
%% caption: Zielbild der Karte. Das Widget zeigt Daten über einen austauschbaren Adapter, Standort und Import liegen außerhalb.
classDiagram
  class MapScene {
    +List points
    +List lines
    +Camera camera
  }
  class MapSurface {
    <<interface>>
    +render(scene)
    +hitTest(position)
  }
  class FlutterMapSurface
  class FakeMapSurface
  class GcwMap
  MapSurface <|.. FlutterMapSurface
  MapSurface <|.. FakeMapSurface
  GcwMap --> MapScene
  GcwMap --> MapSurface
```

(Die Methodennamen `render` und `hitTest` im Diagramm sind eine Veranschaulichung; die Spezifikation legt sie nicht fest.)

### 3.2 Was daraus folgt
Standort, Token, Persistenz und der GPX/KML-Import liegen **außerhalb** des Karten-Widgets
([COMP-008](../../spec/11-spezialkomponenten.md)). Der Standort ist eine Capability (`Capability.location`): Ohne
Berechtigung zeigt die Karte nur die Punkte. Der Mapbox-Token ist ein öffentlicher Client-Token, der über die Build-Konfiguration (`dart-define`) einkompiliert wird; nur ein öffentlicher (`pk.`) Token darf einkompiliert werden, ein geheimer (`sk.`) nie. Er wird nicht exportiert und liegt nicht in den Einstellungen; ohne Token bleibt OpenStreetMap
([BUILD-023](../../spec/09-build-server.md), [ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)). Der Import ist Tool-Logik im Kern.
Ein Test läuft mit einer **Fake-`MapSurface` ohne Netz** ([COMP-009](../../spec/11-spezialkomponenten.md)).
Tools öffnen die Karte nicht selbst, sondern übergeben eine Anfrage (`MapRequest`) an den Rahmen
([UI-Handbuch: Fachwidgets](ui/48-katalog-fachwidgets.html)). Im Server ist die Karte `omitted`
([COMP-020](../../spec/11-spezialkomponenten.md), [BUILD-011](../../spec/09-build-server.md)).

Der Prototyp enthält **keine Karte**. Für die Migration bedeutet das: Die Karte ist ein Sonderfall, der nicht
automatisch migriert wird ([ADR-0001](../../adr/ADR-0001-rebuild.md), Konsequenzen; [Kapitel 85](85-migration.md)).

## 4. Tabelle (Zielbild)
`GCWColumnedMultilineOutput` bekommt eine `List<List<Object?>>` (im Code steht ein TODO: „Is input data type correctly
defined?“), versteckt ein Zeilenlimit von 150 und mischt Layout, Kopieren und Daten. Die Architektur ersetzt das durch
**`TableData`**: typisierte Spalten (Text, Zahl, Icon) mit Ausrichtung und Gewicht, Zeilen aus Zellen, optional Kopfzeile,
Kopieren je Spalte, Zeile oder alles, Sortierung und ein **ausdrückliches** Zeilenlimit
([COMP-010, COMP-011](../../spec/11-spezialkomponenten.md), [ADR-0014](../../adr/ADR-0014-tabelle.md)). `TableData`
liegt im Kern, `GcwTable` im `ui_kit`.

Warum so? Typen finden Fehler früh: Wer eine Zahl in eine Textspalte schreibt, bekommt einen Compilerfehler statt einer
falschen Ausgabe. Das ausdrückliche Limit verhindert stilles Abschneiden: Wer zu viele Zeilen hat, sieht „mehr anzeigen“
([COMP-011](../../spec/11-spezialkomponenten.md)). Und weil `TableData` reines Dart ist, kann der Server eine Tabelle als
JSON ausgeben, ohne ein Widget zu kennen ([BUILD-009](../../spec/09-build-server.md): `ToolOutput` soll Tabellen kennen).

Das Aussehen und Verhalten legt die UI-Spezifikation fest ([`04-ui-kit.md`](../../../ui/doc/spec/03-objektkatalog.md), Abschnitt 4.2
`GcwTable`): Die Kopfzeile bleibt beim Scrollen stehen (UI-175), ab 20 Zeilen erscheint ein Filter (UI-181), der Zähler zeigt
„M von N Einträgen“ (UI-182), jede Spalte mit `copy: true` erscheint im Menü der Ergebniskarte (UI-183), und bei zu
schmalen Spalten scrollt die Tabelle waagerecht (UI-184). Eine `GcwTable` in einem `GcwResult` zeichnet keine eigene Karte
(UI-171).

Der Prototyp hat eine erste Tabellen-Ausgabe: `TableOutput` im Kern (Spaltenköpfe als Textschlüssel, Zellen als Text),
gezeigt von `GcwTable` mit Sortieren je Spalte. ROT-13 nutzt sie für alle 26 Rotationen ([Kapitel 07, Abschnitt 7.1](07-ui-tool-seite.md)).
Spaltenauswahl, Filter, Export und typisierte Zellen fehlen noch. So ist die Variante eingeführt worden, und so geht es auch
weiter: Eine neue `sealed`-Variante von `ToolOutput` zwingt dich, UI, Server-JSON und Tests anzupassen, weil jeder `switch`
ohne `default` sonst nicht kompiliert ([ARCH-014, ARCH-015](../../spec/18-architekturqualitaet.md), [CHK-040](../../spec/12-checklisten.md)).

## 5. Zeichen-Basis für `CustomPainter` (Zielbild)
Flutter zeichnet eigene Grafiken mit einem `CustomPainter`: einer Klasse, die auf eine Fläche (Canvas) malt. Im Bestand
hat die Segmentanzeige einen eigenen Painter mit Asset-Bildern und je Segmentanzahl ein eigenes Widget; andere Tools
bauen eigene Painter. Die Segmentanzeige wurde so zum Vorbild für alles, was zeichnet. Das Zielbild trennt
([COMP-012](../../spec/11-spezialkomponenten.md), [ADR-0015](../../adr/ADR-0015-painter.md)):

* die **Szene** (`PainterScene`) beschreibt deklarativ, was zu sehen ist: Segmente, Pixel, Raster, Pfade, Trefferzonen;
  sie ist reines Dart im Kern und damit testbar ohne Flutter,
* der **Painter** (`GcwPainter` im `ui_kit`) zeichnet die Szene und liefert Treffer über das Modell,
* **Assets** (Segmentbilder, Symbole) lädt der Asset-Dienst, nicht der Painter.

Sonderfälle (Piet, Nonogramm) behalten eigene Painter, die die Basis erben, aber nicht deren Layout. Die UI-Spezifikation
beschreibt den Baustein `GcwPainterView` (Zeichnung mit Zoom und PNG-Export, 35 Tools). Er verlangt ein
`semanticLabel`, weil ein Bild sonst für Screenreader leer ist
([UI-Handbuch: Fachwidgets](ui/48-katalog-fachwidgets.html)). Das Beispiel aus dem UI-Handbuch (kein Prototyp-Code):

```dart
// WRONG: no description of the picture
GcwPainterView(painter: MorsePainter(m.text.value), size: const Size(400, 120));
// RIGHT: semanticLabel is required for pictures
GcwPainterView(painter: MorsePainter(m.text.value), size: const Size(400, 120), semanticLabel: l10n.morseDrawing);
```

Der Prototyp enthält keinen Painter-Baustein.

## 6. Formelrechner (Zielbild)
Der Formelrechner ist der größte Einzelfall. Im Bestand besteht er aus `formula_parser.dart` (29 KB, reines Dart),
`formula_painter.dart` (30 KB) und einem Widget von 33 KB (`formula_solver_formulas.dart`), das ein `part` der
Gruppen-Datei ist und Oberfläche, Parsen, Koordinatenerkennung und Speichern mischt. Er hat als einzige größere Logik
brauchbare Tests ([`bestand.md`](../../bestand.md), U7). Die Architektur schneidet ihn in vier Teile
([COMP-013](../../spec/11-spezialkomponenten.md), [ADR-0016](../../adr/ADR-0016-formelrechner.md)):

```mermaid
%% caption: Die vier Teile des Formelrechners. Parser und Evaluator sind reines Dart im Kern, Renderer und Editor liegen in der Oberfläche.
flowchart TB
  F["Formeltext"] --> P["Parser: Syntaxbaum, typisierte Fehler"]
  P --> E["Evaluator: Variablen, Koordinaten, Rundung"]
  E --> R["Renderer im ui_kit: Bild, Hervorhebung, Farben"]
  E --> D["Editor und Speicher in der App: Gruppen, Formeln, Werte, Verlauf"]
  P --> R
```

Warum diese Teilung? Ein Parser, der nur Dart braucht, ist mit `dart test` in Millisekunden prüfbar, und der Server
kann Formeln auswerten. Der Renderer bleibt Oberfläche (das Bild ist kein Server-Ergebnis, der Server liefert Werte).
Die bestehenden Parser- und Painter-Tests bleiben das **Sicherheitsnetz** und werden auf die neuen Schnittstellen
portiert ([Kapitel 60](60-tests.md), Abschnitt 9). Alte gespeicherte Formeln müssen weiter parsen: Ein Korpus aus
Altdaten ist **Prüfpflicht** ([COMP-014](../../spec/11-spezialkomponenten.md)). Das Paket `math_expressions` wird nur noch
hinter einem Wrapper genutzt und entfällt, wenn der eigene Parser den Bestand abdeckt
([Kapitel 75](75-abhaengigkeiten.md)). Die UI-Spezifikation beschreibt dazu den Baustein `FormulaText`: farbige Formel mit
Auswahl, Farben aus den Rollen des Themes (Zahl `colorScheme.tertiary`, Operator `colorScheme.secondary`, Variable
`GcwTokens.formulaVariable`, Fehler `colorScheme.error`) und zusätzlich unterstrichene Fehlerstellen, damit sie nicht nur an
der Farbe erkennbar sind ([UI-Handbuch: Fachwidgets](ui/48-katalog-fachwidgets.html)).

Der Prototyp zeigt **keinen** Formelrechner (Annahme Q-08 in [ADR-0016](../../adr/ADR-0016-formelrechner.md)). Das Vorgehen
bei der Migration ist: Parser und Tests zuerst, dann Evaluator, zuletzt Renderer und Editor.

## 7. Zahlenfolgen und Multitool (umgesetzt, kurz)
Die beiden Erweiterungspunkte aus [T4](../../anforderungen.md) sind im Prototyp lauffähig und haben eigene Kapitel:

* **Zahlenfolgen** sind eine Familie (`FamilyBody`): Die Mitglieder stehen als Daten in `members_data.dart`, die
  Funktionen in `members.dart`, und die Abfragen „n-te Zahl“ und „Vorkommen suchen“ entstehen für jede Folge automatisch
  ([COMP-015, COMP-019](../../spec/11-spezialkomponenten.md)). Siehe [Kapitel 21](21-familien.md).
* **Multitool**: ein Decoder ist ein Eintrag in der Mitgliederliste des Multitool-Ordners. Ein Test
  (`members_consistency_test.dart`) sichert, dass Daten und Funktionen dieselben IDs haben. Siehe
  [Kapitel 23](23-coord-multitool.md). Decoder mit Flutter-Abhängigkeit sind Ausnahmen (`CustomBody`), ihre Deklaration
  bleibt im Tool-Ordner ([COMP-017](../../spec/11-spezialkomponenten.md)).
* **Irrationale Zahlen** sind als Datensatz in einer Familienquelle vorgesehen, nicht als je ein Tool
  ([COMP-021](../../spec/11-spezialkomponenten.md)); der Prototyp enthält sie nicht.

## 8. Was zeigt was? Übersicht
| Quelle | Koordinaten | Karte | Tabelle | Painter | Formel |
|---|---|---|---|---|---|
| Spezifikation ([COMP](../../spec/11-spezialkomponenten.md)) | 001 bis 005 | 006 bis 009 | 010, 011 | 012 | 013, 014 |
| ADR | [0012](../../adr/ADR-0012-koordinaten.md) | [0013](../../adr/ADR-0013-karte.md) | [0014](../../adr/ADR-0014-tabelle.md) | [0015](../../adr/ADR-0015-painter.md) | [0016](../../adr/ADR-0016-formelrechner.md) |
| UI-Spezifikation ([04-ui-kit.md](../../../ui/doc/spec/03-objektkatalog.md)) | `GcwCoordinateInput` §3.14, `GcwCoordinateOutput` §4.10 | `GcwMapView` (Katalog 48) | `GcwTable` §4.2 | `GcwPainterView` (Katalog 48) | `FormulaText` (Katalog 48) |
| Prototyp | `coords_types.dart`, `contrib/coordinate_formats.dart`, `coordinate_field.dart` | – | – | – | – |
| Tests im Prototyp | `family_coords_test.dart`, `field_renderer_test.dart` | – | – | – | – |

Der HTML-Prototyp der UI (`refactoring/ui/prototyp/`) ist die Quelle für Rahmen und Tool-Seiten; für die Einzelheiten der
Fachwidgets ist die UI-Spezifikation maßgeblich, in der sie als Bausteine mit Regeln stehen. Ich habe den HTML-Prototyp
nicht auf diese fünf Bausteine einzeln geprüft (unverifiziert).

## 9. Widersprüche und offene Punkte
Bei Widerspruch gilt die Spezifikation. Zu beachten:

| Punkt | Aussage A | Aussage B |
|---|---|---|
| Ablage der Fachwidgets | Spezifikation und ADRs: `GcwMap`, `GcwTable`, `GcwPainter` liegen im `ui_kit` ([COMP-007](../../spec/11-spezialkomponenten.md), ADR-0013 bis 0015) | UI-Handbuch Katalog 48: Fachwidgets liegen **nicht** im `ui_kit`, sondern in `lib/tools/_shared/` (mit Ausnahme der Koordinaten-Hüllen). |
| Namen | [AI-002](../../spec/16-ai.md): kanonisch `GcwMap`/`GcwPainter`/`GcwTable`; `GcwMapView` ist als Synonym unzulässig | UI-Spezifikation nennt `GcwMapView` und `GcwPainterView` |
| Koordinaten-Typ | Spezifikation und ADR-0012: `CoordinateFormat` | Prototyp: `CoordinateFormatInfo` |
| Schlüssel der Teilfelder | UI-Handbuch: „noch offen (W1)“ | Prototyp: `field:<id>.<teil>`, Teil-IDs wie `latDeg` |

## 10. Häufige Fehler
| Fehler | Richtig |
|---|---|
| Ein neues Koordinatenformat bekommt einen `if (format == …)` im Eingabe-Widget. | Alles über `parts`, `subtypes` und `parseMode` als Daten. |
| Ein Parser wirft eine Exception bei einem Tippfehler. | Er liefert `null`; die Logik meldet den Fehler als `Err` mit Code ([Kapitel 40](40-fehler.md)). |
| Die Karte liest den Standort selbst. | Der Standort ist eine Capability und liegt außerhalb des Widgets (COMP-008). |
| Ein Tool baut eine Tabelle aus `List<List<Object?>>`. | `TableData` mit typisierten Spalten (COMP-010). |
| Ein Painter lädt sein Bild selbst. | Der Asset-Dienst lädt, der Painter zeichnet. |
| Zeilenlimit „still“ bei 150. | Limit ausdrücklich und „mehr anzeigen“ (COMP-011). |

## 11. Verweise
Tool-Arten: [Kapitel 12](12-tool-modell.md). Erweiterungspunkte: [Kapitel 58](58-erweiterungen.md). Koordinaten-HowTo:
[Kapitel 23](23-coord-multitool.md). UI-Technik: [Kapitel 55](55-ui.md). Migration: [Kapitel 85](85-migration.md).
UI-Handbuch: [Fachwidgets](ui/48-katalog-fachwidgets.html). Anforderung: [U7](../../anforderungen.md).
