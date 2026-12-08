# 09 · Design: Tokens, Farben, Typografie, Schriftstufen, Abstände
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: U6, U1, Q2
Verbindlich: [`spec/ui/20-theme.md`](../../spec/ui/20-theme.md) (UIX-THM-001–012), [`spec/05-ui.md`](../../spec/05-ui.md) (UI-011–016), [UIX-KIT-005/006/009](../../spec/ui/21-ui-kit.md), [ADR-0006](../../adr/ADR-0006-ui-rahmen-komponenten.md), [DELTA-014](../../spec/13-ui-delta.md)

Dieses Kapitel erklärt, wie das Aussehen von GC Wizard 4.0 so im Code steht, dass kein Tool-Ordner eine Farbe, einen Abstand oder eine Schriftgröße kennt. Du lernst, was ein **Design-Token** ist, wie die Palette (hell und dunkel) in ein Flutter-`ThemeData` übersetzt wird, wie die drei Schriftstufen mit der Systemskala zusammenspielen, was `style: auto` bedeutet und warum ein Tippziel mindestens 48 dp groß ist. Am Ende weißt du, welche Datei du ändern musst, wenn das ganze Design wechselt (Szenario 13), und wo der Prototyp noch hinter dem Zielbild zurückbleibt.

Die Optik ist Sache der UI-Spezifikation und des UI-Prototyps (Rang 1, siehe [Kapitel 05](05-ui-ueberblick.md)). Dieses Kapitel beschreibt nur die **Technik** dahinter. Die Gestaltungsregeln selbst (warum Orange, welche Radien) stehen im [UI-Handbuch: Design](ui/20-design.html) und in [`02-theme-schrift-sprache.md`](../../../ui/doc/spec/02-theme-schrift-sprache.md).

## 1. Das Problem: feste Werte im Widget

Im Bestand steht vieles direkt im Widget: eine Farbe als `Color(0xFF…)`, ein Abstand als `EdgeInsets.all(13)`, ein `fontFamily: 'Roboto'`. Das hat drei Folgen. Erstens stimmt ein „gerade passender“ Wert in einem der beiden Themes (hell oder dunkel) nicht. Zweitens müsste ein Redesign Hunderte Tool-Ordner anfassen. Drittens findet niemand mehr, wo ein Wert herkommt.

Anforderung [U6](../../anforderungen.md) verlangt deshalb: Theme-Konstanten liegen **zentral** und werden **abgerufen**. Ein Widget fragt nach der **Rolle** („Text auf Akzentfläche“), nie nach dem Wert („dunkles Grau“). Der Wert steht genau einmal in einer Datei.

| Falsch (fester Wert im Widget) | Richtig (Rolle aus dem Theme) | Regel |
|---|---|---|
| `Color(0xFFFF9800)` | `Theme.of(context).colorScheme.primary` | [UI-011](../../spec/05-ui.md) |
| `EdgeInsets.all(13)` | `GcwMetrics.pagePadding` bzw. `gap` | [UI-012](../../spec/05-ui.md) |
| `TextStyle(fontSize: 15)` | `Theme.of(context).textTheme.bodyMedium` | [UI-013](../../spec/05-ui.md) |
| `fontFamily: 'Roboto'` im Tool | kommt aus dem Theme (Noto Sans) | [UIX-THM-005](../../spec/ui/20-theme.md) |

Ein Token ist also nichts Magisches: Es ist ein **benannter Wert**, der an einer Stelle definiert ist und von dort aus an alle Widgets verteilt wird. Das Wort „Rolle“ meint dasselbe aus Sicht des Widgets.

## 2. Der Weg eines Tokens

```mermaid
%% caption: Die Palette steht einmal in theme.dart. Von dort fließt sie über ThemeData zu jedem Widget.
flowchart TB
  PAL["Palette: const-Farben hell und dunkel"]
  BT["buildTheme(Brightness)"]
  CS["ColorScheme (Rollen von Material)"]
  EXT["Zusatz-Tokens (Zielbild: GcwTokens)"]
  CT["Component-Themes: Karte, Feld, Button"]
  TD["ThemeData"]
  MA["MaterialApp: theme, darkTheme, themeMode"]
  W["Widget: Theme.of(context)"]
  PAL --> BT
  BT --> CS
  BT --> EXT
  BT --> CT
  CS --> TD
  EXT --> TD
  CT --> TD
  TD --> MA
  MA --> W
```

Die Kette hat vier Stationen. **Palette:** Konstanten für jede Rolle, einmal für hell, einmal für dunkel. **`buildTheme`:** eine Funktion, die aus der Palette ein `ThemeData` baut. **`MaterialApp`:** bekommt beide Themes und schaltet je nach `themeMode` (System, hell, dunkel) um. **Widget:** liest mit `Theme.of(context)`; ändert sich das Theme, baut Flutter alle Leser neu.

> **Hinweis:** `const` bedeutet in Dart: Der Wert steht schon beim Kompilieren fest und liegt nur einmal im Speicher. Eine `Color(0xAARRGGBB)` ist ein 32-Bit-Wert aus Alpha, Rot, Grün und Blau. Mehr dazu in der [Dart-Referenz](96-dart-flutter-referenz.md).

## 3. Die Palette

