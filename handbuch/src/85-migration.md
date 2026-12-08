# 85 · Migration: vom Bestand zum Neubau
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: P5, Z1, U2, U4
Verbindlich: [ADR-0001](../../adr/ADR-0001-rebuild.md), [`spec/01-architektur.md`](../../spec/01-architektur.md) (ARC-027), [`spec/03-zustand.md`](../../spec/03-zustand.md) (STATE-001, STATE-017, STATE-031), [`spec/17-erweiterungen.md`](../../spec/17-erweiterungen.md) (EXT-031), [`spec/11-spezialkomponenten.md`](../../spec/11-spezialkomponenten.md) (COMP-014), [`spec/12-checklisten.md`](../../spec/12-checklisten.md) (CHK-001 bis CHK-028, CHK-034)

Dieses Kapitel beantwortet zwei Fragen. Erstens: Warum wird GC Wizard 4.0 **neu gebaut**, statt die Altapp Schritt für
Schritt zu verbessern ([Z1](../../anforderungen.md))? Zweitens: Wie kommt der Bestand mit seinen gut 1.000 Tools in den
Neubau ([P5](../../anforderungen.md))? Du lernst den Grundsatz („Rebuild mit paralleler Migration“), die Klassen von Tools
und was sich je Klasse automatisieren lässt, wie man alte Widgets auf die neuen Feldarten abbildet, was mit alten
Nutzerdaten und IDs geschieht und woran du erkennst, dass ein Tool fertig migriert ist (Definition of Done). Einen
eigenen **Migrationsplan** mit Pilotliste und Reihenfolge gibt es noch nicht; er ist eine optionale Runde 7 des Auftrags
(Ordner `migration/` existiert nicht). Dieses Kapitel ist die Grundlage dafür und beschreibt das Verfahren, nicht die Liste.

## 1. Warum Rebuild? Der Grundsatz
Die erste Frage der Architekturaufgabe lautet: Kann der Bestand den heutigen Ansprüchen noch genügen, oder lohnt ein
Neubau? [ADR-0001](../../adr/ADR-0001-rebuild.md) beantwortet sie mit der Entscheidung **Rebuild mit paralleler Migration**.
Die Begründung liefern die Messwerte aus [`bestand.md`](../../bestand.md):

| Befund | Zahl | Folge |
|---|---|---|
| Größe der `registry.dart` | 12.314 Zeilen, 584 Imports | Ein neues Tool ändert mehrere zentrale Dateien (T1/T2 verletzt) |
| Einträge in der Registry | 810 `GCWTool(` + 372 `GCWSymbolTableTool(` = 1.182 | 1.056 Tools, 118 Auswahlgruppen und 8 App-Seiten |
| Zweite Tool-Liste | `all_tools_view.dart`, 983 Zeilen, 328 Typen; 37 Selector-Listen | doppelte Pflege |
| Zyklen über globale Variablen | `tools → application/i18n → registry → tools` | Kein Teil lässt sich einzeln herauslösen |
| Fehlerbehandlung | 52 leere `catch`, kein globaler Fehler-Hook | stille Fehler |
| Tests | 874 `test(`, **0** aktive UI-Tests | kein Netz für GUI-Änderungen |
| Web | `web/` fehlt im Repository, 0 `deferred as` | eine riesige `main.dart.js` |
| Server | importiert eine Datei mit Flutter-UI-Importen | kein flutterfreier Kern ([P2](../../anforderungen.md)) |

Eine **Evolution** (Registry entkoppeln, i18n, Tabs und Web nachrüsten) scheitert an der Kopplung: Ein neues Tool-Modell ist
ohne Registry-Umbau nicht möglich, der Registry-Umbau nicht ohne i18n-Umbau, und der Server verlangt einen Kern ohne
Flutter, den die Altapp nicht hat. Ein **Big-Bang-Rewrite** über alle Tools auf einmal scheitert am Risiko: kein
Sicherheitsnetz, und ein kleines Team kann 1.056 Tools nicht in einem Zug umbauen. Der gewählte Weg schneidet den Umbau
in **Familien**, die ohnehin gleichartig sind, und lässt die Altapp als Rückfall lauffähig, bis eine Familie das
Paritätskriterium erfüllt. Nach dem Architektur-Freeze ist der Grundsatz nur noch durch einen neuen ADR änderbar.

