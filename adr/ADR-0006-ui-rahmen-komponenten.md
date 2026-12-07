# ADR-0006: UI-Rahmen und Komponentenmodell

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: C   Datum: 2026-12-01
Betrifft: U1, U6, T5

Nachtrag (Runde 4.1): Ausgabe durch ADR-0020 (`run`/`ToolOutput`); Deskriptor Alternative offen (Q-11).

## Entscheidung

Ein **Rahmen** (`ToolPage`/`ToolScaffold`) rendert jede Tool-Seite; die Tool-Definition liefert einen
**Body-Deskriptor** (`FormBody` aus Feldern/Layout/Aktionen oder `CustomBody`). Die View kennt nur
`ui_kit`-Widgets (`Gcw*`), keine direkten Material-Widgets, kein `Navigator`, keine festen Maße.
`WindowClass` (`compact` < 600 dp, `medium`, `expanded`) entscheidet über Spalten und Navigation.
Theme-Maße kommen aus `GcwMetrics`, Farben/Typografie aus `GcwTokens`/`TextTheme`. Der Rahmen rendert
auch den `ToolCodec`-Umschalter (T5), nicht das Tool.

## Kontext

Im Bestand ist `GCWTool` gleichzeitig Seite und Rahmen (`Scaffold`, `AppBar`, Popup-Menü, Scroll-View);
Tools bauen ihre Oberfläche direkt aus Material und `common_widgets`. Theme-Konstanten und Funktionen
liegen gemischt in `theme.dart` (festes `fontFamily: 'Roboto'`, `DEFAULT_MARGIN`). Ein GUI-Austausch
ohne Anfassen aller Tool-Ordner ist unmöglich (U1); Maße sind verstreut (U6); Encode/Decode steckt in
`if`-Zweigen (T5). Die UI-Spec liefert bereits `WindowClass`, `ToolPage`, `FormBody`/`CustomBody`
(`03-framework.md`, `05-app-rahmen.md`).

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. Je Tool eigenes `Scaffold` (Status quo) | U1 nein | jede Änderung trifft alle Tools | `material_ui` überall | keine | unverändert |
| 2. **Ein Rahmen + Body-Deskriptor + `ui_kit`** | U1, U6, T5, P2 | eine Stelle für Layout/Verhalten | Ordner `ui_kit/` im Paket `gcw_app` (kein eigenes Paket) | Tool-Views neu | gut, testbar |
| 3. Ein Rahmen, aber handgebaute Widget-Bäume je Tool | U1 teilweise | viel Wiederholung | wie 1 | hoch | unverändert |

## Begründung

Der Deskriptor ist der einzige Weg, den Regelfall (1.056 Tools) im flutterfreien Kern zu halten und
zugleich dieselbe Definition für REST zu nutzen (ADR-0002/0003). Er macht Layout- und Überlauftests
generisch: Der Rahmen wird einmal bei 360 dp und Schriftstufe 3.0 getestet, nicht 1.056-mal. Ausnahmen
bleiben als `CustomBody` sichtbar und einzeln getestet. Option 3 würde die Rendering-Logik in jedes
Tool kopieren und die Server-Parität verlieren.

## Konsequenzen und Risiken

- **Der Ordner `ui_kit/` wächst** (kein eigenes Paket; Eingabe, Ausgabe, Struktur, Dialoge, Listen, Medien); jede Komponente braucht
  einen Widget-Test und einen Golden-Test für kritische Zustände.
- **Verbot direkter Material-Widgets** in Tool-Views wird per Architekturtest geprüft
  (`TextField`, `DropdownButton`, `showDialog`, `SnackBar`, `Navigator`).
- **Ausnahmenliste wächst**: Tools mit Painter, Karte, Datei-Streaming bleiben `CustomBody`; sie sind
  ohnehin in `09a` zu führen.
- **Layout-Disziplin**: keine festen Breiten/Höhen, kein `Row` mit `Expanded(flex:)` in Tools; der
  Rahmen und `ui_kit` besitzen das Layout.
- **Prototyp bleibt führend** für Optik/Verhalten (Q-01); der Deskriptor beschreibt nur Struktur.

## Umkehrbarkeit / Überprüfen, wenn

Mittel: `ui_kit` und Rahmen liegen isoliert in `gcw_app`; ein Theme-/Rahmen-Tausch berührt keine
Tool-Ordner (Szenario 13). Überprüfen, wenn mehr als ~10 % der Tools `CustomBody` benötigen oder wenn
der Deskriptor Sonderfälle nicht abbildet (dann Deskriptor erweitern, nicht Tool-Ausnahmen häufen).

## Annahmen

Q-01 (Optik → Prototyp), D18 (Prototyp führend), A-04 (mehrere Dateien je Tool-Ordner). Die
UI-Spec-Kapitel `03`/`04`/`05` sind Rang 3 und werden hier bestätigt.

## Nachtrag Runde 4.6 (Q-11)

`ToolBody` wird um `MapBody`, `PainterBody`, `TableBody`, `FileBody`, `EditorBody` erweitert;
`CustomBody` bleibt für ~15 Sonderfälle (ADR-0033). Tool-Ordner bleibt im Kern, drei Pakete bleiben.