Die Rollen und ihre Werte stammen aus der UI-Spezifikation ([02, §1.1](../../../ui/doc/spec/02-theme-schrift-sprache.md)). Orange ist ein Signal (Auswahl, Hauptaktion, Fokus), nie Dekoration. Orange Flächen tragen dunkle Schrift (`on-accent`). Orange **Schrift** ist immer `accent-text`, weil {{sw:#FF9800}} `#FF9800` auf Weiß nur ein Kontrastverhältnis von 2,16:1 erreicht (Mindestwert 4,5:1, [UIX-THM-003](../../spec/ui/20-theme.md)).

| Rolle | Aufgabe | Hell | Dunkel |
|---|---|---|---|
| `canvas` | Seitenhintergrund | {{sw:#F5F3ED}} `#F5F3ED` | {{sw:#2A2B33}} `#2A2B33` |
| `surface` | Karten, Kacheln | {{sw:#FFFFFF}} `#FFFFFF` | {{sw:#33333D}} `#33333D` |
| `raised` | Menüs, erhöhte Flächen | {{sw:#FFFFFF}} `#FFFFFF` | {{sw:#3D3E49}} `#3D3E49` |
| `sheet` | Sheets, Dialoge | {{sw:#F1EEE5}} `#F1EEE5` | {{sw:#3D3E49}} `#3D3E49` |
| `field` | Eingabefelder | {{sw:#FFFFFF}} `#FFFFFF` | {{sw:#26282F}} `#26282F` |
| `hairline` | dekorative Linien | {{sw:#D9D4C7}} `#D9D4C7` | {{sw:#4F505E}} `#4F505E` |
| `border-strong` | Rahmen interaktiver Elemente | {{sw:#85807A}} `#85807A` | {{sw:#7C7E8E}} `#7C7E8E` |
| `text` / `text2` / `text3` | Haupttext, Beschreibung, Hinweis | {{sw:#1E1E24}} `#1E1E24` / {{sw:#4A4A55}} `#4A4A55` / {{sw:#6B6B76}} `#6B6B76` | {{sw:#FFFFFF}} `#FFFFFF` / {{sw:#C9CBD3}} `#C9CBD3` / {{sw:#B0B2BE}} `#B0B2BE` |
| `accent` | Fläche, Hauptaktion | {{sw:#FF9800}} `#FF9800` | {{sw:#FFAB40}} `#FFAB40` |
| `accent-text` | orange Schrift, Fokusring | {{sw:#9A4F00}} `#9A4F00` | {{sw:#FFAB40}} `#FFAB40` |
| `on-accent` | Text auf Akzentfläche | {{sw:#1E1E24}} `#1E1E24` | {{sw:#1F1F26}} `#1F1F26` |
| `accent-soft` | Hintergrund ausgewählter Elemente | {{sw:#FFE8C7}} `#FFE8C7` | {{sw:#4A3D2A}} `#4A3D2A` |
| `error` | Fehler | {{sw:#C62828}} `#C62828` | {{sw:#FF8A80}} `#FF8A80` |

Dazu kommen drei Rollen, die nur in einer bestimmten Situation gebraucht werden. Die Palette ist damit vollständig (18 Rollen, [THM-1](../../../ui/doc/spec/02-theme-schrift-sprache.md)):

| Rolle | Aufgabe | Hell | Dunkel |
|---|---|---|---|
| `success` | Erfolg (zum Beispiel `GcwNotice` der Art `success`) | {{sw:#1B6E3C}} `#1B6E3C` | {{sw:#69F0AE}} `#69F0AE` |
| `scrim` | Abdunkelung hinter Sheets und Dialogen | `#591E1E24` (ARGB, 35 % Deckkraft) | `#8C000000` (ARGB, 55 % Deckkraft) |
| `formula-variable` | Variable im Formeltext des Formelrechners | {{sw:#B35900}} `#B35900` | {{sw:#FFA726}} `#FFA726` |

Die beiden Scrim-Werte haben acht Hexziffern. Die ersten zwei Ziffern sind der Alphakanal (`0x59` = 89 von 255, also rund 35 %), erst danach folgen Rot, Grün und Blau. Das ist die Schreibweise, die Flutter in `Color(0xAARRGGBB)` erwartet. Die Tabelle gilt für das Zielbild und den Prototyp gleichermaßen: Der Prototyp definiert alle 18 Rollen in `theme.dart`.

### 3.1 Von der Rolle zum Flutter-Objekt: Tabelle 1.2

Eine Rolle der Palette ist zunächst nur ein Name mit zwei Farbwerten. Damit ein Widget sie benutzen kann, muss sie an einer Stelle des `ThemeData` landen. Manche Rollen haben im Material-`ColorScheme` einen passenden Platz (`accent` ist `primary`), andere nicht (die Feldfüllung). Die UI-Spezifikation legt für jede Rolle genau ein Ziel fest ([02, §1.2](../../../ui/doc/spec/02-theme-schrift-sprache.md), [THM-8](../../../ui/doc/spec/02-theme-schrift-sprache.md)):

| Rolle | Ziel im Theme |
|---|---|
| `canvas` | `scaffoldBackgroundColor`, zusätzlich `colorScheme.surfaceContainerLow` |
| `surface` | `colorScheme.surface` |
| `raised` | `colorScheme.surfaceContainerHigh` |
| `sheet` | `GcwTokens.sheet` (für `bottomSheetTheme` und `dialogTheme`) |
| `field` | `GcwTokens.fieldFill` |
| `hairline` | `GcwTokens.hairline` und `colorScheme.outlineVariant` |
| `border-strong` | `colorScheme.outline` |
| `text` | `colorScheme.onSurface`; zugleich `colorScheme.inverseSurface` (Snackbar-Hintergrund) |
| `canvas` als Snackbar-Text | `colorScheme.onInverseSurface` |
| `text2` | `colorScheme.onSurfaceVariant` und `GcwTokens.textSecondary` |
| `text3` | `GcwTokens.textTertiary` |
| `accent` | `colorScheme.primary` |
| `on-accent` | `colorScheme.onPrimary` |
| `accent-text` | `GcwTokens.accentText` |
| `accent-soft` | `GcwTokens.accentSoft` |
| `error` | `colorScheme.error` |
| `success` | `GcwTokens.success` |
| `scrim` | `GcwTokens.scrim` |
| `formula-variable` | `GcwTokens.formulaVariable` |

Zwei Besonderheiten erklären sich aus dieser Tabelle. Erstens steht `text` an zwei Stellen: Dieselbe Farbe ist Haupttext und, auf der Snackbar, Hintergrund. Die Snackbar ist deshalb auf hellem Theme dunkel und auf dunklem Theme hell, ohne dass dafür eine eigene Rolle nötig wäre ([THM-12](../../../ui/doc/spec/02-theme-schrift-sprache.md)). Zweitens bleiben `colorScheme.secondary` und `colorScheme.tertiary` im Zielbild die Werte aus `ColorScheme.fromSeed`. Sie färben nur Operator und Zahl im Formeltext und müssen auf `surface` mindestens 4,5:1 erreichen ([THM-13](../../../ui/doc/spec/02-theme-schrift-sprache.md)). Der Prototyp weicht hier ab und benutzt `secondary` für `accent-text` (siehe Abschnitt 4).

### 3.2 Kontrast, Fokus und Auswahl: Tabelle 1.3

Kontrast ist das Helligkeitsverhältnis zweier Farben, gemessen nach WCAG als Zahl zu 1. Normaler Text braucht mindestens 4,5, Rahmen und Symbole mindestens 3,0. Die Palette ist so gewählt, dass jedes Paar besteht. Die Zahlen sind berechnet ([02, §1.3](../../../ui/doc/spec/02-theme-schrift-sprache.md)):

| Paar | Hell | Dunkel | Anforderung |
|---|---|---|---|
| `text` auf `canvas` | 14,94 | 14,08 | Text 4,5 |
| `text2` auf `surface` | 8,74 | 7,71 | Text 4,5 |
| `text3` auf `surface` | 5,26 | 5,92 | Text 4,5 |
| `text3` auf `raised` | 5,26 | 5,02 | Text 4,5 |
| `accent-text` auf `surface` | 6,01 | 6,63 | Text 4,5 |
| `accent-text` auf `accent-soft` | 5,05 | 5,60 | Text 4,5 |
| `on-accent` auf `accent` | 7,69 | 8,70 | Text 4,5 |
| `error` auf `surface` | 5,62 | 5,47 | Text 4,5 |
| `border-strong` auf `field` / `surface` | 3,91 / 3,91 | 3,67 / 3,11 | Nicht-Text 3,0 |
| `hairline` auf `canvas` | 1,33 | 1,77 | nur dekorativ |

Daraus folgen fünf Regeln:

- **THM-14:** Ein Test berechnet jedes Paar der Tabelle aus dem echten `buildTheme` und prüft die Anforderung in Hell und Dunkel. Ändert jemand einen Farbwert, schlägt der Test an, bevor ein Nutzer die schlechte Lesbarkeit sieht.
- **THM-15:** Orange Schrift auf hellem Grund ist immer `accent-text`, nie `accent`. Das reine Orange {{sw:#FF9800}} `#FF9800` hat auf Weiß nur 2,16:1.
- **THM-16:** Der Fokusring ist 2 dp breit und hat die Farbe `GcwTokens.accentText`.
- **THM-17:** Fokus, Auswahl und Fehler sind nie nur durch Farbe erkennbar. Auswahl hat zusätzlich einen 2-dp-Rahmen oder Fettschrift, ein Fehler zusätzlich Text, ein Link zusätzlich einen Unterstrich. Wer Farben schlecht unterscheidet, verliert dadurch keine Information.
- **THM-18:** `hairline` trägt keine Information (Trennlinie, Kartenrand) und ist deshalb von der Kontrastpflicht ausgenommen. Genau deshalb ist ihr Wert so blass.

### 3.3 Datenfarben: die einzige Ausnahme (THM-19 bis THM-22)

Manche Farben sind selbst der Inhalt: die Spalte „Farbe“ einer RAL-Tabelle, ein Feld im Spielbrett, der weiße Untergrund eines QR-Codes. Solche Werte dürfen fest im Code stehen, weil sie nicht zum Design gehören und bei Theme-Wechsel gleich bleiben müssen. Vier Regeln begrenzen die Ausnahme:

| Regel | Inhalt |
|---|---|
| THM-19 | Feste Farbwerte sind nur für Daten erlaubt (Farbtabellen, Spielfelder, Karten). |
| THM-20 | Jede Zeile mit festem Farbwert trägt den Kommentar `// GCW-DATA-COLOR`. |
| THM-21 | Ein Architekturtest findet jedes `Color(0x…)` und `Colors.*` in `lib/` ohne diesen Kommentar und meldet Datei und Zeile. |
| THM-22 | Beschriftung, Rahmen, Fokus und Auswahl um eine Datenfarbe herum kommen aus dem Theme, nie aus der Datenfarbe. |

```dart
// conform: a data color, marked, with theme tokens around it
final swatch = Color(ral.argb); // GCW-DATA-COLOR
// not conform: a design color hard-coded in a widget
Container(color: Color(0xFFFF9800));
```

### 3.4 Die alten `ThemeColors` (R1 bis R31)

Die Altapp kennt eine Klasse `ThemeColors` mit 31 Rollen, abgerufen über `themeColors()` (240 Aufrufe in `lib/`). Im Neubau gibt es weder die Klasse noch die Funktion ([THM-23](../../../ui/doc/spec/02-theme-schrift-sprache.md)). Jede alte Rolle hat genau ein Ziel. Die Tabelle fasst gleichartige Rollen zusammen. Wer ein Tool migriert, sucht hier den alten Namen und nimmt das Ziel. Die vollständige Zeilenliste steht in [02, §1.5](../../../ui/doc/spec/02-theme-schrift-sprache.md).

| Alt (Nummer, Name) | Neu | Bemerkung |
|---|---|---|
| R1 `mainFont`, R9 `textFieldFillText`, R25 `dialogText` | `colorScheme.onSurface` | Standardtext, auch im Feld und im Dialog |
| R2 `primaryBackground` | `scaffoldBackgroundColor` (`canvas`) | Seitenhintergrund |
| R3 `inputBackground`, R8 `textFieldFill`, R14 `switchTrack2` | `GcwTokens.fieldFill` | Feldfüllung; die Schalterspur (aus) bekommt zusätzlich 2 dp Rahmen `outline` |
| R4 `secondary`, R13 `switchTrack1`, R15 `checkBoxActiveColor`, R16 `checkBoxFillColor` | `colorScheme.primary` | Akzent |
| R5 `focused`, R10 `hyperLinkText` | `GcwTokens.accentText` | Fokusring und Link (alt grün/cyan bzw. `deepOrange` mit 2,85:1) |
| R6 `inactive`, R22 `listSubtitle` | `colorScheme.onSurfaceVariant` bzw. `GcwTokens.textSecondary` | deaktivierter Text, Untertitel |
| R7 `textFieldHintText` | `GcwTokens.textTertiary` | Platzhalter |
| R11 `switchThumb1`, R17 `checkBoxCheckColor` | `colorScheme.onPrimary` | Daumen (ein), Häkchen |
| R12 `switchThumb2` | `colorScheme.outline` | Daumen (aus) |
| R18 bis R20 (Checkbox Fokus, Hover, Druck) | `colorScheme.primary` mit Transparenz | Overlays |
| R21 `outputListOddRows` | `colorScheme.surfaceContainerLow` | ungerade Tabellenzeilen |
| R23 `iconImageBackground` | `colorScheme.surfaceContainerHigh` | Icon-Hintergrund |
| R24 `dialog` | `GcwTokens.sheet` | Dialog und Sheet |
| R26 `messageBackground` | `colorScheme.inverseSurface` | Snackbar |
| R27 `gridBackground` | `colorScheme.surface` | Spielfeld-Raster |
| R28 `formulaNumber`, R29 `formulaMath` | `colorScheme.tertiary`, `colorScheme.secondary` | Zahl und Operator im Formeltext |
| R30 `formulaVariable` | `GcwTokens.formulaVariable` | Variable im Formeltext |
| R31 `formulaError` | `colorScheme.error` | Fehler im Formeltext |

Die Abbildung wird beim Aufbau des Themes gegen die Altthemes (13 verschiedene Farben je Thema) und gegen die Kontrasttabelle geprüft ([THM-24](../../../ui/doc/spec/02-theme-schrift-sprache.md), Spike S2). Der Prototyp migriert keine Tools aus dem Bestand und enthält diese Abbildung deshalb nicht.

!shots[ui](tool-caesar-handy "Zielbild hell und dunkel: Karten auf canvas, Hauptaktion in Akzentfarbe"; tool-caesar-einstellungen-handy "Zielbild: ausgeklappte Optionen mit Feldern auf der Fläche field")

Zwei Regeln schützen die Palette. Erstens: **Feste Farben sind nur für Daten erlaubt**, etwa eine RAL-Tabelle oder ein Spielfeld, und die Zeile trägt den Kommentar `// GCW-DATA-COLOR` ([UIX-THM-002](../../spec/ui/20-theme.md)). Der Rahmen, die Beschriftung und der Fokus um eine Datenfarbe herum kommen trotzdem aus dem Theme. Zweitens: Fokus, Auswahl und Fehler sind nie **nur** durch Farbe erkennbar, sondern zusätzlich durch Rahmen, Text oder Symbol.

## 4. `theme.dart` im Prototyp

**Im Prototyp:** Die Datei [`theme.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/theme.dart) (244 Zeilen) setzt genau das um. Zuerst stehen die Palette-Konstanten, Präfix `_l` für hell, `_d` für dunkel. Der Unterstrich macht sie privat: Außerhalb der Datei kann niemand `_lAccent` benutzen, das erzwingt „Werte nur hier“.

```dart
// gcw_app/lib/src/theme.dart (Auszug)
// --- Palette hell (02 §1.1) ---
const _lCanvas = Color(0xFFF5F3ED);
const _lSurface = Color(0xFFFFFFFF);
const _lAccent = Color(0xFFFF9800);
const _lAccentText = Color(0xFF9A4F00);
const _lOnAccent = Color(0xFF1E1E24);
const _lError = Color(0xFFC62828);

// --- Palette dunkel (02 §1.1) ---
const _dCanvas = Color(0xFF2A2B33);
const _dAccent = Color(0xFFFFAB40);
const _dAccentText = Color(0xFFFFAB40);
```

Dann wählt `buildTheme(Brightness)` je nach Helligkeit die passende Konstante. Das Muster `final accent = dark ? _dAccent : _lAccent;` steht 15-mal untereinander. Danach folgt der wichtigste Schritt, die Abbildung auf das `ColorScheme`:

```dart
// gcw_app/lib/src/theme.dart (Auszug aus buildTheme)
// THM-2: erst Seed, dann jede Rolle überschreiben.
final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness)
    .copyWith(
      primary: accent,
      onPrimary: onAccent,
      secondary: accentText,
      onSecondary: onAccent,
      surface: surface,
      onSurface: text,
      onSurfaceVariant: text2,
      error: error,
      onError: dark ? _dOnAccent : Colors.white,
      primaryContainer: accentSoft,
      onPrimaryContainer: text,
      surfaceContainerLowest: field,
      surfaceContainerLow: canvas,
      surfaceContainer: surface,
      surfaceContainerHigh: raised,
      surfaceContainerHighest: sheet,
      outline: borderStrong,
      outlineVariant: hairline,
    );
```

`ColorScheme.fromSeed` erzeugt aus einer Farbe ein **vollständiges** Schema, damit keine Rolle leer bleibt (zum Beispiel für Komponenten, die wir nicht anfassen). `copyWith` überschreibt dann jede Rolle, die die Palette festlegt. Das ist die „zwei Schritte“-Regel: Seed als Sicherheitsnetz, Palette als Wahrheit.

Der Prototyp hat inzwischen auch die zweite Hälfte der Tabelle aus Abschnitt 3.1: `GcwTokens`, die `ThemeExtension` für alle Rollen ohne Platz im `ColorScheme` (Datei [`tokens.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/tokens.dart), 111 Zeilen, Abschnitt 5). `buildTheme` baut sie aus denselben `_l…`/`_d…`-Konstanten und hängt sie in `ThemeData.extensions` ein. Die Rollen ohne `ColorScheme`-Platz stehen also nicht mehr „versteckt“ in freien Feldern des Schemas, sondern unter ihrem eigenen Namen:

```dart
// gcw_app/lib/src/theme.dart (Auszug aus buildTheme)
final tokens = GcwTokens(
  accentSoft: accentSoft,
  accentText: accentText,
  hairline: hairline,
  fieldFill: field,
  sheet: sheet,
  textSecondary: text2,
  textTertiary: text3,
  scrim: dark ? _dScrim : _lScrim,
  success: dark ? _dSuccess : _lSuccess,
  formulaVariable: dark ? _dFormulaVariable : _lFormulaVariable,
);
// ... later, in the ThemeData(...) call:
extensions: [tokens], // THM-8: register the custom roles
```

Zusätzlich setzt der Prototyp einige `ColorScheme`-Rollen so, dass Material-Widgets ohne weitere Konfiguration richtig aussehen. Das ist ein Komfort, keine zweite Wahrheit: Die Tabelle 3.1 bleibt maßgeblich.

| Rolle der Palette | `GcwTokens` (Zielbild und Prototyp) | zusätzlich im `ColorScheme` des Prototyps |
|---|---|---|
| `accent-text` | `accentText` | `secondary` (Abweichung von THM-13, siehe Abschnitt 10) |
| `accent-soft` | `accentSoft` | `primaryContainer`, `indicatorColor` der Navigationsleiste |
| `field` | `fieldFill` | `surfaceContainerLowest`, `fillColor` des Eingabefelds |
| `sheet` | `sheet` | `surfaceContainerHighest` |
| `hairline` | `hairline` | `outlineVariant`, `dividerColor` |
| `text2`, `text3` | `textSecondary`, `textTertiary` | `onSurfaceVariant`, `hintStyle` des Eingabefelds |
| `success`, `scrim`, `formula-variable` | `success`, `scrim`, `formulaVariable` | keine (`scrim` speist `bottomSheetTheme.modalBarrierColor`) |

Zuletzt füllt `buildTheme` die **Component-Themes**, also die Voreinstellungen ganzer Widget-Arten. Ein Beispiel ist die Karte: Alle `Card`-Widgets sehen damit gleich aus, ohne dass ein Tool etwas angeben muss.

```dart
// gcw_app/lib/src/theme.dart (Auszug aus buildTheme)
cardTheme: CardThemeData(
  color: surface,
  surfaceTintColor: Colors.transparent,
  elevation: 0,
  margin: EdgeInsets.zero,
  shape: RoundedRectangleBorder(
    borderRadius: radius,                       // const Radius.circular(16)
    side: BorderSide(color: hairline),
  ),
),
```

`elevation: 0` und `surfaceTintColor: Colors.transparent` setzen die Regel „keine Schatten“ um: Tiefe entsteht durch Fläche und Rand. `Colors.transparent` und `Colors.white` stehen nur in dieser Datei. Sie ist der einzige Ort, an dem Farbwerte stehen dürfen ([UIX-THM-010](../../spec/ui/20-theme.md)).

Die Karte ist nur eines von mehreren Component-Themes. Der Prototyp setzt außerdem diese, jeweils mit Werten aus der Palette und aus `GcwMetrics`:

| Theme | Was es festlegt | Regel |
|---|---|---|
| `snackBarTheme` | Hintergrund `text`, Schrift `canvas`, `elevation: 0` (dunkle Snackbar auf hellem Theme und umgekehrt) | THM-12 |
| `bottomSheetTheme` | Fläche `sheet`, Scrim aus `GcwTokens.scrim`, obere Ecken 24 dp, ohne Schatten | THM-10, THM-29 |
| `dialogTheme` | Fläche `sheet`, Radius 20 dp, ohne Schatten | THM-10, THM-29 |
| `switchTheme` | Spur aus: `field` mit Rahmen `border-strong`; Spur ein: `accent`; Daumen aus: `border-strong`; Daumen ein: `on-accent` | THM-11 |
| `inputDecorationTheme` | gefüllt mit `field`, Rahmen `border-strong`, Radius 12 dp, fokussiert 2 dp in `accent-text` | THM-16 |

```dart
// gcw_app/lib/src/theme.dart (Auszug): Switch und Fokusring
switchTheme: SwitchThemeData(
  trackColor: WidgetStateProperty.resolveWith(
    (s) => s.contains(WidgetState.selected) ? accent : field,
  ),
  thumbColor: WidgetStateProperty.resolveWith(
    (s) => s.contains(WidgetState.selected) ? onAccent : borderStrong,
  ),
  trackOutlineColor: WidgetStatePropertyAll(borderStrong),
),
// ...
focusedBorder: OutlineInputBorder(
  borderRadius: fieldRadius,
  borderSide: BorderSide(color: accentText, width: GcwMetrics.focusWidth),
),
```

`WidgetStateProperty.resolveWith` ist Flutters Antwort auf die Frage „Welche Farbe hat dieses Ding gerade?“. Ein Schalter kann gedrückt, fokussiert, gewählt oder gesperrt sein, und die Funktion bekommt die Menge der aktuellen Zustände (`WidgetState`) und liefert die passende Farbe. Hier prüft sie nur `selected`: ein Schalter ist an oder aus. Der Fokusring bekommt `accentText` statt `accent`, weil ein Ring aus dem reinen Orange auf hellem Grund unter dem Kontrastwert bliebe (THM-15, THM-16). Die Datei hat jetzt 244 Zeilen (vorher 157); der Zuwachs sind die Palette-Konstanten für `success`, `scrim` und `formula-variable`, das `TextTheme` (Abschnitt 6) und diese Component-Themes.

!shots[proto](proto-tool-medium "Prototyp hell und dunkel: Karten mit 16 dp Radius und Haarlinie, Hauptaktion in Orange"; proto-divide-error "Prototyp: Fehler am Feld (Rolle error) und im Ergebnis (Rolle errorContainer)")

## 5. Zusatz-Tokens: `GcwTokens` und `GcwMetrics`

**Zielbild:** Das `ColorScheme` kennt nicht jede Rolle, die GC Wizard braucht (Feldfüllung, Haarlinie, orange Schrift). Das UI-Handbuch sieht deshalb zwei Klassen vor ([UI-Handbuch: Design §1](ui/20-design.html)):

- `GcwTokens` ist eine `ThemeExtension`. Das ist eine eigene Klasse, die Flutter im `ThemeData` mitführt und beim Wechsel von hell zu dunkel weich überblendet (`lerp`). Zugriff: `Theme.of(context).extension<GcwTokens>()!`.
- `GcwMetrics` ist eine Sammlung von `static const`-Maßen: `minTap = 48`, `gap = 12`, `pagePadding = 16`, `fieldRadius = 12`, `cardRadius = 16`, `sheetRadius = 24`, `dialogMaxWidth = 560`, `hairline = 1`, `focusWidth = 2`.

```dart
// Zielbild (UI-Handbuch 20-design.md): lib/ui_kit/_internal/gcw_metrics.dart
abstract final class GcwMetrics {
  static const double minTap = 48;            // minimum tap target (dp)
  static const double gap = 12;               // spacing between fields
  static const double pagePadding = 16;       // page margin on phones
  static const double fieldRadius = 12, cardRadius = 16, sheetRadius = 24;
  static const double dialogMaxWidth = 560;   // dialog on wide windows
  static const double hairline = 1, focusWidth = 2;
}
```

`abstract final class` heißt: Man kann die Klasse weder ableiten noch instanziieren. Sie ist nur ein Namensraum für Konstanten.

Die Regeln dazu: Maße (Abstände, Radien, Icon-Größen) kommen aus `GcwMetrics` ([UI-012](../../spec/05-ui.md), [UIX-THM-004](../../spec/ui/20-theme.md)), Farben aus `colorScheme` oder `GcwTokens` ([UI-011](../../spec/05-ui.md)). Ein Test oder Lint (siehe [Kapitel 60](60-tests.md)) findet jedes `Color(0x…)` und `Colors.*` ohne `// GCW-DATA-COLOR`.

**Im Prototyp:** Beide Klassen stehen in [`tokens.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/tokens.dart) im Paket `gcw_app` (das `ui_kit` als eigenes Paket gibt es nicht, Abschnitt 10). `GcwTokens` hat genau die zehn Felder aus [THM-7](../../../ui/doc/spec/02-theme-schrift-sprache.md). Der Zugriff ist eine Zeile:

```dart
// gcw_app/lib/src/tokens.dart (Auszug)
@immutable
final class GcwTokens extends ThemeExtension<GcwTokens> {
  const GcwTokens({required this.accentSoft, required this.accentText, /* ... */});
  final Color accentSoft; // background of selected elements
  final Color accentText; // orange text and focus ring (contrast 4.5:1)
  // ... hairline, fieldFill, sheet, textSecondary, textTertiary, scrim, success, formulaVariable

  /// Short form; `!` is safe because buildTheme always registers the extension.
  static GcwTokens of(BuildContext context) =>
      Theme.of(context).extension<GcwTokens>()!;

  /// Smooth transition when switching light <-> dark.
  @override
  GcwTokens lerp(GcwTokens? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return GcwTokens(accentSoft: mix(accentSoft, other.accentSoft), /* ... */);
  }
}
```

Zeile für Zeile: `@immutable` und `final class` versprechen, dass ein `GcwTokens`-Objekt nie verändert wird und niemand davon erbt. `ThemeExtension<GcwTokens>` ist der Vertrag mit Flutter: Die Klasse muss `copyWith` und `lerp` liefern. `lerp` (lineare Interpolation) ist der Grund für die Erweiterung: Beim Wechsel von hell auf dunkel ruft Flutter `lerp` mit `t` von 0 bis 1 auf, und die Farben blenden weich über, statt zu springen. Der `!` hinter `extension<GcwTokens>()` sagt dem Compiler „das ist nicht `null`“. Das ist sicher, weil `buildTheme` die Erweiterung immer registriert (THM-8). Ein Widget schreibt `GcwTokens.of(context).accentText` (im Prototyp ruft das noch kein Widget auf, die Methode ist für das `ui_kit` vorbereitet) statt `Theme.of(context).extension<GcwTokens>()!.accentText`. Das `copyWith` des Prototyps deckt nur drei Felder ab (`accentSoft`, `accentText`, `success`). THM-7 verlangt `copyWith` für jedes Feld; das ist eine Lücke, die kein Test im Prototyp auffängt.

`GcwMetrics` ist im Prototyp um die Abstandsstufen und zwei Mindestbreiten erweitert, die der Entwurf noch nicht hatte:

```dart
// gcw_app/lib/src/tokens.dart (Auszug)
abstract final class GcwMetrics {
  static const double space4 = 4, space8 = 8, space12 = 12, space16 = 16;
  static const double space24 = 24, space32 = 32;
  static const double minTap = 48;            // minimum tap target, does not scale with text
  static const double gap = 12;               // spacing between fields
  static const double pagePadding = 16;       // page margin on phones
  static const double fieldRadius = 12, cardRadius = 16, sheetRadius = 24;
  static const double dialogRadius = 20, dialogMaxWidth = 560;
  static const double hairline = 1, focusWidth = 2;
  static const double partMinWidth = 96, partMinWidthText = 120; // coordinate parts (THM-32)
}
```

Die Abstandsstufen `space4` bis `space32` benutzt der Prototyp tatsächlich: `main.dart`, `tab_host.dart`, `destination_pages.dart`, `history_page.dart` und `home_page.dart` schreiben `EdgeInsets.all(GcwMetrics.space16)` und `SizedBox(height: GcwMetrics.space8)`. Das ist der Beleg für „ein Redesign ändert nur `theme.dart` und `tokens.dart`“. Auch [`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/tool_page.dart) und [`run_area.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/run_area.dart) benutzen die Stufen (`EdgeInsets.fromLTRB(GcwMetrics.space16, GcwMetrics.space12, …)`), nicht mehr nackte Zahlen. Was dem Prototyp zum Zielbild bleibt (kein eigenes `ui_kit`-Paket, kein Test gegen nackte Zahlen), steht in [Abschnitt 10](#10-was-der-prototyp-nicht-zeigt).

Die Maße der Tabelle 2.1 stehen in [Abschnitt 8.1](#8-1-abstaende-und-formen), die zugehörigen Regeln THM-25 bis THM-32 ebenfalls dort.

Wer einen neuen Wert braucht, geht so vor: Zuerst prüfen, ob eine Rolle passt. Wenn nicht, den Wert als neue Rolle in der Palette-Tabelle (UI-Spezifikation) eintragen, dann in `GcwTokens` (Feld, `copyWith`, `lerp`) und in `buildTheme`. Niemals einen Wert „nur kurz“ im Widget festhalten.

## 6. Typografie

Es gibt zwei Schriftfamilien ([UIX-THM-006](../../spec/ui/20-theme.md)): **Noto Sans** für die Oberfläche und als Unicode-Rückfall, **Courier Prime** für Ergebnisse, Code und Koordinaten (Festbreite). Beide stehen unter der SIL Open Font License und werden mitgeliefert; Roboto entfällt. Ein Tool setzt nie `fontFamily`, sondern wählt eine **Textrolle** aus `Theme.of(context).textTheme`.

Die Größen gelten für die Stufe „mittel“. Die Stufen „klein“ (0,875-fach) und „groß“ (1,25-fach) stehen in derselben Tabelle, damit du die Zahlen nicht selbst ausrechnen musst. Sie entstehen **nicht** durch eigene Größen im Code, sondern durch den `TextScaler` (Abschnitt 7): Das `TextTheme` kennt nur die mittlere Größe ([THM-39](../../../ui/doc/spec/02-theme-schrift-sprache.md), Tabelle 3.2).

| Rolle | Mittel (dp) | Klein | Groß | `TextTheme` | Verwendung |
|---|---|---|---|---|---|
| `title` | 20 / w600 | 17,5 | 25 | `titleLarge` | AppBar-Titel, Dialogtitel |
| `headline` | 17 / w600 | 14,9 | 21,3 | `titleMedium` | Kartentitel, Abschnitt |
| `body` | 16 | 14 | 20 | `bodyMedium` | Eingabe, Listen |
| `label` | 13 / w500 | 11,4 | 16,3 | `labelMedium` | Feldbeschriftung |
| `caption` | 12 | 10,5 | 15 | `bodySmall` | Hinweise, Beschreibung |
| `mono` | 16 (Courier Prime) | 14 | 20 | eigener Stil mit `kMonoFont` | Ergebnisse, Koordinaten |

`GcwText` (Zielbild) bietet dazu die Rollen `body`, `description`, `hint`, `mono`, `bold`, `link`, `error`. Ein Tool wählt eine Rolle, nie eine Größe oder Farbe ([THM-41](../../../ui/doc/spec/02-theme-schrift-sprache.md)). Jede `GcwTextRole` ist eine feste Kombination aus Stil und Farbe:

| `GcwTextRole` | Stil |
|---|---|
| `body` | `bodyMedium` |
| `description` | `bodySmall` in `onSurfaceVariant` (`text2`) |
| `hint` | `bodySmall` in `GcwTokens.textTertiary` (`text3`) |
| `mono` | Festbreitenschrift `kMonoFont`, `fontFamilyFallback` wie die UI-Schrift |
| `bold` | `titleSmall` (16 / w700) |
| `link` | `accentText` mit Unterstrich |
| `error` | `colorScheme.error` |

Die Rolle `link` hat immer einen Unterstrich und die Farbe `accent-text` (THM-17: ein Link ist nie nur durch Farbe erkennbar). Labels und Fließtext **brechen um**; nur Sekundärtext darf auf ein bis zwei Zeilen mit Ellipse gekürzt werden, der volle Text steht dann in einem `Tooltip` ([THM-37](../../../ui/doc/spec/02-theme-schrift-sprache.md)).

### 6.1 Schriften: Familien, Schnitte, Lizenz, Rückfall (THM-42 bis THM-47)

Eine Schriftfamilie ist eine Gruppe von Dateien, die zusammengehören: Regular, Italic (kursiv), Bold (fett) und BoldItalic. Fehlt ein Schnitt, erzeugt Flutter ihn künstlich (schräg gestellt oder verdickt), was schlechter aussieht. Die Spezifikation legt zwei Familien fest ([02, §3.3](../../../ui/doc/spec/02-theme-schrift-sprache.md), D6):

| Familie | Verwendung | Schnitte (Zielbild) | Lizenz |
|---|---|---|---|
| Noto Sans (`kUiFont = 'NotoSans'`) | UI-Text und Unicode-Rückfall (`fontFamilyFallback`) | Regular, Italic, Bold (700), BoldItalic | SIL OFL 1.1 |
| Courier Prime (`kMonoFont = 'CourierPrime'`) | Ergebnisse, Code, Festbreite | Regular, Italic, Bold (700), BoldItalic | SIL OFL 1.1 |

Warum mitliefern? Eine Systemschrift sieht auf jedem Gerät anders aus, und eine Festbreitenschrift ist für ein Geocaching-Werkzeug wichtig (Zeichen stehen untereinander). Ein CDN würde die App vom Netz abhängig machen, im Web ein Datenschutzproblem und bei Offline-Nutzung ein Ausfall. Die Regeln lauten:

| ID | Regel (Kurzfassung) |
|---|---|
| THM-42 | Noto Sans und Courier Prime werden mitgeliefert. Keine Systemschrift, kein CDN, Roboto entfällt. |
| THM-43 | `ThemeData.fontFamily` ist `kUiFont`, `fontFamilyFallback` ist `kFontFallback`. |
| THM-44 | `kFontFallback` enthält zusätzlich Noto-Sans-Dateien für Hangul, Hebräisch und Symbole (Braille, Runen, Schachfiguren, Pfeile). Koreanischer Text erscheint im Web ohne Ersatzkästchen. |
| THM-45 | Die Lizenztexte `assets/fonts/<Familie>/OFL.txt` liegen im Repository und stehen auf der Lizenzseite der App (`LicenseRegistry.addLicense`). Schriftdateien werden nicht umbenannt. |
| THM-46 | `pubspec.yaml` deklariert nur Dateien, die existieren, und in `assets/fonts/` liegt keine nicht deklarierte Datei. |
| THM-47 | Im Test laden dieselben Dateien über `FontLoader`. |

**Im Prototyp** setzt `buildTheme` jetzt `fontFamily`, `fontFamilyFallback` und ein vollständiges `TextTheme` nach Tabelle 3.2. Die Größen stehen als Zahlen in `theme.dart`, weil diese Datei der eine Ort für Werte ist:

```dart
// gcw_app/lib/src/theme.dart (Auszug): TextTheme nach Tabelle 3.2, Stufe "mittel"
TextTheme _textTheme(Color text, Color text2) => TextTheme(
  titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: text),
  titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: text),
  titleSmall: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: text),
  bodyMedium: TextStyle(fontSize: 16, color: text),
  bodySmall: TextStyle(fontSize: 12, color: text2),
  labelMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: text),
  // large result number in fixed width (role "mono", THM-40)
  headlineSmall: TextStyle(fontSize: 24, fontFamily: kMonoFont, color: text),
  // ... bodyLarge, labelLarge omitted
);
// in ThemeData(...):
fontFamily: kUiFont,                 // THM-43
fontFamilyFallback: kFontFallback,
textTheme: _textTheme(text, text2),
```

Die Familiennamen und der Rückfall stehen in `tokens.dart`, zusammen mit dem Stil der Rolle `mono`:

```dart
// gcw_app/lib/src/tokens.dart (Auszug)
const String kUiFont = 'NotoSans';
const String kMonoFont = 'CourierPrime';
const List<String> kFontFallback = [kUiFont];

/// Text role "mono" (results, code, coordinates; THM-40).
TextStyle monoStyle(BuildContext context) =>
    Theme.of(context).textTheme.bodyMedium!
        .copyWith(fontFamily: kMonoFont, fontFamilyFallback: kFontFallback);
```

`monoStyle` leitet vom `bodyMedium` ab und tauscht nur die Familie. Dadurch wächst die Festbreitenschrift mit der Schriftstufe mit, ohne dass jemand eine Zahl pflegt. `fontFamilyFallback` ist eine Liste: Fehlt ein Zeichen in der ersten Schrift (zum Beispiel ein koreanisches), sucht Flutter es in der nächsten.

Die Dateien liegen in `gcw_app/assets/fonts/` und stehen in der `pubspec.yaml` von `gcw_app`:

```yaml
# gcw_app/pubspec.yaml (Ausschnitt)
flutter:
  fonts:
    - family: NotoSans
      fonts:
        - asset: assets/fonts/NotoSans/NotoSans-Regular.ttf   # only Regular in the prototype
    - family: CourierPrime
      fonts:
        - asset: assets/fonts/CourierPrime/CourierPrime-Regular.ttf
        - asset: assets/fonts/CourierPrime/CourierPrime-Italic.ttf
          style: italic
        - asset: assets/fonts/CourierPrime/CourierPrime-Bold.ttf
          weight: 700
        - asset: assets/fonts/CourierPrime/CourierPrime-BoldItalic.ttf
          weight: 700
          style: italic
```

`weight: 700` und `style: italic` sagen Flutter, welche Datei zu `FontWeight.w700` bzw. `FontStyle.italic` gehört. Ohne diese Zeilen würde Flutter alle Dateien als „normal“ behandeln.

> **Prototyp ≠ Zielbild bei den Schriften:** Die Dateien stammen aus dem Bestand (`lib/application/_common/assets/fonts`). Noto Sans liegt nur als **Regular** vor (Fett und Kursiv erzeugt Flutter künstlich), Courier Prime in allen vier Schnitten samt `OFL.txt`. `kFontFallback` enthält nur `NotoSans` selbst, die zusätzlichen Dateien für Hangul, Hebräisch und Symbole (THM-44) fehlen, ebenso `OFL.txt` für Noto Sans, der Eintrag in `LicenseRegistry` (THM-45) und der `FontLoader` im Test (THM-47). Das sind Lücken des Prototyps, nicht der Spezifikation.

`result_view.dart` benutzt `headlineSmall` für die große Ergebniszahl und damit schon die Festbreite. `tool_page.dart` schreibt `Theme.of(context).textTheme.titleLarge` für den Titel. Dass die Rollen schon vor dem `TextTheme` benutzt wurden, zahlt sich aus: Beim Setzen der Schrift mussten diese Stellen nicht angefasst werden.

## 7. Drei Schriftstufen mal Systemskala

Nutzerinnen können die Schrift auf zwei Wegen ändern: in den Systemeinstellungen des Geräts (Systemskala) und in der App. In der App gibt es **drei Stufen** statt eines Schiebereglers ([UIX-THM-012](../../spec/ui/20-theme.md), UI-Quelle THM-33/34): klein 0,875, mittel 1,0 (Standard), groß 1,25. Die Stufe wirkt **zusätzlich** zur Systemskala. Das Ergebnis wird auf 0,8 bis 3,0 begrenzt, sonst wäre bei sehr großen Systemschriften nichts mehr bedienbar.

```mermaid
%% caption: Systemskala mal Stufe ergibt den Textskalierer, begrenzt auf 0,8 bis 3,0.
flowchart TB
  SYS["Systemskala des Geräts"]
  LVL["FontSizeLevel: 0,875 / 1,0 / 1,25"]
  MUL["Produkt"]
  CL["clamp 0,8 bis 3,0"]
  TS["TextScaler.linear"]
  MQ["MediaQuery.copyWith im builder der MaterialApp"]
  ALL["Alle Texte der App"]
  SYS --> MUL
  LVL --> MUL
  MUL --> CL
  CL --> TS
  TS --> MQ
  MQ --> ALL
```

**Im Prototyp** trägt `AppScope` die Stufe ([`app_scope.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/app_scope.dart)), `main.dart` rechnet sie in den `builder` der `MaterialApp` ein:

```dart
// gcw_app/lib/src/app_scope.dart
enum FontSizeLevel {
  small(0.875),
  medium(1.0),
  large(1.25);

  const FontSizeLevel(this.factor);
  final double factor;
}
```

```dart
// gcw_app/lib/main.dart
builder: (context, child) {
  // Systemskala × Stufe, begrenzt auf 0,8–3,0 (THM-34).
  final system = MediaQuery.textScalerOf(context).scale(1.0);
  final scale = (system * _fontLevel.factor).clamp(0.8, 3.0);
  return MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  );
},
```

Zeile für Zeile: `MediaQuery.textScalerOf(context).scale(1.0)` fragt, auf welchen Faktor das Gerät die Zahl 1,0 skaliert, das ist die Systemskala. Das Produkt mit `factor` ist die Wunschskala, `clamp` hält sie in den Grenzen. `MediaQuery(... copyWith ...)` ersetzt für alle Kinder die Texteinstellung. Das **Zielbild** nennt diese Hülle `GcwTextScale` (eigenes Widget), die Rechnung ist dieselbe ([THM-34](../../../ui/doc/spec/02-theme-schrift-sprache.md)).

`AppScope` ist ein `InheritedWidget`: Es reicht Sprache, Theme-Modus und Stufe nach unten, und `updateShouldNotify` baut Kinder nur neu, wenn sich einer der drei Werte ändert. Deshalb wirkt eine Änderung **sofort und ohne Neustart**, auch in offenen Tabs ([UIX-THM-011](../../spec/ui/20-theme.md)). Gespeichert wird unter dem Schlüssel `v1/settings/font.level` (Wert `small`, `medium` oder `large`), siehe `_setFontLevel` in `main.dart`. Die Wahl trifft die Nutzerin in den Einstellungen (`SegmentedButton<FontSizeLevel>` in [`settings_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/settings_page.dart)).

!shots[proto](proto-settings "Prototyp: Einstellungen mit Theme-Umschalter und den drei Schriftstufen"; proto-start-compact "Prototyp: Startseite Handy, Schrift Stufe mittel")
!shot[ui](einstellungen-sheet-handy "Zielbild: Einstellungen mit Darstellung und Schriftstufe")

> **Hinweis (Migration):** Das alte Setting `theme_font_size` (Wert 10 bis 30) wird einmalig auf eine Stufe abgebildet: bis 12 → `small`, bis 18 → `medium`, darüber `large` ([THM-38](../../../ui/doc/spec/02-theme-schrift-sprache.md)). Der Prototyp implementiert die Migration nicht.

**Die Konsequenz für Layouts:** Weil Texte bis Faktor 3,0 wachsen, darf kein Widget eine feste Höhe oder Breite für Text haben. [UI-016](../../spec/05-ui.md) verlangt, dass jede Tool-Seite bei **360 dp Breite und Textskala 3,0** ohne Überlauf rendert. Das prüft ein `pumpTool`-Test (siehe [Kapitel 60](60-tests.md)).

## 8. Abstände, Radien, Tippziele und `style: auto`

### 8.1 Abstände und Formen

Tabelle 2.1 der Spezifikation ([02, §2.1](../../../ui/doc/spec/02-theme-schrift-sprache.md)) in vollständiger Form, jeweils mit der Konstante in `GcwMetrics`:

| Größe | Wert | `GcwMetrics` |
|---|---|---|
| Abstandsstufen | 4 · 8 · 12 · 16 · 24 · 32 dp | `space4`, `space8`, `space12`, `space16`, `space24`, `space32` |
| Abstand zwischen Feldern | 12 dp | `gap` |
| Seitenrand Telefon | 16 dp | `pagePadding` |
| Radius Feld | 12 dp | `fieldRadius` |
| Radius Karte, Kachel | 16 dp | `cardRadius` |
| Radius Sheet (unten, nur obere Ecken) | 24 dp | `sheetRadius` |
| Radius Dialog (mittlere und weite Fenster) | 20 dp | `dialogRadius` (Prototyp) |
| Radius Suchfeld, Segmentleiste, Schalter, Pille | voll (Pille) | kein Wert nötig |
| Mindest-Tippziel | 48 × 48 dp, skaliert nicht mit der Schrift | `minTap` |
| Rahmen, dekorativ | 1 dp `hairline` | `hairline` |
| Rahmen, interaktiv | 1 dp `border-strong` | `hairline` (Breite), Farbe aus dem Theme |
| Fokusring | 2 dp `accent-text` | `focusWidth` |
| Schatten | keine | (`elevation: 0` in den Themes) |
| Dialog-Höchstbreite | 560 dp | `dialogMaxWidth` |

Die Regeln dazu: THM-25 (`GcwMetrics` enthält genau diese Konstanten), THM-26 (Abstände nur aus der Stufenfolge, zwischen Feldern `gap`), THM-27 und THM-28 (48 dp Trefferfläche, Test `meetsGuideline(androidTapTargetGuideline)`), THM-29 (keine Schatten), THM-30 (Karten 1 dp `hairline`, interaktive Elemente 1 dp `border-strong`), THM-31 (Fensterklassen legt das Rahmenkapitel fest, nicht dieses) und THM-32 (keine festen Höhen oder Breiten für Inhalt, nur `minHeight`, `minWidth`, `maxWidth` in Dialogen). Auf `medium` und `expanded` erscheinen Sheets als zentrierter Dialog (20 dp, höchstens 560 dp breit), auf `compact` als Bottom Sheet (24 dp).

Weil Radien im `ThemeData` stehen (`cardTheme`, `inputDecorationTheme`), muss ein Tool sie nie selbst setzen. Im Prototyp benutzt `buildTheme` dafür `GcwMetrics.cardRadius` und `GcwMetrics.fieldRadius`, nicht mehr lokale Zahlen. `theme.dart` ist weiterhin die einzige Datei mit Farbwerten; Maße stammen aus `tokens.dart`.

### 8.2 Mindest-Tippziel 48 dp

Jedes antippbare Element ist mindestens **48 × 48 dp** groß und wächst **nicht** mit der Schrift ([UI-015](../../spec/05-ui.md), [UIX-KIT-005](../../spec/ui/21-ui-kit.md)). Sieht ein Element kleiner aus (ein Chip mit 36 dp), erhält es die 48-dp-Fläche über eine unsichtbare Trefferfläche. Das Zielbild prüft das mit `meetsGuideline(androidTapTargetGuideline)` für jeden Baustein.

**Im Prototyp** steht die Zahl einmal ausdrücklich im Theme:

```dart
// gcw_app/lib/src/theme.dart
filledButtonTheme: FilledButtonThemeData(
  style: FilledButton.styleFrom(
    backgroundColor: accent,
    foregroundColor: onAccent,
    minimumSize: const Size(0, 48),
  ),
),
```

`Size(0, 48)` heißt: Breite beliebig, Höhe mindestens 48. Für die übrigen Widgets gelten die Material-Voreinstellungen. Ein Test mit der Tippziel-Richtlinie existiert im Prototyp nicht (`grep meetsGuideline` im Testordner findet nichts).

### 8.3 `style: auto`: der Baustein entscheidet

Manche Bausteine haben mehrere Darstellungen: `GcwChoice` zeigt Segmente oder ein Auswahlfeld, `GcwNumberInput` einen Stepper oder ein Zahlenfeld. Die **View entscheidet nicht**, sondern der Baustein, anhand von Anzahl der Optionen, gemessener Beschriftungsbreite und Fensterklasse. Die View schreibt immer dieselbe Zeile ohne `style:` ([UIX-KIT-009](../../spec/ui/21-ui-kit.md)).

| Baustein | Entscheidung bei `auto` |
|---|---|
| `GcwChoice` | 2 bis 4 Optionen und alle Labels passen: Segmente. Sonst Auswahlfeld, ab 13 Optionen mit Suche. |
| `GcwNumberInput` | ganzzahlig, `min` und `max` gesetzt, Spanne ≤ 100: Stepper. Sonst Zahlenfeld. |
| `GcwSwitch` | An/Aus-Zeile (Checkbox nur ausdrücklich) |
| `showGcwSheet` | kompakt Bottom Sheet, mittel und weit Dialog |

Die Messregel „Label passt“: Ein Segment passt, wenn `Labelbreite + 24 dp ≤ (verfügbare Breite − 6 dp) / n`. Gemessen wird mit `TextPainter` und dem aktuellen `MediaQuery.textScaler`, in einem `LayoutBuilder`. Dadurch ist die Entscheidung bei jeder Schriftstufe, Sprache und Breite aktuell: Wird die Schrift groß oder die Übersetzung lang, wechselt ein Baustein selbst von Segmenten zum Auswahlfeld, weil Segmente nie umbrechen dürfen.

Wer von `auto` abweichen muss, schreibt in die Vorzeile `// GCW-STYLE: <Grund>`; ein Lint findet jedes `style:` ungleich `auto` ohne diesen Kommentar ([UI-014](../../spec/05-ui.md)).

```dart
// WRONG: the view decides, and without a reason
GcwChoice.enumField(field: m.mode, label: l.commonMode, labelOf: labelOfMode, style: GcwChoiceStyle.picker);

// RIGHT: the widget decides
GcwChoice.enumField(field: m.mode, label: l.commonMode, labelOf: labelOfMode);
```

**Im Prototyp** setzt [`gcw_choice.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/ui_kit/gcw_choice.dart) genau diese Messregel um (`resolveChoiceStyle`, `style` mit `auto`, `segmented`, `picker`); der Renderer für `ChoiceFieldKind` gibt nur Optionen und Wert weiter. Code und Erklärung stehen in [Kapitel 07](07-ui-tool-seite.md), die Regel in [UI-023](../../spec/05-ui.md).

## 9. Ein Theme tauschen, ohne einen Tool-Ordner anzufassen (Szenario 13)

Das ist der Härtetest für das Token-Konzept: Das Design soll sich komplett ändern, aber kein Tool-Ordner darf in der `git diff` auftauchen.

```mermaid
%% caption: Szenario 13: Ein Designwechsel berührt nur Theme, Feld-Renderer und Rahmen, nie einen Tool-Ordner.
flowchart TB
  subgraph APP["gcw_app (ändert sich)"]
    TH["theme.dart: Palette, Component-Themes"]
    FR["fields/field_renderer.dart: Aussehen der Feldarten"]
    FRAME["tab_host.dart: Navigation, Fensterklassen"]
  end
  subgraph CORE["gcw_core (bleibt)"]
    TOOLS["tools/*: Definition, Modell, Logik"]
  end
  TOOLS -. "kennt kein Theme" .-> TH
  TH --> FR
  FR --> FRAME
```

Die Schritte:

1. **Nur Farben ändern:** Werte in der Palette von `theme.dart` ersetzen (im Zielbild: `gcw_theme.dart`). Alle Widgets lesen Rollen, also ändert sich alles konsistent.
2. **Formen ändern (Radien, Abstände):** Component-Themes in `buildTheme` und `GcwMetrics` ändern.
3. **Aussehen eines Feldtyps ändern:** nur den Zweig in `buildField` anpassen ([Kapitel 55](55-ui.md)).
4. **Navigation ändern:** nur den Rahmen (`tab_host.dart`) anpassen.

Der Grund, dass das funktioniert, steht in der Abhängigkeitsregel: `gcw_core` (Tools) kennt weder Flutter noch das Theme ([ARCH-001](../../spec/18-architekturqualitaet.md)); ein Tool beschreibt nur Daten (`FieldSpec`), nie Widgets. Die Regel dazu ist [UIX-THM-009](../../spec/ui/20-theme.md): Ein Theme-Wechsel MUSS ohne Änderung an Tool-Ordnern möglich sein; als Prüfweg nennt sie `golden_test.dart` (Zielbild, im Prototyp gibt es keine Golden-Tests).

Das Ergebnis lässt sich im Prototyp direkt erleben: Der Umschalter in der Titelleiste schaltet im Kreis System → Hell → Dunkel, die App zeichnet sofort neu (`onThemeToggled` in [`main.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/main.dart), Test „Sprache, Theme und Schriftgröße wirken sofort“ in [`app_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/test/app_test.dart)).

## 10. Was der Prototyp nicht zeigt

Damit niemand den Prototyp für das Zielbild hält, hier die bekannten Lücken:

| Zielbild | Prototyp | Auswirkung |
|---|---|---|
| `GcwTokens` (`ThemeExtension`), `GcwMetrics` | **vorhanden** in `tokens.dart` (Abschnitt 5); aber `copyWith` nur für drei Felder, `GcwTokens.of` und `monoStyle` werden außerhalb von `tokens.dart` noch von keinem Widget aufgerufen (die Festbreite kommt über `headlineSmall`), kein Test gegen nackte Zahlen und Farbwerte | THM-7 nur teilweise erfüllt; THM-21 (Architekturtest) ungeprüft |
| `secondary` und `tertiary` bleiben `fromSeed`-Werte (THM-13) | `secondary` trägt `accent-text` | Formelfarben im Prototyp nicht vorhanden, daher ohne Wirkung; im Zielbild trennen |
| `TextTheme` nach Tabelle 3.2, Noto Sans / Courier Prime ([THM-39](../../../ui/doc/spec/02-theme-schrift-sprache.md), [UIX-THM-006](../../spec/ui/20-theme.md)) | **vorhanden**: `TextTheme`, `fontFamily`, Schriften in `assets/fonts/`; Noto Sans nur Regular, `kFontFallback` ohne Hangul/Hebräisch/Symbole, keine Lizenz-Registrierung, kein `FontLoader` im Test | Fett/Kursiv der UI-Schrift künstlich; THM-44, 45, 47 offen |
| `GcwText` mit den Rollen `body` … `error` | nicht vorhanden; Widgets lesen `textTheme` und `monoStyle(context)` direkt | kein `GcwTextRole`-Test |
| `GcwTextScale`-Widget | gleiche Rechnung im `builder` von `main.dart` | keine Auswirkung auf das Verhalten |
| `style: auto` mit Messregel | feste Schwelle ≤ 3 Optionen | siehe Abschnitt 8.3 |
| 48-dp-Test, 360 dp × Skala 3,0 ([UI-015/016](../../spec/05-ui.md)) | Tests laufen mit 500 dp Breite (`pump.dart`), kein Skalierungstest mit 3,0 | Überlauf bei Extremwerten ungeprüft |
| Migration `theme_font_size` | fehlt | nur im Zielbild |

Das ist kein Mangel des Architekturvorschlags, sondern der Umfang des Prototyps (Runde 6): Er belegt, dass **ein** `theme.dart` und **eine** `buildField`-Funktion genügen, damit ein Redesign keinen Tool-Ordner berührt. Der Ausbau zu `GcwTokens`, `GcwMetrics` und `ui_kit` ist Arbeit der Umsetzung und in den Regeln [UIX-THM-001–012](../../spec/ui/20-theme.md) festgelegt.

## 11. Checkliste: neue Oberfläche oder neuer Baustein

| Prüfung | Soll |
|---|---|
| Farben | nur `colorScheme` und `GcwTokens`; Datenfarben mit `// GCW-DATA-COLOR` |
| Orange Schrift | `accent-text`, nicht `accent` |
| Formen | Feld 12, Karte 16, Sheet 24; keine Schatten; Werte aus `GcwMetrics` |
| Tippziel | mindestens 48 × 48 dp |
| Schrift | Rollen aus `textTheme`; `mono` für Ergebnisse; kein `fontSize` |
| Überlauf | 360 dp × Textskala 3,0 ohne Fehler |
| Darstellung | `style: auto`, sonst `// GCW-STYLE: <Grund>` |
| Zustände | Fokus, Auswahl, Fehler nicht nur über Farbe |
| Vergleich | Prototyp hell und dunkel daneben legen |

## 12. Weiterlesen

- [Kapitel 55](55-ui.md): wie `buildField` die Feldarten rendert und wie Fensterklassen im Code aussehen.
- [Kapitel 57](57-ui-und-architektur.md): welche Teile der UI-Spezifikation die Architektur übernimmt, präzisiert oder ersetzt.
- [Kapitel 05](05-ui-ueberblick.md): Überblick über Rahmen, Tool-Seite und Tabs.
- [UI-Handbuch: Design](ui/20-design.html) und [Flutter-Grundlagen: Theme](ui/30-flutter-grundlagen.html): Quelle der Palette, Hintergrund zu `ColorScheme` und Material 3.
- [Kapitel 96](96-dart-flutter-referenz.md): `const`, `final`, `InheritedWidget`, `ThemeExtension`.