```mermaid
%% caption: Rebuild mit paralleler Migration. Die Altapp bleibt lauffähig, der Neubau übernimmt Familie für Familie, sobald das Paritätskriterium erfüllt ist.
flowchart TB
  A["Altapp: bleibt lauffähig bis zur Parität"] --> B["Gemeinsamen Code vorher extrahieren"]
  B --> C["Familie oder Pilot wählen"]
  C --> D["Migrieren: Logik, Tests, Definition, Texte"]
  D --> E{"Definition of Done erfüllt?"}
  E -->|nein| D
  E -->|ja| F["Neubau übernimmt die Familie"]
  F --> C
```

## 2. Die vier Klassen und was sich automatisieren lässt
Nicht alle Tools sind gleich teuer. Der Voll-Review ([`review/opus-5.5-full-2026-12-01.md`](../../review/opus-5.5-full-2026-12-01.md))
hat das Inventar klassifiziert. Die Zahlen stammen aus dessen eigener Auswertung (`tool_inventory.csv`,
`family_members.csv`) und sind hier **nicht erneut gemessen**:

| Klasse | Anzahl | Automatisierbar | Bemerkung |
|---|---|---|---|
| Symboltabellen | 372 | hoch (Generator) | Bilder und Texte als Ordner mit Konfiguration, [Kapitel 22](22-symboltabellen.md) |
| Familienmitglieder | 375 (352 Standard, 22 Sonderfälle, 1 unklar) | hoch, **nachdem** die 25 Familien einmal von Hand gebaut sind | z. B. Zahlenfolgen 5 × 37 |
| Einzeltools, Standard | 260 | mittel (skript- oder KI-gestützt) | Der Glue-Code aus `build()` wird zu `Modell`, `Formular` und `run` neu formuliert |
| Einzeltools, Ausnahmen | 49 (37 Sonderfälle, 8 Vollbild, 4 unklar) | niedrig | Handarbeit, `CustomBody` |

Der Nachtrag zu ADR-0001 fasst zusammen: Rund **70 Prozent** sind automatisierbar (Symboltabellen, Familien, Logik, Tests),
rund **30 Prozent** sind Handarbeit. Gesamtsicht auf die Kategorien: 612 der 1.056 Tools sind „Standard“ (folgen dem
Muster Spaltenlayout mit Ausgabe), 444 sind es nicht, davon 372 Symboltabellen. Was sich im Bestand wiederholt und den
Entwurf trägt: 191 Tools nutzen `GCWTwoOptionsSwitch` (Kandidaten für Encode/Decode, T5), 331 die mehrzeilige
Tabellenausgabe `GCWColumnedMultilineOutput`, 137 das `GCWDropDown`. Logik ist nach dieser Auswertung zu etwa 95 Prozent
rein, und die Tests sind tabellengetrieben und brauchen nur den Import-Tausch.

Was sich dem Schema entzieht, sind klar benannte Ausbrüche: asynchrone Berechnungen (233 Einträge mit
`GCWAsyncExecuter`, jetzt `run` mit `ctx.checkpoint()`, [Kapitel 45](45-jobs.md)), Karten als Ausgabe (33 Tools, davon 30 Koordinaten),
Zeichner (36 Ausnahmen mit Painter), Dateien und Bilder (die ganze Kategorie `images_and_files`) und Cross-Tool-Kopplung.
Karte, Painter und Formelrechner sind Sonderfälle, die nicht automatisch migriert, sondern einzeln behandelt werden
([Kapitel 80](80-spezial.md)).

## 3. Der Ablauf je Tool
Die Migration eines Standard-Tools folgt immer demselben Weg. Der Prototyp zeigt das **Ergebnis** (ROT-13) und die Regeln
dazu; ein Skript, das die Schritte ausführt, gibt es nicht. Wo ein Schritt automatisierbar ist, steht es dabei, als
Möglichkeit.

**Schritt 0: Gemeinsamen Code extrahieren.** Bevor du ein Tool migrierst, muss seine **geteilte Logik** an einem
gemeinsamen Ort liegen: `<kategorie>/_common/` oder `core/domain/<thema>/`. Cross-Tool-Importe sind verboten
([ARC-027](../../spec/01-architektur.md), [CHK-034](../../spec/12-checklisten.md), geprüft vom Architekturtest, siehe
[Kapitel 60](60-tests.md)). Der Voll-Review zählt 613 Importzeilen, in denen 214 von 506 Tool-Wurzeln aus 157 fremden Zielen
importieren. Das ist die wichtigste Vorarbeit: ohne sie zieht jedes Tool seine Nachbarn mit. Der Prototyp zeigt das Muster
bei ROT-13, dessen Buchstabenverschiebung in `tools/crypto/_common/rot13.dart` liegt, weil auch das Multitool sie braucht.

