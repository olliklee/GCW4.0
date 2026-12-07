# 02 · Tool-Definition, Registry, Assets, Familien

Status: Entwurf (Runde 4, Korrektur R4) · Datum: 2026-12-02 · Betrifft: T1–T6, U2, U5

## 1. Ordner und Definition

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| TOOL-001 | Ein **Einzeltool** MUSS in `packages/gcw_core/lib/tools/<kategorie>/<tool_id>/` liegen und `definition.dart`, `model.dart`, `run.dart` und `l10n/en.arb` enthalten. Optional sind `logic/` (reine Fachfunktionen), `members_data.dart` + `members.dart` (Familie, TOOL-013), `contrib/<punkt>.dart` (Erweiterungspunkt, EXT-021), `assets/`. Ein **Familienmitglied** ist ein Datensatz in `members_data.dart` (kein eigener Ordner); eine **Symboltabelle** ist ein Ordner `symbol_tables/<key>/`. Nur `CustomBody` erhält zusätzlich eine View in `gcw_app`. | T1, ADR-0003, ADR-0033, ADR-0042 | `registry_coverage_test.dart`, `architecture_test.dart` |
| TOOL-002 | `definition.dart` MUSS genau eine Top-Level-Konstante (`const`, bei Beiträgen aus Erweiterungspunkten `final`) vom Typ `ToolDefinition` exportieren. Sie enthält **nur Daten**: `id`, `titleKey`, `category`, `body`, `codec`, `runMode`, `server`, `keywords`, `groups`, `order`; im Zielbild zusätzlich `timeLimit`, `subRoutes`, `capabilities`, `licenses`, `examples`, `icon`, `isBeta`, `allowTabs` und `menuItems` (ui:FW-55/57/60). Optional (ui:APP-97, §6.7, §8.3): `descriptionKey`, `exampleKey`, `tipKey` und `placement` (`catalog`, `appMenu` oder `linkOnly`; Standard `catalog`). Ein Schema-Feld gibt es nicht: Das Ein-/Ausgabeschema wird aus `body` abgeleitet (BUILD-015). | T1, ADR-0042 | Generator (`_definitionName`), Review |
| TOOL-003 | `id` MUSS `snake_case` und eindeutig sein; alte IDs, `longId`, nicht-`snake_case`-IDs und Dubletten MÜSSEN als `aliases` geführt und migriert werden. | U2, A-08 | Generator (doppelte ID bricht), `registry_coverage_test.dart` |
| TOOL-004 | Eingaben MÜSSEN als `FieldSpec(id, labelKey, kind)` im `body` deklariert sein; `kind` ist eine der Feldarten aus UI-023. Feld-IDs DÜRFEN NICHT mit `_` beginnen und NICHT `member`, `mode`, `format`, `subtype` heißen. | U2, ADR-0042 | `fields_test.dart` (Feld-IDs) |
| TOOL-005 | Der Regelfall MUSS eine `ToolBody`-Variante sein (`FormBody`, `FamilyBody`; im Zielbild zusätzlich `MapBody`, `PainterBody`, `TableBody`, `FileBody`, `EditorBody`, `SymbolTableBody`); `core` DARF NICHT Widgets oder Flutter-Typen enthalten. | U1, P2, ADR-0006, ADR-0033 | `architecture_test.dart` |
| TOOL-006 | Ein Encode/Decode-Tool MUSS `codec: true` in der Definition führen und in `run.dart` von `CodecTool<M>` erben (reine Funktionen `encode`, `decode`). Der Kern wählt die Richtung über den festen Schlüssel `mode` (`encode` \| `decode`, sichtbarer Startwert `encode`); Modell und Tool sehen die Richtung nie. | T5, ADR-0042 | `rot13_test.dart` (Tool-Art, Startwert) |
| TOOL-007 | `server` MUSS `exposed` oder `omitted` sein; Default: `exposed`. | P2, ADR-0030 | `api_test.dart` |
| TOOL-022 | ENTFALLEN (siehe TOOL-024): Der synchrone `run()`-Vertrag wird durch den async-fähigen Vertrag ersetzt. | – | – |
| TOOL-043 | Ein Startwert MUSS ausdrücklich als `defaultValue` am Feld stehen; ein Feld ohne `defaultValue` ist Pflicht (`error_field_missing`, im OpenAPI `required`). Tools DÜRFEN fehlende Werte NICHT selbst ersetzen. | Q1, P2, ADR-0042 | `fields_test.dart`, `api_test.dart` |
| TOOL-044 | Auswahlwerte (Feldoptionen, Familienmitglieder, Decoder) MÜSSEN `Choice(id, labelKey)` mit stabiler `id` sein; die `id` steht in Tabs, Verlauf, Links und REST. | U2, T4, ADR-0042 | `members_consistency_test.dart` |

