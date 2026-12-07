# 17 · Erweiterungspunkte (Plugin-Konzept)

Status: Entwurf (Runde 6) · Datum: 2026-12-01 · Betrifft: T1, T2, T3, T4, U1, P2

Ein **Erweiterungspunkt** ist eine fachliche Sammlung mit **gleichartiger Interaktion**; die
Darstellung wird einmal generisch gebaut. „Gleichartig“ ist die Bedingung – nicht „gleiche Domäne“.
Beispiele: Koordinatenformate, Zahlenfolgen, Multitool-Decoder, irrationale Zahlen, Symboltabellen,
Prüfziffern-Familien. Entscheidung: **ADR-0036**.

## 1. Beitragsarten und Verträge

| Art | Was ergänzt wird | UI-Datei ändern? |
|---|---|---|
| **A – Daten** | Eintrag mit Werten/Parametern | nein |
| **B – Schema** | `parts` (Teilfelder) im Eintrag | nein (Maske entsteht aus Daten) |
| **C – Verhalten** | `parse`/`format`/`run`/`compute` | nein |
| **D – Eigene Interaktion** | **kein** Erweiterungspunkt: eigenes Tool (EXT-018) | Code im Tool, nicht im Kern |

| Erweiterungspunkt | Vertragstyp (Kern) | Eintrag liegt in | Provider | typische Art |
|---|---|---|---|---|
| Koordinatenformate | `CoordinateFormatInfo` (key, titleKey, parts, parse, format, subtypes, priority, exclusive) | `tools/**/contrib/coordinate_formats.dart` | generiert (`coordinateFormats`) | B/C |
| Zahlenfolgen | `Choice` + `SequenceFunction` (`n → Wert`); Abfragen „n-te Zahl“/„Vorkommen“ im Vertrag | `number_sequences/members_data.dart` + `members.dart` | `numberSequenceMembers`, `numberSequenceFunctions` | A/C |
| Multitool | `Choice` + `Decoder` (`String → String`) | `multi_tool/members_data.dart` + `members.dart` | `multiToolMembers`, `multiToolDecoders` | A/C |
| Einheiten | `UnitCategory` / `UnitInfo` (factor, offset) | `tools/**/contrib/unit_categories.dart` | generiert (`unitCategories`) | A |
| Konstanten | `ConstantInfo` | `tools/**/contrib/constants.dart` | generiert (`constants`) | A |
| Alphabete | `AlphabetInfo` (Zeichen → Wert) | `tools/**/contrib/alphabets.dart` | generiert (`alphabets`) | A |
| Irrationale Zahlen | `IrrationalConstant` (name, symbol, value, digits) | Familienquelle | Familienliste | A |
| Symboltabellen | Ordner + `config.file` | `symbol_tables/<key>/` | generiert (`symbol_tables.g.dart`) | A |
| Prüfziffern/Basen | `CheckDigitMember` / `BaseMember` (Parameter) | Familienquelle | Familienliste | A |