**Schritt 1: Logik und Tests mitnehmen.** Die Logik ist im Bestand schon meist reines Dart in `logic/`. Sie wandert in den
Tool-Ordner des Kerns (`packages/gcw_core/lib/tools/<kategorie>/<tool>/`). Entferne Flutter-Importe und Aufrufe wie
`i18n(context, …)` (die Logik arbeitet mit Schlüsseln, [Kapitel 50](50-i18n.md)). Die alten Tests wandern mit; sie laufen
nach dem Import-Tausch von `flutter_test` zu `package:test` ([Kapitel 60](60-tests.md), Abschnitt 9).

**Schritt 2: Definition aus den Widgets ableiten.** Die Oberfläche des alten Tools ist Code (ein `StatefulWidget` mit
Controllern). Im Neubau ist sie **Daten**: eine Liste von `FieldSpec`. Aus den verwendeten Eingabe-Widgets leitest du die
Feldarten ab (Abschnitt 4). Das ist der Teil, der sich mit Skripten oder KI gut vorbereiten lässt, weil das Muster ein
Widget ↔ eine Feldart ist.

**Schritt 3: Modell, `create` und `run` schreiben.** Aus der Definition entsteht das Tool nach dem Muster von
[Kapitel 20](20-neues-tool.md). Zwei Funktionen sind Pflicht: `create` baut das Modell aus geprüften Werten, `run` (oder
bei Codecs `encode`/`decode`) rechnet.

**Schritt 4: Texte.** Die Schlüssel `<id>_title`, `<id>_description` und `<id>_example` des Bestands (zusammengesetzt, in einer
globalen `en.json` mit 8.359 Schlüsseln) werden zu statischen Schlüsseln in der `l10n/en.arb` des Tool-Ordners
([Kapitel 50](50-i18n.md)). Die Übersetzungen der anderen Sprachen übernimmt der Crowdin-Workflow.

**Schritt 5: Generator, Tests, Prüfliste.** Generator laufen lassen, Tests grün, Definition of Done abhaken (Abschnitt 6).

Als Beispiel das **Ergebnis** der Migration von ROT-13. Im Bestand ist es ein `GCWTool` mit einem Widget, einem
`GCWTwoOptionsSwitch` für Encode/Decode und der Rotationslogik in `base_rot.dart` ([`bestand.md`](../../bestand.md), T5). Im
Prototyp besteht es aus Daten und zwei reinen Funktionen:

```dart
// packages/gcw_core/lib/tools/crypto/rotation_rot13/definition.dart
const rot13Definition = ToolDefinition(
  id: 'rotation_rot13', // stabil: Links, Verlauf, Tabs, REST
  titleKey: 'tool.rotation_rot13', // statischer Schlüssel (L10N-002)
  category: 'crypto',
  codec: true,
  body: FormBody([
    FieldSpec('input', 'rotation_rot13.input', TextFieldKind(multiline: true)),
  ]),
  keywords: ['rotation_rot13.keywords'],
  groups: ['group.letter_codes'],
  order: 10,
);
```

```dart
// packages/gcw_core/lib/tools/crypto/rotation_rot13/run.dart
final class Rot13Tool extends CodecTool<Rot13Model> {
  const Rot13Tool();
  @override
  ToolDefinition get definition => rot13Definition;
  @override
  Rot13Model create(FieldValues values) => Rot13Model(values.text('input'));
  @override
  Result<ToolOutput> encode(Rot13Model model, RunContext ctx) => encodeRot13(model);
  @override
  Result<ToolOutput> decode(Rot13Model model, RunContext ctx) => decodeRot13(model);
}
ToolEntry createEntry() => const ToolEntry(Rot13Tool());
```

Beachte, was **weggefallen** ist: der Umschalter (`codec: true` erzeugt ihn in der UI), die Verwaltung der Controller, das
Zusammensetzen des Titels, der Eintrag in der Registry, die Liste auf der Startseite. Der Aufwand pro Tool schrumpft auf die
beiden Dateien und die Textdatei, genau das, was der Auftrag meint, wenn er sagt, die Migration lasse sich nur mit hohem
Automatisierungsgrad bewältigen.