## 2. Registrierung und Generator

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| TOOL-008 | Es MUSS keine handgeschriebene Registry und keine zweite Tool-Liste (Startseite, Kategorie, Suche) geben. | T1, T2 | `registry_coverage_test.dart` |
| TOOL-009 | `tool/gen.dart` MUSS die Dateien aus der Tabelle unten aus den Tool-Ordnern erzeugen und vor Analyse/Test laufen; die `*.g.dart` werden **nicht** eingecheckt, der Asset-Block (TOOL-014) schon (TOOL-010, ADR-0040). | T2, ADR-0021, ADR-0040 | `gen.dart --check`, CI-006 |
| TOOL-010 | Generierte `*.g.dart` DÜRFEN NICHT eingecheckt werden; der Generator MUSS vor Analyse/Test laufen (ADR-0040). Einzige eingecheckte Generatorausgabe ist der Asset-Block in `packages/gcw_core/pubspec.yaml` (Flutter braucht ihn beim `pub get`); `gen.dart --check` MUSS in der CI prüfen, dass er aktuell ist. | T2, T6 | CI-006, CHK-030 |
| TOOL-011 | Ein CSV-Master darf nur als Migrationsartefakt existieren und MUSS nach der Migration entfallen. | T1/T2 | Review |
| TOOL-012 | Auswahlgruppen MÜSSEN aus `groups` der Definitionen entstehen (`toolGroups`); eine Gruppen-ID ist zugleich ihr statischer Textschlüssel `group.<name>`. Die Reihenfolge innerhalb einer Gruppe MUSS `order`, dann `id` sein; Gruppen untereinander nach ID. | T3, L10N-002 | `fields_test.dart` (Gruppen), `app_test.dart` (Tools-Seite) |
| TOOL-013 | Eine Familie MUSS `FamilyBody(members, fields)` nutzen: `members_data.dart` enthält `const List<Choice>`, `members.dart` eine `Map<String, Funktion>` mit denselben IDs. Abfragen, die für jedes Mitglied gelten (z. B. „n-te Zahl“, „Vorkommen suchen“), MÜSSEN einmal im Familienvertrag (`src/<familie>.dart`) stehen, nicht je Mitglied. | T4, ADR-0017, ADR-0042 | `members_consistency_test.dart`, `family_coords_test.dart` |
| TOOL-031 | Die generierten Dateien MÜSSEN genau die Rollen der Tabelle unten haben; keine andere Datei darf alle Tools importieren. | T2, P4, ADR-0021/0028 | `registry_coverage_test.dart`, `architecture_test.dart` |
| TOOL-032 | ENTFALLEN (siehe BODY-009): Symboltabellen nutzen `SymbolTableBody`. | U1, ADR-0047 | – |
| TOOL-033 | Tool-eigene Einstellungen MÜSSEN im Tool-Ordner (`settings.dart`) deklariert und generiert werden; eine zentrale `settings_tools.dart` ist unzulässig. | T1, U4 | Review (Zielbild) |
| TOOL-034 | Ein Familienmitglied MUSS eine stabile `memberId` haben; Tool-ID bleibt `<familie>`. Deeplink: `/tool/<familie>/<member>` oder `?member=`. Alias `<familie>_<member>` wird automatisch abgeleitet; alte Mitglieds-IDs (185) sind Aliase. Ein eigener Ordner/Registry-Eintrag ist unzulässig. | U2, T4, P3, TOOL-001 | `deeplink_test.dart` |
| TOOL-035 | Der Generator MUSS Beiträge eines Erweiterungspunkts in Pfadreihenfolge und innerhalb einer Datei in notierter Reihenfolge sammeln; eine fachliche Reihenfolge MUSS über `order` explizit sein (T3). | T3, T4 | `gen.dart --check` |
| TOOL-036 | `gcw_core.dart` DARF nur Verträge, Ports und generierte Listen exportieren; Tool-Modelle und Tool-Klassen sind Interna (kein Re-Export). | T1, P4 | Review, `architecture_test.dart` |
| TOOL-037 | Symboltabellen und Beitragslisten (`tools/**/contrib/<punkt>.dart`) MÜSSEN vom Generator eingesammelt werden; `gcw_core.dart` DARF dafür nicht bearbeitet werden. Symboltabellen sind für Nutzer **Tools** (ui:TL-45/47): Jede MUSS mit generierter `ToolDefinition` in `toolDefinitions` stehen (ID `symboltables_<key>`, Kategorie `symbolTables`, `body: SymbolTableBody`, `server: omitted`) und damit in Liste, Suche, Favoriten, Tabs, Verlauf und unter `/tool/<id>` erscheinen; alte IDs MÜSSEN Aliase sein (ui:TL-11). Sie haben kein eigenes `run.dart` und stehen nicht in `toolEntries`. | T1, T6, EXT-022, ui:TL-45–47 | `registry_coverage_test.dart` (Zielbild) |
| TOOL-038 | Jeder Tool-Ordner MUSS `ToolEntry createEntry()` top-level in `run.dart` bereitstellen; der Generator bindet ausschließlich darüber. Fehlt sie, MUSS der Generator abbrechen. | T1, T2 | Generator |
| TOOL-039 | Der Kern MUSS Rohwerte vor dem Tool mit `validateValues` gegen die `FieldSpec`s prüfen und genau einen Fehler mit `fields: {field, value?}` liefern: `error_field_missing`, `error_field_type`, `error_field_integer`, `error_field_range`, `error_field_unknown`, `error_choice_unknown`, `error_member_unknown`, `error_coordinate_format`. Tools DÜRFEN Typen NICHT selbst prüfen. | Q1, P2, ADR-0042 | `fields_test.dart` |
| TOOL-040 | Die App MUSS `toolDefinitions` (nur Daten) für Liste, Suche und Gruppen nutzen und Tool-Module erst beim Öffnen über `loadTool(id)` laden (P4). | P4, T2 | `services.dart` Review, Web-Build (eigene Chunks) |
| TOOL-041 | `ToolEntry.runValues` MUSS nur die Schlüssel aus `ToolDefinition.acceptedKeys` annehmen (Feld-IDs; bei `FamilyBody` `member`; bei Koordinatenfeldern `format`/`subtype`; bei `codec` `mode`) und alles andere mit `error_field_unknown` ablehnen. Werte DÜRFEN NICHT still koerziert (`1.5` → `1`) und unbekannte Optionen DÜRFEN NICHT übersprungen werden. Clients SOLLEN nur diese Schlüssel senden. | Q1, P2, ADR-0041 | `api_test.dart`, `tool_form_test.dart` |
| TOOL-042 | Ein unbekanntes Tool beim Laden (`loadTool`, Tab-Datensatz, Link) MUSS als `UnknownToolException` gemeldet werden; `StateError`/`Error` DARF dafür NICHT verwendet oder gefangen werden. | Q1, ADR-0041 | `app_test.dart` (loadTool), Lint `avoid_catching_errors` |