## 2. Regeln

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| EXT-001 | Ein Erweiterungspunkt MUSS einen **typisierten Vertrag** im Kern haben; die UI kennt nur diesen Typ. | T4, ADR-0036 | `extension_test.dart` |
| EXT-002 | Jeder Eintrag MUSS im **Ordner des Erweiterungspunkts** liegen; eine zentrale Liste ist unzulässig. | T1 | `imports_test.dart` |
| EXT-003 | Die Registrierung MUSS **generiert** werden (TOOL-031); Handarbeit an generierten Dateien ist unzulässig. | T2 | `generated_test.dart` |
| EXT-004 | Die UI MUSS die Einträge über eine **Provider-Funktion/Liste** lesen; eine eingebaute Liste im Widget ist unzulässig. | U1 | Review, `imports_test.dart` |
| EXT-005 | Die UI DARF NICHT über Format-/Mitgliedsschlüssel `switch`en; UI-Code gehört nicht in den Kern (EXT-018/020). | T4 | `forbidden_api_test.dart` |
| EXT-006 | Schlüssel MÜSSEN stabile Strings sein (Persistenz, Deeplink, Server). Ein Enum DARF die Implementierungsart beschreiben, nie die Identität. | U2, P3 | `key_test.dart` |
| EXT-007 | Schlüssel MÜSSEN innerhalb eines Erweiterungspunkts eindeutig sein; ein Test prüft das. | T4 | `extension_test.dart` |
| EXT-008 | Eine **Daten-Erweiterung** (Art A) DARF nur die Eintragsdatei, Textschlüssel und einen Test berühren. | T1 | Review, `touch_test.dart` |
| EXT-009 | Eine **Schema-Erweiterung** (Art B) ergänzt `parts` im Eintrag; die UI rendert sie generisch. Eine UI-Datei wird dabei nicht geändert. | T4 | `coord_widget_test.dart` |
| EXT-010 | Eine **Verhaltens-Erweiterung** (Art C) besteht aus genau einer Funktion (parse/run/compute) plus einem Eintrag; die UI bleibt unverändert. | T4 | Review |
| EXT-011 | Jeder Eintrag MUSS durch einen Test erreichbar sein (Smoke je Eintrag, generiert). | Q2 | `extension_smoke_test.dart` |
| EXT-012 | Koordinatenformate MÜSSEN als geordnete Liste vorliegen; die Reihenfolge ist die Auto-Erkennung beim Einfügen. | ui:TL-114 | `coord_test.dart` |
| EXT-013 | Koordinaten-Teilfelder MÜSSEN aus `parts` generisch entstehen; ein eigenes Widget je Format ist unzulässig; eigene Interaktion ⇒ eigenes Tool (EXT-018). `priority` und `exclusive` für die Auto-Erkennung sind Zielbild. | ui:TL-116–118 | `field_renderer_test.dart` (Teilfelder) |
| EXT-014 | Eine Zahlenfolge MUSS ihre Quelle nach EXT-025 tragen (Liste, Formel oder iterativ); die View ist für alle Mitglieder **einer Familie** gleich. | T4 | `family_test.dart` |
| EXT-015 | Unterschiedliche Bedienmuster (n-te Zahl, Bereich, Prüfen …) MÜSSEN **getrennte Familien** sein, nicht Sonderfälle einer View. | ui:TL-42 | Review |
| EXT-016 | Ein Multitool-Decoder MUSS nach TOOL-020 als `Choice` (Daten) plus `Decoder`-Funktion vorliegen; eine zweite Liste ist unzulässig. | T4, ADR-0042 | `members_consistency_test.dart` |
| EXT-017 | Irrationale Zahlen, Symboltabellen und Prüfziffern MÜSSEN demselben Muster folgen (Vertrag + Provider + generierte Registrierung). | T4 | Review |
| EXT-018 | Braucht ein Eintrag eine **eigene Interaktion**, die nicht als `parts` abbildbar ist, MUSS er ein eigenes Tool (Body/CustomBody) werden; das ist zu dokumentieren. | T1, ADR-0033 | Review |
| EXT-019 | Der Vertrag MUSS **`parts`** (Schema) führen; die UI MUSS daraus generisch rendern. Ein `builder` gehört NICHT in den flutterfreien Kern (siehe EXT-018). | U1, P2 | `extension_test.dart` |
| EXT-020 | UI-Code DARF NICHT im Kern liegen; braucht ein Eintrag eigene Interaktion, wird er ein eigenes Tool (EXT-018) mit View in `gcw_app`. | T1, P2 | `imports_test.dart` |
| EXT-021 | Neue Erweiterungspunkte MÜSSEN in der Tabelle und in ADR-0036 ergänzt werden, bevor Code entsteht. | T4 | Review |
| EXT-022 | Im Zielbild MÜSSEN Koordinaten-Teilfelder typisiert sein (Hemisphäre, Ganzzahl, Dezimal, Text) inklusive Grenzen, Zeichensatz, Nachkommastellen und Fokus-Sprung; der Prototyp kennt nur `numeric: bool`. | ui:TL-118/119 | Review (Zielbild) |
| EXT-023 | Ein Format MUSS Untertypen mit Default führen können (z. B. GK1–GK5). Ellipsoid und Genauigkeit sind Parameter von `format(...)` bzw. Nutzereinstellungen; API-Schlüssel sind keine Format-Metadaten (ADR-0043). | ui:TL-117, ADR-0043 | `coord_subtype_test.dart` |
| EXT-024 | Ein Format MUSS zwei Parse-Modi anbieten: **ganze Eingabe** und **Präfix**; die Listenreihenfolge ist die Auto-Erkennung, exklusive Standardformate sind markiert. | ui:TL-114 | `coord_parse_test.dart` |
| EXT-025 | Ein Folgenmitglied MUSS eine `SequenceFunction` (`n → Wert`) sein; Liste, Formel oder Iteration sind Implementierungen davon. Monotonie ist Voraussetzung für „Vorkommen suchen“ und MUSS je Mitglied stimmen. | T4, ADR-0042 | `family_coords_test.dart` |
| EXT-026 | Wertelisten über 100 KB oder 20.000 Werten MÜSSEN als Asset geliefert werden, nicht als Dart-Literal (TOOL-021). | T6 | `assets_test.dart` |
| EXT-027 | Multitool-Optionen MÜSSEN als Schema (Name, Typ, Default, Auswahlliste, Schlüssel-/Alphabetmodus) im Eintrag stehen; eine zentrale Default-Map ist unzulässig. | T4 | `multitool_options_test.dart` |
| EXT-028 | Im Zielbild MUSS ein Decoder `ToolOutput` liefern (inkl. Bild/Bytes, ADR-0020); der Prototyp nutzt `String → String`. | P2 | Review |
| EXT-029 | Nutzerkonfigurationen des Multitools MÜSSEN als `MultiToolInstance` (Mitglieds-ID, Optionswerte, stabile Instanz-ID) im `KeyValueStore` liegen; derselbe Decoder DARF mehrfach instanziiert werden. | U2, U4 | `multitool_instance_test.dart` |
| EXT-030 | Ein Architekturtest MUSS zentrale handgeschriebene Listen und `switch` über Schlüssel verbieten (nicht nur `switch`), damit „neue Sache = ein Eintrag“ messbar bleibt. | T4 | `architecture_test.dart` |
| EXT-031 | Die Migration MUSS alte Mitglieds-IDs (185 Registry-Einträge), Multitool-Prefs und Koordinaten-Voreinstellungen auf die neuen Erweiterungsschlüssel abbilden; die Zuordnung ist eine Tabelle. | P5 | `migration_test.dart` |
| EXT-032 | Erweiterungspunkte MÜSSEN eine explizite Reihenfolge (`order`, sonst `id`) liefern; der Generator übernimmt sie unverändert. | T3 | `generated_test.dart` |
| EXT-033 | Ein Familienmitglied MUSS ohne eigenen Registry-Eintrag erreichbar sein: Deeplink `/tool/<familie>/<member>` (auch `?member=`), Alias `<familie>_<member>` automatisch, Persistenz mit `member` als Wert. | P3, U2 | `family_deeplink_test.dart` |
| EXT-034 | Der Suchindex MUSS je Mitglied einen Treffer mit zusammengesetztem Titel (Familie + Mitglied) und Schlüsselwörtern enthalten; ein separater Tool-Eintrag ist unzulässig. | U5 | `search_index_test.dart` |
| EXT-035 | Multitool-Einträge MÜSSEN Presets (Name + Optionswerte) und eine Reihenfolge (`order`) führen; Presets sind Daten, keine Sonderfälle in der UI. | T4 | `multitool_presets_test.dart` |
| EXT-036 | Familien DÜRFEN keine `subRoutes` haben; der zweite Pfadabschnitt ist das Mitglied. Tools mit `subRoutes` DÜRFEN keine `FamilyBody`-Familie sein. | NAV-019, TOOL-027 | `router_test.dart` |
| EXT-037 | Ein Erweiterungspunkt mit Funktionen (Multitool-Decoder, Familienmitglieder) MUSS ID und Textschlüssel genau einmal in `members_data.dart` führen; `definition.dart` und `members.dart` lesen daraus. Ein Test MUSS prüfen, dass Daten, Funktionen und englische Texte dieselben IDs haben. | T4, ADR-0041 | `members_consistency_test.dart`, `architecture_test.dart` |
| EXT-038 | **Einheiten** MÜSSEN als `UnitCategory(key, labelKey, units)` mit `UnitInfo(key, labelKey, symbol, factor, offset)` in `contrib/unit_categories.dart` beliebiger Tool-Ordner stehen (Umrechnung `basis = wert · factor + offset`, `convertUnit`). Tools nutzen sie über `UnitFieldKind(category: …)` oder `UnitFieldKind(categoryField: …)`; eine eigene Einheitenliste im Tool ist unzulässig. | T4, U7, ADR-0042 | `fields_test.dart` (km→mi, °C→°F) |
| EXT-039 | **Konstanten** MÜSSEN als `ConstantInfo(key, labelKey, group, symbol, value, unit)` in `contrib/constants.dart` stehen; `value` ist Text (keine Stellen verlieren). | T4, ADR-0042 | `fields_test.dart` |
| EXT-040 | **Alphabete** MÜSSEN als `AlphabetInfo(key, labelKey, values, caseSensitive)` in `contrib/alphabets.dart` stehen; Tools wählen sie über `AlphabetFieldKind`. Nutzer-Alphabete sind Nutzerdaten (STATE-029), kein Code. | T4, ADR-0042 | `fields_test.dart` (Ä nur in `de`) |
| EXT-041 | Ein Erweiterungspunkt mit **reinen Daten** (EXT-038–040, Koordinatenformate ohne Funktionen) DARF von `definition.dart` importiert werden (`<punkt>_registry.g.dart`); einer mit Funktionen NICHT (TOOL-023). | P4, T4, ADR-0042 | `architecture_test.dart` |

