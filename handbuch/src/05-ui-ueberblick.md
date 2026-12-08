# 05 · UI/UX im Überblick: Quellen, Rahmen, Fensterklassen
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: [U1](../../anforderungen.md), [U3](../../anforderungen.md), [U6](../../anforderungen.md), [T5](../../anforderungen.md)
Verbindlich: [`spec/05-ui.md`](../../spec/05-ui.md) (UI-001 bis UI-010), [`spec/ui/22-rahmen.md`](../../spec/ui/22-rahmen.md) (UIX-APP-001 bis 008), [`spec/13-ui-delta.md`](../../spec/13-ui-delta.md) (DELTA-013, DELTA-014, DELTA-033), [ADR-0006](../../adr/ADR-0006-ui-rahmen-komponenten.md), [UI-Spezifikation Kapitel 05](../../../ui/doc/spec/05-app-rahmen.md)

**Worum es geht und was du danach kannst.** Dieses Kapitel ist der Einstieg in alles, was Nutzerinnen und Nutzer von GC Wizard 4.0 sehen und bedienen. Du lernst, welche Quelle bei Fragen zum Aussehen das letzte Wort hat, aus welchen Teilen der App-Rahmen besteht, wie er sich an die Fensterbreite anpasst und warum ein Tool-Ordner davon nichts wissen muss. Danach kannst du ein Bild aus der UI-Spezifikation in die Bausteine des Prototyps übersetzen und weißt, welches der folgenden UI-Kapitel du für eine konkrete Frage aufschlägst.

## 1. Wer hat das letzte Wort? Die Rangfolge der Quellen

Zu GC Wizard 4.0 gibt es mehrere Dokumente, die sich teilweise überschneiden. Damit niemand raten muss, gilt eine feste Rangfolge. Sie folgt einer einfachen Idee: **Was man sieht und bedient, bestimmt die UI-Spezifikation. Wie man es technisch baut, bestimmt die Architektur-Spezifikation.**

| Rang | Quelle | Zuständig für | Bei Widerspruch |
|---|---|---|---|
| 1 | [UI-Spezifikation](../../../ui/doc/spec/05-app-rahmen.md) und der klickbare HTML-Prototyp `gcw-paper-prototype.html` | Screens, Bausteine, Navigation, Verhalten, Optik | gilt für alles Sichtbare |
| 2 | Architektur-Spezifikation Teil A (`spec/01` bis `spec/18`) | Schichten, Tool-Modell, Zustand, Fehler, Tests | gilt für die Technik |
| 3 | Architektur-Spezifikation Teil B ([`spec/ui/`](../../spec/ui/22-rahmen.md), Regeln `UIX-*`) | übersetzt die UI-Regeln in prüfbare Technikregeln | verweist auf die UI-Spezifikation |
| 4 | [`spec/13-ui-delta.md`](../../spec/13-ui-delta.md) | alle bewussten Abweichungen der Technik von der UI-Spezifikation | hier steht jede Abweichung mit einer Zeile |
| 5 | Flutter-Prototyp (`refactoring/arc/prototype/`) | belegt, dass die Architektur trägt | zeigt nur einen Ausschnitt |

Der Flutter-Prototyp steht bewusst ganz unten. Er ist ein **Beleg**, keine Vorlage für das Aussehen. Das merkst du an den Screenshots in diesem Kapitel: Das UI-Zielbild zeigt eine Aktionsleiste mit vier Zielen, der Prototyp hat stattdessen Symbole in der Kopfzeile. Wo ein Unterschied wichtig ist, steht im Text „Im Prototyp:“ für das, was der Code heute tut, und „Zielbild:“ für das, was die UI-Spezifikation verlangt. Die Regel dahinter ist [DELTA-017](../../spec/13-ui-delta.md): Sichtbares Verhalten, das keine Abweichungszeile hat, folgt der UI-Spezifikation.