```mermaid
%% caption: Von der Altapp zum Tool-Ordner. Die Logik wandert, die Oberfläche wird aus den Widgets zu Daten abgeleitet, die Texte werden statisch.
flowchart TB
  L["Altes logic: reines Dart"] --> K["Neu: run.dart und model.dart im Kern"]
  W["Altes widget: StatefulWidget"] --> D["Neu: definition.dart mit FieldSpec"]
  I["Alte i18n-Schlüssel, zusammengesetzt"] --> A["Neu: l10n/en.arb, statisch"]
  T["Alte Tests"] --> N["Neu: Tests mit runOk und runErr"]
  K --> G["Generator: Registry, Texte, Definitionen"]
  D --> G
  A --> G
```

## 4. Abbildung Bestand → Feldarten
Die Oberfläche eines Standard-Tools besteht im Bestand aus wenigen immer gleichen Widgets. Die UI-Spezifikation hat die
Ablösung aller 101 Altklassen festgehalten ([UI-Handbuch: Ablöse der Altklassen](ui/49-katalog-abloese.html)); für die Migration der
**Eingaben** zählt, auf welche Feldart (`FieldKind`) eine Altklasse führt. Der Renderer des Prototyps legt fest, welches
Widget der Feldart entspricht (`gcw_app/lib/src/fields/field_renderer.dart`).

| Altklasse (Bestand) | Neue Feldart | Beispiel in `FieldSpec` | UI-Baustein (nach UI-Spezifikation) |
|---|---|---|---|
| `GCWTextField` | `TextFieldKind` (`multiline: true` für mehrzeilig) | `FieldSpec('input', 'x.input', TextFieldKind(multiline: true))` | `GcwTextInput` |
| `GCWIntegerTextField`, `GCWIntegerSpinner` | `IntegerFieldKind(min, max)` | `FieldSpec('index', 'x.index', IntegerFieldKind(min: 0), defaultValue: 0)` | `GcwNumberInput` |
| `GCWDoubleTextField`, `GCWDoubleSpinner` | `DecimalFieldKind` | `FieldSpec('numerator', 'divide.numerator', DecimalFieldKind())` | `GcwNumberInput.decimal` |
| `GCWOnOffSwitch`, `GCWSwitch`, `GCWCheckBox` | `FlagFieldKind` | ein `bool` | `GcwSwitch` |
| `GCWTwoOptionsSwitch` für **Encode/Decode** | kein Feld, sondern `codec: true` an der Definition | siehe ROT-13 oben | `GcwChoice` (Segmente) mit Schlüssel `mode` |
| `GCWTwoOptionsSwitch` für **zwei gleichrangige Modi** | `ChoiceFieldKind([Choice, Choice])` | zwei `Choice(id, labelKey)` | `GcwChoice` |
| `GCWTwoOptionsSwitch` für **ein zuschaltbares Merkmal** | `FlagFieldKind` | ein `bool` | `GcwSwitch` |
| `GCWThreeOptionsSwitch`, `GCWDropDown`, `GCWDropDownSpinner` | `ChoiceFieldKind` | Liste von `Choice` | `GcwChoice` |
| Mehrfachauswahl (z. B. Decoder im Multitool) | `MultiFieldKind` | Liste von `Choice` | Mehrfachauswahl |
| `GCWCoords` | `CoordinateFieldKind` | Reservierte Schlüssel `format`, `subtype` | `GcwCoordinateInput` |
| `GCWUnitDropDown`, `GCWUnitInput`, `GCWDistance` | `UnitFieldKind(category)` | Einheiten kommen aus Beitragsdateien | `GcwUnitInput` |
| `GCWAlphabetDropDown`, `GCWLanguagesAlphabetDropDown` | `AlphabetFieldKind` | Alphabete aus Beitragsdateien | `GcwAlphabetChoice` |

Zwei Regeln der UI-Spezifikation machen die Entscheidung bei Auswahlen eindeutig: `GCWTwoOptionsSwitch` wird ein `GcwChoice` mit
Aufzählung, wenn es zwei **gleichrangige Modi** sind (Verschlüsseln/Entschlüsseln), und ein `GcwSwitch` mit `bool`, wenn nur ein
Merkmal zugeschaltet wird (etwa „mit Leerzeichen“). Ein `GCWDropDown` mit bis zu vier kurzen Werten wird ein `GcwChoice`
(Segmente), bis zwölf Werte ein Auswahlfeld, darüber ein Auswahlfeld mit Suche. Der Prototyp-Baustein `GcwChoice`
setzt genau diese Regel um und misst dabei die Beschriftungen ([Kapitel 07](07-ui-tool-seite.md)); die Migration muss also nur
`ChoiceFieldKind` setzen, nie die Darstellung wählen.