**Generierte Dateien (TOOL-031), Pflicht:**

| Datei | Inhalt | Importiert | Deferred |
|---|---|---|---|
| `tool_summaries.g.dart` | `toolDefinitions` + `loadTool(id)` | alle `definition.dart`; alle `run.dart` deferred | Module **ja** |
| `tool_entries.g.dart` | `toolEntries` (alle Tools sofort) – nur Server und Tests | alle `run.dart` | nein |
| `texts.g.dart`, `texts_<locale>.g.dart` | `englishTexts`, `supportedLocales`, `loadTexts(locale)` | ARB-Quellen | andere Sprachen **ja** |
| `<punkt>_registry.g.dart` | eine Liste je Erweiterungspunkt (`coordinateFormats`, `unitCategories`, `constants`, `alphabets`) | `contrib/<punkt>.dart` | nein |
| `gcw_app/lib/tools/generated/custom_views.g.dart` [R6-S6b] | `customViewIds`, `loadCustomViewModule(id)`, `symbolPainterIds`, `loadSymbolPainterModule(id)` (BODY-012/014, ADR-0051) | alle `gcw_app/lib/tools/*/*/view.dart` und `painter.dart` | **ja** (ARCH-033) |

Zusätzlich schreibt der Generator den markierten Asset-Block in `packages/gcw_core/pubspec.yaml` (TOOL-014).