```mermaid
%% caption: Rangfolge der Quellen. Bei Sichtbarem gewinnt die UI-Spezifikation, bei Technik die Architektur.
flowchart TB
  Frage["Frage zur Oberfläche"]
  Frage --> Art{"Sichtbar oder technisch?"}
  Art -->|"Sichtbar: Aussehen, Ablauf, Text"| UiSpec["UI-Spezifikation und HTML-Prototyp"]
  Art -->|"Technisch: Klassen, Speicher, Tests"| ArcSpec["Architektur-Spezifikation"]
  UiSpec --> Delta["Abweichung nur in 13-ui-delta"]
  ArcSpec --> Delta
  Delta --> Proto["Flutter-Prototyp als Beleg"]
```

> **Hinweis für Einsteiger.** „Spezifikation“ heißt hier: eine Sammlung von Regeln mit festen IDs wie `APP-6` (UI-Spezifikation) oder `UI-002` (Architektur). Sie sind die Quelle der Wahrheit. Dieses Handbuch erklärt sie, erfindet aber keine neuen ([HB-04](../anforderungen-handbuch.md)).

## 2. Die vier Ziele der App (APP-1)

Die App hat **genau vier Ziele**, immer in dieser Reihenfolge: **Start, Tools, Favoriten, Tabs** ([APP-1](../../../ui/doc/spec/05-app-rahmen.md)). „Ziel“ meint einen Hauptbereich, zu dem man jederzeit mit einem Tipp wechseln kann. Alles andere (ein einzelnes Tool, Einstellungen, Über-Seite) ist kein Ziel, sondern liegt innerhalb des Rahmens.

| Ziel | Was die Nutzerin dort tut | Kapitel |
|---|---|---|
| Start | Suchen, schnell einsteigen, zuletzt Benutztes fortsetzen | [Kapitel 06](06-ui-start-listen.md) |
| Tools | Kategorien durchblättern, alle Tools von A bis Z | [Kapitel 06](06-ui-start-listen.md) |
| Favoriten | Die eigene Auswahl als normale Werkzeugliste | [Kapitel 06](06-ui-start-listen.md) |
| Tabs | Mehrere Tools parallel offen halten | [Kapitel 08](08-ui-tabs-menue.md) |

Die Zahl am Ziel „Tabs“ stammt immer aus **einer** Quelle, dem `TabsController` ([APP-5](../../../ui/doc/spec/05-app-rahmen.md)). Navigationsleiste, Seitenleiste, Aktionsleiste und Tabs-Seite lesen dieselbe Zahl und können sich daher nie widersprechen.

!shots[ui](nav-handy-leiste "Zielbild Handy: untere Leiste mit den vier Zielen, Tabs zeigt einen Zählerkasten"; nav-web-seitenleiste "Zielbild Web: Seitenleiste mit Logo, vier Zielen, Zähler, offenen Tools und Menü")

!shots[proto](proto-start-compact "Prototyp auf dem Handy: Startseite mit den fünf Zielen unten"; proto-nav-tools "Prototyp: das Ziel Tools mit Gruppen")

**Im Prototyp** sind die Ziele (vier laut APP-1, dazu im Experiment „Menü“ als fünftes) eine einfache Aufzählung. Jede Seite, die ein Ziel zeigt, ist ein eigenes Widget; der Rahmen wählt nur aus:

```dart
// packages/gcw_app/lib/tab_host.dart (gekürzt)
enum AppDestination { start, tools, favorites, tabs, menu }

/// Die Seite des gewählten Ziels (wenn kein Tool gezeigt wird).
Widget _destinationPage() => switch (_destination) {
  AppDestination.start => HomePage(onOpen: _open, tools: _services.tools,
      lastUsed: _lastUsed, infoOf: _infoOf),
  AppDestination.tools => ToolsPage(tools: _services.tools, onOpen: _open, infoOf: _infoOf),
  AppDestination.favorites => FavoritesPage(tools: _services.tools,
      favoriteIds: _services.favorites.ids, onOpen: _open, infoOf: _infoOf),
  // Aktionsziele werden nie als Seite gewählt (`_go`); Rückfall: Start.
  AppDestination.tabs || AppDestination.menu => HomePage(onOpen: _open,
      tools: _services.tools, lastUsed: _lastUsed, infoOf: _infoOf),
};
```

