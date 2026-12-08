# 35 · Navigation, Deeplinks und Web-Auslieferung
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: U3, P3, P4
Verbindlich: [`spec/04-navigation.md`](../../spec/04-navigation.md) (NAV-001 bis NAV-019, insbesondere NAV-015 und NAV-019), [`spec/09-build-server.md`](../../spec/09-build-server.md) (BUILD-016 bis BUILD-021), [ADR-0005](../../adr/ADR-0005-navigation-tabs-links-web.md), [ADR-0038](../../adr/ADR-0038-tabs-vorschau.md), [ADR-0028](../../adr/ADR-0028-metadaten-runner.md)

Dieses Kapitel erklärt, wie man sich durch die App bewegt, wie ein Link ein Tool mit ausgefüllten Feldern öffnet und
wie die Web-Variante ihre Teile erst bei Bedarf lädt. Du lernst die vier Ziele des Rahmens und den `IndexedStack`
kennen, das Linkformat `/tool/<id>[/<member>]?feld=wert` mit der Funktion `parseToolLink`, den Weg von Texten in der
Adresse zu geprüften Werten, und den Aufbau der Web-Auslieferung mit `deferred`-Importen, Rewrite auf `index.html`
und Basis-Pfad. Danach kannst du einen Link von Hand bauen und testen, erklären, warum eine Seite im Browser
nachlädt, und die Teile benennen, die im Zielbild noch fehlen (`go_router`, App Links). Wie Eingaben gespeichert
werden, steht in [Kapitel 30](30-zustand.md).

> Wichtig für dieses Kapitel: Der Prototyp baut die **Navigation ohne Router-Paket**. Er hat einen Rahmen mit vier
> Zielen, einen Parser für Links und einen Web-Build mit Teildateien. `go_router`, `_tab`, `_resume`, App Links
> und Universal Links sind **Zielbild** (Spezifikation und ADR), aber nicht im Prototyp. Wo das gilt, steht es im Text
> ausdrücklich so. Die Tabelle „Bekannte Abweichungen vom Zielbild“ in der
> [`README.md`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/README.md) des Prototyps nennt es ebenfalls.

## 1. Die vier Ziele des Rahmens
Die App hat genau vier Ziele, in dieser Reihenfolge: **Start, Tools, Favoriten, Tabs** (UI-Spezifikation
[APP-1](../../../ui/doc/spec/05-app-rahmen.md)). Im Code ist das ein `enum`:

```dart
// packages/gcw_app/lib/tab_host.dart
/// Die Ziele des Rahmens, in dieser Reihenfolge (APP-1; `menu` seit R6).
enum AppDestination { start, tools, favorites, tabs, menu }
```

> **Änderung (Review R6, Schritt 5b):** Der Prototyp hat ein **fünftes** Ziel `menu` am Ende der unteren Leiste (Experiment, [NAV-033](../../spec/04-navigation.md), A-38; Schalter `menuInNavigationBar`). Es hat keine eigene Seite: Es öffnet das Menü-Sheet und ändert die Auswahl nicht. „Tabs“ öffnet ebenfalls ein **Bottom-Sheet** statt einer Seite ([NAV-020](../../spec/04-navigation.md)). Beides steht ausführlich in [Kapitel 08](08-ui-tabs-menue.md), Abschnitt 4. Die Überschrift „vier Ziele“ und der Text darunter beschreiben das ältere Zielbild ([APP-1](../../../ui/doc/spec/05-app-rahmen.md)).

Ein `enum` ist eine feste Liste benannter Werte. Die Reihenfolge ist wichtig, weil `AppDestination.values[i]`
die Position `i` in der Navigationsleiste in das Ziel umwandelt.

Wie der Rahmen aussieht, hängt von der Fensterbreite ab. Die UI-Spezifikation kennt drei **Fensterklassen**
(`compact` unter 600 dp, `medium` bis 1100 dp, `expanded` darüber; „dp“ sind geräteunabhängige Pixel). Der Rahmen
entscheidet das direkt in `build`:

```dart
// packages/gcw_app/lib/tab_host.dart
// Fensterklassen nach UI-Spec: < 600 compact, < 1100 medium, sonst expanded.
final width = MediaQuery.sizeOf(context).width;
final compact = width < 600;
final expanded = width >= 1100;
final inTool = _tabs.showsTool;
```

- **`compact`** (Handy): Eine `NavigationBar` unten mit den fünf Zielen (Start, Tools, Favoriten, Tabs, Menü). Die Zahl offener Tabs steht als Zähler
  am Ziel „Tabs“. Im Tool ist die Leiste ausgeblendet (APP-8).
- **`medium` und `expanded`**: Eine Seitenleiste links (248 dp breit, APP-11) mit den Zielen, der Gruppe „Offene
  Tools“ und dem Menü. Sie bleibt auch im Tool sichtbar (APP-18). Nur auf `expanded` und nur auf der Startseite
  steht rechts zusätzlich eine Spalte „Offene Tools“.

!shots[proto](proto-start-compact "Startseite auf dem Handy mit der Navigationsleiste und den fünf Zielen"; proto-tabs-expanded "Breite Ansicht: Seitenleiste mit OPEN TOOLS, der aktive Tab ist markiert")

!wide[proto](proto-start-expanded "Breite Ansicht: Seitenleiste, Toolliste und rechts die Spalte Offene Tools mit zwei Tabs")

So legt die UI-Spezifikation das Zielbild fest:

!shots[ui](nav-handy-leiste "Zielbild: Navigationsleiste auf dem Handy"; nav-web-seitenleiste "Zielbild: Seitenleiste in der Web-Ansicht")

Das ist **eine** GUI für alle Größen (Anforderung [U1](../../anforderungen.md)): Es gibt keine getrennten Seiten für
Handy und Web, nur ein `if` im Rahmen, das Leiste oder Seitenleiste wählt. Die Tool-Seiten selbst wissen nichts davon.
Sie entscheiden nur über `LayoutBuilder`, ob Eingabe und Ergebnis nebeneinander (ab 600 dp Breite) oder
untereinander stehen. Mehr zum Rahmen steht in [Kapitel 55](55-ui.md).

### 1.1 Was angezeigt wird: der `IndexedStack`
Der Körper des Rahmens ist ein `IndexedStack`. Er zeigt genau **eines** seiner Kinder an und hält alle anderen
am Leben, also mit Zustand, nur unsichtbar. Das erste Kind ist entweder die Vorschau eines Tools oder die Seite des
gewählten Ziels. Danach kommt je ein Kind für jeden offenen Tab:

```dart
// packages/gcw_app/lib/tab_host.dart
final pages = IndexedStack(
  index: _tabs.index,
  children: [
    if (_tabs.preview case final preview?)
      _toolPage(preview, preview: true)
    else
      _destinationPage(),
    for (final tab in _tabs.tabs) _toolPage(tab, preview: false),
  ],
);
```

`if (… case final preview?)` ist ein **Pattern-Match** aus Dart 3: Er prüft, ob `_tabs.preview` nicht `null` ist, und
legt in diesem Fall die Variable `preview` an. Die Zielseite wird mit einem `switch`-Ausdruck gewählt:

```dart
// packages/gcw_app/lib/tab_host.dart
Widget _destinationPage() => switch (_destination) {
  AppDestination.start => HomePage(
    onOpen: _open,
    tools: _services.tools,
    lastUsed: _lastUsed,
    infoOf: _infoOf,
  ),
  AppDestination.tools => ToolsPage(
    tools: _services.tools,
    onOpen: _open,
    infoOf: _infoOf,
  ),
  AppDestination.favorites => FavoritesPage(
    tools: _services.tools,
    favoriteIds: _services.favorites.ids,
    onOpen: _open,
    infoOf: _infoOf,
  ),
  // Aktionsziele werden nie als Seite gewählt (`_go`); Rückfall: Start.
  AppDestination.tabs || AppDestination.menu => HomePage(
    onOpen: _open,
    tools: _services.tools,
    lastUsed: _lastUsed,
    infoOf: _infoOf,
  ),
};
```

Weil `AppDestination` ein `enum` ist,
prüft der Compiler, dass jeder Fall behandelt wird. Kommt ein weiteres Ziel dazu, kompiliert der Code erst, wenn
auch hier ein Zweig steht.

Warum ein `IndexedStack` statt eines `Navigator`, der Seiten austauscht? Ein Navigator zerstört die verlassene
Seite, damit auch ihre Eingaben. Beim `IndexedStack` bleibt jeder Tab erhalten, solange er in der Liste steht
(Anforderung [U3](../../anforderungen.md): aktuelle Ansicht behalten und ein anderes Tool öffnen). Der Preis ist
Speicher: Alle offenen Tool-Seiten existieren gleichzeitig. Eine feste Obergrenze für die Zahl der Tabs gibt es nicht ([ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md); Review R6).

```mermaid
%% caption: Was der IndexedStack zeigt. Index 0 ist Vorschau oder Zielseite, die Indizes 1 bis n sind die Tabs.
flowchart TB
  S["TabsController.index"] --> Z{"index gleich 0"}
  Z -->|"ja"| P{"Vorschau vorhanden"}
  P -->|"ja"| V["Kind 0: ToolPage der Vorschau"]
  P -->|"nein"| D["Kind 0: Seite des gewaehlten Ziels"]
  Z -->|"nein"| T["Kind index: ToolPage des Tabs"]
  V --> K["alle anderen Kinder bleiben im Speicher"]
  D --> K
  T --> K
```

### 1.2 Zurück und Ziel wechseln
Auf `compact` zeigt die Kopfzeile im Tool einen Zurück-Pfeil. Er ruft `TabsController.leaveTool()`: Die Vorschau wird
verworfen und kein Tab mehr angezeigt, die Zielseite erscheint wieder. Ein Tipp auf ein Ziel in der Leiste oder
Seitenleiste tut dasselbe und setzt dann das neue Ziel (UI-Spezifikation APP-10: Tippen auf ein Ziel öffnet immer
dessen Wurzel):

```dart
// packages/gcw_app/lib/tab_host.dart
/// Ein Ziel antippen öffnet immer dessen Wurzel (APP-10).
void _go(AppDestination destination) {
  _tabs.leaveTool();
  setState(() => _destination = destination);
}
```

Offene Tabs bleiben bei `leaveTool` erhalten, denn sie liegen in `TabsController.tabs`; nur die Anzeige wechselt
([Kapitel 30](30-zustand.md), Abschnitt 7). Verlauf und Einstellungen öffnet der Rahmen als eigene Seite über den
Flutter-`Navigator` (`Navigator.of(context).push(MaterialPageRoute(…))`); sie sind keine Ziele, und `HistoryPage`
gibt den gewählten Eintrag per `pop` zurück.

Zwei Dinge, die der Prototyp **nicht** tut: Er behandelt die System-Zurück-Taste von Android nicht eigens (im Code
gibt es kein `PopScope`), und er merkt sich nicht, von welcher Seite aus ein Tool geöffnet wurde. Die UI-Spezifikation
verlangt in [APP-19](../../../ui/doc/spec/05-app-rahmen.md) beides: Zurück führt dorthin, woher man kam, auch per
System-Taste. Im Prototyp führt „Zurück“ zum zuletzt gewählten Ziel. Das ist im Zielbild mit dem Router
gelöst (Abschnitt 4).

## 2. Das Linkformat
Ein Link soll ein Tool mit ausgefüllten Eingaben öffnen. Das Format ist ([NAV-003](../../spec/04-navigation.md),
UI-Spezifikation [WEB-1](../../../ui/doc/spec/08-web-und-plattform.md)):

```text
https://gcwizard.net/tool/<id>[/<member>]?<feld>=<wert>&<feld>=<wert>
```

| Teil | Bedeutung | Beispiel |
|---|---|---|
| `/tool/` | fester Pfadanfang | – |
| `<id>` | Tool-ID aus der Definition | `rotation_rot13`, `number_sequences` |
| `<member>` | optional, nur bei Familien: das Mitglied | `fibonacci` |
| `?feld=wert` | Eingabewerte, Schlüssel sind Feld-IDs | `index=10` |