**Zielbild, zusätzlich bei Bedarf:** `search_index.g.dart` (je Locale, TOOL-018), `symbol_tables.g.dart`. Jede neue
Datei MUSS eine Zeile in dieser Tabelle bekommen.

## 3. Assets, Texte, Lizenzen

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| TOOL-014 | Assets MÜSSEN im Tool-Ordner unter `assets/` liegen; `tool/gen.dart` MUSS jeden solchen Ordner in den markierten Block (`# BEGIN/END GENERATED ASSETS`) von `packages/gcw_core/pubspec.yaml` eintragen. Tools laden über `AssetSource` mit dem Pfad relativ zur Paketwurzel; die App löst ihn als `packages/gcw_core/<pfad>` auf, der Server im Dateisystem. | T6, ADR-0003 | `gen.dart --check`, `flag_asset_test.dart`, `api_test.dart` |
| TOOL-015 | `pubspec.yaml` DARF NICHT von Hand um Tool-Assets ergänzt werden; auch die App-`pubspec.yaml` enthält keine Tool-Assets. | T1, T6 | `gen.dart --check`, Review |
| TOOL-016 | Texte MÜSSEN in `l10n/en.arb` im Tool-Ordner liegen, gemeinsame Rahmen-Texte in `lib/l10n/common_en.arb`. Schlüssel MÜSSEN statisch sein: `tool.<id>`, `<toolId>.description`, `<toolId>.example`, `<toolId>.tip`, `<toolId>.<feld>`, `member.<id>`, `group.<name>`, `unit.<key>`, `constant.<key>`, `alphabet.<key>`, `coord.<…>`, `error_*`; Laufzeit-Komposition ist unzulässig. | U5, ADR-0008 | `registry_coverage_test.dart` (jeder Schlüssel hat Text) |
| TOOL-017 | Lizenzangaben MÜSSEN in der Definition stehen (nicht in der Registry) und die bestehenden Typen beibehalten. | T1, A8 | Review |
| TOOL-018 | Suchbegriffe MÜSSEN in `keywords` der Definition stehen; der Suchindex wird zur Build-Zeit je Locale erzeugt. | U5, ADR-0008, ADR-0019 | Review |
| TOOL-019 | Symboltabellen MÜSSEN je Tabelle **einen** Ordner `symbol_tables/<key>/` mit Texten und einem Unterordner `assets/` (`config.file` optional, ZIP(s), `logo.png`, wie TOOL-014) haben; sie sind UI-only und `server: omitted`. | T6, P2, ADR-0025, ADR-0030 | Review (Zielbild) |
| TOOL-020 | Ein Multitool-Eintrag MUSS eine Zeile `Choice` in `multi_tool/members_data.dart` plus eine Funktion `Decoder` in `members.dart` sein; der Decoder nutzt sinnvolle Standardoptionen. | T4, ADR-0018, ADR-0042 | `members_consistency_test.dart` |
| TOOL-021 | Daten über 100 KB pro Datei MÜSSEN als Asset geladen werden, nicht als Dart-Quelltext; Ausnahmen brauchen eine Begründung im Tool-Ordner. | P4, T6 | Review |
| TOOL-023 | `definition.dart` DARF NUR `src/tool.dart`, `src/fields.dart`, `members_data.dart` und generierte `<punkt>_registry.g.dart` (reine Daten) importieren. | T2, P4, ADR-0026, ADR-0042 | `architecture_test.dart` |
| TOOL-024 | ENTFALLEN (siehe TOOL-049): `JobTool` entfällt (ADR-0044). | P2, Q2, T5, ADR-0044 | – |
| TOOL-025 | ENTFALLEN (siehe TOOL-031): Eine eigene Runner-Datei gibt es nicht; `loadTool` in `tool_summaries.g.dart` bindet die Ausführung. | – | – |
| TOOL-026 | ENTFALLEN (siehe RUN-006): `RunContext` hat `checkpoint()`/`progress`; `pause()` entfällt. | P2, Q2, ADR-0044 | – |
| TOOL-027 | `subRoutes` MÜSSEN `segment`, `titleKey` und `body` enthalten; sie teilen Modell und Tool des Elterntools und sind keine eigenen Registry-Einträge. | P3, ADR-0029 | Review (Zielbild) |
| TOOL-028 | `ToolBody` MUSS eine der Varianten aus TOOL-005 oder `CustomBody` sein; alle außer `CustomBody` sind Daten. | U1, ADR-0033 | Compiler (sealed `ToolBody`) |
| TOOL-029 | ENTFALLEN (siehe BODY-007): keine Obergrenze „≤ 15“, nur Richtwert (SOLL). | T1, ADR-0047 | – |
| TOOL-030 | ENTFALLEN (siehe TOOL-050): `longRunning` entfällt; `codec: true` genau bei `CodecTool` bleibt. | T5, ADR-0044 | – |