Ein `enum` ist eine Liste benannter, fester Werte. Das `switch` darüber ist ein **Ausdruck**, der einen Wert liefert, und der Dart-Compiler prüft, dass jeder Wert des `enum` behandelt wird. Käme ein weiteres Ziel hinzu, würde der Build abbrechen, bis dieses `switch` angepasst ist. `tabs` und `menu` sind Aktionsziele: Sie öffnen ein Bottom-Sheet bzw. das Menü und zeigen keine eigene Seite. Eine Erklärung von `enum` und `switch`-Ausdrücken steht in der [Dart-Referenz](96-dart-flutter-referenz.md).

Die Pfeil-Regel dazu ist [APP-10](../../../ui/doc/spec/05-app-rahmen.md): Ein Tipp auf ein Ziel öffnet **immer dessen Wurzel**, auch wenn es schon aktiv ist. Suchtext und Filter der verlassenen Seite verfallen. Der Prototyp setzt das in `_go` um (`_tabs.leaveTool()`, dann `_destination` setzen).

> **Prototyp und Zielbild bei den Zielen.** Das Zielbild kennt außerdem eigene Seiten für Kategorie, Gruppe und Suche. Im Prototyp liegt die Suche auf der Startseite, und Gruppen sind Abschnitte der Tools-Seite ([DELTA-033](../../spec/13-ui-delta.md)). Die Details stehen in [Kapitel 06](06-ui-start-listen.md).

## 3. Fensterklassen: compact, medium, expanded

Eine App läuft auf einem schmalen Handy, auf einem Tablet und in einem breiten Browserfenster. GC Wizard baut dafür **keine drei Oberflächen**, sondern **eine**. Nur der Rahmen passt sich an, und zwar nach der **Fensterklasse**. Eine Fensterklasse ist ein grober Breitenbereich mit eigenem Namen. Damit sprechen Entwickler und Designer über dasselbe, ohne Pixelwerte herumzureichen.

| Fensterklasse | Breite | Navigation | Aktionsleiste im Tool | Sheets | Besonderheit |
|---|---|---|---|---|---|
| `compact` | unter 600 dp | untere Leiste | unten unter dem Inhalt | Bottom Sheet | Buchstabenleiste ab 40 Einträgen |
| `medium` | 600 bis unter 1100 dp | Seitenleiste links | im Kopf | Dialog | Verlauf als Dialog |
| `expanded` | ab 1100 dp | Seitenleiste links | im Kopf | Dialog | zusätzlich Spalte „Offene Tools“ und Detailpanel, Verlauf als Seitenpanel |

(Quelle: Tabelle in [UI-Spezifikation 05 §1.1](../../../ui/doc/spec/05-app-rahmen.md), Schwellen als [UI-002](../../spec/05-ui.md): `compact` unter 600, `medium` unter 1100, sonst `expanded`.)

**dp** steht für „density-independent pixel“. Ein dp ist auf jedem Gerät etwa gleich groß, unabhängig von der Pixeldichte des Displays. Deshalb sind 600 dp auf einem Handy und auf einem Monitor dieselbe grobe Breite.

```mermaid
%% caption: Von der Fensterbreite zur Fensterklasse und zur Navigation.
flowchart TB
  Breite["Fensterbreite in dp"]
  Breite --> W1{"kleiner als 600?"}
  W1 -->|"ja"| C["compact"]
  W1 -->|"nein"| W2{"kleiner als 1100?"}
  W2 -->|"ja"| M["medium"]
  W2 -->|"nein"| E["expanded"]
  C --> NavC["untere Navigationsleiste"]
  M --> NavS["Seitenleiste links"]
  E --> NavS
  E --> Open["plus Spalte Offene Tools"]
```

**Im Prototyp** gibt es keine eigene Klasse `WindowClass`. `TabHost` liest die Breite einmal und leitet zwei Wahrheitswerte ab:

```dart
// packages/gcw_app/lib/tab_host.dart (in _TabHostState.build)
// Fensterklassen nach UI-Spec: < 600 compact, < 1100 medium, sonst expanded.
final width = MediaQuery.sizeOf(context).width;
final compact = width < 600;
final expanded = width >= 1100;
```

