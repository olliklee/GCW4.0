# 11 · Spezialkomponenten

Status: Entwurf (Runde 4) · Datum: 2026-12-01 · Betrifft: U7, T4

## 1. Koordinaten

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| COMP-001 | Jedes Koordinatenformat MUSS eine `CoordinateFormat`-Definition mit Parser, Formatter, Eingabe-Deskriptor und Erkennungsmuster besitzen. | U7, ADR-0012 | `coords_test.dart` |
| COMP-002 | Parser und Formatter MÜSSEN reines Dart im Kern sein; Eingabe-Widgets liegen im `ui_kit`. | P2, ADR-0012 | `imports_test.dart` |
| COMP-003 | Die Format-Registry MUSS generiert werden; `part`-Ketten und zentrale Listen sind unzulässig. | T4 | `generated_test.dart` |
| COMP-004 | Die Auto-Erkennung MUSS die Erkennungsmuster der Definitionen nutzen und mehrere Treffer zur Auswahl anbieten. | U7 | `coords_paste_test.dart` |
| COMP-005 | Jedes Format MUSS Roundtrip- und Ungültig-Tests haben. | Q2 | `coords_test.dart` |

## 2. Karte

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| COMP-006 | Die Karte MUSS als `MapScene` (Daten) + `MapSurface` (Adapter) + `GcwMap` (UI) getrennt sein. | U7, ADR-0013 | `map_test.dart` |
| COMP-007 | `MapSurface` MUSS in `platform/map/` liegen; `MapScene` im Kern. | ADR-0002/0013 | `imports_test.dart` |
| COMP-008 | Standort, Token, Persistenz und GPX/KML-Import MÜSSEN außerhalb des Karten-Widgets liegen. | U7 | Review |
| COMP-009 | Die Karte MUSS mit einer Fake-`MapSurface` ohne Netz testbar sein. | Q2 | `map_test.dart` |

## 3. Tabelle, Painter, Formel

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| COMP-010 | Tabellen MÜSSEN `TableData` (typisierte Spalten/Zellen) nutzen; `List<List<Object?>>` ist unzulässig. | U7, ADR-0014 | `table_test.dart` |
| COMP-011 | ENTFALLEN (siehe ADR-0043): Tabellen haben kein Zeilenlimit; sie werden vollständig ausgegeben (Scrollen im Layout ist kein Limit). | U7, ADR-0043 | `table_test.dart` |
| COMP-012 | Painter MÜSSEN eine deklarative `PainterScene` im Kern von `CustomPainter` trennen. | U7, ADR-0015 | `painter_test.dart` |
| COMP-013 | Der Formelrechner MUSS Parser, Evaluator, Renderer und Editor trennen; Parser/Evaluator sind reines Dart. | U7, ADR-0016 | `formula_test.dart` |
| COMP-014 | Bestandsformeln MÜSSEN weiter parsebar sein; ein Korpus aus Altdaten ist Prüfpflicht. | P5, U7 | `formula_compat_test.dart` |

## 4. Zahlenfolgen und Multitool

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| COMP-015 | Eine Zahlenfolge MUSS eine Definition (Logik, Grenzen, Texte) haben; daraus werden fünf Werkzeuge generiert. | T4, ADR-0017 | `family_test.dart` |
| COMP-016 | ENTFALLEN (siehe TOOL-020): Multitool-Einträge sind dort geregelt. | T4, ADR-0018 | – |
| COMP-017 | Decoder mit UI-Abhängigkeit MÜSSEN als CustomBody-Ausnahme geführt werden; ihre Deklaration bleibt im Tool-Ordner. | T4 | `exceptions_test.dart` |
| COMP-018 | Jede Spezialkomponente MUSS einen Test mit Beispieldaten und einen Fehlerfall haben. | Q2 | `spec_component_test.dart` |
| COMP-019 | Zahlenfolgen-Titel MÜSSEN aus einem Template plus Mitgliedsnamen erzeugt werden; 5 × 37 Einzelschlüssel sind unzulässig. | T4, ADR-0017 | `family_test.dart` |
| COMP-020 | Symboltabellen sind UI-only und werden nicht exponiert (`omitted`); Bilder bleiben in der App. | P2, ADR-0030 | `schema_test.dart` |
| COMP-021 | Irrationale Zahlen MÜSSEN als Datensatz (Name, Symbol, Wert, Nachkommastellen) in einer Familienquelle liegen; je Zahl ein eigenes Tool oder Widget ist unzulässig. | T4 | `family_test.dart` |
