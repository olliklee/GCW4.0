# ADR-0003: Tool-Modell, Registrierung, Metadaten und Assets

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag (Ordner pro Tool verfeinert durch ADR-0045)   Klasse: C   Datum: 2026-12-01
Teilweise ersetzt durch ADR-0042: Feldmodell (ToolField, parse) und Codec-Feld.
Betrifft: T1, T2, T3, T4, T5, T6, U2

Nachtrag (Runde 4.1): Generator/Assets/Observable durch ADR-0021 präzisiert; Ausgabe durch ADR-0020.

## Entscheidung

Ein Tool ist **ein Ordner** in `packages/gcw_core/lib/tools/<kategorie>/<tool_id>/`:

```
definition.dart     // ToolDefinition: id, aliases, category, groups, order, sortMode,
                    // texts, keywords, icon, beta, capabilities, server, codec, licenses
model.dart          // ToolModel + ToolField-Liste (Feld-IDs, Typen, Defaults)
form.dart           // optional: FormBody-Deskriptor (Layout, Aktionen)
logic/              // reines Dart
l10n/en.arb         // englische Quelltexte (Tool-Präfix), siehe ADR-0008 (Runde 2)
assets/             // Bilder/Daten des Tools
```

**Es gibt keine handgepflegte Registry.** `tool/gen_tool_entries.dart` **importiert die
Definitionen** (reines Dart, keine zweite Metadatenquelle), scannt die Ordner und erzeugt
`packages/gcw_core/lib/tools/generated/tool_entries.g.dart` (IDs, Kategorien, Gruppen, Reihenfolge,
Textschlüssel, Aliase, Fähigkeiten, Server-Status, `deferred as`-Lader). Die erzeugte Datei wird
eingecheckt; ein Architekturtest prüft mit `--check`, dass sie zum Bestand passt. Ein CSV-Master
existiert nicht (nur als Migrationsartefakt in Runde 7).

## Kontext

T1 verlangt „neues Tool = ein Ordner, keine zentralen Änderungen"; T2 verbietet eine monolithische
Registry und akzeptiert einen Generator nur, wenn er automatisch läuft und Pflegelast entfernt.
Der Bestand braucht heute 6–8 zentrale Änderungen je Tool (Registry, `all_tools_view`-Set,
Selector-Liste, `en.json`, Suchtexte, `pubspec`, ggf. Lizenz) und hat zwei Tool-Listen.

## Optionen (Registrierung)

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. Handgeschriebene Registry (Status quo) | T1/T2 nein | zwei Listen, 12k Zeilen | keine | keine | Monolith |
| 2. **Generator scannt Tool-Ordner, Ausgabe eingecheckt + Drift-Test** | T1, T2, T3, T4 | eine Quelle, sichtbare Ausgabe | ein Dart-Skript | automatierbar | Lazy Loading je Modul |
| 3. Laufzeit-Manifest (AssetManifest) ohne Codegen | T1 teilweise | keine Typisierung, kein Tree-Shaking | Assets | mittel | langsamer Start, kein `deferred` |

Option 3 scheitert an Typsicherheit und Lazy Loading: Ein Manifest liefert Strings, keine
`ToolDefinition`; `deferred as` braucht statische Importe. Option 2 ist gewählt.

## Begründung

**T1/T2.** Die Ordnerstruktur ist die einzige Wahrheit. Der Generator läuft als ein Befehl
(`dart run tool/gen_tool_entries.dart`) und wird durch den Drift-Test bei jedem `flutter test`
erzwungen. Damit ist die Registry ein **sichtbares Artefakt**, keine versteckte zweite Pflegequelle.
Das ist die Bedingung, die T2 an Generatoren stellt. Flutter bietet keinen allgemeinen
Pre-Build-Hook für Codegen; der Drift-Test ist deshalb die Absicherung, die CI (Pflicht, ADR-0023) nur
beschleunigt.

**T3 (Reihenfolge).** Jede Definition und jede Gruppe trägt `order` (int) und `sortMode`
(`manual` | `alphabetical` | `usage`). Standard ist `alphabetical`; Auswahlgruppen mit fachlicher
Reihenfolge setzen `manual` und nummerieren. Der Generator schreibt die Reihenfolge deterministisch;
ein Test baut zweimal und vergleicht.

**T4 (Plugin im Kleinen).** Familien liegen als **eine** View + Modell + Mitgliederdaten vor:
- *Zahlenfolge:* **eine** Sequenzdefinition (Mode, Logikklasse, Grenzen, Texte) erzeugt automatisch
  die fünf Werkzeuge (n-te Zahl, Vorkommen, Bereich, Ziffern, Prüfen). Neue Folge = ein Datensatz +
  eine Logikklasse, keine fünf Widget-Klassen und keine Selector-Liste.