`MediaQuery.sizeOf(context)` liefert die Größe des Fensters und meldet das Widget zum Neuzeichnen an, sobald sie sich ändert (zum Beispiel beim Drehen des Geräts). **Zielbild:** [UI-002](../../spec/05-ui.md) verlangt eine Auswahlfunktion `WindowClass` mit genau diesen Schwellen, damit die Zahlen 600 und 1100 nur an einer Stelle stehen. Der Prototyp unterscheidet `medium` und `expanded` nur für die Spalte „Offene Tools“; die Breite der Spalte beträgt dort 320 dp, die UI-Spezifikation nennt 352 dp ([APP-53](../../../ui/doc/spec/05-app-rahmen.md)).

!wide[proto](proto-start-expanded "Prototyp expanded: Seitenleiste, Startseite und rechts die Spalte Offene Tools mit zwei Tabs")

!shot[proto](proto-tool-medium "Prototyp medium: ROT-13 in 900 dp, Eingabe und Ergebnis zweispaltig")

Das Bild zeigt eine Feinheit: Die Tool-Seite entscheidet **selbst**, ob sie ein- oder zweispaltig ist, und zwar nach der Breite, die ihr der Rahmen übrig lässt (`LayoutBuilder`, Schwelle 600 dp). Bei 900 dp Fensterbreite bleiben nach der 248 dp breiten Seitenleiste rund 650 dp, also genug für zwei Spalten. Die Seitenleiste ist Sache des Rahmens, die Spalten sind Sache der Seite. Beides muss ein Tool-Ordner nicht kennen.

## 4. Seitenleiste oder untere Leiste

Der Rahmen hat zwei Formen ([APP-2](../../../ui/doc/spec/05-app-rahmen.md)): die **untere Navigationsleiste** auf `compact` und die **Seitenleiste** auf `medium` und `expanded`. Die wichtigsten Unterschiede:

| Merkmal | Untere Leiste (compact) | Seitenleiste (medium, expanded) |
|---|---|---|
| Regel | [APP-6 bis APP-10](../../../ui/doc/spec/05-app-rahmen.md) | [APP-11 bis APP-18](../../../ui/doc/spec/05-app-rahmen.md) |
| Ziele | vier, Symbol über Beschriftung, aktives Ziel mit Akzentpille | vier Zeilen, mindestens 48 dp hoch, aktives Ziel in Akzentfarbe und fett |
| Tab-Zahl | Zählerkasten statt Symbol (26 dp, 2-dp-Rahmen) | Zahl rechts in der Zeile „Tabs“ |
| Im Tool sichtbar? | nein, das Tool belegt den Bildschirm | ja, sie bleibt stehen ([APP-18](../../../ui/doc/spec/05-app-rahmen.md), D24) |
| Offene Tools | nur über das Ziel „Tabs“ | Abschnitt „OFFENE TOOLS“ in der Leiste |
| Menü | Symbol im Kopf von Start und Suche | „Menü“ am unteren Rand verankert ([APP-14](../../../ui/doc/spec/05-app-rahmen.md)) |

Dass die Seitenleiste im Tool sichtbar bleibt, ist eine Architekturfrage und nicht nur Optik: Der Rahmen ist eine **umhüllende Route**, und Tool-Seiten liegen *in* ihm, nicht auf dem Wurzel-Navigator ([APP-3](../../../ui/doc/spec/05-app-rahmen.md), [UI-003](../../spec/05-ui.md)). Würde ein Tool eine Vollbildseite über den Rahmen legen, verschwänden die Leiste und die offenen Tabs.

**Im Prototyp** wählt `build` zwischen den beiden Formen. Auffällig ist der Umgang mit dem Tool: Auf `compact` verschwindet die untere Leiste im Tool (und ein Zurück-Pfeil erscheint), auf den breiten Klassen bleibt die Seitenleiste stehen, hebt aber kein Ziel hervor (`destination: inTool ? null : _destination`, [APP-16](../../../ui/doc/spec/05-app-rahmen.md)):

```dart
// packages/gcw_app/lib/tab_host.dart (Ausschnitt aus build)
body: compact
    ? pages
    : Row(
        children: [
          _Sidebar(
            locale: locale,
            destination: inTool ? null : _destination, // im Tool kein Ziel aktiv
            tabs: _tabs,
            onDestination: _go,
            onMenu: () => _openMenu(locale),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: pages),
          if (expanded && !inTool && _destination == AppDestination.start)
            SizedBox(width: 320, child: _OpenTools(locale: locale, tabs: _tabs)),
        ],
      ),
bottomNavigationBar: compact && !inTool ? NavigationBar(/* fünf Ziele */) : null,
```