Ausgabe-Widgets haben eine eigene Ablösung: `GCWColumnedMultilineOutput` (331 Tools) wird zur typisierten Tabelle (Zielbild,
[Kapitel 80](80-spezial.md)), `GCWMapView` zur Karte, Painter-Widgets zu `GcwPainter`. Im Prototyp gibt es nur Text und Zahl als Ausgabe.
Was sich **nicht** in Feldarten ausdrücken lässt (Karte, Painter, Datei-Eingabe, Spielbrett), ist ein `CustomBody`: eine
Ausnahme mit eigenem Flutter-Code, die in einer begrenzten Liste geführt wird ([Kapitel 12](12-tool-modell.md)). Alle
Altklassen mit Präfix `GCW` verschwinden aus den Tool-Ansichten; ein Architekturtest prüft das.

## 5. IDs, Aliase und Nutzerdaten
Die Migration betrifft nicht nur Code, sondern auch **Daten der Nutzerinnen**. Wer die Altapp benutzt, hat Favoriten,
Nutzungszähler, gespeicherte Formeln, Multitool-Einstellungen und Karten in den `SharedPreferences` (42 Preference-Konstanten,
303 `Prefs.`-Aufrufe, [`bestand.md`](../../bestand.md)). Wie diese Daten in den Neubau gelangen, regeln fünf Spezifikationsregeln:

| Regel | Was sie verlangt |
|---|---|
| [TOOL-003](../../spec/02-tool.md) | Die Tool-ID ist `snake_case` und eindeutig. Alte IDs (`longId`, nicht-`snake_case`, Dubletten) werden als **Aliase** geführt und migriert. |
| [STATE-001](../../spec/03-zustand.md) | Tool-ID und Feld-ID sind Vertrag. Eine Umbenennung braucht einen Alias und eine Migration. |
| [STATE-017](../../spec/03-zustand.md) | Jeder der 42 alten Schlüssel wird migriert oder **bewusst verworfen**; jeder hat eine Zuordnung. |
| [STATE-031](../../spec/03-zustand.md) | Bei Familien tragen Favoriten, „Zuletzt“, Nutzungszähler und Verlauf den Verbund `<familie>/<member>`, damit die 185 alten Mitglieds-Einträge migrierbar bleiben. |
| [EXT-031](../../spec/17-erweiterungen.md) | Alte Mitglieds-IDs (185 Registry-Einträge), Multitool-Einstellungen und Koordinaten-Voreinstellungen werden in einer **Tabelle** auf die neuen Schlüssel abgebildet. |

Das Speicherformat selbst ist in [Kapitel 30](30-zustand.md) erklärt: versionierte Records unter `v1/…`. Eine unbekannte
Schema-Version führt in den Safe-Modus, der Speicher bleibt unverändert ([STATE-011](../../spec/03-zustand.md)). Der Prototyp
enthält **keine** Migration alter Preference-Schlüssel; er zeigt nur das neue Format. Auch der Tool-Eintrag im Verlauf
und in Tabs stützt sich auf die stabile `id` (im Prototyp zum Beispiel `rotation_rot13`), darum ist die Disziplin bei der
Vergabe von IDs so wichtig: Eine einmal veröffentlichte ID ändert sich nie, ohne Alias.

## 6. Definition of Done je Tool
Ein Tool gilt als migriert, wenn es das **Paritätskriterium** erfüllt, das ADR-0001 je Familie nennt: Logiktests grün, GUI-Test,
Link, Server-Schema. Ausgearbeitet entsteht daraus die folgende Prüfliste. Sie stammt aus den Checklisten
([`spec/12-checklisten.md`](../../spec/12-checklisten.md)); die dort genannten Prüfwege sind die Quelle der letzten Spalte
(einzelne Tests, die im Prototyp noch fehlen, sind in [Kapitel 60](60-tests.md) Abschnitt 8 genannt).