- *Multitool:* je Decoder eine Deklaration im Tool-Ordner (`MultiToolMember`); der Generator sammelt
  sie. Kein zentrales `md_tools.dart` mehr.
- *Koordinatenformat:* je Format eine Definition (Parser, Formatierung, Widget-Info) in seinem Ordner;
  die Familie rendert die Auswahl. Neues Format = ein Ordner.
- *Irrationale Zahlen:* je Zahl ein Datenobjekt (Nachkommastellen, Suche, Name); die Familie erzeugt
  Bereichs-, n-te- und Suche-Werkzeuge.
- *Symboltabellen:* je Tabelle **ein** Ordner (`symbol_tables/<key>/` mit Config, ZIP(s), Logo und
  Texten); der Generator erzeugt die Definition. `birkenbihl` und `ita1_1929` kommen dazu (D22).

**T5 (Encode/Decode).** Die Definition führt `codecModeField` (Kennung des Modus-Feldes); die
beiden reinen Funktionen (`encode`, `decode`) liegen als `ToolCodec` in `run.dart` und werden
nachgeladen. Die View erzeugt daraus den Umschalter; der Server nutzt denselben Modus als Parameter.
**Die Auswahl passiert genau einmal im Kern** (`ToolEntry.runValues`); das Tool-Modell enthält keinen
Modus, ein Runner ist für Codec-Tools unzulässig. Dadurch enthält weder eine View noch ein Tool ein
`if (mode == …)`. Tools ohne `codecModeField` sind strukturell unterscheidbar.

**T6 (Assets).** Assets liegen im Tool-Ordner. `tool/gen_assets.dart` scannt alle `assets/`-Ordner und
schreibt einen markierten Block in `packages/gcw_core/pubspec.yaml` (eine Zeile je Verzeichnis, weil
Flutter nicht rekursiv deklariert). Ein Test prüft den Block. Kein Mensch editiert Asset-Zeilen.

**Metadaten.** Texte (Titel, Beschreibung, Beispiel, Feldtexte), Suchbegriffe, Lizenzangaben, Icon,
Beta-Kennzeichen, Fähigkeiten und Server-Status stehen in der Definition bzw. im Tool-Ordner – nicht
in der Registry. Die Registry ist nur die Summe der Definitionen.

## Konsequenzen und Risiken

- **Generator + Drift-Test** sind Pflichtbestandteil des Builds; ohne sie ist die Registry veraltet.
- **CustomBody-Ausnahmen** haben zusätzlich `view.dart` in `gcw_app` (ADR-0002); sie bleiben in der
  Ausnahmenliste und werden einzeln getestet.
- **1.182 Einträge** erzeugen eine große, aber generierte Datei; sie wird nicht von Hand gelesen.
- **`deferred as` je Tool-Modul** kann den Web-Build verlangsamen, wenn zu fein geschnitten; der
  Generator kennt einen Schalter „je Kategorie bündeln" (A12).
- **Asset-Block** wächst mit der Zahl der Asset-Ordner (nicht der Dateien). Das ist gewollt: ein
  Eintrag je Ordner, kein Eintrag je Datei.

## Umkehrbarkeit / Überprüfen, wenn

Hoch: Die generierte Datei kann jederzeit durch eine handgeschriebene ersetzt werden (dann gelten
T1/T2 wieder als verletzt). Überprüfen, wenn der Drift-Test bei mehr als 1.182 Einträgen zu langsam
wird oder wenn Flutter Workspace-Assets nicht lädt (Rückfall: Assets im App-Paket, ADR-0002).

## Annahmen

A-03 (Assets im Tool-Ordner), A-04 (mehrere Dateien), A-08 (IDs stabil), A-13 (Symboltabellen als
Datenfamilie). Q-04 (Texte) und Q-06 (Assets) sind die Maintainer-Entscheidungen.

## Nachtrag Runde 4.4 (Voll-Review)

Symboltabellen (ein Ordner, Textausgabe) durch ADR-0025; Tool-Begriff und Shared-Code durch ADR-0026.

## Nachtrag 2026-12-01

Die Option „Generatorausgabe eingecheckt + Drift-Test“ ist **überholt** (ADR-0040): Generierte
Dateien werden nicht versioniert, der Build erzeugt sie vor Analyse und Tests. `definition.dart`
enthält nur Daten; Mitglieder-Funktionen liegen in `members.dart` des Tool-Ordners.