## 4. Konform / nicht konform

```dart
// KONFORM – definition.dart: nur Daten
const rot13Definition = ToolDefinition(
  id: 'rotation_rot13',
  titleKey: 'tool.rotation_rot13',
  category: 'crypto',
  codec: true,
  body: FormBody([FieldSpec('input', 'rotation_rot13.input', TextFieldKind())]),
);
```

```dart
// KONFORM – run.dart: Art als Typ, keine Prüfung
final class Rot13Tool extends CodecTool<Rot13Model> {
  const Rot13Tool();
  @override
  ToolDefinition get definition => rot13Definition;
  @override
  Rot13Model create(FieldValues v) => Rot13Model(v.text('input'));
  @override
  Result<ToolOutput> encode(Rot13Model m) => Ok(TextOutput(rotate13(m.input)));
  @override
  Result<ToolOutput> decode(Rot13Model m) => encode(m);
}
ToolEntry createEntry() => const ToolEntry(Rot13Tool());
```

```dart
// NICHT KONFORM: eigene Typprüfung, stiller Default, Richtung im Tool
Rot13Model create(FieldValues v) => Rot13Model(v.text('input'));
Result<ToolOutput> run(Map<String, Object?> raw) {
  final input = raw['input'] is String ? raw['input'] as String : ''; // TOOL-039/043
  return Ok(TextOutput(raw['mode'] == 'decode' ? un(input) : enc(input))); // TOOL-006
}
```

## 5. R6 Schritt 3: Ordner pro Tool, Lauf, Vorschau (ADR-0044, ADR-0045, ADR-0049)

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| TOOL-045 | Der **Regelfall** MUSS ein Tool-Ordner in `gcw_core` sein (TOOL-001); seine GUI MUSS ein datenbeschriebener `ToolBody` sein, den die App zeichnet. Es DARF für ihn keine Datei in `gcw_app` geben. | T1, P2, ADR-0045 | `registry_coverage_test.dart`, `architecture_test.dart` |
| TOOL-046 | Ein Tool mit **eigener View oder eigenen View-Assets** KANN Variante V5 nutzen: `tools/<id>/logic` (reines Dart, keine Flutter-Abhängigkeit in der `pubspec.yaml`) und `tools/<id>/ui` (Flutter; Assets liegen in diesem Paket, geladen über `packages/<paket>/assets/…`, kein Eintrag im App-`pubspec.yaml`). Lose Tool-Dateien außerhalb von Paketen und ein gemeinsames Flutter-Tools-Paket sind unzulässig. | T1, P2, ADR-0045, S-11 | `pubspec_test.dart`, `architecture_test.dart` |
| TOOL-047 | Bis Spike S-14 (Workspace mit 100/400/800 Paar-Paketen: `pub get`, Analyse, IDE) gemessen ist, DARF V5 für höchstens **ein Pilot-Tool** genutzt werden; sonst bleibt eine eigene View ein `CustomBody` in `gcw_app` (BODY-005). | T1, ADR-0045, A-30 | Review |
| TOOL-048 | Die Definition MUSS statt `longRunning` das Feld `runMode: RunMode` (`auto` \| `manual`, Standard `auto`) führen (RUN-020). | T5, ADR-0044 | `fields_test.dart`, Review |
| TOOL-049 | `run.dart` MUSS genau eine Klasse bereitstellen, die von `CalcTool<M>` (`run`) oder `CodecTool<M>` (`encode`, `decode`) erbt, und `create(FieldValues) → M` implementieren; Rückgabe und `RunContext` nach RUN-001/RUN-006. `JobTool` existiert nicht. | P2, Q2, T5, ADR-0044 | Compiler (sealed `Tool`), `rot13_test.dart` |
| TOOL-050 | `codec: true` MUSS genau dann gesetzt sein, wenn das Tool ein `CodecTool` ist. | T5, ADR-0042 | `rot13_test.dart` |
| TOOL-051 | Ein Tool, das ein anderes Tool öffnen darf, MUSS die Ziele in `opensTools` (Liste von Tool-IDs, Daten) deklarieren; der Generator MUSS unbekannte IDs abweisen (NAV-023). Ein Import eines anderen Tools ist unzulässig. | T1, T2, ADR-0048 | `gen.dart --check`, `open_tool_ids_test.dart` |
| TOOL-052 | Eine eigene Tab-Vorschau KANN `TabPreview? preview(M model)` am `Tool` (`run.dart`) liefern; sie DARF NICHT in der Definition stehen (TOOL-023) und DARF keinen Lauf starten (NAV-031). | U3, ADR-0049, A-34 | `tab_preview_test.dart` |
| TOOL-053 | Ein Tool KANN Tool→Tool-Aktionen über Tool.openActions(model, output) → List<OpenToolAction> anbieten (Daten, Standard: leer); jedes Ziel MUSS in opensTools stehen. Die Vorschau berechnet ToolEntry.previewFor aus dem Snapshot (Vorrang NAV-031), ohne Lauf. | U1, T1, ADR-0048, ADR-0049 | tab_preview_test.dart, tabs_stack_test.dart |