| Nr. | Kriterium | Prüfung |
|---|---|---|
| 1 | Der Tool-Ordner liegt unter `packages/gcw_core/lib/tools/<kategorie>/<tool_id>/` ([CHK-001](../../spec/12-checklisten.md)). | `tool_layout_test.dart` |
| 2 | Die Logik ist reines Dart ohne Flutter, mit Unit-Tests ([CHK-002](../../spec/12-checklisten.md)). | `dart test` |
| 3 | `definition.dart` hat Kategorie, Gruppen, `order`, `keywords`, `server` und ggf. `codec` ([CHK-004](../../spec/12-checklisten.md)). | Registry-Test |
| 4 | Texte stehen in `l10n/en.arb` mit statischen Schlüsseln ([CHK-005](../../spec/12-checklisten.md)). | `registry_coverage_test.dart` (Prototyp) |
| 5 | Generator ist gelaufen, keine zentrale Datei von Hand geändert ([CHK-007, CHK-009](../../spec/12-checklisten.md)). | `registry_coverage_test.dart` |
| 6 | Erwartete Fehler sind `Result`/`Err`, kein leeres `catch`, keine stillen Defaults ([CHK-020](../../spec/12-checklisten.md)). | Review |
| 7 | Logiktest und GUI-Smoke-Test sind vorhanden und deterministisch ([CHK-008, CHK-023](../../spec/12-checklisten.md)). | `dart test`, `flutter test` |
| 8 | Das Tool öffnet aus Liste, Suche und Link, Eingaben bleiben nach dem Neustart ([CHK-025](../../spec/12-checklisten.md)). | Smoke und Integration |
| 9 | Das Server-Schema ist vorhanden oder das Tool ist `omitted` (404, kein 501) ([CHK-026](../../spec/12-checklisten.md)). | `api_test.dart` (Prototyp) |
| 10 | Alte IDs und Mitglieds-IDs sind als Alias geführt ([TOOL-003](../../spec/02-tool.md), [EXT-031](../../spec/17-erweiterungen.md)). | `migration_test.dart` |
| 11 | Format, Analyse und Tests sind grün, keine `*.g.dart` im Commit ([CHK-024](../../spec/12-checklisten.md)). | Befehle, [Kapitel 90](90-build-pipeline.md) |
| 12 | Keine Produktionsänderung außerhalb des Tool-Ordners und der generierten Dateien ([CHK-028](../../spec/12-checklisten.md)). | `git diff`, Review |

Für Sonderfälle kommt je Fall ein eigener Nachweis dazu, zum Beispiel für den Formelrechner der Korpus der Bestandsformeln
([COMP-014](../../spec/11-spezialkomponenten.md), [Kapitel 80](80-spezial.md)).

## 7. Koexistenz und Risiken
Während der Migration laufen **zwei Apps** nebeneinander. Das kostet doppelte Pflege: Ein Fehler in einem noch nicht
migrierten Tool wird in der Altapp behoben; ein Fehler in einem migrierten Tool im Neubau. ADR-0001 nennt dagegen zwei
Gegenmittel: Pilotfamilien kommen zuerst, und Fehlerkorrekturen laufen bis zur Ablösung einer Familie nur in der Altapp. Das
zweite Risiko ist, dass die Migration **versandet**. Dagegen steht das Paritätskriterium je Familie und ein sichtbarer
Fortschritt (der Plan der Runde 7). Das dritte Risiko ist der fehlende Testbestand: Die 874 Logiktests sind das
Sicherheitsnetz; GUI-Tests entstehen neu ([Kapitel 60](60-tests.md)). Ohne sie gibt es keine Familienfreigabe.

Die ADR nennt außerdem die Prüfgröße für den Grundsatz: Zeigt die Messung (Zeit je migriertem Tool) in der Pilotphase mehr Aufwand
als die Evolution gebraucht hätte, wird der Grundsatz überprüft. Das ist der Auslöser, den das ADR festhält.

## 8. Anleitung: ein Tool migrieren, Schritt für Schritt
Du hast ein altes Tool, zum Beispiel ein einfaches Rechenwerkzeug. So gehst du vor. Angenommen werden bereits extrahierte
gemeinsame Teile.

1. **Inventar prüfen.** Welche Eingabe-Widgets benutzt es? Notiere sie und ordne sie mit Abschnitt 4 den Feldarten zu.
   Nutzt es Karte, Painter, Datei, Audio oder Spielbrett, ist es ein Sonderfall (`CustomBody`), und du klärst das
   mit den Maintainern, bevor du weiterarbeitest.
