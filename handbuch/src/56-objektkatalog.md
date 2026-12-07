# 56 · Objektkatalog: alle Bausteine und ihre Abbildung
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: U1, U6, U7, T5, Q2
Verbindlich: [`spec/ui/21-ui-kit.md`](../../spec/ui/21-ui-kit.md) (UIX-KIT-001–015), [`spec/05-ui.md`](../../spec/05-ui.md) (UI-006, UI-023), [`spec/13-ui-delta.md`](../../spec/13-ui-delta.md) (DELTA-029, DELTA-032, DELTA-035), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md), [ADR-0033](../../adr/ADR-0033-body-varianten.md), [ADR-0006](../../adr/ADR-0006-ui-rahmen-komponenten.md)

Dieses Kapitel ist der Nachschlageteil zum Objektkatalog des UI-Handbuchs. [Kapitel 55](55-ui.md) erklärt, **wie** aus einem Katalogbaustein ein Widget auf dem Bildschirm wird. Hier steht zu jedem Baustein, welche Feldart oder welcher Rahmenteil ihn erzeugt, wo er im Neubau liegt und ob der Prototyp ihn schon zeigt. Danach kannst du bei jedem der 69 Einträge (61 Bausteine des `ui_kit` und die Fachwidgets) in einer Minute sagen, ob du ihn in einem Tool selbst aufrufst, ob ihn der Rahmen für dich erzeugt oder ob es ihn im Prototyp noch gar nicht gibt. Am Ende steht die Tabelle, in welchen neuen Baustein jede Altklasse aufgegangen ist.

Für Aussehen und Verhalten ist das UI-Handbuch führend ([Kapitel 05](05-ui-ueberblick.md)). Zweck, Parameter, Aussehen und Farben stehen deshalb **nur** dort; dieses Kapitel ergänzt, was nur die Architektur sagen kann: die Abbildung auf Feldarten, Bodies und Rahmen. Jede Zeile der Übersicht verlinkt auf den vollständigen Eintrag im eingebetteten UI-Handbuch. Nur die fünf Bausteine, die der Prototyp schon als eigene Klassen baut, haben hier einen ausführlichen Eintrag (Abschnitt 3).

## 1. So liest du den Katalog

### 1.1 Aufbau eines Eintrags

Die ausführlichen Einträge in Abschnitt 3 haben diesen Aufbau (die Übersicht in Abschnitt 2 enthält nur die Architektur-Spalten):

| Teil | Frage, die er beantwortet |
|---|---|
| Bilder | Wie sieht der Baustein aus (hell und dunkel; Quelle ist der UI-Prototyp)? |
| Zweck | Wofür gibt es ihn? |
| Flutter-Basis | Welches Material-Widget liegt darunter? |
| Parameter und Zustände | Was kann ich einstellen? Was entscheidet er selbst? |
| Farben und Formen | Welche Tokens (Rollen aus [Kapitel 09](09-ui-design.md)), Radien und Mindestmaße gelten? |
| Architektur-Abbildung | Wer erzeugt ihn, welche Feldart oder welcher Body gehört dazu, wo liegt er im Neubau? |
| Im Prototyp | Zeigt der Prototyp ihn? Wenn ja, in welcher Datei? |
| Vollständiger Eintrag | Wo steht der komplette Eintrag mit Codebeispiel, „Worauf achten“ und Barrierefreiheit? |

### 1.2 Die vier Wege und die Orte

Die Zeile „Erzeugt durch“ nennt einen von vier Wegen. Sie sind in [Kapitel 55, Abschnitt 1.2](55-ui.md) ausführlich erklärt. Hier die Kurzform:

| Weg | Wer ruft den Baustein auf? | Beispiel |
|---|---|---|
| 1 Feldart | `buildField` (ein `switch` über die sealed Klasse `FieldKind`) | `GcwTextInput` aus `TextFieldKind` |
| 2 Body | der Renderer einer Body-Variante von `ToolBody` | `GcwTable` aus `TableBody` |
| 3 Rahmen | die Tool-Seite, Navigation, Menüs, Listen | `GcwResult`, `GcwToolList` |
| 4 eigene View | die View eines `CustomBody` (Ausnahme-Tools) | `GcwPixelGrid` |

Der Ort „im Neubau“ hat drei Möglichkeiten. Fast alles liegt im Ordner `ui_kit` (kein eigenes Dart-Paket) unter `lib/ui_kit/<kategorie>/`, ein öffentliches Widget je Datei ([UIX-KIT-002](../../spec/ui/21-ui-kit.md)). Der **App-Rahmen** (`gcw_app`: Tool-Seite, Tab-Host, Seiten) liegt nicht im `ui_kit`, er ruft die Bausteine nur auf. Das **`tools/_shared/`** (auf der App-Seite, Pfad gespiegelt zum Tool-Ordner, [ADR-0033](../../adr/ADR-0033-body-varianten.md)) bleibt den Fachwidgets, die nur eine Gruppe von Tools braucht. [DELTA-035](../../spec/13-ui-delta.md) legt das fest: Karte, Tabelle und Painter sind Bausteine im `ui_kit`, tool-spezifische Fachwidgets bleiben in `tools/_shared/`. Der Kern (`gcw_core`) enthält nie ein Widget.

### 1.3 Die Angabe „Im Prototyp“

Der Prototyp unter `refactoring/arc/prototype/` belegt die Architektur an elf Tools und baut bewusst kein eigenes Paket für den Katalog ([ARC-003](../../spec/01-architektur.md), [Kapitel 10](10-architektur.md)): `ui_kit` ist **kein Dart-Paket**, sondern ein **Ordner**, im Prototyp `gcw_app/lib/src/ui_kit/`, im Zielbild `lib/ui_kit/<kategorie>/`. Der Ordner enthält im Prototyp erst fünf Bausteine (Abschnitt 3); die übrigen Widgets liegen in `gcw_app/lib/src/` und tragen oft Material-Namen.

> **Änderung (Review R6):** Der Widerspruch zwischen „Bausteine im `ui_kit`“ und „kein `ui_kit`“ ist aufgelöst: Es gibt nie ein separates Paket `ui_kit`, nur den Ordner.

Der Katalog nennt deshalb drei Werte:

| Wert | Bedeutung |
|---|---|
| ja | Der Baustein existiert im Prototyp unter diesem Namen und macht, was der Katalog beschreibt (Beispiel: `GcwResultView`). |
| ja | Der Prototyp enthält den Baustein. Bei einigen löst er dieselbe Aufgabe mit Material-Widgets oder einer kleineren Klasse. Er zeigt das Prinzip, nicht den vollen Funktionsumfang (Beispiel: `GcwSwitch` als `SwitchListTile`). |
| nein | Nur Zielbild. Der Prototyp hat dafür weder Tool noch Seite. |

### 1.4 Regeln, die für jeden Baustein gelten

Das UI-Handbuch sammelt die gemeinsamen Regeln in [Kapitel 40](ui/40-objektkatalog.html). Die Einträge unten nennen nur Abweichungen. Zum Verständnis hier die Kurzfassung:

- **Wert von außen.** Ein Eingabebaustein hält keinen eigenen Wert. Das UI-Handbuch nennt den gebundenen Wert `ToolField<T>`. In der Architektur gibt es diesen Typ im Kern nicht ([ARC-026 ENTFALLEN](../../spec/01-architektur.md), [DELTA-032](../../spec/13-ui-delta.md)): Der Kern kennt nur `FieldSpec` (Beschreibung) und Werte, der Eingabezustand liegt in der App in `ToolForm` ([Kapitel 55, Abschnitt 4](55-ui.md)). Lies `ToolField` im Katalog darum als „der Wert in `ToolForm`, beschrieben durch eine `FieldSpec`“.
- **Label oben, volle Breite, 48 dp.** Jedes Eingabewidget hat ein Pflicht-Label über dem Feld und eine Trefferfläche von mindestens 48 × 48 dp. Nebeneinander stellt nur `GcwFieldRow`. Abstände kommen aus der Stufenfolge 4 · 8 · 12 · 16 · 24 · 32 dp (`GcwMetrics`, [Kapitel 09](09-ui-design.md)), Schatten gibt es nicht.
- **`style: auto`.** Hat ein Baustein mehrere Darstellungen, entscheidet er selbst anhand von Platz und Schriftgröße ([Kapitel 09, Abschnitt 8.3](09-ui-design.md)). Ein `style` ungleich `auto` braucht in der Vorzeile den Kommentar `// GCW-STYLE: <Grund>`.
- **Fehleranzeige.** Ein Eingabefehler erscheint als Text mit Symbol unter dem Feld, erst wenn das Feld nicht leer ist. Erwartete Rechenfehler sind `Result` oder `AppException` aus dem Kern und gehen nie an den globalen Fehlerabfang ([Kapitel 40](40-fehler.md)).
- **Eigentexte und Farben.** Ein Baustein enthält keinen festen Text, keine feste Farbe (außer Datenfarben mit `// GCW-DATA-COLOR`) und keine feste Schriftgröße.
- **Web und Barrierefreiheit.** Es gibt eine Implementierung für alle Plattformen. Im Web hat jedes fokussierbare Element einen 2-dp-Fokusrahmen. Ein Zustand ist nie nur durch Farbe erkennbar.

## 2. Übersicht: alle Bausteine

Die Tabelle nennt zu jedem Baustein die Gruppe (= Seite im UI-Handbuch), die Feldart oder den Body, aus dem er entsteht, und ob der Prototyp ihn zeigt. Der Name führt zum vollständigen Eintrag im UI-Handbuch; bei den fünf Bausteinen, die der Prototyp schon baut, zum Abschnitt 3 weiter unten.