## Dateien als Eingabe (ADR-0052) [R6-S6b-B]
| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| TOOL-054 | Eine Datei als Eingabe MUSS als `FileFieldKind(extensions, mimeTypes, maxBytes)` deklariert werden (sealed `FieldKind`); das Tool MUSS sie über `FieldValues.file(id)` als `FileValue(name, bytes, mime?)` lesen. `FileValue` und `AssetRef` MÜSSEN im flutterfreien Kern liegen (`dart:typed_data`, `dart:convert`); Pfade, Handles oder Plattformtypen DÜRFEN NICHT in Werten stehen. | U7, P2, ADR-0052, A-24 | `files_test.dart`, `imports_test.dart`, Compiler (jeder `switch` über `FieldKind`) |
| TOOL-055 | `validateValues` MUSS eine Datei in genau zwei Formen annehmen: `FileValue` (App, Tool→Tool) und das JSON-Objekt `{"name": <nicht leer>, "data": <Base64>, "mime"?: <Text>}` (Server). Alles andere MUSS `error_field_type` ergeben, ein fehlender Wert `error_field_missing`, jeweils mit `fields.field`. Ein **unaufgelöster Verweis** (`AssetRef` oder JSON mit `asset`) MUSS `error_file_gone` ergeben (NAV-037). Das Tool DARF keine eigene Typprüfung der Datei als Wert machen. | Q1, U2, ADR-0052 | `files_test.dart` („FileFieldKind in validateValues“) |
| TOOL-056 | Ein Dateifeld SOLL `maxBytes` setzen (Beispiel `hex_dump`: 1 MiB); ist die Datei größer, MUSS der Kern **vor** dem Lauf `error_file_too_large` mit `ErrorKind.limit`, `LimitKind.size` und `fields {field, max}` liefern (Server: 413, BUILD-029). | Q1, P2, ADR-0052, A-48 | `files_test.dart`, `files_api_test.dart` |
| TOOL-057 | Die Filter `extensions` (klein, ohne Punkt) und `mimeTypes` (exakt oder `typ/*`) MÜSSEN wie das HTML-Attribut `accept` wirken: ohne Filter ist jede Datei zulässig, sonst genügt Endung **oder** MIME; ein fehlender MIME zählt nicht als Treffer. Abweichung → `error_file_type`. Der Filter ist **kein** Inhaltstest und MIME ist eine Behauptung des Absenders: Das Tool MUSS Format und Inhalt selbst prüfen. | Q1, ADR-0052 | `files_test.dart` („Filter wie accept“) |