## 3. Prüfungen (Definition of Done für „Eintrag hinzufügen“)

1. Eintrag im richtigen Ordner ergänzt (EXT-002).
2. Schlüssel eindeutig und stabil (EXT-006/007).
3. Textschlüssel in `en.arb` + Übersetzungen (L10N).
4. Smoke-Test für den neuen Eintrag (EXT-011).
5. `tool/gen.dart --check` grün (EXT-003).
6. **Diff-Prüfung:** bei Art A/B/C nur Eintragsdatei, Texte, Test – keine UI-, Router- oder
   `pubspec`-Änderung (EXT-008–010). Eigene Interaktion ⇒ eigenes Tool (EXT-018/020).

## 4. Nicht konform

```dart
// NICHT KONFORM: zentrale Fallunterscheidung im Rahmen
switch (formatKey) {
  case 'coords_dmm': return DmmInput(...);
  case 'coords_dms': return DmsInput(...);
}
```

```dart
// KONFORM (Art B): neue Maske, aber keine UI-Datei – Teilfelder sind Daten
CoordinateFormatInfo('coords_gk', 'coord.gk', _parseGk, _formatDec,
    parts: [CoordinatePart.decimal('east'), CoordinatePart.decimal('north')]);
```

```dart
// KONFORM: UI liest die Provider-Liste, Felder kommen aus dem Vertrag
for (final format in coordinateFormats()) { ... }
```

## 5. Abgrenzung

- **Erweiterungspunkt:** gleiche Interaktion, andere Daten/Logik (Formate, Folgen, Decoder).
- **Familie:** Sonderfall davon mit Mitgliederauswahl und einer gemeinsamen View.
- **Eigenes Tool:** eigene Interaktion, eigener Body, eigene Tests (z. B. Karte, Formelrechner).