| Baustein | Gruppe | Feldart / Body / Weg | Ort im Neubau | Im Prototyp |
|---|---|---|---|---|
| [`GcwTextInput`](#gcwtextinput) | Eingabe | `TextFieldKind` | `ui_kit/input/` | ja, als echter Baustein [`gcw_text_input.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/ui_kit/gcw_text_input.dart): Eingabearten (`GcwInputType` setzt Tastatur und Filter), Einfügen- und Löschen-Knopf, Autokorrektur aus, **eigenes Kontextmenü** mit „Zwischenablage…“ (Langdruck und Rechtsklick im Web, [UI-027](../../spec/05-ui.md)). |
| [`GcwCodeEditor`](ui/41-katalog-eingabe.html#gcwcodeeditor) | Eingabe | `EditorBody` (Zielbild) | `ui_kit/input/` | Zielbild, nicht umgesetzt. |
| [`GcwListEditor`](ui/41-katalog-eingabe.html#gcwlisteditor) | Eingabe | Feldarten `stringList`, `keyValues` (folgen) | `ui_kit/input/` | Zielbild, nicht umgesetzt. |
| [`GcwNumberInput`](ui/41-katalog-eingabe.html#gcwnumberinput) | Eingabe | `IntegerFieldKind`, `DecimalFieldKind` | `ui_kit/input/` | ja, über `GcwTextInput` mit Eingabeart `decimal` in [`field_renderer.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/field_renderer.dart), ohne Stepper und Schieber. |
| [`GcwPager`](ui/41-katalog-eingabe.html#gcwpager) | Eingabe | keine Feldart | `ui_kit/input/` | Zielbild, nicht umgesetzt. |
| [`GcwChoice`](#gcwchoice) | Eingabe | `ChoiceFieldKind` | `ui_kit/input/` | ja, als echter Baustein [`gcw_choice.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/ui_kit/gcw_choice.dart) mit der `auto`-Regel: `resolveChoiceStyle` misst die Beschriftungen mit `TextPainter` und dem aktuellen Textskalierer und wählt Segmente oder Auswahlfeld (`DropdownMenu`, ab 13 Optionen mit Suchfilter). |
| [`GcwAlphabetChoice`](ui/41-katalog-eingabe.html#gcwalphabetchoice) | Eingabe | `AlphabetFieldKind` | `ui_kit/input/` | ja. `_dropdown` in [`field_renderer.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/field_renderer.dart). |
| [`GcwSwitch`](ui/41-katalog-eingabe.html#gcwswitch) | Eingabe | `FlagFieldKind` | `ui_kit/input/` | ja. `SwitchListTile` in [`field_renderer.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/field_renderer.dart), Aussehen aus `switchTheme` in [`theme.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/theme.dart). |
| [`GcwChoiceCard`](ui/41-katalog-eingabe.html#gcwchoicecard) | Eingabe | Rahmen (Willkommensseite) | `ui_kit/input/` | Zielbild, nicht umgesetzt. |
| [`GcwDateTimeInput`](ui/41-katalog-eingabe.html#gcwdatetimeinput) | Eingabe | Feldart `dateTime` (folgt) | `ui_kit/input/` | Zielbild, nicht umgesetzt. |
| [`GcwColorInput`](ui/41-katalog-eingabe.html#gcwcolorinput) | Eingabe | keine Feldart | `ui_kit/input/` | Zielbild, nicht umgesetzt. |
| [`GcwFileInput`](ui/41-katalog-eingabe.html#gcwfileinput) | Eingabe | `FileBody` (Zielbild) | `ui_kit/input/` | Zielbild, nicht umgesetzt. |
| [`GcwUnitInput`](ui/41-katalog-eingabe.html#gcwunitinput) | Eingabe | `UnitFieldKind` | `ui_kit/input/` | ja. Dropdown mit Einheitensymbol (`_dropdown`) in [`field_renderer.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/field_renderer.dart); Umrechnung im Kern (`convertUnit`). |
| [`GcwCoordinateInput`](ui/41-katalog-eingabe.html#gcwcoordinateinput) | Eingabe | `CoordinateFieldKind` | `ui_kit/input/` | ja. `GcwCoordinateField` in [`coordinate_field.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/coordinate_field.dart): Formatwahl, Teilfelder je Format, Untertyp (Gauß-Krüger). |
| [`GcwResult`](#gcwresult) | Ausgabe | `ToolOutput` (`TextOutput`, `NumberOutput`, `TableOutput`, `SectionsOutput`) | `ui_kit/output/` | ja, als echter Baustein [`gcw_result.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/ui_kit/gcw_result.dart): Karte mit Titel und Kopierknopf (`gcw_copy`, schreibt in System- und App-Zwischenablage), Einklappen nach 12 Zeilen mit „Alles anzeigen“, `GcwResult.sections` für mehrere Ausgaben. |
| [`GcwTable`](#gcwtable) | Ausgabe | `TableOutput` | `ui_kit/output/` | ja, exemplarisch: [`gcw_table.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/ui_kit/gcw_table.dart) mit **Sortieren** je Spalte (aufsteigend, absteigend, Original; numerisch, wenn alle Zellen Zahlen sind; stabil bei Gleichstand, `sortRows`). |
| [`GcwText`](ui/42-katalog-ausgabe.html#gcwtext) | Ausgabe | keine (innerer Baustein) | `ui_kit/output/` | ja. keine eigene Klasse: Widgets lesen die Rollen direkt aus `Theme.of(context).textTheme` (siehe [Kapitel 09](09-ui-design.html)). |
| [`GcwNotice`](ui/42-katalog-ausgabe.html#gcwnotice) | Ausgabe | keine (Rahmen, innerer Baustein) | `ui_kit/output/` | ja. Fehlerkarte im `GcwResultView` ([`result_view.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/result_view.dart)). |
| [`GcwImageView`](ui/42-katalog-ausgabe.html#gcwimageview) | Ausgabe | Ausgabe mit Bild (Zielbild) | `ui_kit/output/` | Zielbild, nicht umgesetzt. |
| [`GcwFileList`](ui/42-katalog-ausgabe.html#gcwfilelist) | Ausgabe | Ausgabe mit Dateien (Zielbild) | `ui_kit/output/` | Zielbild, nicht umgesetzt. |
| [`GcwAudioPlayer`](ui/42-katalog-ausgabe.html#gcwaudioplayer) | Ausgabe | Ausgabe mit Audio (Zielbild) | `ui_kit/output/` | Zielbild, nicht umgesetzt. |
| [`GcwExportPanel`](ui/42-katalog-ausgabe.html#gcwexportpanel) | Ausgabe | keine (Teil von `GcwResult`) | `ui_kit/output/` | Zielbild, nicht umgesetzt. |
| [`GcwTask`](ui/42-katalog-ausgabe.html#gcwtask) | Ausgabe | keine (Zielbild) | `ui_kit/output/` | Zielbild, nicht umgesetzt. |
| [`GcwCoordinateOutput`](ui/42-katalog-ausgabe.html#gcwcoordinateoutput) | Ausgabe | `CoordinateFieldKind` (Ergebnis) | `ui_kit/output/` | Zielbild, nicht umgesetzt. |
| [`GcwErrorView`](ui/42-katalog-ausgabe.html#gcwerrorview) | Ausgabe | `AppException` | `ui_kit/output/` | ja. Fehlerdarstellung im `GcwResultView`; globaler Fallback `showErrorDialog` in [`main.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/main.dart). |
| [`GcwResultArea`](ui/42-katalog-ausgabe.html#gcwresultarea) | Ausgabe | `Result<T>` des Kerns | `ui_kit/output/` | ja. `GcwResultView` und [`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_page.dart) (UI-025: Feldfehler am Feld, zusätzlich Meldung im Ergebnis). |
| [`GcwJobArea`](ui/42-katalog-ausgabe.html#gcwjobarea) | Ausgabe | jedes Tool mit Lauf (`run`) | `ui_kit/output/` | ja, **unter anderem Namen** (R6): `GcwRunArea` in [`run_area.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/run_area.dart) mit `ToolSession`/`RunController` ([Kapitel 45](45-jobs.md)). Der Katalog-Name `GcwJobArea` stammt aus der UI-Quelle und ist dort noch nicht umbenannt. |
| [`GcwSection`](ui/43-katalog-struktur.html#gcwsection) | Struktur | keine (innerer Baustein) | `ui_kit/layout/` | ja. `_SectionTitle` in [`destination_pages.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/destination_pages.dart). |
| [`GcwSettings`](ui/43-katalog-struktur.html#gcwsettings) | Struktur | keine (innerer Baustein) | `ui_kit/layout/` | Zielbild, nicht umgesetzt. |
| [`GcwCard`](ui/43-katalog-struktur.html#gcwcard) | Struktur | keine (innerer Baustein) | `ui_kit/layout/` | ja. Material-`Card`; das Aussehen steckt im `cardTheme` in [`theme.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/theme.dart). |
| [`GcwStack`](ui/43-katalog-struktur.html#gcwstack) | Struktur | keine (innerer Baustein) | `ui_kit/layout/` | ja. `Column` mit `SizedBox(height: GcwMetrics.space…)` direkt in den Seiten. |
| [`GcwFieldRow`](ui/43-katalog-struktur.html#gcwfieldrow) | Struktur | keine (innerer Baustein) | `ui_kit/layout/` | Zielbild, nicht umgesetzt. |
| [`showGcwSheet`](ui/44-katalog-dialoge.html#showgcwsheet) | Dialoge | keine (Rahmen) | `ui_kit/dialogs/` | ja. `showModalBottomSheet` im Menü in [`tab_host.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/tab_host.dart); Aussehen aus `bottomSheetTheme` und `dialogTheme`. |
| [`showGcwConfirm`](ui/44-katalog-dialoge.html#showgcwconfirm) | Dialoge | keine (Rahmen) | `ui_kit/dialogs/` | Zielbild, nicht umgesetzt. |
| [`showGcwMessage`](ui/44-katalog-dialoge.html#showgcwmessage) | Dialoge | keine (Rahmen) | `ui_kit/dialogs/` | ja. `SnackBar` in [`tab_host.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/tab_host.dart) und [`settings_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/settings_page.dart); Aussehen aus `snackBarTheme`. |
| [`showGcwSnack`](ui/44-katalog-dialoge.html#showgcwsnack) | Dialoge | keine (Rahmen) | `ui_kit/dialogs/` | ja. wie `showGcwMessage`. |
| [`showGcwErrorSnack`](ui/44-katalog-dialoge.html#showgcwerrorsnack) | Dialoge | `AppException` | `ui_kit/dialogs/` | Zielbild, nicht umgesetzt. |
| [`GcwMenuButton`](ui/44-katalog-dialoge.html#gcwmenubutton) | Dialoge | keine (Rahmen) | `ui_kit/dialogs/` | ja. Menü im Rahmen in [`tab_host.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/tab_host.dart). |
| [`GcwClipboardSheet`](ui/44-katalog-dialoge.html#gcwclipboardsheet) | Dialoge | keine (Rahmen) | `ui_kit/dialogs/` | Zielbild, nicht umgesetzt. |
| [`GcwToolMenu`](ui/44-katalog-dialoge.html#gcwtoolmenu) | Dialoge | keine (Rahmen) | `ui_kit/dialogs/` | ja. Menü-Sheet in [`tab_host.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/tab_host.dart). |
| [`GcwToolInfoSheet`](ui/44-katalog-dialoge.html#gcwtoolinfosheet) | Dialoge | keine (Rahmen) | `ui_kit/dialogs/` | Zielbild, nicht umgesetzt. |
| [`GcwShareSheet`](ui/44-katalog-dialoge.html#gcwsharesheet) | Dialoge | keine (Rahmen) | `ui_kit/dialogs/` | Zielbild, nicht umgesetzt. Der Prototyp liest Links (`parseToolLink` in [`deeplink.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/deeplink.dart)), baut aber kein Teilen-Sheet. |
| [`GcwHistorySheet`](ui/44-katalog-dialoge.html#gcwhistorysheet) | Dialoge | keine (Rahmen) | `ui_kit/dialogs/` | ja. `HistoryPage` in [`history_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/history_page.dart). |
| [`GcwButton`](ui/45-katalog-aktionen.html#gcwbutton) | Aktionen | keine (innerer Baustein) | `ui_kit/actions/` | ja. `FilledButton`; Farbe und Mindesthöhe 48 dp aus dem `filledButtonTheme` in [`theme.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/theme.dart). |
| [`GcwIconButton`](ui/45-katalog-aktionen.html#gcwiconbutton) | Aktionen | keine (innerer Baustein) | `ui_kit/actions/` | ja. `IconButton` mit `tooltip` in [`tab_host.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/tab_host.dart) und [`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_page.dart). |
| [`GcwPasteButton`](ui/45-katalog-aktionen.html#gcwpastebutton) | Aktionen | keine (innerer Baustein) | `ui_kit/actions/` | Zielbild, nicht umgesetzt. |
| [`GcwActionBar`](ui/45-katalog-aktionen.html#gcwactionbar) | Aktionen | keine (Rahmen) | `ui_kit/actions/` | ja. `_Header` in [`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_page.dart) (Kopf der Tool-Seite), nicht die Vierer-Leiste des Zielbilds. |
| [`GcwListItem`](ui/46-katalog-listen.html#gcwlistitem) | Listen | keine (Rahmen) | `ui_kit/lists/` | ja. `ToolTile` in [`tool_tile.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_tile.dart). |
| [`GcwGroupedList`](#gcwgroupedlist) | Listen | keine (Rahmen) | `ui_kit/lists/` | ja, [`gcw_grouped_list.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/ui_kit/gcw_grouped_list.dart) auf der Startseite |
| [`GcwReorderableList`](ui/46-katalog-listen.html#gcwreorderablelist) | Listen | keine (Rahmen) | `ui_kit/lists/` | Zielbild, nicht umgesetzt. |
| [`GcwSearchField`](ui/46-katalog-listen.html#gcwsearchfield) | Listen | keine (Rahmen) | `ui_kit/lists/` | ja. Suche in [`home_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/home_page.dart). |
| [`GcwChipBar`](ui/46-katalog-listen.html#gcwchipbar) | Listen | keine (Rahmen) | `ui_kit/lists/` | Zielbild, nicht umgesetzt. |
| [`GcwSessionCard`](ui/46-katalog-listen.html#gcwsessioncard) | Listen | keine (Rahmen) | `ui_kit/lists/` | ja. Tab-Karten im Tabs-Sheet ([`tabs_sheet.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tabs_sheet.dart)); die frühere `TabsPage` entfällt. |
| [`GcwLicenseList`](ui/46-katalog-listen.html#gcwlicenselist) | Listen | keine (Rahmen) | `ui_kit/lists/` | Zielbild, nicht umgesetzt. |
| [`GcwToolList`](ui/46-katalog-listen.html#gcwtoollist) | Listen | keine (Rahmen) | `ui_kit/lists/` | ja. `ToolsPage` und `FavoritesPage` in [`destination_pages.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/destination_pages.dart), Zeilen als `ToolTile`. |
| [`GcwTile`](ui/46-katalog-listen.html#gcwtile) | Listen | keine (Rahmen) | `ui_kit/lists/` | Zielbild, nicht umgesetzt. |
| [`GcwTileGrid`](ui/46-katalog-listen.html#gcwtilegrid) | Listen | keine (Rahmen) | `ui_kit/lists/` | Zielbild, nicht umgesetzt. |
| [`GcwIntentRow`](ui/46-katalog-listen.html#gcwintentrow) | Listen | keine (Rahmen) | `ui_kit/lists/` | Zielbild, nicht umgesetzt. |
| [`GcwCardRail`](ui/46-katalog-listen.html#gcwcardrail) | Listen | keine (Rahmen) | `ui_kit/lists/` | Zielbild, nicht umgesetzt. |
| [`GcwZoomPanel`](ui/47-katalog-medien.html#gcwzoompanel) | Medien | keine (innerer Baustein) | `ui_kit/media/` | Zielbild, nicht umgesetzt. |
| [`GcwTouchCanvas`](ui/47-katalog-medien.html#gcwtouchcanvas) | Medien | keine (Hilfsklasse) | `ui_kit/media/` | Zielbild, nicht umgesetzt. |
| [`GcwPainterView`](ui/48-katalog-fachwidgets.html#gcwpainterview) | Fachwidgets | `PainterBody` (Zielbild) | `ui_kit/media/` (Ordner ist ein Vorschlag), Klasse `GcwPainter` (DELTA-029, DELTA-035) | Zielbild, nicht umgesetzt. |
| [`GcwPixelGrid`](ui/48-katalog-fachwidgets.html#gcwpixelgrid) | Fachwidgets | CustomBody | `tools/_shared/` (App-Seite, Zuordnung ist ein Vorschlag) | Zielbild, nicht umgesetzt. |
| [`GcwBoardEditor`](ui/48-katalog-fachwidgets.html#gcwboardeditor) | Fachwidgets | CustomBody | `tools/_shared/` (App-Seite, Zuordnung ist ein Vorschlag) | Zielbild, nicht umgesetzt. |
| [`GcwKeyPad`](ui/48-katalog-fachwidgets.html#gcwkeypad) | Fachwidgets | CustomBody | `tools/_shared/` (App-Seite, Zuordnung ist ein Vorschlag) | Zielbild, nicht umgesetzt. |
| [`GcwElementGrid`](ui/48-katalog-fachwidgets.html#gcwelementgrid) | Fachwidgets | CustomBody | `tools/_shared/` (App-Seite, Zuordnung ist ein Vorschlag) | Zielbild, nicht umgesetzt. |
| [`FormulaText`](ui/48-katalog-fachwidgets.html#formulatext) | Fachwidgets | CustomBody | `tools/_shared/` (App-Seite, Zuordnung ist ein Vorschlag) | Zielbild, nicht umgesetzt. |
| [`GcwMapView`](ui/48-katalog-fachwidgets.html#gcwmapview) | Fachwidgets | `MapBody` (Zielbild) | `ui_kit/media/` (Ordner ist ein Vorschlag), Klasse `GcwMap` (DELTA-029, DELTA-035) | Zielbild, nicht umgesetzt. |
| [`Koordinaten-Hüllen`](ui/48-katalog-fachwidgets.html) | Fachwidgets | `CoordinateFieldKind` | App: `fields/` | ja, `GcwCoordinateField` in [`coordinate_field.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/coordinate_field.dart) |

### 2.1 Feldarten des Kerns und ihre Bausteine

Weg 1 ist der wichtigste, weil er der Regelfall für Tool-Autoren ist: Sie schreiben eine `FieldSpec` mit einer `FieldKind`, und `buildField` wählt das Widget. Die Feldarten stehen vollständig in [`fields.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/fields.dart), der Renderer in [`field_renderer.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/field_renderer.dart) ([UI-023](../../spec/05-ui.md), [Kapitel 55, Abschnitt 3](55-ui.md)):

| Feldart (`FieldKind`) | Baustein im Katalog | Widget im Prototyp |
|---|---|---|
| `TextFieldKind(multiline)` | `GcwTextInput` | `TextField` (1 oder 3 Zeilen) |
| `IntegerFieldKind(min, max)` | `GcwNumberInput` | `TextField` mit Ziffern |
| `DecimalFieldKind` | `GcwNumberInput` (`decimal`) | `TextField` mit Dezimaltastatur |
| `FlagFieldKind` | `GcwSwitch` | `SwitchListTile` |
| `ChoiceFieldKind(options)` | `GcwChoice` | `SegmentedButton` oder Dropdown |
| `MultiFieldKind(options)` | **kein eigener Katalogeintrag** (siehe unten) | `GcwMultiSelectField` |
| `CoordinateFieldKind` | `GcwCoordinateInput` | `GcwCoordinateField` |
| `UnitFieldKind(category, categoryField)` | `GcwUnitInput` | Dropdown mit Symbol |
| `AlphabetFieldKind` | `GcwAlphabetChoice` | Dropdown |

Drei weitere Feldarten sind im Zielbild vorgesehen und kommen erst mit dem ersten Tool, das sie braucht ([DELTA-032](../../spec/13-ui-delta.md)): `dateTime` (→ `GcwDateTimeInput`), `stringList` und `keyValues` (→ `GcwListEditor`). Bei `FamilyBody` wählt die Mitgliederliste (`GcwMemberList` in [`member_list.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/member_list.dart)) das Familienmitglied, bevor die Felder des Mitglieds erscheinen.

> **Lücke im Katalog:** `MultiFieldKind` hat im UI-Handbuch keinen eigenen Baustein. Das UI-Handbuch kennt nur den Schalter mit `style: checkbox` für „Listen mit Mehrfachauswahl“. Der Prototyp baut dafür `GcwMultiSelectField`. Wer das `ui_kit` baut, muss entscheiden: `GcwChoice` um Mehrfachauswahl erweitern oder einen neuen Katalogeintrag anlegen ([UIX-KIT-013](../../spec/ui/21-ui-kit.md)). Beides ist Sache der Maintainer.

### 2.2 Wie die Orte zusammenpassen

| Ort | Bausteine |
|---|---|
| `ui_kit/input/` | die 14 Eingabebausteine |
| `ui_kit/output/`, `layout/`, `dialogs/`, `actions/`, `lists/`, `media/` | Ausgabe (13), Struktur (5), Dialoge (11), Aktionen (4), Listen (12), Medien (2) |
| `ui_kit/media/` (als `GcwPainter`, `GcwMap`) | die Renderer der Bodies `PainterBody` und `MapBody` ([DELTA-029](../../spec/13-ui-delta.md), [DELTA-035](../../spec/13-ui-delta.md)) |
| `tools/_shared/` (App-Seite) | `GcwPixelGrid`, `GcwBoardEditor`, `GcwKeyPad`, `GcwElementGrid`, `FormulaText` |

> **Annahme:** [DELTA-035](../../spec/13-ui-delta.md) nennt keine Namen für „tool-spezifisch“. Die Zuordnung der fünf Fachwidgets zu `tools/_shared/` folgt der Beschreibung im UI-Handbuch (je eine Gruppe von Tools). Die Maintainer können sie ändern, ohne dass ein Tool-Ordner betroffen ist.

## 3. Bausteine, die der Prototyp schon baut

Diese fünf Bausteine gibt es im Prototyp als eigene Klassen im Ordner `gcw_app/lib/src/ui_kit/`. Ihr Eintrag zeigt deshalb, wie der Katalog im Code aussieht. Alle übrigen Bausteine stehen nur in der Tabelle oben; der Name führt zum vollständigen Eintrag im UI-Handbuch.

### GcwTextInput

!shots[widget](gcwtextinput-1 "Mehrzeiliges Feld mit Fokus (Einfügen und Löschen im Feld) und leeres Feld mit Platzhalter."; gcwtextinput-2 "Fehlerzustand mit Symbol und Text unter dem Feld sowie ein schreibgeschütztes Feld."; gcwtextinput-3 "Kontextmenü mit dem Eintrag „Zwischenablage…“ hinter „Einfügen“.")

**Zweck:** Ein- oder mehrzeiliges Textfeld mit Einfügen, Löschen und Tastaturvorgabe je Eingabeart.

**Flutter-Basis:** `TextField` mit `InputDecoration`. Der Baustein hält einen eigenen `TextEditingController` und gleicht ihn über `FieldTextSync` mit dem `ToolField<String>` ab. Der Controller wird nur gesetzt, wenn der Text abweicht, damit der Cursor nicht springt.

**Parameter und Zustände:**

| Parameter | Wirkung |
|---|---|
| `inputType` | Zehn Werte (`text`, `integerList`, `digits`, `digitsAndSpace`, `digitsAndComma`, `binarySpace`, `binaryDot`, `hexSpace`, `bearing`, `minutesSeconds`). Setzt `TextInputFormatter` und `keyboardType` gemeinsam und entfernt verbotene Zeichen. |
| `mask` | `#` Ziffer, `A` Buchstabe, `*` beliebiges Zeichen, alles andere ist Literal. |
| `singleLine` | `true`: einzeilig, Enter löst `onSubmitted` aus. Standard: mehrzeilig, wächst von `minLines` (3) bis `maxLines` (10), danach scrollt das Feld. |
| `monospace` | Festbreitenschrift der Ergebnisse. |
| `validator` / `errorText` | `validator` liefert Fehlertext oder `null`; ein von außen gesetzter `errorText` hat Vorrang. |
| `showPaste`, `showClear`, `readOnly`, `required`, `maxLength` | Suffix-Aktionen, Schreibschutz (kopierbar ohne Cursor), Pflichtfeld, Längenlimit. |

**Farben und Formen:** Füllung `field`, Rahmen `border-strong` 1 dp, fokussiert 2 dp `accent-text`, Fehler 2 dp `error`. Radius 12 dp, Mindesthöhe 56 dp, Suffix-Knöpfe 48 × 48 dp. `field` dunkel ({{sw:#26282F}} `#26282F`), `field` hell ({{sw:#FFFFFF}} `#FFFFFF`).

**Architektur-Abbildung:**

- Erzeugt durch: Weg 1: `buildField` erzeugt ihn aus der Feldart (Zweig `TextFieldKind`, `multiline` wählt Einzeilen- oder Mehrzeilenfeld).
- Feldart oder Body im Kern: `TextFieldKind`.
- Ort im Neubau: `ui_kit/input/`.

**Im Prototyp:** ja, als echter Baustein [`gcw_text_input.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/ui_kit/gcw_text_input.dart): Eingabearten (`GcwInputType` setzt Tastatur und Filter), Einfügen- und Löschen-Knopf, Autokorrektur aus, **eigenes Kontextmenü** mit „Zwischenablage…“ (Langdruck und Rechtsklick im Web, [UI-027](../../spec/05-ui.md)). `mask` ist Zielbild. Erklärung: [Kapitel 31](31-zwischenablage.md).

**Vollständiger Eintrag:** [UI-Handbuch: GcwTextInput](ui/41-katalog-eingabe.html#gcwtextinput)

### GcwChoice

!shots[widget](gcwchoice-1 "Segmente für 2 bis 4 kurze Optionen und die Variante toggle."; gcwchoice-2 "Auswahlfeld mit Sheet-Liste (kompakt)."; gcwchoice-3 "Ab 13 Optionen: Suchfeld oben im Sheet.")

**Zweck:** Auswahl aus 2 bis n Optionen; die Konfiguration bestimmt die Darstellung.

**Flutter-Basis:** `SegmentedButton<T>` (bis 4 Optionen, `showSelectedIcon: false`), `DropdownMenu<T>` (mittel/weit), eine Sheet-Liste über `showGcwSheet` (kompakt) und `Switch` (Variante `toggle`).

**Parameter und Zustände:** `style`: `auto`, `segmented`, `picker`, `toggle`. Die `auto`-Regel mit n Optionen:

| Fall | Darstellung |
|---|---|
| 2 ≤ n ≤ 4 und alle Labels passen | Segmente |
| n ≤ 4, aber ein Label passt nicht, oder 5 ≤ n ≤ 12 | Auswahlfeld (kompakt Sheet mit Liste, mittel/weit Menü am Feld, höchstens 8 Einträge sichtbar) |
| n > 12 oder `searchable: true` | Auswahlfeld mit Suche (Sheet-Suchfeld bzw. `DropdownMenu(enableFilter: true)`) |
| `style: toggle` (nur explizit, n == 2) | An/Aus-Zeile, die zweite Option ist „an“ |

**Farben und Formen:** Gewähltes Segment `accent` mit `on-accent` und Fettschrift; Spur `field`. Auswahlfeld wie ein Textfeld (Radius 12 dp, 48 dp) mit Pfeil; gewählte Sheet-Zeile mit Häkchen.

**Architektur-Abbildung:**

- Erzeugt durch: Weg 1: `buildField` erzeugt ihn aus der Feldart (Zweig `ChoiceFieldKind`); die Optionen sind `Choice(id, labelKey)`.
- Feldart oder Body im Kern: `ChoiceFieldKind`.
- Ort im Neubau: `ui_kit/input/`.

**Im Prototyp:** ja, als echter Baustein [`gcw_choice.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/ui_kit/gcw_choice.dart) mit der `auto`-Regel: `resolveChoiceStyle` misst die Beschriftungen mit `TextPainter` und dem aktuellen Textskalierer und wählt Segmente oder Auswahlfeld (`DropdownMenu`, ab 13 Optionen mit Suchfilter). `toggle` und die Sheet-Liste auf dem Handy sind Zielbild.

**Vollständiger Eintrag:** [UI-Handbuch: GcwChoice](ui/41-katalog-eingabe.html#gcwchoice)

### GcwResult

!shots[widget](gcwresult-1 "Oben ein kurzer Ergebnistext, unten ein langer Text, der nach maxCollapsedLines einklappt und „Alles anzeigen“ anbietet."; gcwresult-2 "GcwResult.sections: mehrere Blöcke in einer Karte, je Block ein Kopierknopf, dazu das Menü."; gcwresult-3 "„Alles anzeigen“ öffnet ein hohes Sheet mit dem vollständigen, markierbaren Text.")

**Zweck:** Der eine Ergebnisblock jedes Tools: Karte mit Titel, Inhalt, Kopierknopf und Aktionsmenü.

**Flutter-Basis:** `GcwCard`, `SelectableText` bzw. `SelectionArea`, `GcwMenuButton`.

**Parameter und Zustände:**

| Parameter | Wirkung |
|---|---|
| `text` / `child` | Genau eines von beiden. Ein leerer Text baut keine Karte. |
| `title` | `null` zeigt „Ergebnis“ (`commonResult`), `''` unterdrückt den Titel. |
| `copyText` | Text für den Kopierknopf, Standard `text`. `''` schaltet das Kopieren ab. |
| `copyVariants` | Weitere Kopierformen („Kopieren als …“) im Menü. |
| `actions` | Zusätzliche Menüeinträge. „Teilen“ ist im Menü immer enthalten und ohne `Capability.share` deaktiviert mit Grund. |
| `maxCollapsedLines` | Standard 12, `0` = nie einklappen. Längerer Text klappt ein, „Alles anzeigen“ öffnet ein Sheet (`GcwSheetSize.tall`). |
| `monospace`, `meta`, `emptyHint`, `error` | Festbreitenschrift, Zeile unter dem Inhalt (z. B. Anzahl), Hinweis bei leerem Text, `GcwNotice(kind: error)` statt Inhalt. |
| `GcwResult.sections` | Je Abschnitt Label, Inhalt und eigener Kopierknopf. |

**Farben und Formen:** Fläche `surface`, Rand `hairline`, Radius 16 dp, Titel in `text2`.

**Architektur-Abbildung:**

- Erzeugt durch: Weg 3: der App-Rahmen (Tool-Seite, Navigation, Menüs) baut und öffnet ihn: die Tool-Seite zeigt das `ToolOutput` des Kerns, das Tool baut kein Widget.
- Feldart oder Body im Kern: `ToolOutput` (`TextOutput`, `NumberOutput`, `TableOutput`, `SectionsOutput`; Beispiel ROT-13 in [Kapitel 07 §7.1](07-ui-tool-seite.md)).
- Ort im Neubau: `ui_kit/output/`.

**Im Prototyp:** ja, als echter Baustein [`gcw_result.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/ui_kit/gcw_result.dart): Karte mit Titel und Kopierknopf (`gcw_copy`, schreibt in System- und App-Zwischenablage), Einklappen nach 12 Zeilen mit „Alles anzeigen“, `GcwResult.sections` für mehrere Ausgaben. ROT-13 zeigt das: Abschnitt „Ergebnis“ plus Tabelle „Alle Rotationen“ aus `SectionsOutput`/`TableOutput` des Kerns.

**Vollständiger Eintrag:** [UI-Handbuch: GcwResult](ui/42-katalog-ausgabe.html#gcwresult)

### GcwTable

!shots[widget](gcwtable-1 "Nach „Wert“ absteigend sortiert, die Summenzeile bleibt unten, der Zähler zeigt „5 Einträge“."; gcwtable-2 "26 Zeilen, Filter „2“ aktiv: Zähler „9 von 26 Einträgen“, im Menü je Kopierspalte ein Eintrag."; gcwtable-3 "5 Spalten bei 360 dp und großer Schrift: Die Tabelle scrollt waagerecht, die Kopfzeile scrollt mit.")

**Zweck:** Tabellen und Wertelisten mit Kopfzeile, Sortierung, Filter, Zähler und Kopierspalten.

**Flutter-Basis:** `Table` in `GcwCard`, `GcwSearchField`, `GcwMenuButton`. Kein `DataTable`.

**Parameter und Zustände:**

| Teil | Wirkung |
|---|---|
| `GcwColumn(header, type, width, alignEnd, monospace, copy, sortable)` | Beschreibt eine Spalte. Ohne jeden `header` gibt es keine Kopfzeile und kein Sortieren. |
| `rows` | Zellen sind `String`, `num`, `Widget`, `GcwCell` oder `null`. `GcwCell(display, sortValue, copyText)` trennt Anzeige, Sortierwert und Kopiertext. |
| `type: auto` | Alle Zellen `num` ergeben Zahl (rechtsbündig, nach App-Sprache formatiert). Texte werden nie als Zahl geraten. |
| `footerRows` | Summenzeilen. Sie werden nie sortiert oder gefiltert und zählen nicht mit. |
| `filter` | `auto`: Filterfeld ab 20 Zeilen. `always`/`never` nur mit `// GCW-STYLE`-Kommentar. |
| `showCount`, `maxRows`, `copyAll`, `initialSort`, `onRowTap` | Zähler, Zeilenlimit (200, danach „Mehr anzeigen“), Tabelle kopieren, Startsortierung, Tippen auf Zeile (Index der Originalreihenfolge). |
| `GcwTable.keyValue` | Schlüssel/Wert-Paare mit optionaler Fußzeile. |

**Farben und Formen:** Kopfzeile fett mit 2-dp-Linie, Spalten durch 1-dp-Haarlinie getrennt, ungerade Zeilen leicht getönt, 12 dp Spaltenabstand. Kein Merkmal beruht nur auf Farbe.

**Architektur-Abbildung:**

- Erzeugt durch: Weg 2: Renderer der Variante `TableBody` (TOOL-032); dazu Tabellenausgabe in Ergebnissen.
- Feldart oder Body im Kern: `TableBody` (Zielbild).
- Ort im Neubau: `ui_kit/output/`.

**Im Prototyp:** ja, exemplarisch: [`gcw_table.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/ui_kit/gcw_table.dart) mit **Sortieren** je Spalte (aufsteigend, absteigend, Original; numerisch, wenn alle Zellen Zahlen sind; stabil bei Gleichstand, `sortRows`). Die Daten kommen als `TableOutput` (Spaltenköpfe als Textschlüssel, Zellen als Text) aus dem Kern; Sortieren ist Darstellung und ändert die Daten nicht. Weitere Optionen (Spalten ausblenden, Filter, Export) hängen später an `GcwTableColumn`.

**Vollständiger Eintrag:** [UI-Handbuch: GcwTable](ui/42-katalog-ausgabe.html#gcwtable)

### GcwGroupedList

!shots[widget](gcwgroupedlist-1 "14 Einträge (mindestens 13): eine Karte je Anfangsbuchstabe mit Kopfzeile in Akzentfarbe."; gcwgroupedlist-2 "Ab 40 Einträgen zusätzlich eine Buchstabenleiste am Rand (Ausschnitt)."; gcwgroupedlist-3 "Web: Gruppenkarten in bis zu drei Spalten.")

**Zweck:** Liste in Gruppen mit angehefteten Kopfzeilen und Buchstabenleiste.

**Flutter-Basis:** `CustomScrollView` mit `SliverMainAxisGroup` und angehefteten Kopfzeilen.

**Parameter und Zustände:** `GcwGroupedList<T>(items, groupOf, itemBuilder, {groupLabelOf, groupMinItems = 13, scrubberMinItems = 40, header, controller})`. `items` ist bereits gefiltert und sortiert; Filter und Sortierung gehören nicht in das Widget. Ab `groupMinItems` entsteht je Gruppe eine Karte, darunter nur eine Karte für alle. Die Gruppe liefert `groupOf`: bei lateinischer Schrift der erste Buchstabe ohne Akzent, bei Koreanisch der Anfangskonsonant der Silbe, sonst `#`.

**Farben und Formen:** Das UI-Handbuch nennt keine eigenen Werte; es gelten die gemeinsamen Regeln (Farben nur aus `ColorScheme` und `GcwTokens`, Maße aus `GcwMetrics`, Datenfarben mit `// GCW-DATA-COLOR`).

**Architektur-Abbildung:**

- Erzeugt durch: Weg 3: der App-Rahmen (Tool-Seite, Navigation, Menüs) baut und öffnet ihn; die Gruppen kommen aus `toolGroups` (`src/groups.dart`, Reihenfolge `order`, dann `id`).
- Feldart oder Body im Kern: keine (Rahmen).
- Ort im Neubau: `ui_kit/lists/`.

**Im Prototyp:** ja. [`gcw_grouped_list.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/ui_kit/gcw_grouped_list.dart) auf der Startseite: angeheftete Buchstabenköpfe nativ mit `SliverMainAxisGroup` + `PinnedHeaderSliver`, Buchstabenleiste als Eigenbau (Flutter hat keine), Schwellen zur Anschauung 5/8 statt 13/40 ([UI-028](../../spec/05-ui.md), [Kapitel 06 §6.1](06-ui-start-listen.md)). Die Kategorie-Abschnitte in `ToolsPage` ([`destination_pages.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/destination_pages.dart)) bleiben einfache Abschnitte.

**Vollständiger Eintrag:** [UI-Handbuch: GcwGroupedList](ui/46-katalog-listen.html#gcwgroupedlist)

## 4. Ablöse der Altklassen: Alt → Neu (verdichtet)

Die Altapp hat 101 Klassen mit dem Präfix `GCW`, eine Zusatzklasse (`GCWSymbolTableTool`) und 83 Hilfsfunktionen und -typen in `lib/common_widgets`. Wer ein Tool aus dem Bestand migriert, sucht hier den Altnamen und nimmt den neuen Baustein, dessen Abschnitt oben steht ([Kapitel 85](85-migration.md) beschreibt den Ablauf). Die vollständige Zeile je Klasse (Alt, Neu, Art) steht im [UI-Handbuch, Seite 49](ui/49-katalog-abloese.html#klassen-101), die Hilfsfunktionen H1 bis H83 [dort ebenfalls](ui/49-katalog-abloese.html#hilfsfunktionen-und-hilfstypen-h1-bis-h83). Diese Tabelle fasst nach dem **neuen** Baustein zusammen.

Die Art der Ablöse bedeutet:

| Art | Bedeutung |
|---|---|
| ersetzt | Ein anderer Baustein mit eigener Schnittstelle übernimmt die Aufgabe. |
| zusammengeführt | Mehrere Altklassen mit gleicher Aufgabe werden ein Baustein. |
| aufgeteilt | Eine Altklasse wird mehrere neue Teile. |
| entfällt | Kein Ersatz nötig. |
| bleibt | Fachwidget oder Funktion, die weiter existiert. |

Zwei Regeln für Auswahlen helfen bei der Entscheidung: `GCWTwoOptionsSwitch` wird ein `GcwChoice` mit Enum, wenn es zwei gleichrangige Modi sind (Verschlüsseln oder Entschlüsseln), und ein `GcwSwitch` mit `bool`, wenn nur ein Merkmal zugeschaltet wird (zum Beispiel „mit Leerzeichen“). `GCWDropDown` wird bis 4 kurze Werte ein `GcwChoice` mit Segmenten, bis 12 Werte ein Auswahlfeld, darüber ein Auswahlfeld mit Suche.

> **Regel:** Nach der Migration darf eine Tool-View keine Klasse mit Präfix `GCW` und keine Funktion `themeColors()`, `showSnackBar` oder `gcwTextStyle` mehr verwenden. Ein Architekturtest prüft das ([Kapitel 60](60-tests.md)).

| Neu | Alt (Auswahl) | Art |
|---|---|---|
| `GcwTextInput` | `GCWTextField`, `GCWIntegerListTextField`, die Eingabefilter `GCW…InputFormatter` (zum Beispiel `GCWOnly01AndDotInputFormatter` → `inputType: binaryDot`), `GCWMaskTextInputFormatter` (→ `mask`) | zusammengeführt |
| `GcwCodeEditor` | `GCWCodeTextField` | ersetzt |
| `GcwListEditor` | `GCWStringlistEditor`, `GCWKeyValueEditor`, `GCWFormulaListEditor` (zusätzlich ein Formelrechner-Widget) | zusammengeführt, aufgeteilt |
| `GcwNumberInput` | `GCWIntegerTextField`, `GCWDoubleTextField`, `GCWIntegerSpinner`, `GCWDoubleSpinner`, `GCWSlider`, `GCWAngle`, `GCWBearing` | zusammengeführt |
| `GcwPager` | `GCWPageSpinner` | ersetzt |
| `GcwChoice` | `GCWDropDown`, `GCWDropDownSpinner`, `GCWABCSpinner`, `GCWABCDropDown`, `GCWSignDropDown`, `GCWTwoOptionsSwitch`, `GCWThreeOptionsSwitch` | zusammengeführt |
| `GcwAlphabetChoice` | `GCWAlphabetDropDown`, `GCWLanguagesAlphabetDropDown` | ersetzt |
| `GcwSwitch` | `GCWSwitch`, `GCWOnOffSwitch`, `GCWCheckBox` | zusammengeführt |
| `GcwDateTimeInput` | `GCWDatePicker`, `GCWCustomDatePicker`, `GCWDateTimePicker` | zusammengeführt |
| `GcwColorInput` | `GCWColorPicker`, `GCWColors` | zusammengeführt |
| `GcwFileInput` | `GCWOpenFile` | ersetzt |
| `GcwUnitInput` | `GCWUnitInput`, `GCWUnits`, `GCWDistance`, `GCWUnitDropDown`, `GCWUnitPrefixDropDown` | zusammengeführt |
| `GcwCoordinateInput`, `GcwCoordinateOutput` | `GCWCoords`, `GCWCoordsFormatSelector`, `GCWCoordsPasteButton`, `GCWCoordsOutput`, `GCWCoordsOutputFormat` | ersetzt, zusammengeführt |
| `GcwResult` | `GCWDefaultOutput`, `GCWOutput`, `GCWMultipleOutput`, `GCWOutputText`, `GCWTextViewer` | zusammengeführt |
| `GcwTable` | `GCWColumnedMultilineOutput` | ersetzt |
| `GcwFileList`, `GcwImageView`, `GcwAudioPlayer` | `GCWFilesOutput`; `GCWImageView`, `GCWImageViewFullScreen`, `GCWGallery`; `GCWSoundPlayer` | ersetzt, zusammengeführt |
| `GcwText` | `GCWText` und die Stilfunktionen `gcwTextStyle`, `gcwMonotypeTextStyle`, `gcwHyperlinkTextStyle` und weitere (H16 bis H22) | ersetzt |
| `GcwExportPanel` | `GCWTextExport` | ersetzt |
| `GcwTask` | `GCWAsyncExecuter` | ersetzt |
| `GcwSection`, `GcwSettings`, `GcwFieldRow` | `GCWTextDivider`, `GCWDivider`; `GCWExpandableTextDivider`; `GCWToolBar` | ersetzt, zusammengeführt |
| `GcwButton`, `GcwIconButton`, `GcwPasteButton`, `GcwMenuButton` | `GCWButton`, `GCWSubmitButton`; `GCWIconButton`; `GCWPasteButton`; `GCWPopupMenu` | ersetzt, zusammengeführt |
| `GcwToolList`, `GcwSessionCard` mit Rahmen | `GCWToolList`; `GCWTabMenu` (aufgeteilt auf Rahmen, Karte und Chipleiste) | ersetzt, aufgeteilt |
| `ToolDefinition`, `ToolHost`, `ToolPage` | `GCWTool` | ersetzt |
| `GcwZoomPanel` | `GCWPainterContainer`, `GCWSymbolTableZoomButtons` | ersetzt |
| Fachwidgets (Karte, Symboltabellen, Skript, IP-Adresse) | `GCWMapView`, `GCWMapViewScalebar`, `GCWSymbolContainer`, `GCWSymbolTable…`, `GCWizardScript`, `GCWIPAddress` | bleibt |
| (kein Ersatz) | `GCWSelection`, `GCWWebStatefulWidget`, `GCWDialogButton`, `GCWTextSelectionControls` | entfällt |
| Editor-Seite und `ClipboardService` | `GCWClipboardEditor` | aufgeteilt |

Die Hilfsfunktionen H1 bis H83 lassen sich in sieben Gruppen lesen:

| Alt (Auszug) | Neu |
|---|---|
| `showSnackBar`, `showGCWDialog`, `showGCWAlertDialog`, `showDeleteAlertDialog` (H1 bis H4) | `showGcwMessage`, `showGcwSheet`, `showGcwConfirm` (mit `destructive: true`) |
| `gcwTextStyle`, `gcwMonotypeTextStyle`, `gcwDescriptionTextStyle`, `gcwBoldTextStyle` (H16 bis H21) | `TextTheme` und `GcwText(role: …)` |
| `themeColors()`, `ROUNDED_BORDER_RADIUS` (H27, H28) | `ColorScheme` mit `GcwTokens` und `GcwMetrics` ([Kapitel 09](09-ui-design.md), Abschnitt 3.4) |
| `maxScreenWidth`, `maxScreenHeight` (H25, H26) | `MediaQuery.sizeOf` und die Fensterklasse |
| `saveByteDataToFile`, `saveStringToFile`, `downloadFileAsync` (H61, H76, H77) | `GcwExportPanel` und der Adapter `platform/files` |
| `canCopy`, `canCut`, `canPaste`, `handleCopy`, `selectedText` und weitere (H51 bis H54, H65 bis H67, H78) | entfallen: ein einziger `gcwTextContextMenuBuilder` ersetzt sie |
| `deepLinkURL`, `deeplinkToolId` (H58 bis H60) | im UI-Handbuch `ToolLink.encode`; in der Architektur die Link-Regeln aus [Kapitel 35](35-navigation.md) |

## 5. Weiterlesen

- [Kapitel 55](55-ui.md): wie aus Feldart, Body und Rahmen ein Widget entsteht, `buildField` und `ToolForm` im Detail.
- [Kapitel 09](09-ui-design.md): Farben, Schriften und Maße, auf die sich jede Zeile „Farben und Formen“ bezieht.
- [Kapitel 57](57-ui-und-architektur.md): was die Architektur vom UI-Handbuch übernimmt, präzisiert oder ersetzt.
- [Kapitel 60](60-tests.md): Widget-Tests je Baustein und die Architekturtests (`GCW`-Präfix, Datenfarben).
- [UI-Handbuch: Objektkatalog](ui/40-objektkatalog.html): gemeinsame Regeln und Aufbau der Einträge.
- [`spec/ui/21-ui-kit.md`](../../spec/ui/21-ui-kit.md): die verbindlichen Regeln UIX-KIT-001 bis 015.