Beachte zwei Dinge. Erstens sind `pages` für beide Formen **dasselbe Widget**: Nur die Hülle ändert sich. Zweitens zeigt `IndexedStack` (im Code darüber) immer genau ein Kind, hält aber alle anderen am Leben. Darum behält jeder offene Tab seine Eingaben, auch wenn man zu einem anderen wechselt; [Kapitel 08](08-ui-tabs-menue.md) geht darauf ein.

> **Prototyp und Zielbild bei der Seitenleiste.** Die Spalte „Offene Tools“ erscheint im Prototyp nur auf der Startseite (so auch in der UI-Spezifikation, [APP-53](../../../ui/doc/spec/05-app-rahmen.md)), das Logo ist ein Platzhalter-Symbol, und die Aktionsleiste im Tool fehlt noch. Der Rahmen ist damit nach dem Muster der Spezifikation gebaut, aber nicht in allen Details.

## 5. Anatomie der Tool-Seite

Eine Tool-Seite besteht in jeder Fensterklasse aus denselben Bereichen. Das Zielbild zeigt sie am Beispiel des Caesar-Tools:

!shots[ui](tool-caesar-handy "Zielbild Handy: Kopf, Eingabe, Ergebnis, unten die Aktionsleiste"; tool-caesar-web "Zielbild Web: Aktionsknöpfe im Kopf, Seitenleiste links")

!shots[proto](proto-rot13-result "Prototyp: Umschalter, Eingabe, Run-Knopf, Ergebnis"; proto-divide-error "Prototyp: Fehler am Feld Denominator und im Ergebnis")

| Bereich | Inhalt | Wer liefert ihn? | Im Tool-Ordner? |
|---|---|---|---|
| Kopf | Zurück, Titel mit Info-Chevron, Stern (Favorit) | Rahmen, Titel aus `titleKey` | nur der Textschlüssel |
| Modus-Umschalter | Encode / Decode | Rahmen, weil `codec: true` ([UI-004](../../spec/05-ui.md), [UI-024](../../spec/05-ui.md)) | nur die Deklaration |
| Eingabefelder | ein Widget je Feldart | Renderer `buildField` ([UI-023](../../spec/05-ui.md)) | nur `FieldSpec` |
| Ergebnis | Text oder Zahl, Fehler | Rahmen rendert `ToolOutput` ([UI-018](../../spec/05-ui.md)) | nur der Rückgabewert |
| Aktionsleiste | Teilen, Verlauf, Tabs (n), Mehr | Rahmen ([APP-114](../../../ui/doc/spec/05-app-rahmen.md)) | nichts |
| Tipp-Karte | Hilfe im Profil „Neu hier“ | Rahmen, solange alle Eingaben auf Standardwerten stehen ([APP-143](../../../ui/doc/spec/05-app-rahmen.md)) | nichts |

Daraus folgt die wichtigste Regel für Tool-Autoren: **Ein Tool beschreibt, der Rahmen zeichnet.** Die Details jedes Bereichs stehen in [Kapitel 07](07-ui-tool-seite.md).

```mermaid
%% caption: Bereiche der Tool-Seite und woher sie kommen.
flowchart TB
  Seite["Tool-Seite im Rahmen"]
  Seite --> Kopf["Kopf: Zurück, Titel, Stern"]
  Seite --> Inhalt["Inhalt"]
  Seite --> Leiste["Aktionsleiste: Teilen, Verlauf, Tabs, Mehr"]
  Inhalt --> Modus["Modus-Umschalter, wenn codec"]
  Inhalt --> Felder["Felder aus FieldSpec"]
  Inhalt --> Ergebnis["Ergebnis aus ToolOutput oder Fehler"]
  Def["ToolDefinition im Tool-Ordner"] -.-> Modus
  Def -.-> Felder
  Def -.-> Ergebnis
```

## 6. Rahmen und Tools sind getrennt (U1, Szenario 13)