2. **Tool-ID festlegen.** `snake_case`, eindeutig. Die alte `longId` merkst du dir als Alias ([TOOL-003](../../spec/02-tool.md)).
3. **Ordner anlegen** und die Logik kopieren: `packages/gcw_core/lib/tools/<kategorie>/<tool_id>/`. Entferne Flutter-Importe.
4. **`definition.dart`** mit den `FieldSpec`s schreiben (Vorlage: [Kapitel 20](20-neues-tool.md)). Gib jedem Feld eine
   stabile `id`; ein Startwert wird ausdrücklich als `defaultValue` angegeben ([TOOL-043](../../spec/02-tool.md)).
5. **`run.dart`** schreiben: `create` und `run` (oder `encode`/`decode`) mit `Result`. Aus einem alten `return null` oder `''`
   bei Fehlern wird `Err(AppException('error_…'))` ([Kapitel 40](40-fehler.md)).
6. **Texte** in `l10n/en.arb` mit den Schlüsseln aus Definition und Fehlern; die alten Schlüssel (`<id>_title` …) entfallen.
7. **Tests** übernehmen. Alte Falltabellen bleiben, wenn du sie nicht änderst; was du änderst, schreibst du als Record
   ([TEST-026](../../spec/08-tests.md)). Logiktests laufen über `runOk`/`runErr`. Das GUI-Verhalten deckt der generische Test
   ab.
8. **Generator** (`dart run tool/gen.dart`) und alle Tests laufen lassen ([Kapitel 90](90-build-pipeline.md)).
9. **Definition of Done** (Abschnitt 6) abhaken, dann gibst du das Tool zum Review.

Angefasste Dateien im Neubau: nur der neue Tool-Ordner (und seine Tests). Im **Bestand** bleibt das Tool unverändert, bis
seine Familie abgelöst ist.

## 9. Abweichungen und offene Punkte
| Punkt | Stand |
|---|---|
| Migrationsplan (Runde 7) | existiert nicht; weder `migration/` noch `15-migration.md` in der Spezifikation (laut [`spec/README.md`](../../spec/README.md) „folgt in Runde 7 (optional)“) |
| Migrationswerkzeuge | keine Skripte für Inventar, Klassifikation oder Umsetzung im Prototyp; die Zahlen stammen aus Review-Dateien und sind hier nicht neu gemessen |
| Migration alter Preference-Schlüssel | im Prototyp nicht umgesetzt (nur das neue Format) |
| Zahlen im ADR | ADR-0001 nennt 25 Familien mit 375 Mitgliedern und 118 Auswahlgruppen; der Voll-Review nennt dieselben Größen. [`bestand.md`](../../bestand.md) nennt 1.182 Registry-Einträge, davon 1.056 Tools; die Aufteilung in 612 Standard- und 444 andere Tools stammt aus dem Review |

## 10. Häufige Fehler
| Fehler | Richtig |
|---|---|
| Ein Tool wird migriert, bevor die geteilte Logik extrahiert ist. | Erst `_common` oder `core/domain` (ARC-027). |
| Die alte ID wird „aufgeräumt“. | Neue ID plus Alias, nie stillschweigend umbenennen (STATE-001). |
| Das Oberflächen-Widget wird 1:1 nach Flutter kopiert. | Standard-Views entstehen **neu** aus `FieldSpec`; nur `CustomBody` zieht um. |
| Ein Fehler wird in beiden Apps behoben. | Bis zur Ablösung einer Familie nur in der Altapp. |
| Alte Tests werden alle umgeschrieben. | Nur anfassen, was sich inhaltlich ändert (TEST-026). |
| Ein altes Preference-Feld wird einfach ignoriert. | Jeder Schlüssel wird migriert oder bewusst verworfen und dokumentiert (STATE-017). |

## 11. Verweise
Tool-Modell: [Kapitel 12](12-tool-modell.md). Neues Tool: [Kapitel 20](20-neues-tool.md). Familien: [Kapitel 21](21-familien.md).
Symboltabellen: [Kapitel 22](22-symboltabellen.md). Zustand: [Kapitel 30](30-zustand.md). Tests: [Kapitel 60](60-tests.md).
Spezialkomponenten: [Kapitel 80](80-spezial.md). Anforderungen: [P5](../../anforderungen.md) und [Z1](../../anforderungen.md).