Zwei gleichwertige Schreibweisen für ein Familienmitglied kennt der Prototyp (Test in
[`deeplink_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/test/deeplink_test.dart)):

```text
https://gcwizard.net/tool/number_sequences/fibonacci?index=10
https://gcwizard.net/tool/number_sequences?member=primes&index=4
```

Der Link `…/fibonacci?index=10` öffnet die Zahlenfolgen-Familie beim Mitglied Fibonacci mit Position 10; das
Ergebnis ist 55:

!shot[proto](proto-family-result "Zahlenfolgen, Mitglied Fibonacci, Position 10: Ergebnis 55")

Die Zerlegung steckt in einer kleinen Funktion ohne Flutter-Abhängigkeit:

```dart
// packages/gcw_app/lib/src/deeplink.dart
final class DeepLinkTarget {
  final String toolId;
  final String? member;
  final Map<String, Object?> values;

  const DeepLinkTarget(this.toolId, this.member, this.values);
}

/// Liefert `null`, wenn die URL kein Tool-Pfad ist.
DeepLinkTarget? parseToolLink(Uri uri) {
  final segments = uri.pathSegments;
  final index = segments.indexOf('tool');
  if (index < 0 || index + 1 >= segments.length) return null;

  final toolId = segments[index + 1];
  final member = index + 2 < segments.length
      ? segments[index + 2]
      : uri.queryParameters['member'];

  final values = <String, Object?>{
    for (final entry in uri.queryParameters.entries) entry.key: entry.value,
  }..remove('member');

  if (member != null && member.isNotEmpty) values['member'] = member;
  return DeepLinkTarget(toolId, member, values);
}
```

So liest du die Funktion: `uri.pathSegments` ist der Pfad in Teilen (`['tool', 'number_sequences', 'fibonacci']`).
Das Wort `tool` wird gesucht, danach folgt die ID. Gibt es ein drittes Segment, ist es das Mitglied, sonst
gilt der Query-Parameter `member`. Alle Query-Parameter werden zu Werten; `member` ist ein reservierter Schlüssel; er wird zuerst entfernt und dann, falls ein Mitglied gefunden wurde, genau einmal
wieder in die Map gesetzt. Die Funktion hat drei Tests: Pfad mit Mitglied, Query-Variante, kein Tool-Pfad
(`null`).

Warum sucht sie das Wort `tool` mit `indexOf`, statt ab dem ersten Segment zu lesen? Wenn die App unter einem
Unterpfad läuft (`https://example.org/gcw/tool/…`, Abschnitt 6.4), stehen davor weitere Segmente. Die Suche ist damit
robust gegenüber dem Basis-Pfad.

Zwei Eigenschaften sind wichtig. Erstens enthält jeder Wert aus einem Link zunächst nur **Text**: `index=10` ergibt
die Zeichenkette `'10'`. Zweitens prüft die Funktion nichts, sie kennt weder Tools noch Feldtypen. Das ist Absicht:
Die Prüfung gehört in den Kern (Abschnitt 3).

> Nicht umgesetzt im Prototyp: Link-Erzeugung und Filter. Der Prototyp liest Links nur, er erzeugt keine („Teilen“ gibt es noch nicht, im Code
> kommt `gcwizard.net` nirgends vor). Das Zielbild: nur Felder, die teilbar und nicht auf dem Standardwert
> sind, und `_tab`/`_resume` nie in einem geteilten Link ([WEB-3, WEB-4](../../../ui/doc/spec/08-web-und-plattform.md)).

## 3. Von Texten in der Adresse zu geprüften Werten
Der Weg eines Links bis zum Ergebnis führt durch drei Stationen, jede mit einer klaren Aufgabe:

1. **`parseToolLink`** macht aus der Adresse ein `DeepLinkTarget`: Tool-ID, optional Mitglied, Werte als Texte.
2. **`ToolForm`** (App) nimmt diese Werte als Startwerte (`initial`) und legt sie in die Eingabefelder.
3. **`validateValues`** (Kern) prüft die Rohwerte erst, wenn die Nutzerin „Ausführen“ drückt, oder sobald die App es
   anstößt.

Das erste Stück sieht man im Rahmen. Beim Start wartet er, bis der erste Frame gezeichnet ist, und öffnet dann das Tool:

```dart
// packages/gcw_app/lib/tab_host.dart
WidgetsBinding.instance.addPostFrameCallback((_) => _openFromLink());
// …
void _openFromLink() {
  final target = parseToolLink(Uri.base);
  if (target == null || _services.toolById(target.toolId) == null) return;
  _tabs.openById(target.toolId, initial: target.values);
}
```

`Uri.base` ist die Adresse, mit der die Anwendung gestartet wurde. Im Web ist das die Adresse in der Browserzeile.

!shot[proto](proto-deeplink "Link /tool/divide mit numerator=6 und denominator=4 im Browser: Division öffnet vorausgefüllt, gerechnet wird erst mit Run")
`addPostFrameCallback` heißt „nach dem ersten Zeichnen“: Erst dann gibt es einen fertigen Baum, in dem das Tool
erscheinen kann. Ist die URL kein Tool-Pfad oder die ID unbekannt (alter Link, entferntes Tool), passiert nichts, und
die Startseite bleibt. Dieser Pfad ist absichtlich still, denn Links stammen von außen und können veraltet sein. Das
Zielbild verlangt hier eine 404-Seite mit Suche ([NAV-005](../../spec/04-navigation.md)).

`openById` lädt das Tool-Modul (im Web ein Nachladen, Abschnitt 6) und öffnet es als **Vorschau**, nicht als Tab. Das
entspricht der UI-Spezifikation ([WEB-10](../../../ui/doc/spec/08-web-und-plattform.md): bei einem Link entsteht kein
Tab). Die Werte des Links werden in `ToolForm` verteilt:

```dart
// packages/gcw_app/lib/src/tool_form.dart
for (final field in definition.body.fields) {
  final start = initial[field.id] ?? field.defaultValue;
  switch (field.kind) {
    case TextFieldKind() ||
        IntegerFieldKind() ||
        DecimalFieldKind() ||
        CoordinateFieldKind():
      _textController(field.id).text = start?.toString() ?? '';
    // … weitere Feldarten
  }
}
member = initial[memberKey] as String?;
```

Bei Zahlenfeldern landet der Text `'10'` im Textfeld. Erst `values()` macht daraus wieder eine Zahl
(`num.tryParse`). Was passiert mit einem Wert, der nicht zum Feld passt? Er steht im Textfeld, und der Kern meldet
beim Ausführen den Fehler `error_field_type` oder `error_field_integer` für genau dieses Feld
([Kapitel 40](40-fehler.md)). Query-Parameter, die zu keinem Feld gehören, bleiben ohne Wirkung, weil `ToolForm` nur
die Felder der Definition durchläuft. Die UI-Spezifikation beschreibt das genauso: ein unbekannter Parameter ändert
nichts ([WEB-3](../../../ui/doc/spec/08-web-und-plattform.md)). Sie sagt außerdem, dass ungültige Werte beim Öffnen auf
den Standardwert fallen; die Architektur weicht bewusst ab ([DELTA-034](../../spec/13-ui-delta.md), kein stiller
Default, [Q1](../../anforderungen.md)): Der Wert bleibt sichtbar im Feld, und der Kern meldet den Feldfehler, damit die
Nutzerin ihn sieht. Der Prototyp tut genau das.

```mermaid
%% caption: Vom Link zu geprueften Werten. Nur der Kern prueft, die App reicht Texte durch.
flowchart TB
  U["Adresse mit Query"] --> P["parseToolLink: DeepLinkTarget"]
  P --> O["TabsController.openById"]
  O --> L["loadTool: Modul nachladen"]
  L --> F["ToolForm: Startwerte als Text"]
  F --> R["values(): Rohwerte, Zahl aus Text"]
  R --> V["validateValues im Kern"]
  V -->|"gueltig"| OK["Ergebnis"]
  V -->|"ungueltig"| ER["Fehler am Feld"]
```

Der Test [`tabs_controller_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/test/tabs_controller_test.dart) prüft, dass
`open` nur eine Vorschau erzeugt; `deeplink_test.dart` prüft die Zerlegung. Ein Test, der den ganzen Weg von der
Adresse bis zum gefüllten Feld abdeckt, existiert im Prototyp nicht (die Prüfmatrix in
[`spec/04-navigation.md`](../../spec/04-navigation.md) nennt ihn als Ziel).

### 3.1 Ablauf im Browser
```mermaid
%% caption: Link im Browser (so arbeitet der Prototyp). Der Server liefert index.html, die App liest Uri.base und öffnet das Tool als Vorschau.
sequenceDiagram
  participant B as Browser
  participant W as Webserver
  participant H as TabHost
  participant T as TabsController
  participant L as loadTool
  B->>W: GET /tool/number_sequences/fibonacci?index=10
  W-->>B: index.html (Rewrite)
  B->>W: flutter_bootstrap.js und main.dart.js
  B->>H: App startet, initState
  H->>H: addPostFrameCallback
  H->>H: parseToolLink(Uri.base)
  H->>T: openById mit Tool-ID und Werten
  T->>L: loadTool
  L->>W: lädt den Teil main.dart.js_N.part.js
  W-->>L: Tool-Modul
  L-->>T: ToolEntry
  T-->>H: Vorschau gesetzt, notifyListeners
```

## 4. Router, Routen und Aliase im Zielbild
Der Prototyp liest die Adresse nur **einmal beim Start** und kennt keine Routen. Er hat keine eigene Adresszeile für
den aktuellen Tab: Wechselt die Nutzerin später ins nächste Tool, bleibt die Browser-Adresse stehen. Für Links,
die man teilen, bookmarken und mit „Zurück“ des Browsers durchlaufen will, reicht das nicht. Darum sieht das
Zielbild einen **Router** vor: `go_router`, ein Paket des Flutter-Teams, ausschließlich im App-Paket
([NAV-001](../../spec/04-navigation.md), [ADR-0005](../../adr/ADR-0005-navigation-tabs-links-web.md)).

Die ADR vergleicht drei Wege: bei `onGenerateRoute` und Hash-URLs bleiben (der Bestand), `go_router` mit Pfad-URLs
(gewählt), oder einen eigenen Router. `go_router` gewinnt, weil es Web-Adressen, verschachtelte Routen und
Testbarkeit liefert, und ein Eigenbau genau die Fehlerquelle würde, die P3 vermeiden soll. Pfad-URLs sind
Voraussetzung für App Links, weil Android und iOS den Teil nach `#` nicht als Pfad auswerten.

Die Routen des Zielbilds ([NAV-002](../../spec/04-navigation.md)):

| Route | Zweck |
|---|---|
| `/` | Startseite |
| `/tool/<id>` | Tool, Felder aus der Query |
| `/tool/<id>/<subpath>` | Unterseite eines Tools ([NAV-019](../../spec/04-navigation.md)) |
| `/group/<id>` | Gruppe von Tools |
| `/settings`, `/about`, `/clipboard`, `/tabs` | App-Seiten |
| `/404` | unbekannte Adresse, mit Suche |

Weitere Regeln, die erst mit dem Router entstehen: Alte Hash-Links der Form `/#/<id>` werden auf `/tool/<id>`
umgeleitet ([NAV-004](../../spec/04-navigation.md)); Aliase alter Tool-IDs werden aufgelöst
([NAV-005](../../spec/04-navigation.md)); der aktive Tab steht als `_tab` in der URL, `_resume` lädt den letzten
Stand ohne Tab ([NAV-008](../../spec/04-navigation.md), [NAV-010](../../spec/04-navigation.md)). Beide Parameter sind
reserviert, deshalb dürfen Feld-IDs nicht mit `_` beginnen ([NAV-007](../../spec/04-navigation.md)).

> Mitglied oder Unterseite: In der Spezifikation heißt ein Mitglied im dritten Pfadsegment `<member>`
> ([EXT-033](../../spec/17-erweiterungen.md)). [NAV-002](../../spec/04-navigation.md) nennt dasselbe Segment
> `<subpath>` und meint mit [NAV-019](../../spec/04-navigation.md) eine **Unterseite** (`subRoutes`). Der Prototyp
> kennt nur das Mitglied. Wenn beide Konzepte dasselbe Segment beanspruchen, muss die Spezifikation das auflösen
> (siehe Widersprüche am Kapitelende).

## 5. App Links und Universal Links: ein Link öffnet die App
Ein Link soll im Browser die Web-Version öffnen, und **ist die App installiert, die App**
(Anforderung [P3](../../anforderungen.md)). Das ist ein Zusammenspiel von Betriebssystem, App und Webserver, das im
Prototyp **nicht** gebaut ist. Das Android-Manifest des Prototyps enthält nur den üblichen Start-Intent-Filter
(Zeile 23 bis 26 in `AndroidManifest.xml`), keinen für `https`-Adressen.

Das Verfahren in Worten: Jede der beiden Plattformen prüft, ob die App für eine Web-Adresse zuständig sein darf.
Dazu liegt auf der Domain eine Datei, die die App bestätigt, und die App trägt ihre Zuständigkeit ein.

| Plattform | Datei auf der Domain | Eintrag in der App |
|---|---|---|
| Android (App Links) | `https://gcwizard.net/.well-known/assetlinks.json` mit Paketname und Fingerabdruck | `intent-filter` mit `android:autoVerify="true"`, Schema `https`, Host, Pfadanfang `/tool/` |
| iOS (Universal Links) | `https://gcwizard.net/.well-known/apple-app-site-association` (ohne Endung) | Entitlement `com.apple.developer.associated-domains` mit `applinks:gcwizard.net` |

So steht es in [NAV-017](../../spec/04-navigation.md); die vollständigen Dateien mit Platzhaltern stehen in der
UI-Spezifikation ([WEB-12 bis WEB-20](../../../ui/doc/spec/08-web-und-plattform.md)). Der Android-Eintrag lautet dort:

```xml
<!-- android/app/src/main/AndroidManifest.xml, in der Haupt-Activity (Zielbild, UI-Spezifikation WEB-12) -->
<intent-filter android:autoVerify="true">
  <action android:name="android.intent.action.VIEW"/>
  <category android:name="android.intent.category.DEFAULT"/>
  <category android:name="android.intent.category.BROWSABLE"/>
  <data android:scheme="https" android:host="gcwizard.net" android:pathPrefix="/tool/"/>
</intent-filter>
```

Die Zuständigkeit ist nur auf `/tool/*` beschränkt ([WEB-8](../../../ui/doc/spec/08-web-und-plattform.md)). Alte Hash-Links
(`/#/rot13`) erreichen die App nie, weil der Teil nach `#` nicht an das System geht; sie öffnen immer die Web-Version,
die sie umschreibt. Fehlt die Verifikation auf dem Host, muss der Web-Fallback funktionieren, die App darf den Link
nicht verschlucken ([NAV-018](../../spec/04-navigation.md)).

```mermaid
%% caption: Ein Link, zwei Wege (Zielbild). Ist die App installiert und die Domain verifiziert, öffnet das System die App, sonst den Browser.
flowchart TB
  A["Nutzerin tippt https://gcwizard.net/tool/..."] --> B{"App installiert und Domain verifiziert"}
  B -->|"ja"| C["System startet die App mit der Adresse"]
  B -->|"nein"| D["Browser lädt die Web-Version"]
  C --> E["Router: /tool/id mit Query"]
  D --> F["Web-App liest dieselbe Adresse"]
  E --> G["Tool öffnet als Vorschau mit Werten"]
  F --> G
```

Beide Wege münden in dieselbe Verarbeitung: Adresse zerlegen, Tool laden, Werte verteilen (Abschnitt 3). Deshalb
reicht ein Linkformat für alles. Zu testen ist das Verhalten auf einem Gerät mit der echten Domain; die UI-Spezifikation
nennt die Befehle (`adb shell am start -a android.intent.action.VIEW -d "<url>"` und
`xcrun simctl openurl booted "<url>"`, [WEB-21, WEB-22](../../../ui/doc/spec/08-web-und-plattform.md)). Die
Betriebsaufgabe (die beiden Dateien hosten, Fingerabdruck und Team-ID eintragen) liegt bei den Maintainern und nicht
im Repository ([ADR-0005](../../adr/ADR-0005-navigation-tabs-links-web.md)).

## 6. Web: nur laden, was gebraucht wird (P4)
### 6.1 Das Problem
Eine Flutter-Web-App besteht aus JavaScript, das der Browser **vor** dem ersten Bild laden muss. Enthält diese Datei
alle 800 Tools, wartet die Nutzerin lange auf ein Tool, das sie gar nicht öffnet. Der Bestand hat kein einziges
`deferred as` ([ADR-0005](../../adr/ADR-0005-navigation-tabs-links-web.md), Kontext). Die Anforderung
[P4](../../anforderungen.md) verlangt deshalb Lazy Loading einzelner Seiten.

### 6.2 `deferred`-Importe
Dart kennt ein Sprachmittel dafür: `import '…' deferred as name;`. Eine solche Bibliothek wird beim Start **nicht**
geladen; erst `await name.loadLibrary()` lädt sie. Im Web-Build (JavaScript) legt der Compiler jede
`deferred`-Bibliothek in eine eigene Teildatei `main.dart.js_<n>.part.js`. Wer `deferred` nicht kennt, findet die
Erklärung und den Vergleich mit normalen Importen in [Kapitel 96](96-dart-flutter-referenz.md).

Von Hand schreibt das niemand. Der Generator ([Kapitel 15](15-generator.md)) erzeugt die Datei
[`tool_summaries.g.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/tool_summaries.g.dart) aus den Tool-Ordnern. Die
Definition jedes Tools wird normal importiert (sie ist klein und für Liste und Suche beim Start nötig), das
Tool-Modul `run.dart` dagegen `deferred`:

```dart
// packages/gcw_core/lib/tool_summaries.g.dart (Auszug, generiert)
import 'tools/crypto/base64/definition.dart' as s2;
import 'tools/crypto/base64/run.dart' deferred as d2;
// …
/// Lädt genau ein Tool-Modul und liefert seinen Eintrag.
Future<ToolEntry> loadTool(String id) async {
  switch (id) {
    case 'divide':
      await d6.loadLibrary();
      return d6.createEntry();
    // … ein Fall je Tool
  }
  throw UnknownToolException(id);
}
```

Was beim Start geladen wird, und was erst später:

| Teil | Wann geladen | Warum |
|---|---|---|
| Flutter-Framework, Rahmen, Navigation | beim Start (`main.dart.js`) | ohne sie gibt es kein Bild |
| alle `ToolDefinition`s (`toolDefinitions`) | beim Start | Liste, Suche, Gruppen brauchen Titel und Suchbegriffe |
| englische Texte (`englishTexts`) | beim Start | Rückfallsprache (Kapitel 50) |
| `run.dart` jedes Tools | beim Öffnen (`loadTool`) | Logik wird nur gebraucht, wenn das Tool läuft |
| weitere Sprachen (`texts_de.g.dart`) | beim Umschalten (`ensureLocale`) | nur eine Sprache pro Nutzerin |

Das ist der Grund, warum eine `ToolDefinition` **keine Logik** enthalten darf
([TOOL-002](../../spec/02-tool.md)): Alles, was in der Definition steht, wird beim Start mitgeladen. Die
Importe stehen ausschließlich in der generierten Datei; keine andere Datei darf alle Tools importieren
([TOOL-031](../../spec/02-tool.md), [NAV-015](../../spec/04-navigation.md)). Für den Server und Tests gibt es
daneben `tool_entries.g.dart` mit allen Tools sofort geladen; die App darf sie in `lib/` nie importieren. Deshalb
liegt der Testaufbau [`test_services.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/test/support/test_services.dart) unter
`test/` und nicht unter `lib/`. Server und Tests importieren die Liste über `package:gcw_core/all_tools.dart`;
`architecture_test.dart` prüft, dass `lib/` der App diese Datei nie importiert ([ARC-031](../../spec/01-architektur.md)).

> Dateiname in der Spezifikation: [NAV-015](../../spec/04-navigation.md) nennt als Ort der `deferred`-Importe
> `tool_runners.g.dart`. Im Prototyp und in [TOOL-025](../../spec/02-tool.md) (`ENTFALLEN`) heißt die Datei
> `tool_summaries.g.dart`. Gemeint ist dieselbe Rolle; der Dateiname in NAV-015 ist veraltet.

### 6.3 Was der Prototyp misst
Im lokalen Build-Ordner `packages/gcw_app/build/web` (Stand vom 2026-12-01 20:43; aus `Get-ChildItem` gelesen, nicht neu
gebaut) liegt die Aufteilung vor: `main.dart.js` hat 2.804.709 Byte, dazu kommen 19 Teile
`main.dart.js_1.part.js` bis `…_19.part.js` mit zusammen etwa 28,7 KB (der größte Teil: 8.013 Byte). Zwei Dinge
folgen daraus: Die Aufteilung **funktioniert**, jedes Tool-Modul ist ein eigener Teil. Und ein Prototyp-Tool
ist so klein, dass die Teile zusammen nur ein Hundertstel des Hauptteils ausmachen; der große Startteil ist das
Flutter-Framework. Der Nutzen wächst mit der Größe der Tool-Module (Symboltabellen, große Datenlisten). Wie groß er bei 800
Tools wird, ist nicht gemessen. Der geplante Bundle-Report ([BUILD-018](../../spec/09-build-server.md)) und die
Messung der Granularität (UI-Spezifikation [WEB-44, WEB-45](../../../ui/doc/spec/08-web-und-plattform.md)) sind im
Prototyp nicht vorhanden.

```mermaid
%% caption: Web-Ladeablauf. Zuerst index.html und das Startpaket, ein Tool-Teil oder eine Sprache wird erst bei Bedarf nachgeladen.
flowchart TB
  A["Browser fordert Adresse an"] --> B["Server liefert index.html"]
  B --> C["flutter_bootstrap.js startet das Laden"]
  C --> D["main.dart.js: Rahmen, Definitionen, englische Texte"]
  D --> E["Liste und Suche sind sofort nutzbar"]
  E --> F{"Nutzerin öffnet ein Tool"}
  F --> G["loadTool: loadLibrary lädt main.dart.js_N.part.js"]
  G --> H["Tool-Seite erscheint"]
  E --> I{"Nutzerin wechselt die Sprache"}
  I --> J["ensureLocale: Textkatalog als eigener Teil"]
```

Fehlt eine Teildatei auf dem Server, liefert der SPA-Rewrite (Abschnitt 6.4) statt JavaScript die Datei `index.html`.
Das darf nach der Spezifikation kein Absturz sein, sondern muss als Ladefehler erscheinen
([WEB-43](../../../ui/doc/spec/08-web-und-plattform.md)). Darum gehört das **ganze** Verzeichnis `build/web` auf den
Server, nicht nur `main.dart.js` ([WEB-32](../../../ui/doc/spec/08-web-und-plattform.md)).

### 6.4 Rewrite auf `index.html` und Basis-Pfad
Ein Link wie `/tool/rotation_rot13` ist für den Webserver zunächst eine Datei, die es nicht gibt. Ohne Gegenmaßnahme
antwortet er mit 404, und Neuladen im Browser würde nie funktionieren. Die Lösung heißt **Rewrite**: Für jede Adresse,
die keine Datei ist, liefert der Server `index.html`; die App startet und liest die Adresse selbst
([NAV-013](../../spec/04-navigation.md), [BUILD-019](../../spec/09-build-server.md)). Ein Beispiel für nginx aus der
UI-Spezifikation ([WEB-25](../../../ui/doc/spec/08-web-und-plattform.md)):

```text
location / { try_files $uri $uri/ /index.html; }
```

Der Entwicklungsserver (`flutter run -d chrome`) erledigt das selbst. Der Rewrite ist Betrieb und liegt nicht im
Repository; deshalb listet die Prüfmatrix ihn als „Betrieb“.

Läuft die App nicht unter der Wurzel, sondern in einem Unterpfad, braucht der Browser den **Basis-Pfad**. Die Datei
`web/index.html` enthält dafür einen Platzhalter, den Flutter beim Bauen ersetzt:

```text
<base href="$FLUTTER_BASE_HREF">
```

Gebaut wird mit `flutter build web --base-href /unterpfad/` ([WEB-26](../../../ui/doc/spec/08-web-und-plattform.md));
der Wert muss mit `/` beginnen und enden. `parseToolLink` sucht aus diesem Grund `tool` im Pfad, statt am Pfadanfang zu
beginnen (Abschnitt 2).

### 6.5 JS, Wasm und die URL-Strategie
Der Web-Build ist ein **JS-Build** (`flutter build web`, der Befehl in
[`.woodpecker.yml`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/.woodpecker.yml)). Das ist Entscheidung [BUILD-016](../../spec/09-build-server.md):
Nur dort entstehen echte Teildateien (`deferred`). Ein Wasm-Build darf zusätzlich erzeugt werden, bündelt aber alle
`deferred`-Module in einer Datei und zählt nicht als Beleg für Lazy Loading.

Zur URL-Strategie: Flutter-Web nutzt standardmäßig Adressen mit `#` (`/#/seite`). Für saubere Pfade (`/tool/…`) ruft
die App `usePathUrlStrategy()` aus `flutter_web_plugins` auf ([WEB-24](../../../ui/doc/spec/08-web-und-plattform.md),
[NAV-013](../../spec/04-navigation.md)). Der Prototyp ruft das **nicht** auf (im Code nicht zu finden). Er braucht es auch
nicht, weil er keinen Router hat und `Uri.base` nur beim Start liest; welche Adresse im Browser stehen bleibt, ist dann
ohne Bedeutung. Dass ein Direktaufruf einer Tool-Adresse im Browser den Prototyp vollständig öffnet, ist im Handbuch
nicht im Browser geprüft; die [`HOWTO.md`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/HOWTO.md) des Prototyps beschreibt den Aufruf
`http://localhost:<port>/tool/number_sequences/fibonacci?index=10` als Funktion. Mit dem Router des Zielbilds ist
`usePathUrlStrategy()` Pflicht.

Der Web-Speicher ist je Variante getrennt (Präfix `gold/` usw., [BUILD-020](../../spec/09-build-server.md)), weil alle
Kanäle dieselbe Browser-Adresse teilen; [Kapitel 70](70-varianten.md) behandelt das im Zusammenhang mit den Build-Varianten.

## 7. So setzt du es um
**Einen Link von Hand bauen und prüfen.**

1. Suche die Tool-ID in der `definition.dart` (zum Beispiel `divide`) und die Feld-IDs der `FieldSpec`s
   (`numerator`, `denominator`).
2. Hänge sie an die Basisadresse: `http://localhost:<port>/tool/divide?numerator=1&denominator=4`.
3. Starte den Web-Prototyp wie in der `README.md` beschrieben und rufe die Adresse auf. Das Tool öffnet als Vorschau
   mit den ausgefüllten Feldern. Drücke „Run“. Das Ergebnis ist 0.25.
4. Bei einem Familienmitglied: `/tool/number_sequences/fibonacci?index=10` oder `?member=fibonacci&index=10`.

**Ein neues Tool ist automatisch per Link erreichbar.** Weil `loadTool` und `toolDefinitions` aus den Tool-Ordnern
generiert werden, braucht der Link-Pfad für ein neues Tool keinen Code. Lege den Ordner an, starte den Generator
(`dart run tool/gen.dart`, [Kapitel 15](15-generator.md)), fertig. Die Tool-ID ist zugleich die Adresse. Das ist der
Vertrag aus [Kapitel 30](30-zustand.md): Wer die ID ändert, bricht alle geteilten Links.

**Den Link-Parser testen.** Neue Linkformen bekommen einen Test in `deeplink_test.dart` nach dem Muster der drei
vorhandenen:

```dart
// packages/gcw_app/test/deeplink_test.dart (Vorbild)
test('Tool-Pfad mit Mitglied und Feldern', () {
  final target = parseToolLink(
    Uri.parse('https://gcwizard.net/tool/number_sequences/fibonacci?index=10'),
  );
  expect(target, isNotNull);
  expect(target!.toolId, 'number_sequences');
  expect(target.member, 'fibonacci');
  expect(target.values['index'], '10');
});
```

Beachte, dass der Wert `'10'` ein **Text** ist. Das ist richtig: Die Umwandlung in eine Zahl geschieht in `ToolForm`
und die Prüfung im Kern.

**Eine Web-Version bereitstellen.** Baue mit `flutter build web` (bei Unterpfad mit `--base-href`), kopiere das
gesamte Verzeichnis `build/web` auf den Server, richte den Rewrite auf `index.html` ein. Die Kommandos für das Setup
stehen in [Kapitel 90](90-build-pipeline.md).

## 8. Häufige Fehler
| Fehler | Folge | Richtig |
|---|---|---|
| Tool-Logik in die `ToolDefinition` legen | die Logik wird beim Start mitgeladen, Lazy Loading nützt nichts ([TOOL-002](../../spec/02-tool.md)) | Definition nur mit Daten, Logik in `run.dart` |
| `run.dart` eines Tools oder `all_tools.dart` direkt in der App importieren | Tool landet im Startpaket (`all_tools.dart` fängt `architecture_test.dart`, `run.dart` nur das Review) | immer über `AppServices.loadTool` |
| Nur `main.dart.js` hochladen | Tool lässt sich nicht öffnen (Teildatei fehlt, der Server liefert `index.html`) | das ganze Verzeichnis `build/web` |
| Kein Rewrite auf `index.html` | Neuladen auf `/tool/…` liefert 404 | `try_files … /index.html` (oder gleichwertig) |
| Unterpfad ohne `--base-href` | Skripte und Bilder werden unter der Wurzel gesucht | `--base-href /unterpfad/` |
| Feld-ID nach dem Teilen umbenennen | alte Links füllen das Feld nicht mehr | ID stabil, sonst Alias ([STATE-001](../../spec/03-zustand.md)) |
| Werte im Parser prüfen oder umwandeln | doppelte Prüfung, Widersprüche zum Kern | `parseToolLink` bleibt dumm, der Kern prüft |

## 9. Wo steht was
| Thema | Spezifikation | Prototyp | Test |
|---|---|---|---|
| Ziele, Rahmen, `IndexedStack` | [STATE-032](../../spec/03-zustand.md), UI-Spezifikation [05-app-rahmen.md](../../../ui/doc/spec/05-app-rahmen.md) | `tab_host.dart` | `app_test.dart` (vier Ziele, Seitenleiste) |
| Linkformat, Parser | [NAV-003](../../spec/04-navigation.md), [NAV-005](../../spec/04-navigation.md), [NAV-006](../../spec/04-navigation.md) | `deeplink.dart` | `deeplink_test.dart` |
| Router, Routen, `_tab`, `_resume` | [NAV-001/002](../../spec/04-navigation.md), [NAV-004](../../spec/04-navigation.md), [NAV-007–010](../../spec/04-navigation.md) | nicht im Prototyp | – |
| App Links, Universal Links | [NAV-017/018](../../spec/04-navigation.md), UI [WEB-12 bis WEB-23](../../../ui/doc/spec/08-web-und-plattform.md) | nicht im Prototyp | Gerätetest (Zielbild) |
| `deferred`, Chunks | [NAV-015](../../spec/04-navigation.md), [BUILD-016/017](../../spec/09-build-server.md), [TOOL-031](../../spec/02-tool.md) | `tool_summaries.g.dart`, `services.dart` | `registry_coverage_test.dart` (Definitionsliste vollständig) |
| Rewrite, Basis-Pfad | [NAV-013](../../spec/04-navigation.md), [BUILD-019](../../spec/09-build-server.md) | `web/index.html` | Betrieb |
| Web-Anforderungen der UI | [08-web-und-plattform.md](../../../ui/doc/spec/08-web-und-plattform.md) | – | – |

Anforderungen: [U3, P3, P4](../../anforderungen.md). Das UI-Handbuch erklärt den Rahmen aus Sicht der Oberfläche:
[UI-Handbuch: Bildschirme](ui/50-bildschirme.html). Weiter mit [Kapitel 40](40-fehler.md): Was geschieht, wenn
ein Link oder ein Wert fehlerhaft ist?

## 10. Widersprüche und offene Punkte
- [NAV-015](../../spec/04-navigation.md) nennt `tool_runners.g.dart`, [TOOL-025](../../spec/02-tool.md) und der Code
  `tool_summaries.g.dart`.
- [NAV-002](../../spec/04-navigation.md) (`/tool/<id>/<subpath>`) und [NAV-019](../../spec/04-navigation.md)
  (Unterseite) beanspruchen dasselbe dritte Segment wie [EXT-033](../../spec/17-erweiterungen.md) (`<member>`).
- [APP-19](../../../ui/doc/spec/05-app-rahmen.md) (Zurück führt dorthin, woher man kam; System-Taste gleich) ist im
  Prototyp nicht umgesetzt.
- Ob ein Direktaufruf einer Tool-Adresse im Browser den Prototyp ohne Router vollständig öffnet, ist nicht geprüft.

## 11. Tool zu Tool, Stapel je Tab und Tab-Record v2 (Review R6)
> **Änderung (Review R6, Schritt 4b/5b):** Neuer Abschnitt. Verbindlich: [NAV-023](../../spec/04-navigation.md) bis [NAV-039](../../spec/04-navigation.md), [TOOL-051](../../spec/02-tool.md) bis [TOOL-053](../../spec/02-tool.md), [STATE-043](../../spec/03-zustand.md), [ADR-0048](../../adr/ADR-0048-navigation-von-tool-zu-tool.md), [ADR-0049](../../adr/ADR-0049-tabs-bottom-sheet-vorschau-neustart.md).

Ein Ergebnis kann ein anderes Tool öffnen: ROT-13 gibt den Text an „Alphabetwerte“ weiter, ein Bildtool an den Hex-Dump. Das geht **ohne** Import eines Tools in ein anderes:

| Baustein | Aufgabe | Datei |
|---|---|---|
| `ToolDefinition.opensTools` | erlaubte Ziele als Tool-IDs (Daten); der Generator weist unbekannte IDs ab ([TOOL-051](../../spec/02-tool.md)) | Definition |
| `Tool.openActions(model, output)` | liefert `OpenToolAction(toolId, values, …)` für ein Ergebnis; Ziele außerhalb von `opensTools` verwirft `ToolEntry.openActionsFor` ([TOOL-053](../../spec/02-tool.md)) | `run.dart` |
| `ToolFrame` | ein Eintrag im **Stapel** des Tabs (`frameId`, `toolId`, `values`); der oberste wird gezeigt ([NAV-024](../../spec/04-navigation.md)) | `navigation.dart` im Kern |
| `TabsController.push/pop/duplicateTop` | Stapel verändern; „Zurück“ (Rahmen und Systemzurück per `PopScope`) entfernt den obersten Frame und stellt den Eltern-Frame samt Lauf wieder her ([NAV-025](../../spec/04-navigation.md)) | App |
| `TabPreview` | Vorschau eines Tabs im Sheet; reiner Text, aus dem Snapshot berechnet, startet **nie** einen Lauf ([NAV-031](../../spec/04-navigation.md)) | Kern |

```mermaid
%% caption: Tool zu Tool. Der Kind-Frame liegt auf dem Stapel desselben Tabs, der Lauf des Eltern-Frames läuft weiter.
sequenceDiagram
  participant U as Nutzer
  participant P as ToolPage (Eltern-Frame)
  participant E as ToolEntry
  participant T as TabsController
  U->>P: tippt Aktionsknopf (z. B. In Alphabetwerte öffnen)
  P->>E: openActionsFor(values, output)
  E-->>P: OpenToolAction (Ziel in opensTools)
  P->>T: push(toolId, values)
  T-->>U: Kind-Frame wird gezeigt
  U->>T: Zurück
  T-->>U: Eltern-Frame, Werte und Lauf wie zuvor
```
*Eine Aussage: Tool zu Tool ist ein Stapel im Tab, kein neuer Tab und kein Import.*

**Tab-Record `v:2`.** Gespeichert wird `{"v":2,"data":{"frames":[{"toolId","values"}…],"resultPreview"?}}`; `v:1`-Sätze werden als Stapel mit einem Frame gelesen, geschrieben wird nur `v:2` ([STATE-043](../../spec/03-zustand.md), [Kapitel 30](30-zustand.md), Abschnitt 15). Ein Link oder Deeplink trägt nur das **oberste** Tool ([NAV-027](../../spec/04-navigation.md)). „In neuem Tab öffnen“ im Kind kopiert nur das Kind ([NAV-026](../../spec/04-navigation.md)). Dateien wandern als `AssetRef` im Speicher des Tabs, nie in den Record ([Kapitel 26](26-dateien-bilder-teilergebnisse.md)).

**Teilen und QR.** Der Link trägt nur das oberste Tool (NAV-027). Der Teilen-Dialog bietet „QR-Code“ nur an, wenn die UTF-8-Länge des Links höchstens `qrMaxBytes` (1.000, A-42) beträgt ([NAV-032](../../spec/04-navigation.md), `fitsQr`); sonst fehlt die Option ganz. Details und Tests: [Kapitel 08](08-ui-tabs-menue.md), Abschnitt 4.4. Der Teilen-Dialog zeigt nie Dateien ([NAV-038](../../spec/04-navigation.md)).

**Wo der Lauf bleibt.** Der Kind-Frame hat eine **eigene** Sitzung; die des Eltern-Frames läuft weiter und wird beim Zurück wieder angezeigt. Nur das Entfernen des Frames (`pop`) oder das Schließen des Tabs entsorgt die Sitzung ([RUN-017](../../spec/19-lauf.md), [Kapitel 45](45-jobs.md), Abschnitt 7). Die Lauf-Fläche beschreibt [Kapitel 07](07-ui-tool-seite.md), Abschnitt 7.2.

**Abweichungen im Prototyp:** `OpenToolAction.values` statt eines Feldes `assets` ([ADR-0052](../../adr/ADR-0052-dateien-assetref-teilergebnisse.md)); die Tiefe zeigt das Sheet nur als Text; „Neu“ nutzt `ToolsPage(showGroups: false)` ohne Suche; Beispiel `alphabet_values` → `rotation_rot13`.