Das Ziel U1 verlangt zwei Dinge: Die **GUI muss austauschbar** sein, ohne dass man alle Tool-Ordner anfasst, und es darf **keine tief verschachtelten Widget-Bäume** geben. Szenario 13 prüft das auf dem Papier: „Rahmen oder Theme austauschen, ohne einen Tool-Ordner anzufassen“.

Die Architektur erreicht das mit einer einfachen Aufgabenteilung. Der Tool-Ordner enthält **Daten** (`ToolDefinition`) und **Logik** (`run.dart`). Der Rahmen enthält **Darstellung**. Beide treffen sich nur an einer schmalen Stelle: der Definition, die Felder, Texte und Gruppen beschreibt. Ein Tool darf deshalb weder ein eigenes `Scaffold` bauen ([UI-001](../../spec/05-ui.md)) noch `TextField`, `showDialog` oder `Navigator` benutzen ([UI-007](../../spec/05-ui.md)) noch Maße und Farben fest eintragen ([UI-011, UI-012](../../spec/05-ui.md)).

```mermaid
%% caption: Der Rahmen kennt Definitionen, nie einzelne Tools; die Tool-Ordner kennen keinen Rahmen.
classDiagram
  class TabHost {
    +AppDestination destination
    +build() Widget
  }
  class ToolPage {
    +ToolEntry entry
    +build() Widget
  }
  class ToolForm {
    +values() Map
    +snapshot() Map
  }
  class FieldRenderer {
    +buildField(ctx) Widget
  }
  class ToolDefinition {
    +String id
    +bool codec
    +ToolBody body
  }
  TabHost --> ToolPage : zeigt
  ToolPage --> ToolForm : hält Eingaben
  ToolPage --> FieldRenderer : ruft je Feld
  ToolPage ..> ToolDefinition : liest
  FieldRenderer ..> ToolDefinition : liest FieldKind
```

Der Prototyp lebt das in `tool_page.dart` vor. Die Seite liest nur die Definition und setzt drei Bausteine zusammen, ohne ein einzelnes Tool zu kennen:

```dart
// packages/gcw_app/lib/src/tool_page.dart (Ausschnitt aus _buildForm)
final runError = _session.controller.state.error;
final errorField = runError?.fields['field'];
// Encode/Decode kommt aus der Definition (T5), nicht aus dem Tool.
if (_definition.codec) ...[
  SegmentedButton<String>(key: const ValueKey('codec.mode'), /* encode, decode */),
],
for (final field in _definition.body.fields)
  buildField(FieldRenderContext(field: field, form: _form, locale: locale,
      errorCode: errorField == field.id ? runError!.code : null)),
```

**Was ändert sich bei Szenario 13?** Ein neues Aussehen betrifft `theme.dart`, `tab_host.dart`, `field_renderer.dart` und `result_view.dart`, alles Dateien des App-Pakets. Die Ordner unter `packages/gcw_core/lib/tools/` bleiben unberührt. Mehr zur Technik steht in [Kapitel 55](55-ui.md).

**So setzt du es um (Checkliste für Tool-Autoren).**

1. Beschreibe Felder und Modus in der `ToolDefinition`, nichts weiter. Der Rahmen liefert Seite, Kopf, Umschalter und Ergebnis.
2. Schreibe keine festen Zahlen für Abstände, Farben oder Schriftgrößen. Sie kommen aus dem Theme ([UI-011 bis UI-013](../../spec/05-ui.md)).
3. Prüfe bei Bedarf, ob ein Verhalten schon in der UI-Spezifikation steht, bevor du es neu erfindest. Die Tabelle in Abschnitt 7 führt dich zum richtigen Kapitel.

Falsch und richtig im Vergleich:

```dart
// Nicht konform: Layout und Dialog im Tool (verletzt UI-007, UI-010)
Widget build(BuildContext context) => Scaffold(
  body: Row(children: [SizedBox(width: 240, child: TextField()), /* … */]),
);

// Konform: nur Daten, der Rahmen rendert (T1, U1)
const rot13Definition = ToolDefinition(
  id: 'rotation_rot13', titleKey: 'tool.rotation_rot13', category: 'crypto',
  codec: true,
  body: FormBody([FieldSpec('input', 'rotation_rot13.input', TextFieldKind(multiline: true))]),
);
```

## 7. Theme-Konstanten und Schrift in einem Absatz

Farben, Abstände, Radien und Schriftstufen sind Tokens im Theme ([U6](../../anforderungen.md), [UIX-THM-010 bis 012](../../spec/ui/20-theme.md)): Palette „Paper“ (heller Grund, Akzent Orange, dunkles Gegenstück), drei Schriftstufen 0,875, 1,0 und 1,25 mal Systemskala, Begrenzung auf 0,8 bis 3,0, und alle Wechsel (Sprache, Hell/Dunkel, Schrift) wirken ohne Neustart. Die Bedienung steht in [Kapitel 08](08-ui-tabs-menue.md), die Tokens und Schriftstufen ausführlich in [Kapitel 09](09-ui-design.md), die Technik in [Kapitel 55](55-ui.md), die Herleitung im [UI-Handbuch: Design](ui/20-design.html).

## 8. Landkarte der UI-Kapitel

| Du willst wissen … | Kapitel | UI-Spezifikation | Architektur-Spezifikation |
|---|---|---|---|
| wie die Quellen zusammenhängen, Rahmen, Fensterklassen | dieses Kapitel | [05 §1](../../../ui/doc/spec/05-app-rahmen.md) | [UI-001 bis 010](../../spec/05-ui.md), [UIX-APP-001 bis 008](../../spec/ui/22-rahmen.md) |
| Willkommen, Startseite, Suche, Listen, Favoriten | [Kapitel 06](06-ui-start-listen.md) | [05 §2 bis §5](../../../ui/doc/spec/05-app-rahmen.md) | [UIX-APP-005 bis 010](../../spec/ui/22-rahmen.md), [TOOL-012](../../spec/02-tool.md), [STATE-034](../../spec/03-zustand.md) |
| Eingabe, Ergebnis, Aktionsleiste, Verlauf, Teilen | [Kapitel 07](07-ui-tool-seite.md) | [05 §6](../../../ui/doc/spec/05-app-rahmen.md) | [UI-018 bis 026](../../spec/05-ui.md), [STATE-015](../../spec/03-zustand.md) |
| Tabs, Menü, Einstellungen, Capabilities | [Kapitel 08](08-ui-tabs-menue.md) | [05 §7 bis §8](../../../ui/doc/spec/05-app-rahmen.md) | [STATE-032, 033, 035](../../spec/03-zustand.md), [NAV-008 bis 011](../../spec/04-navigation.md) |
| Farben, Abstände, Schrift, Schriftstufen | [Kapitel 09](09-ui-design.md) | [Kapitel 02](../../../ui/doc/spec/02-theme-schrift-sprache.md) | [UI-011 bis 016](../../spec/05-ui.md), [UIX-THM](../../spec/ui/20-theme.md) |
| Renderer, Theme und Fensterklassen im Code | [Kapitel 55](55-ui.md) | [Kapitel 03, 04](../../../ui/doc/spec/04-ui-kit.md) | [UIX-KIT](../../spec/ui/21-ui-kit.md), [UIX-THM](../../spec/ui/20-theme.md) |
| Zwischenablage und eigenes Kontextmenü | [Kapitel 31](31-zwischenablage.md) | [06 §ST-131 bis 137](../../../ui/doc/spec/06-zustand.md) | [STATE-039](../../spec/03-zustand.md), [UI-027](../../spec/05-ui.md) |
| Katalog der Bausteine | [Kapitel 56](56-objektkatalog.md) | [Kapitel 04](../../../ui/doc/spec/04-ui-kit.md) | [UIX-KIT](../../spec/ui/21-ui-kit.md) |
| wer was regelt: UI-Handbuch oder Architektur | [Kapitel 57](57-ui-und-architektur.md) | – | [DELTA](../../spec/13-ui-delta.md) |
| UI-Tests | [Kapitel 60](60-tests.md) | – | [`spec/ui/24-tests.md`](../../spec/ui/24-tests.md) |

Zum Weiterlesen im UI-Handbuch: [Konzepte](ui/10-konzepte.html), [Konzepte Rahmen](ui/11-konzepte-rahmen.html) und [Bildschirme](ui/50-bildschirme.html). Wo sich Architektur und UI-Spezifikation abgestimmt haben, steht in [`ui-abgleich.md`](../../ui-abgleich.md).
