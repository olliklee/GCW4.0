# 08 · Tabs, Menü, Einstellungen, Capabilities
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: [U3](../../anforderungen.md), [U2](../../anforderungen.md), [U4](../../anforderungen.md), [U5](../../anforderungen.md), [U6](../../anforderungen.md), [Q1](../../anforderungen.md)
Verbindlich: [`spec/03-zustand.md`](../../spec/03-zustand.md) (STATE-009, STATE-012 bis STATE-016, STATE-022, STATE-032, STATE-033, STATE-035, STATE-036, STATE-037), [`spec/04-navigation.md`](../../spec/04-navigation.md) (NAV-008 bis NAV-011), [`spec/ui/22-rahmen.md`](../../spec/ui/22-rahmen.md) (UIX-APP-013, UIX-APP-014, UIX-APP-021), [`spec/ui/23-bildschirme.md`](../../spec/ui/23-bildschirme.md) (UIX-SCR-002, UIX-SCR-003), [`spec/01-architektur.md`](../../spec/01-architektur.md) (ARC-015, ARC-016, ARC-028), [ADR-0038](../../adr/ADR-0038-tabs-vorschau.md), [ADR-0041](../../adr/ADR-0041-review-r3-korrekturen.md), [ADR-0005](../../adr/ADR-0005-navigation-tabs-links-web.md), [UI-Spezifikation 05 §7 und §8](../../../ui/doc/spec/05-app-rahmen.md), [UI-Kit 1.11](../../../ui/doc/spec/04-ui-kit.md)

**Worum es geht und was du danach kannst.** Dieses Kapitel beantwortet vier Fragen. Wie hält die App mehrere Tools gleichzeitig offen, ohne dass Eingaben verloren gehen, und wie überlebt das einen Neustart? Was steht im Hauptmenü, und was kann man in den Einstellungen umstellen (Sprache, Hell oder Dunkel, Schriftgröße, Standard-Koordinatenformat)? Und wie geht die App damit um, dass nicht jedes Gerät alles kann (Kamera, Teilen, Standort)? Du lernst, welche Klassen im Prototyp dafür zuständig sind, warum der Tab-Zustand außerhalb der Widgets liegt und warum man einen Tab immer über seine ID anspricht. Danach kannst du Szenario 7 („dasselbe Tool in zwei Tabs, Eingaben übernehmen, Neustart, Zustand ist da“) Datei für Datei durchspielen und weißt, wo du eine neue Einstellung oder eine neue Fähigkeit ergänzt.

> **Wie du dieses Kapitel liest.** „Zielbild:“ ist das, was die UI-Spezifikation verlangt. „Im Prototyp:“ ist das, was der Code unter `refactoring/arc/prototype/` heute tut. Bei Tabs und Einstellungen ist der Prototyp deutlich schmaler als das Zielbild: Er hat keine Kartenansicht der Tabs, kein Hauptmenü mit Profilschalter und keine Capability-Klasse. Wo er vom Zielbild oder von der Architektur-Spezifikation abweicht, steht das in einer eigenen Tabelle, damit du nicht den falschen Stand nachbaust.

## 1. Vorschau oder Tab: wann entsteht ein Tab?
Wer mehrere Tools gleichzeitig benutzt (zum Beispiel einen Koordinatenrechner und einen Caesar-Decoder), möchte zwischen ihnen wechseln können, ohne dass die Eingaben verschwinden. Genau dafür gibt es **Tabs**. Ein Tab ist ein offenes Tool mit seinem eigenen Eingabestand, das die App festhält, bis die Nutzerin es schließt.

Wichtig ist, was **kein** Tab ist. Die UI-Spezifikation legt in Entscheidung D16 fest: **Tippen auf ein Tool öffnet es leer und ohne Tab.** Damit die Tab-Liste nicht mit jedem kurz angesehenen Tool wächst, gibt es zwei Zustände:

| Begriff | Bedeutung | Entsteht durch | Verschwindet durch |
|---|---|---|---|
| **Vorschau** (`preview`) | ein Tool, das gerade angesehen wird, ohne Tab | Tippen auf Zeile, Kachel, Karte, Suchtreffer, „Fortsetzen“, Link | Zurück, anderes Ziel, anderes Tool (wird ersetzt, nicht gestapelt) |
| **Tab** | ein bewusst festgehaltenes Tool mit eigenem Stand | „In neuem Tab öffnen“ oder „Tab kopieren“ | Schließen (✕, „Alle schließen“) |

Das ist **Zielbild und Architektur zugleich**: [STATE-013](../../spec/03-zustand.md) („Tabs entstehen nur durch In neuem Tab öffnen oder Tab kopieren; Tippen auf ein Tool öffnet keinen Tab“) und [ADR-0038](../../adr/ADR-0038-tabs-vorschau.md). Der Prototyp legte früher bei jedem Öffnen einen Tab an; das widersprach der UI-Spezifikation und ist deshalb der Anlass für ADR-0038. Das Verlassen eines Tools schließt keinen Tab, und Tabs werden nie automatisch geschlossen ([APP §7.2](../../../ui/doc/spec/05-app-rahmen.md), [ST-79](../../../ui/doc/spec/06-zustand.md)).

!shots[proto](proto-tabs-compact "Ein geöffneter Tab auf dem Handy: Zurück-Pfeil, Stern und Schließen im Kopf"; proto-tabs-expanded "Breite Ansicht: Seitenleiste mit Abschnitt OPEN TOOLS, der aktive Tab ist markiert")

```mermaid
%% caption: Vorschau und Tab sind getrennte Zustände, nur Kopie oder neuer Tab führen zum Tab.
flowchart TB
  Liste["Tippen auf ein Tool"] --> Vorschau["Vorschau ohne Tab"]
  Vorschau -->|"Zurück oder anderes Ziel"| Weg["Vorschau verworfen"]
  Vorschau -->|"Tab kopieren"| Tab["Tab mit eigenem Stand"]
  Neu["In neuem Tab öffnen"] --> Tab
  Tab -->|"Wechseln"| Tab
  Tab -->|"Schließen"| Zu["Tab weg, Stand im Verlauf"]
```

Wie die Aktionen im Zielbild genau wirken, fasst die UI-Spezifikation in einer Tabelle zusammen ([§7.2](../../../ui/doc/spec/05-app-rahmen.md)). Hier mit dem Stand des Prototyps daneben:

| Aktion | Zielbild | Im Prototyp |
|---|---|---|
| Tool antippen | Vorschau ohne Tab, Tab-Zähler bleibt | gleich: `TabsController.open` setzt `preview` |
| „In neuem Tab öffnen“ (leer) | `TabsController.open(toolId)`, neuer leerer Tab, danach Route `?_tab=<tabId>` | nicht vorhanden |
| „Tab kopieren“ | `copy(tabId)`, Kopie **direkt hinter** dem Original, aktuelle Seite bleibt stehen ([STATE-037](../../spec/03-zustand.md)) | gleich: Symbol „In neuen Tab kopieren“ im Tool-Kopf, `duplicate(…, afterId:)` legt die Kopie hinter das Original, die Seite bleibt. Aus der Vorschau entsteht ein neuer Tab am **Ende**, der angezeigt wird |
| Wechseln | `focus(tabId)`, kein neuer Tab | `selectId(id)`, nie über die Listenposition ([STATE-033](../../spec/03-zustand.md)) |
| Schließen | `close(tabId)`, ohne Rückfrage, Stand wandert in den Verlauf | `closeTab(id)` und `closeCurrent` |
| Alle schließen | `closeAll()` mit Hinweis | nicht vorhanden |
| Liste voll (20) | Hinweis, kein Tab entsteht ([STATE-016](../../spec/03-zustand.md), [STATE-037](../../spec/03-zustand.md)) | gleich: `duplicate` liefert `false`, der Rahmen zeigt die Snackbar `tabs_full`; beim Laden zusätzlich `take(20)` |
| App-Start | Tabs wiederhergestellt, aber **kein Tab angezeigt**, Startseite; eine Vorschau wird verworfen ([STATE-036](../../spec/03-zustand.md)) | gleich |

## 2. „In neuen Tab kopieren“ und Eingaben zwischen Tabs übernehmen
Die Anforderung [U3](../../anforderungen.md) verlangt nicht nur mehrere offene Tools, sondern auch, **Eingaben zwischen Tabs zu übernehmen oder zu verschieben**. Dafür unterscheidet die Architektur zwei Wege.

Der erste Weg ist das **Kopieren**. Beim Kopieren eines Tabs entsteht ein neuer Tab mit **demselben Stand**. Danach sind beide Tabs unabhängig: Ändert die Nutzerin den einen, ändert sich der andere nicht ([STATE-014](../../spec/03-zustand.md): Werte werden einmalig kopiert, nicht synchronisiert). Das ist die Antwort auf die Frage „zwei Tabs desselben Tools“: Man kann denselben Text in einem Tab mit der Verschiebung 3 und im anderen mit 5 entschlüsseln und beide vergleichen.

Im Prototyp ist das der Knopf im Tool-Kopf. `ToolPage` ruft `onDuplicate` mit den aktuellen Werten (`_form.values()`), und der Rahmen übergibt sie an den Controller. Aus einem Tab entsteht die Kopie **direkt hinter dem Original** und die angezeigte Seite bleibt stehen; aus der Vorschau entsteht ein neuer Tab am Ende, der angezeigt wird. Ist die Liste voll (20), lehnt der Controller ab und der Rahmen zeigt die Snackbar `tabs_full` ([STATE-037](../../spec/03-zustand.md), [STATE-016](../../spec/03-zustand.md)):

```dart
// packages/gcw_app/lib/tab_host.dart (Ausschnitt aus _duplicate)
final ok = _tabs.duplicate(tab.entry, values, afterId: preview ? null : tab.id);
if (!ok) { /* SnackBar mit tr(locale, 'tabs_full') */ }
```

```dart
// packages/gcw_app/lib/src/tabs_controller.dart (gekürzt)
bool duplicate(ToolEntry entry, Map<String, Object?> values, {String? afterId}) {
  if (isFull) return false; // nie einen vorhandenen Tab verdrängen
  final copy = TabSnapshot(services.newId(), entry, Map.of(values));
  final original = afterId == null ? -1 : tabs.indexWhere((t) => t.id == afterId);
  if (original >= 0) {
    tabs.insert(original + 1, copy);
    if (index > original + 1) index++; // angezeigter Tab rückt nach
  } else {
    tabs.add(copy);
    index = tabs.length;
  }
  _persistTabs();
  notifyListeners();
  return true;
}
```

`Map.of(values)` erzeugt eine **Kopie** der Map. Ohne sie würden Original und Kopie dasselbe Objekt teilen, und eine Änderung im einen Tab würde im anderen erscheinen. Das ist ein klassischer Einsteigerfehler; der Test `tabs_controller_test.dart` („Kopie legt einen Tab an und hält die Werte“) sichert, dass die Kopie ein eigener Datensatz ist; der App-Test „Tab kopieren: Kopie hinter dem Original, Seite bleibt“ sichert die Position.

Der zweite Weg ist das **Übernehmen von Werten aus einem anderen Tab**. Hier gilt eine Schutzregel: Es werden nur Felder mit **gleicher ID und kompatiblem Typ** kopiert, und danach besteht keine Verbindung ([NAV-009](../../spec/04-navigation.md)). Beim Übergeben von Werten an ein **anderes Tool** (zum Beispiel vom Koordinatenrechner in die Karte) benutzt die Architektur einen typisierten `ToolHandoff(toolId, fields)` statt eines losen „Extra“-Beutels ([UIX-APP-021](../../spec/ui/22-rahmen.md), [DELTA-026](../../spec/13-ui-delta.md)). Das ist ein Zielbild-Baustein: **Im Prototyp** gibt es weder die Übernahme-Funktion noch `ToolHandoff`; die Werte kommen nur über `initialValues` in `ToolPage`, und das ist derselbe Mechanismus, den Verlauf und Links benutzen.

> **Szenario 7 in einem Satz.** Dasselbe Tool in zwei Tabs, Eingaben von Tab A nach Tab B, App-Neustart, Zustand ist da: Dazu brauchst du keine Zeile in einem Tool-Ordner. `tabs_controller.dart` hält die Tabs, `tool_form.dart` liefert den Stand als `snapshot()`, und `tab_host.dart` zeigt die Seiten. Details in [Abschnitt 6](#6-persistenz-ueber-den-neustart).

## 3. Wo liegt der Tab-Zustand? Der `TabsController`
Die Antwort auf „wo gehört der Zustand hin“ ist eine der wichtigsten Entscheidungen dieses Kapitels. Der Zustand der Tabs (offene Tabs, Vorschau, aktiver Tab, Speichern und Laden) liegt in einem **eigenen Objekt außerhalb des Widget-Baums**, dem `TabsController` ([STATE-032](../../spec/03-zustand.md), [ADR-0038](../../adr/ADR-0038-tabs-vorschau.md)). Der Rahmen `TabHost` ist **reine Darstellung**: Er liest den Controller und zeichnet.

Warum? Ein Widget kann jederzeit abgebaut und neu gebaut werden (Drehen des Geräts, Fensterwechsel). Läge die Tab-Liste in einem `State`, müsste man jeden Fall von Hand absichern. Als eigenes Objekt ist der Controller **ohne Oberfläche testbar**: Der Test `tabs_controller_test.dart` legt ihn ohne `pumpWidget` an, ruft `open`, `duplicate`, `closeTab` auf und prüft das Ergebnis. Ein `ChangeNotifier` ist dafür das passende Bordmittel von Flutter: ein Objekt, das mit `notifyListeners()` meldet, dass es sich geändert hat, und in das Widgets mit `addListener` hineinhören.

```mermaid
%% caption: Der TabHost liest den TabsController, der Controller schreibt in den KeyValueStore.
classDiagram
  class TabHost {
    +build() Widget
  }
  class TabsController {
    +List tabs
    +TabSnapshot preview
    +int index
    +int count
    +open(entry)
    +duplicate(entry, values, afterId)
    +closeTab(id)
    +snapshotTab(id, values)
    +load()
  }
  class TabSnapshot {
    +String id
    +ToolEntry entry
    +Map values
  }
  class KeyValueStore {
    <<interface>>
    +readString(key)
    +writeString(key, value)
  }
  TabHost --> TabsController : hört zu
  TabsController --> TabSnapshot : verwaltet
  TabsController --> KeyValueStore : speichert über services
```

Die Zustandsfelder des Prototyps sind klein. `index` ist die **Position der angezeigten Seite**: 0 bedeutet „Ziel oder Vorschau“, `i + 1` bedeutet „der i-te Tab“:

```dart
// packages/gcw_app/lib/src/tabs_controller.dart
final class TabSnapshot {
  final String id;
  final ToolEntry entry;
  final Map<String, Object?> values;
  TabSnapshot(this.id, this.entry, this.values);
}

class TabsController extends ChangeNotifier {
  TabsController(this.services);
  final AppServices services;
  final List<TabSnapshot> tabs = [];
  TabSnapshot? preview;
  int index = 0;
  // …
  int get count => tabs.length;                    // eine Quelle (APP-5)
  bool get showsTool => preview != null || index > 0;
```

`count` ist die **eine Quelle** der Tab-Zahl ([APP-5](../../../ui/doc/spec/05-app-rahmen.md)). Navigationsleiste, Seitenleiste und Tabs-Sheet lesen dieselbe Zahl und können sich nicht widersprechen.

**Wie zeichnet der Rahmen die Tabs?** Mit einem `IndexedStack`. Das ist ein Flutter-Widget, das **genau ein Kind sichtbar** macht, aber **alle Kinder am Leben hält**. Genau deshalb behält jeder offene Tab seine Eingaben, wenn man zu einem anderen wechselt: Die Seite des anderen Tabs wird nicht zerstört, sondern nur nicht gezeichnet.

```dart
// packages/gcw_app/lib/tab_host.dart (Ausschnitt aus build)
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

Das erste Kind (Position 0) ist die Vorschau, falls es eine gibt, sonst die Seite des gewählten Ziels. Jedes weitere Kind ist ein Tab. `_toolPage` bekommt je Seite einen **Schlüssel** (`ValueKey('tab-<id>')`). Der Schlüssel sagt Flutter, welches Kind zu welchem Tab gehört; ohne ihn würde Flutter nach Position zuordnen, und nach dem Schließen eines Tabs bekäme der Nachbar den falschen Zustand ([Abschnitt 7](#7-ein-tab-hat-eine-id-state-033)).

Der Kontrast zum Bestand ist deutlich: Statt Navigations-Hacks, die ein „Tab“ über Routen nachbauen ([U3](../../anforderungen.md): „ohne NavigationRoute-Hacks“), ist ein Tab hier eine gewöhnliche Seite in einem Stapel, deren Zustand in einem Objekt liegt, das man ohne Oberfläche testen kann.

**Prototyp und Zielbild bei der Navigation.** Im Zielbild adressiert der Router jeden Tab über die URL (`/tool/<id>?_tab=<tabId>`, [NAV-008](../../spec/04-navigation.md)); eine unbekannte Tab-ID wird ignoriert. Der Prototyp benutzt keinen Router, sondern den `IndexedStack`. Die frühere Regel „Tab-Wechsel bricht laufende Jobs ab, Eingaben bleiben“ ([NAV-011](../../spec/04-navigation.md), [UIX-APP-014](../../spec/ui/22-rahmen.md)) ist **zurückgenommen** (R6, [RUN-016](../../spec/19-lauf.md)): Ein Tab-Wechsel bricht **nichts** ab; erst das **Schließen** des Tabs bricht den Lauf ab ([RUN-017](../../spec/19-lauf.md)). Das passt zum `IndexedStack`, der die Seiten am Leben hält. Das Zielbild ([ST-117](../../../ui/doc/spec/06-zustand.md)) sieht vor, dass ein Wechsel den Host entlädt; wie beides zusammenpasst, ist beim Bau des Routers zu entscheiden (siehe [Kapitel 45](45-jobs.md) für das Abonnement des Jobs).

## 4. Die Tabs-Seite
> **Änderung (Review R6, Schritt 5b):** Im Prototyp gibt es keine Tabs-**Seite** mehr, sondern ein **Bottom-Sheet**. Der Rest dieses Abschnitts beschreibt zuerst das Sheet (Stand Prototyp), dann das ältere Zielbild „Kartenraster“ und den Stand vor R6 (`TabsPage`) zum Vergleich. Verbindlich: [NAV-020](../../spec/04-navigation.md) bis [NAV-022](../../spec/04-navigation.md), [NAV-030](../../spec/04-navigation.md), [NAV-031](../../spec/04-navigation.md), [ADR-0049](../../adr/ADR-0049-tabs-bottom-sheet-vorschau-neustart.md).

### 4.1 Das Tabs-Sheet (Prototyp)

Tippst du in der unteren Leiste auf „Tabs“, öffnet sich ein **modales Bottom-Sheet** über der aktuellen Ansicht ([`tabs_sheet.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/tabs_sheet.dart), Testschlüssel `tabs.sheet`). Die Auswahl der Leiste ändert sich dabei **nicht**: Du bleibst auf deinem Ziel, das Sheet liegt nur darüber. Auf breiten Fenstern öffnet der Eintrag in der Seitenleiste dasselbe Sheet.

| Teil | Verhalten | Schlüssel |
|---|---|---|
| **Feste Kopfzeile** | „Neu“ und „Alle schließen“; sie scrollt **nicht** mit, auch wenn die Liste lang ist (NAV-021) | `tabs.new`, `tabs.close_all` |
| **Liste** | ein Eintrag je Tab; hier scrollt es | `tabs.<tabId>` |
| **Aktueller Tab** | hervorgehoben durch `selected` (Auswahlzustand, nicht nur Farbe, damit es auch ohne Farbsehen lesbar ist) | `tabs.<tabId>` |
| **Textvorschau** | Titel, erster Text-Feldwert und `display` des letzten Ergebnisses, reiner Text **aus dem Snapshot** ([NAV-031](../../spec/04-navigation.md)); sie startet **nie einen Lauf**, nicht einmal eine Sitzung (Test „previewOf startet nie einen Lauf“); nach dem Neustart steht sie über `resultPreview` im Tab-Record sofort wieder da ([STATE-044](../../spec/03-zustand.md)) | – |
| **Tiefe** | hat der Tab einen Tool→Tool-Stapel (Abschnitt 4.2), zeigt die Zeile die Anzahl der Ebenen und das oberste Tool ([NAV-030](../../spec/04-navigation.md)) | `tabs.depth.<tabId>` |
| **Schließen** | ✕ je Zeile (Tooltip aus dem Schlüssel `close`); beendet den Tab und bricht seinen Lauf ab ([RUN-017](../../spec/19-lauf.md)) | – |
| **Leer** | ohne Tabs ein Hinweistext | `tabs.empty` |

„**Neu**“ öffnet die vollständige Werkzeugliste im **Auswahlmodus** (ohne Gruppen und ohne Suche); die Wahl legt direkt einen **Tab** an, Abbrechen ändert nichts ([NAV-022](../../spec/04-navigation.md)). „**Alle schließen**“ leert die Liste und den gespeicherten Stand ([Kapitel 30](30-zustand.md)). Es gibt **keine Obergrenze** für Tabs (Q-25, [ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)); darum berechnet das Sheet Vorschauen nur für **sichtbare** Zeilen.

Tests: `tabs_sheet_test.dart` (u. a. „Kopfzeile bleibt sichtbar, auch wenn die Liste scrollt“, „aktueller Tab ist hervorgehoben“, „Vorschau: Titel, erster Text, Ergebnis; Neustart behält sie“, „previewOf startet nie einen Lauf“, „Neu“ und „Alle schließen“).
!shot[proto](tabs-sheet-handy "Tabs-Sheet über der Startseite: feste Kopfzeile, Vorschau aus dem gespeicherten Stand, ✕ je Tab")

!wide[proto](tabs-sheet-tiefe "Sheet über dem Tool (900 dp): aktueller Tab hervorgehoben, Tiefe Ebene 2 nach Tool→Tool")

### 4.2 Von Tool zu Tool: der Stapel je Tab

Öffnest du aus einem Ergebnis heraus ein anderes Tool (Aktionsknopf „In … öffnen“ unter dem Ergebnis, [Kapitel 07](07-ui-tool-seite.md), Abschnitt 7.2), entsteht **kein neuer Tab**. Das Ziel wird eine zusätzliche **Ebene im Stapel desselben Tabs** (`OpenToolAction` → `TabsController.push`). „Zurück“ (Pfeil im Kopf oder Systemzurück) entfernt die oberste Ebene und zeigt das Eltern-Tool so wieder, wie du es verlassen hast, **samt laufendem Lauf**. „In neuem Tab öffnen“ in der Kind-Ebene kopiert nur das Kind in einen eigenen Tab. Einen Link trägt nur das oberste Tool. Das ganze Konzept mit Diagramm: [Kapitel 35, Abschnitt 11](35-navigation.md#11-tool-zu-tool-stapel-je-tab-und-tab-record-v2-review-r6). Dateien als Eingabe wandern dabei als `AssetRef` im Speicher des Tabs ([Kapitel 26](26-dateien-bilder-teilergebnisse.md)).

### 4.3 Das Menü als fünftes Ziel (Experiment, A-38)

Die untere Leiste hat im Prototyp **fünf** Ziele: Start, Tools, Favoriten, Tabs, **Menü** (`menuInNavigationBar`, Standard `true`, [`tab_host.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/tab_host.dart); Material 3 erlaubt drei bis fünf). „Menü“ ist **kein** Ziel mit eigener Seite: Es ändert die Auswahl nicht, es öffnet nur das Menü-Sheet ([Abschnitt 8](#8-das-menue-app-14)). Es ist ein **Experiment** ([NAV-033](../../spec/04-navigation.md), Annahme A-38): Passt die Leiste bei 360 dp und Textskala 3,0 nicht mehr (UI-016), fällt der Prototyp auf „Menü oben, vier Ziele unten“ zurück (`menuInNavigationBar = false`). Beides ist getestet: `tab_host_menu_test.dart` („Standard laut ADR-0049: Menü unten“, „Rückfall: Menü oben, vier Ziele unten“, „360 dp, Textskala 3.0, en/de: fünf Ziele ohne Überlauf“).
!shot[proto](leiste-fuenf-ziele-handy "Untere Leiste mit fünf Zielen: Start, Tools, Favorites, Tabs (Zähler), Menu")

### 4.4 Teilen-Dialog mit QR-Code

Der Teilen-Dialog der Tool-Seite ([`share_dialog.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/share_dialog.dart)) bietet immer „Link kopieren“ an. Die Option „QR-Code“ erscheint **nur**, wenn der Link nicht länger als `qrMaxBytes` ist (UTF-8-Bytes, Startwert **1.000**, Annahme A-42; die harte Grenze eines QR-Codes V40-L im Byte-Modus liegt bei 2.953). Ist der Link länger, fehlt die Option **ganz** (`fitsQr(link)` ist `false`), es gibt keinen halbfunktionierenden Knopf ([NAV-032](../../spec/04-navigation.md)). Der Link trägt nur das oberste Tool und **nie** Dateien ([NAV-027](../../spec/04-navigation.md), [NAV-038](../../spec/04-navigation.md)). Ausführlich: [Kapitel 07, Abschnitt 10](07-ui-tool-seite.md), Aufbau des Links: [Kapitel 35](35-navigation.md). Tests: `share_dialog_test.dart` („kurzer Link“, „langer Link: QR-Option fehlt“, „Grenze: genau qrMaxBytes passt, ein Byte mehr nicht“).
!shot[proto](teilen-dialog-qr "Kurzer Link: Teilen-Dialog mit Copy link, Copy result und QR code")

### 4.5 Älteres Zielbild: Kartenraster (aus der UI-Spezifikation)

Das Ziel „Tabs“ zeigt, was gerade offen ist. **Zielbild laut UI-Spezifikation (noch nicht umgesetzt, vom Sheet abgelöst):** Der Kopf trägt den Titel „<n> offene Tools“ und rechts, wenn n größer als 0 ist, den Knopf „Alle schließen“ ([APP-148](../../../ui/doc/spec/05-app-rahmen.md)). Darunter stehen die Tabs als **Kartenraster** (zwei Spalten auf dem Handy, im Web so viele Spalten, wie bei mindestens 240 dp passen). Jede Karte zeigt den Toolnamen, die Eingabe als Vorschau, die Ergebnisvorschau in fester Zeichenbreite und den Knopf „Kopie“ ([APP-150](../../../ui/doc/spec/05-app-rahmen.md)). Der Tab, dessen Tool gerade geöffnet ist, trägt einen Akzentrahmen ([APP-151](../../../ui/doc/spec/05-app-rahmen.md)). Am Ende steht die Karte „Neuer Tab“ und bei 0 Tabs eine Leerkarte mit dem Knopf „Zu den Tools“ ([APP-152, APP-153](../../../ui/doc/spec/05-app-rahmen.md)).

!shots[ui](tabs-handy "Tabs-Seite: Kartenraster mit Eingabe und Ergebnisvorschau, aktueller Tab mit Akzentrahmen, Neuer Tab am Ende"; tabs-leer-handy "Ohne Tabs: Leerkarte und Knopf Zu den Tools")

### 4.6 Stand vor R6: die einfache Liste

**Im Prototyp bis R5** war die Seite eine einfache Liste ohne Vorschau, aber mit den beiden Kernfunktionen: wechseln (Zeile antippen) und schließen (✕). Die Seite entscheidet nichts selbst, sie meldet nur „wechsle“ oder „schließe“ an den Controller zurück:

```dart
// Stand vor R6 (Bestandsaufnahme; die TabsPage ist durch das Bottom-Sheet `tabs_sheet.dart` ersetzt): TabsPage.build, Ausschnitt
itemBuilder: (_, i) {
  final tab = tabs.tabs[i];
  return Card(
    margin: EdgeInsets.zero,
    child: ListTile(
      key: ValueKey('tabs.${tab.id}'),
      leading: CircleAvatar(
        child: Icon(ToolTile.iconFor(tab.entry.definition.category)),
      ),
      title: Text(tr(locale, tab.entry.definition.titleKey)),
      onTap: () => tabs.selectId(tab.id),
      trailing: IconButton(
        tooltip: tr(locale, 'close'),
        icon: const Icon(Icons.close),
        onPressed: () => tabs.closeTab(tab.id),
      ),
    ),
  );
},
```

!shot[proto](proto-tabs-sheet "Tabs-Sheet mit zwei Tabs von ROT-13 und je einem Schließen-Knopf")

!shot[proto](proto-tab-copy "Nach „Tab kopieren“ (Kopfzeile des Tools): das Tabs-Sheet zeigt zwei Tabs von ROT-13 mit denselben Eingaben")

Die Spalte „Offene Tools“ in der Seitenleiste und auf der Startseite liest **dieselbe Liste** wie diese Seite ([APP-155](../../../ui/doc/spec/05-app-rahmen.md)): Nach jeder Aktion zeigen alle drei denselben Stand. Das ist wieder das Prinzip „eine Quelle“. Wer die Karten umbauen will, ändert `destination_pages.dart`; der Controller bleibt unberührt. Die festen Schlüssel für Tests (`tab_card:<tabId>`, `tab_close:<tabId>`, `tabs_close_all`, `tabs_count`) legt [APP-177](../../../ui/doc/spec/05-app-rahmen.md) fest; der Prototyp benutzt ähnliche, aber noch nicht gleiche Schlüssel (`tabs.<id>`, `nav.tabs.counter`).

## 5. Der Tab-Lebenszyklus
Ein Tab durchläuft einen kleinen, klar begrenzten Lebenslauf. Das Zustandsdiagramm zeigt ihn in der Sprache der Architektur-Spezifikation (die Zustandsnamen sind erklärend, keine Klassen):

```mermaid
%% caption: Lebenszyklus eines Tabs von der Vorschau bis zum Schließen.
stateDiagram-v2
  [*] --> Vorschau : Tool antippen
  Vorschau --> [*] : Zurück oder anderes Ziel
  Vorschau --> Offen : Tab kopieren
  [*] --> Offen : In neuem Tab öffnen
  Offen --> Angezeigt : Wechseln
  Angezeigt --> Offen : anderes Ziel oder anderer Tab
  Angezeigt --> Angezeigt : Eingabe, Stand wird entprellt gesichert
  Offen --> Geschlossen : Schließen
  Angezeigt --> Geschlossen : Schließen
  Geschlossen --> [*] : Stand im Verlauf
  Offen --> Wiederhergestellt : App-Neustart
  Wiederhergestellt --> Offen : Tab aus dem Speicher geladen
```

Die Zustände im Einzelnen:

- **Vorschau.** Das Tool ist offen, aber nicht festgehalten. Es hat noch keinen Tab. Zurück oder ein anderes Ziel verwirft die Vorschau, und ein anderes Tool ersetzt sie. In der Vorschau entsteht beim Verlassen ein Verlaufseintrag, wenn etwas eingegeben wurde ([Kapitel 07](07-ui-tool-seite.md), Abschnitt Verlauf).
- **Offen.** Der Tab ist in der Liste, aber gerade nicht zu sehen. Seine Seite lebt im `IndexedStack` weiter, der Eingabestand bleibt.
- **Angezeigt.** Der Tab ist das, was die Nutzerin sieht. Eingaben werden **entprellt** gesichert (nach 400 ms Ruhe), nicht bei jedem Tastendruck.
- **Geschlossen.** Der Tab ist weg. Ein nicht leerer Stand landet im Verlauf (`tabClosed`, [ST-64](../../../ui/doc/spec/06-zustand.md)), ohne Rückfrage ([APP §7.2](../../../ui/doc/spec/05-app-rahmen.md)). Solange ein Tab lebt, schreibt weder ein Wechsel noch das Verlassen der Seite noch ein Neustart einen Verlaufseintrag ([ST-118](../../../ui/doc/spec/06-zustand.md)).
- **Wiederhergestellt.** Nach einem Neustart liest `load()` die gespeicherten Tabs wieder ein.

Ein **Tab-Wechsel** ist dabei ein eigener, kleiner Ablauf. Die Seite des neuen Tabs wird gezeigt, die des alten bleibt am Leben (Prototyp). Im Zielbild beendet der Wechsel einen laufenden Job und behält die Eingaben:

```mermaid
%% caption: Tab-Wechsel im Prototyp: Index ändern, speichern, neu zeichnen.
sequenceDiagram
  participant N as Nutzerin
  participant L as Seitenleiste oder Tabs-Sheet
  participant C as TabsController
  participant K as KeyValueStore
  participant H as TabHost
  N->>L: Tippt auf einen Tab
  L->>C: select Position
  C->>K: Reihenfolge und aktiven Tab schreiben
  C-->>H: notifyListeners
  H->>H: IndexedStack zeigt andere Seite
  H-->>N: Tab angezeigt, Eingaben unverändert
```

## 6. Persistenz über den Neustart
„Die App merkt sich meine Tabs“ klingt einfach, ist aber eine Frage, wo und wie die Daten liegen ([U4](../../anforderungen.md): „bessere Bordmittel?“). Die Architektur beantwortet sie mit **einzelnen, versionierten Datensätzen** statt einer großen Datei: Jeder Datensatz hat die Form `{"v": 1, "data": …}` und liegt unter einem eigenen Schlüssel `v1/<bereich>/<id>` ([STATE-006, STATE-007, STATE-008](../../spec/03-zustand.md)). Ein Sammel-JSON aller Tool-Zustände ist ausdrücklich unzulässig, damit die Datenhaltung mit der Zahl der Tabs und Tools wachsen kann ([U2](../../anforderungen.md)).

Für Tabs legt [ADR-0038](../../adr/ADR-0038-tabs-vorschau.md) die Schlüssel fest, die der Prototyp so umsetzt:

| Schlüssel | Inhalt |
|---|---|
| `v1/tabs/index` | Liste der Tab-IDs in Reihenfolge |
| `v1/tabs/<id>` | ein Tab: `{"v": 1, "data": {"toolId": …, "values": {…}}}` |
| `v1/tabs/active` | ID des angezeigten Tabs (leer, wenn keiner) |
| `v1/tabs/preview` | die Vorschau, falls es eine gibt |

Die Werte (`values`) sind der `snapshot()` aus `ToolForm`, also die vollständige Werte-Map ([STATE-003](../../spec/03-zustand.md)). Es gibt keine Obergrenze für Zahl oder Größe der Tabs, und Tabs werden nie automatisch aufgeräumt; scheitert das Schreiben technisch, kommt ein typisierter Fehler.

> **Änderung (Review R6):** Die frühere Tab-Obergrenze (20 Tabs, 16 KiB je Tab) und der Hinweis auf vertrauliche Felder entfallen, weil alle Eingaben öffentlich sind und keine Größenlimits gelten; aufgeräumt werden nur Verlauf und Zwischenablage, nach Einstellung ([ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)).

**Wann wird geschrieben?** Zwei Auslöser decken alles ab. Erstens meldet `ToolPage` jede Änderung **entprellt** (400 ms nach der letzten Eingabe) über `onSnapshot` an `snapshotTab`. Zweitens meldet sie beim Verlassen und beim Pausieren der App noch einmal, damit das System die App beenden darf, ohne dass Eingaben fehlen ([STATE-022](../../spec/03-zustand.md), `didChangeAppLifecycleState`). Das Schreiben selbst steckt in kleinen privaten Methoden:

```dart
// packages/gcw_app/lib/src/tabs_controller.dart
/// Schreibt immer `v:2` (nur IDs und Werte, keine Bytes; STATE-043).
static String _encode(TabSnapshot tab) => jsonEncode({
  'v': 2,
  'data': {
    'frames': [
      for (final frame in tab.frames)
        {'toolId': frame.entry.id, 'values': frame.values},
    ],
    'resultPreview': ?tab.resultPreview,
  },
});

void _persistTab(TabSnapshot tab) {
  services.storage.writeString('v1/tabs/${tab.id}', _encode(tab));
}
```

Ein Tab ist ein **Stapel von Frames** (Tool öffnet Tool, ADR-0052); jeder Frame trägt Tool-ID und Werte. `'resultPreview': ?tab.resultPreview` ist ein null-bewusstes Map-Element (Dart 3.8): Der Eintrag fehlt, wenn der Wert `null` ist.

**Wie wird gelesen?** `load()` geht die gespeicherte Liste durch, liest je Tab den Datensatz und lädt das zugehörige Tool. Ein beschädigter Datensatz (`_readRecord` liefert `null`) und ein Tool, das es nicht mehr gibt (`UnknownToolException`), werden **übersprungen**, nicht zum Absturz. Ein Eintrag in einer alten Version darf die App nicht blockieren ([STATE-011](../../spec/03-zustand.md), [ST-114, ST-115](../../../ui/doc/spec/06-zustand.md)):

```dart
// packages/gcw_app/lib/src/tabs_controller.dart (Ausschnitt aus load)
final ids = await storage.readStringList('v1/tabs/index') ?? const [];
final loaded = <TabSnapshot>[];
for (final id in ids) {
  final record = _readRecord(await services.storage.readString('v1/tabs/$id'));
  if (record == null) continue;
  try {
    final frames = <TabFrame>[];
    for (final (toolId, values) in record.frames) {
      frames.add(TabFrame('f${frames.length}', await services.loadTool(toolId), values));
    }
    loaded.add(TabSnapshot.frames(id, frames,
        resultPreview: record.resultPreview, assets: _newStore(id)));
  } on UnknownToolException {
    continue;
  }
}
```

`_readRecord` liefert einen Dart-**Record** mit den Feldern `frames` und `resultPreview`; `frames` ist eine Liste von Paaren `(String, Map)` aus Tool-ID und Werten. Ein Record ist ein kleiner, unbenannter Verbund; hier ersetzt er eine eigene Hilfsklasse. `_readRecord` liest `v:2` und auch alte `v:1`-Datensätze (ein Frame). `for (final (toolId, values) in …)` zerlegt jedes Paar direkt. Erklärung in der [Dart-Referenz](96-dart-flutter-referenz.md).

```mermaid
%% caption: Szenario 7: Tab kopieren, Neustart, Tab ist wieder da.
sequenceDiagram
  participant N as Nutzerin
  participant P as ToolPage
  participant C as TabsController
  participant K as KeyValueStore
  participant H as TabHost
  N->>P: Tippt Text ein
  P->>C: snapshotPreview nach 400 ms
  N->>P: Tab kopieren
  P->>C: duplicate mit values
  C->>K: v1/tabs/index, v1/tabs/id, v1/tabs/active
  Note over N,K: App wird beendet und neu gestartet
  H->>C: load
  C->>K: Index, Tabs, aktiven Tab lesen
  C-->>H: notifyListeners
  H-->>N: Tab mit Text ist da
```

Der Test `app_test.dart` („Tab überlebt einen Neustart“) spielt genau das durch: Er öffnet ROT-13, tippt „Hello“, kopiert den Tab, wartet die 500 ms der Entprellung und baut die App neu auf. Er erwartet die Startseite mit dem Tabs-Zähler 1, öffnet dann den Tab über die Tabs-Seite und erwartet, dass „Hello“ wieder zu sehen ist.

**Wiederherstellung.** Beim App-Start wird die Tab-Liste geladen, die App öffnet aber die **Startseite**, und **kein Tab ist angezeigt** ([STATE-036](../../spec/03-zustand.md), [APP §7.2 „Start der App“](../../../ui/doc/spec/05-app-rahmen.md), [ST-113](../../../ui/doc/spec/06-zustand.md)). Eine Vorschau (Tool ohne Tab) überlebt den Neustart nicht. Im Code setzt `TabsController.load()` den Index auf 0, wenn keine Vorschau da ist; die Tests „Neustart: Tabs da, keiner angezeigt“ und „Neustart verwirft die Vorschau“ in `tabs_controller_test.dart` sichern das. Das Zielbild ergänzt außerdem die Einstellungen „Tabs wiederherstellen“ und „Beim Start“ ([APP-167](../../../ui/doc/spec/05-app-rahmen.md), [STATE-036](../../spec/03-zustand.md)) und den Zustand „zu groß“ auf der Karte ([ST-107, ST-112](../../../ui/doc/spec/06-zustand.md)).

Zur Schlüsselform gilt außerdem: Die UI-Spezifikation nennt `session.tabs` als **einen** Datensatz; die Architektur ersetzt das durch einzelne Datensätze ([DELTA-001](../../spec/13-ui-delta.md), [STATE-007](../../spec/03-zustand.md)). Der Prototyp folgt der Architektur.

## 7. Ein Tab hat eine ID (STATE-033)
Jeder Tab trägt eine **eindeutige, stabile ID** (im Prototyp `services.newId()`). Alles, was einen Tab betrifft, adressiert ihn über diese ID und nie über seine **Position** in der Liste ([STATE-033](../../spec/03-zustand.md), [ADR-0041](../../adr/ADR-0041-review-r3-korrekturen.md)). Der Grund ist ein Fehler, der in der ersten Fassung des Prototyps wirklich auftrat: Eine Seite meldet ihren Stand verzögert zurück („Snapshot“, nach 400 ms). Schließt die Nutzerin in der Zwischenzeit einen Tab davor, rücken die folgenden Tabs in der Liste nach vorn. Ein Rückruf, der die **alte Position** kennt, schriebe jetzt die Werte in den **Nachbarn**.

```mermaid
%% caption: Warum Rückrufe mit Listenposition falsch sind und die ID richtig ist.
flowchart TB
  A["Tabs: A an Position 1, B an Position 2"] --> S["Seite B meldet später ihren Stand"]
  A --> X["Nutzerin schließt Tab A"]
  X --> R["B rückt auf Position 1"]
  S --> Pos{"Rückruf mit Position oder ID"}
  R --> Pos
  Pos -->|"Position 2"| Bad["falsch: Stand geht verloren oder an den Nachbarn"]
  Pos -->|"ID von B"| Good["richtig: genau Tab B wird aktualisiert"]
```

Der Controller löst das, indem `snapshotTab` den Tab **über die ID** sucht und bei unbekannter ID **nichts** tut:

```dart
// packages/gcw_app/lib/src/tabs_controller.dart
void snapshotTab(String id, Map<String, Object?> values) {
  final tab = tabs.where((candidate) => candidate.id == id).firstOrNull;
  if (tab == null) return;
  tab.values
    ..clear()
    ..addAll(values);
  _persistTab(tab);
}
```

Im Rahmen bindet jede Seite ihre **eigene** ID in den Rückruf ein. Der Lambda-Ausdruck `(values) => _tabs.snapshotTab(tab.id, values)` merkt sich `tab.id` (eine String-Kopie), nicht den Listenindex:

```dart
// packages/gcw_app/lib/tab_host.dart (Ausschnitt aus _toolPage)
onSnapshot: preview
    ? _tabs.snapshotPreview
    : (values) => _tabs.snapshotTab(tab.id, values),
```

Auch `closeTab(id)` arbeitet über die ID und rückt `index` richtig nach: Wird der **angezeigte** Tab geschlossen, wechselt die Anzeige zurück auf 0; liegt der geschlossene Tab **davor**, verringert sich `index` um eins, damit derselbe Tab angezeigt bleibt. Der Test `tabs_controller_test.dart` („closeTab: angezeigter Tab bleibt angezeigt, Index rückt nach“) und der Widget-Test `tabs_close_regression_test.dart` („Tab schließen lässt den Nachbartab unverändert“) halten das fest.

Falsch und richtig im Vergleich:

```dart
// Nicht konform: Rückruf mit Listenposition (verletzt STATE-033)
onSnapshot: (values) => _tabs.snapshotAt(i, values),
// Konform: Rückruf mit stabiler Tab-ID
onSnapshot: (values) => _tabs.snapshotTab(tab.id, values),
```

**Prototyp und Spezifikation bei IDs.** STATE-033 verlangt die Adressierung über die ID für „Snapshot, Schließen, Auswahl“. Der Prototyp tut das für Snapshot, Schließen und Auswahl: Seitenleiste, Tabs-Seite und Spalte „Offene Tools“ rufen `tabs.selectId(id)`. Die Listenposition (`select(int)`) bleibt nur intern und für Tests. Die Zielfassung der UI-Spezifikation nennt dies `focus(tabId)` ([ST-98](../../../ui/doc/spec/06-zustand.md)).

**So setzt du es um.** Als Tool-Autor musst du hier nichts tun. Wer an der Tab-Logik arbeitet, hält sich an drei Regeln: Rückrufe nehmen eine `tabId`, nie einen Index; ein Rückruf mit unbekannter ID ist wirkungslos; und neue Zustände gehören in den Controller, nicht in den `TabHost`. Jeder neue Fall bekommt einen Test in `tabs_controller_test.dart`.

## 8. Das Menü (APP-14)
Das Menü erreicht man auf dem Handy über das Symbol im Kopf (Start, Suche) und in der Seitenleiste über den Eintrag „Menü“, der **am unteren Rand verankert** ist ([APP-14](../../../ui/doc/spec/05-app-rahmen.md), [APP-156](../../../ui/doc/spec/05-app-rahmen.md)). Er öffnet das Hauptmenü-Sheet mit dem Titel „GC Wizard“.

!shots[ui](menue-neu-handy "Hauptmenü im Profil Neu hier: Zeile Experten-Modus, Einstellungen, Sichern und Laden"; menue-erfahren-handy "Hauptmenü im Profil Erfahren: Zeile Startseite anpassen")

**Zielbild.** Die erste Zeile hängt vom Profil ab: Im Profil „Neu hier“ steht dort ein Schalter „Experten-Modus“ („Kompakte Ansicht ohne Hilfetexte“); einschalten wechselt zum Profil „Erfahren“ ([APP-157](../../../ui/doc/spec/05-app-rahmen.md)). Im Profil „Erfahren“ steht dort „Startseite anpassen“ ([APP-158](../../../ui/doc/spec/05-app-rahmen.md)), und einen Weg zurück gibt es nur über die Einstellungen. Die erste Gruppe enthält außerdem „Einstellungen“ und „Sichern und Laden“; die zweite „Handbuch“, „Changelog“, „Über GC Wizard“ und „Mithelfen“ ([APP-159, APP-160](../../../ui/doc/spec/05-app-rahmen.md)). Jeder Eintrag außer dem Schalter schließt das Sheet und öffnet sein Ziel ([APP-161](../../../ui/doc/spec/05-app-rahmen.md)).

```mermaid
%% caption: Aufbau des Hauptmenüs im Zielbild.
flowchart TB
  Menue["Hauptmenü, Titel GC Wizard"] --> G1["Gruppe 1"]
  Menue --> G2["Gruppe 2"]
  G1 --> P["Erste Zeile nach Profil: Experten-Modus oder Startseite anpassen"]
  G1 --> E["Einstellungen"]
  G1 --> S["Sichern und Laden"]
  G2 --> H["Handbuch"]
  G2 --> C["Changelog"]
  G2 --> U["Über GC Wizard"]
  G2 --> M["Mithelfen"]
```

**Im Prototyp** ist das Menü ein einfaches Bottom Sheet mit vier Zeilen: Einstellungen, Verlauf, Sprache und Design. Die beiden letzten wechseln direkt (Sprache zwischen `en` und `de`, Design im Kreis Hell, Dunkel, System). Auf den breiten Klassen ist „Menü“ der unterste Eintrag der Seitenleiste (`ValueKey('nav.menu')`), auf `compact` das Symbol „mehr“ in der `AppBar`:

```dart
// packages/gcw_app/lib/tab_host.dart (Ausschnitt aus _openMenu)
await showModalBottomSheet<void>(
  context: context,
  builder: (sheet) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: const Icon(Icons.settings_outlined),
          title: Text(tr(locale, 'settings')),
          onTap: () {
            Navigator.of(sheet).pop();
            _openSettings();
          },
        ),
        // … Verlauf, Sprache, Design
      ],
    ),
  ),
);
```

`Navigator.of(sheet).pop()` schließt das Sheet, bevor das Ziel geöffnet wird; das entspricht [APP-161](../../../ui/doc/spec/05-app-rahmen.md). Das Hauptmenü ist die Stelle, an der Profil, Experten-Modus und die Seiten „Über“, „Changelog“ und „Mithelfen“ hängen. Diese **App-Seiten** sind im Zielbild gewöhnliche `ToolDefinition`s mit `placement: appMenu` (oder `linkOnly`) und liegen unter `/tool/<id>` im Rahmen; sie erscheinen nicht in Listen, Suche und Tabs ([APP-166](../../../ui/doc/spec/05-app-rahmen.md)). Im Prototyp ist nur die Seite „Einstellungen“ ein eigenes Widget.

## 9. Einstellungen
Einstellungen sind in der Architektur **keine Tools**, sondern App-Seiten, deren Werte in einem kleinen Bereich des Speichers liegen (`v1/settings/…`, [STATE-008](../../spec/03-zustand.md)). Die Spezifikation gliedert sie in Allgemein, Darstellung, Sprache, Koordinaten, Tools und Sichern/Laden ([UIX-SCR-002](../../spec/ui/23-bildschirme.md)). Die Sprachwahl muss in den Einstellungen verfügbar sein und persistieren ([UIX-SCR-003](../../spec/ui/23-bildschirme.md)).

!shots[ui](einstellungen-sheet-handy "Einstellungen-Sheet: Segment Profil, Segment Schriftgröße, Gruppenkarte Weitere Einstellungen"; menue-erfahren-handy "Aus dem Menü gelangt man in die Einstellungen")
!shots[proto](proto-settings "Einstellungen im Prototyp: Sprache, Design, Koordinatenformat, Schriftgröße, Löschen"; proto-coord-gk "Gauß-Krüger-Eingabe, Format und Untertyp werden gespeichert")

**Zielbild.** Das Einstellungen-Sheet hat oben ein Segment „Profil“ (Neu hier, Erfahren) und ein Segment „Schriftgröße“ (Klein, Mittel, Groß), das sofort auf die ganze App wirkt, und darunter „Weitere Einstellungen“ mit den Seiten „Allgemein“, „Koordinaten“, „Werkzeuge“ und „Zwischenablage“ ([APP-162 bis APP-165](../../../ui/doc/spec/05-app-rahmen.md)). Auf `compact` ist es ein Bottom Sheet, sonst ein Dialog. In „Allgemein“ stehen Sprache (Eintrag „System“ und eine Zeile je verfügbarer Sprache), Helligkeit (System, Hell, Dunkel), Schriftgröße, „Beim Start“ und „Tabs wiederherstellen“ sowie der Abschnitt „Daten“ mit Verlauf und Löschfunktionen, die vorher nachfragen. Dort (und auf der Seite „Zwischenablage“) stehen je Bereich die zwei Aufräum-Einstellungen: „Einträge löschen nach … Tagen“ (`keepDays`) und „Nur die neuesten … Einträge behalten“ (`keepEntries`), `0` = aus; Standard (Annahme): Verlauf 30 Tage / 0, Zwischenablage 7 Tage / 0 ([STATE-041](../../spec/03-zustand.md)) ([APP-167, APP-168](../../../ui/doc/spec/05-app-rahmen.md)). Die Seiten „Koordinaten“ und „Werkzeuge“ halten die Voreinstellungen der Koordinaten- und Werkzeugfamilien ([APP-169](../../../ui/doc/spec/05-app-rahmen.md)).

**Im Prototyp** ist `SettingsPage` eine einzelne Seite mit fünf Karten: Sprache (EN, DE), Design, Standard-Koordinatenformat, Schriftgröße und zwei Löschfunktionen (Verlauf, Nutzung). Sie zeigt das Muster, nicht den vollen Umfang. Besonders lehrreich ist, **wie Änderungen ohne Neustart wirken** ([UIX-THM-011](../../spec/ui/20-theme.md)).

### 9.1 Sprache, Design und Schriftgröße wirken sofort
Sprache, Theme und Schriftstufe sind Zustand der **ganzen App**. Flutter liefert für „Daten von oben nach unten weiterreichen“ das Bordmittel `InheritedWidget`. Der Prototyp nutzt es in `AppScope`: Jedes Widget kann mit `AppScope.of(context)` lesen, ohne dass Parameter durch alle Ebenen gereicht werden. Ändert sich ein Wert, baut Flutter genau die Widgets neu, die ihn gelesen haben:

```dart
// packages/gcw_app/lib/src/app_scope.dart (Ausschnitt)
/// Drei Schriftstufen wie in der UI-Spec (THM-33); kein Schieberegler.
enum FontSizeLevel {
  small(0.875),
  medium(1.0),
  large(1.25);
  const FontSizeLevel(this.factor);
  final double factor;
}
// …
@override
bool updateShouldNotify(AppScope oldWidget) =>
    locale != oldWidget.locale ||
    themeMode != oldWidget.themeMode ||
    fontLevel != oldWidget.fontLevel;
```

`updateShouldNotify` verhindert unnötiges Neuzeichnen: Nur wenn sich etwas Sichtbares ändert, werden die abhängigen Widgets neu gebaut. Der Zustand selbst liegt in `PrototypeApp` (`main.dart`), die ihn beim Start aus dem Speicher liest (`v1/settings/locale`, `theme`, `font.level`) und bei jeder Änderung schreibt:

```dart
// packages/gcw_app/lib/main.dart (Ausschnitt)
Future<void> _setLocale(String value) async {
  // Erst laden (Web: eigener Chunk), dann umschalten – kein Flackern.
  await ensureLocale(value);
  if (!mounted) return;
  setState(() => _locale = value);
  await _services.storage.writeString('v1/settings/locale', value);
}
```

Die **Sprache** wird vor dem Umschalten geladen (`ensureLocale`), weil die Texte im Web je Sprache als eigener Chunk nachgeladen werden ([Kapitel 50](50-i18n.md)). Nach jedem `await` prüft der Code `mounted`: Die App könnte inzwischen beendet sein, und `setState` auf einem ausgehängten `State` wäre ein Fehler.

Die **Schriftstufe** multipliziert die Systemskala (die Einstellung „Schriftgröße“ des Geräts) mit 0,875, 1,0 oder 1,25 und begrenzt das Ergebnis auf 0,8 bis 3,0. Das passiert im `builder` der `MaterialApp`, also **einmal ganz oben**, sodass jedes Tool automatisch mitskaliert ([UIX-THM-012](../../spec/ui/20-theme.md), [Kapitel 09](09-ui-design.md)):

```dart
// packages/gcw_app/lib/main.dart (Ausschnitt aus build)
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

```mermaid
%% caption: Eine Einstellung ändern: Speicher, AppScope, Neuzeichnen, ohne Neustart.
sequenceDiagram
  participant N as Nutzerin
  participant S as SettingsPage
  participant A as PrototypeApp
  participant K as KeyValueStore
  participant W as Alle Widgets mit AppScope
  N->>S: Wählt Schriftgröße Groß
  S->>A: onFontLevelChanged large
  A->>A: setState fontLevel
  A->>K: v1/settings/font.level schreiben
  A-->>W: AppScope neu, updateShouldNotify wahr
  W-->>N: Alles größer, ohne Neustart
```

Der Test `app_test.dart` („Sprache, Theme und Schriftgröße wirken sofort“) prüft das. Die **Theme-Zyklen** sind im Prototyp vereinfacht: Ein Knopf wechselt im Kreis Hell, Dunkel, System ([ThemeMode](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/main.dart)); das Zielbild bietet drei Zeilen „System“, „Hell“, „Dunkel“ ([APP-167](../../../ui/doc/spec/05-app-rahmen.md)).

### 9.2 Das Standard-Koordinatenformat (STATE-035)
Viele Tools nehmen Koordinaten entgegen. Welches Format zuerst erscheint (Grad-Dezimal, Grad-Minuten …), soll die Nutzerin einmal einstellen können. Die Regel dazu ist [STATE-035](../../spec/03-zustand.md): Das **Standardformat aus den Einstellungen gilt, wenn ein Tool ohne gespeichertes `format` geöffnet wird; ein gespeicherter Wert hat Vorrang**. Das heißt: Ein Tab oder Verlaufseintrag, der ein bestimmtes Format enthält, behält es, auch wenn sich die Einstellung später ändert.

Im Prototyp läuft das über drei Stationen. `TabHost` liest beim Start `v1/settings/coord.default` (und übernimmt den Wert nur, wenn das Format noch bekannt ist, damit ein entferntes Format nicht stört). Es gibt den Wert an jede `ToolPage` weiter (`defaultCoordinateFormat`). `ToolForm` wendet die Rangfolge **gespeichert vor Einstellung vor erstem Format** an:

```dart
// packages/gcw_app/lib/src/tool_form.dart (Ausschnitt aus dem Konstruktor)
// D2.1: Ohne gespeicherten Wert gilt das Standardformat aus den Einstellungen.
format =
    initial[formatKey] as String? ??
    defaultCoordinateFormat ??
    coordinateFormats.first.key;
```

Der Operator `??` bedeutet „nimm den linken Wert, wenn er nicht `null` ist, sonst den rechten“. Die Kette liest sich also genau wie die Regel. Die Tests `tool_form_test.dart` („Standard-Koordinatenformat aus den Einstellungen“) und `app_test.dart` („Standard-Koordinatenformat gilt beim Öffnen“) sichern sie.

!shots[proto](proto-coord-dmm "Koordinatenformat DMM, Teilfelder vorbefüllt, Standardformat aus den Einstellungen"; proto-coord-gk "Gauß-Krüger mit Untertyp, das gewählte Format steht im Tab")

**So setzt du es um (neue Einstellung).** (1) Wähle einen Schlüssel nach dem Schema `v1/settings/<name>` ([STATE-008](../../spec/03-zustand.md)). (2) Lies ihn beim Start dort, wo der Wert gebraucht wird, und prüfe bekannte Werte, statt einem alten Wert blind zu vertrauen. (3) Schreibe bei jeder Änderung; ein `setState` oder ein `notifyListeners` macht sie sofort sichtbar. (4) Reiche den Wert über einen Parameter oder `AppScope` weiter, **nicht** über eine globale Variable. (5) Ergänze die Zeile in `settings_page.dart` und einen Text im Katalog. Ein Tool-Ordner ändert sich nicht.

## 10. Capabilities: wenn das Gerät etwas nicht kann
Nicht jede Plattform kann alles. Ein Server hat gar keine Oberfläche; weitere echte Unterschiede (zum Beispiel Dateizugriff im Web) sind unverifiziert. Kamera und Mikrofon nutzt GC Wizard nirgends, Teilen per Link und QR geht auch auf dem Desktop. Eine **Capability** („Fähigkeit“) beschreibt, was eine Plattform kann (Beispiele, unverifiziert: Dateisystem, Standort). Das Konzept bleibt für spätere Fälle erhalten, heute braucht es kein Tool. Die Architektur verlangt, dass **fehlende Fähigkeiten über diesen einen Mechanismus gemeldet werden, nicht über Plattformweichen im Tool** ([ARC-015](../../spec/01-architektur.md)). Ein Tool schreibt also nie `if (kIsWeb)` oder `Platform.isAndroid`.

Es gibt zwei Stufen ([UI-Kit 1.11](../../../ui/doc/spec/04-ui-kit.md), A4):

| Stufe | Bedeutung | Was die Nutzerin sieht | Regel |
|---|---|---|---|
| `requires` | Das Tool ist **ohne** die Fähigkeit nutzlos | Statt des Tool-Inhalts eine Hinweiskarte; Kopf und Rahmen bleiben | [UI-65](../../../ui/doc/spec/04-ui-kit.md), [APP-113](../../../ui/doc/spec/05-app-rahmen.md) |
| `optional` | Das Tool geht ohne, nur **eine Aktion** nicht | Aktion bleibt sichtbar, ist deaktiviert und nennt den Grund | [UI-66, UI-67](../../../ui/doc/spec/04-ui-kit.md) |

Ein Beispiel für `optional`: „Teilen …“ im Teilen-Sheet ([Kapitel 07](07-ui-tool-seite.md)). Fehlt eine Fähigkeit, bleibt der Knopf stehen, ist grau und erklärt den Grund ([APP-130](../../../ui/doc/spec/05-app-rahmen.md)). Eine **Quelle** ohne Aktionscharakter wird dagegen nicht angezeigt ([UI-70](../../../ui/doc/spec/04-ui-kit.md)). Teilen selbst funktioniert auf allen Plattformen, auch auf dem Desktop.

> **Änderung (Review R6):** Die Aussagen „Desktop kann nicht teilen“ und „Kamera als Quelle“ entfallen: GC Wizard nutzt weder Kamera noch Mikrofon, und Link und QR gehen auch auf dem Desktop ([ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)).

```mermaid
%% caption: Wie der Rahmen mit einer fehlenden Fähigkeit umgeht.
flowchart TB
  Start["Tool öffnen oder Aktion zeigen"] --> Fehlt{"Fähigkeit vorhanden"}
  Fehlt -->|"ja"| Normal["normal anzeigen"]
  Fehlt -->|"nein"| Stufe{"Stufe"}
  Stufe -->|"requires"| Karte["Hinweiskarte statt Tool, Modul wird nicht gebaut"]
  Stufe -->|"optional, Aktion"| Grau["Aktion grau mit Grund"]
  Stufe -->|"optional, Quelle"| Weg["nicht anzeigen"]
```

**Wie die Architektur es umsetzt.** Das Tool **deklariert** seine Fähigkeiten als Daten in der Definition (`capabilities` im Zielbild, [TOOL-002](../../spec/02-tool.md)). Der Rahmen und das UI-Kit **werten** sie aus: Der Rahmen ersetzt bei `requires` den Inhalt durch eine Fehleransicht, und alle Bausteine des UI-Kits, die eine Fähigkeit brauchen, benutzen einen gemeinsamen Helfer (`GcwCapabilityGate`, [UI-69](../../../ui/doc/spec/04-ui-kit.md)). Der Text für „Grund“ entsteht an **einer** Stelle aus dem Fehlermodell (`CapabilityMissingException`, [UI-68](../../../ui/doc/spec/04-ui-kit.md)), nicht pro Widget. Beim Start werden die Fähigkeiten in einer festen Reihenfolge ermittelt ([ARC-016](../../spec/01-architektur.md): Binding, Fehlerzentrale, URL-Strategie, Registry, **Capabilities**, App-Info, Speicher, Migration …). Berechtigungen wie Speicher oder Standort werden über dieselbe Stufe angefordert; eine Ablehnung führt zu einem **typisierten Fehler**, nie zu einem Absturz ([ARC-028](../../spec/01-architektur.md)).

```mermaid
%% caption: Eine optionale Aktion bleibt sichtbar und erklärt, warum sie nicht geht.
sequenceDiagram
  participant N as Nutzerin
  participant B as Baustein mit Capability
  participant G as CapabilityGate
  participant T as Fehlermodell
  N->>B: Sieht Teilen
  B->>G: Fähigkeit share vorhanden
  G-->>B: nein
  B->>T: Text für CapabilityMissingException
  T-->>B: Grund als Text
  B-->>N: Knopf grau, Tooltip mit Grund
  N->>B: Tippt trotzdem
  B-->>N: Hinweis mit dem Grund
```

**Im Prototyp** gibt es **keine** `Capability`-Klasse, kein `requires` und kein `GcwCapabilityGate`. Es gibt nur das Fehlermodell dafür: `ErrorKind.capability` in [`result.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/src/result.dart) („das Gerät oder die Plattform kann etwas nicht“). Die Server-Variante bildet diese Art auf HTTP 400 ab (`statusFor` in [`json.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_server/lib/src/json.dart)). Der Grund ist, dass keines der elf Prototyp-Tools eine Fähigkeit braucht; ein Baustein ohne Verbraucher wäre Ballast (Regel „nur, was die Architektur belegt“). Die Fehlerart ist die Stelle, an der später das Zielbild einhakt.

```dart
// packages/gcw_server/lib/src/json.dart
int statusFor(AppException error) => switch (error.kind) {
  ErrorKind.input => HttpStatus.unprocessableEntity,
  ErrorKind.capability => HttpStatus.badRequest,
  ErrorKind.io => HttpStatus.badGateway,
  ErrorKind.limit => HttpStatus.gatewayTimeout,
  ErrorKind.internal => HttpStatus.internalServerError,
};
```

Das `switch` über das `enum` `ErrorKind` ist erschöpfend: Käme eine sechste Fehlerart hinzu, bräche der Build, bis auch der Server sie abbildet. Tools, die der Server nicht anbietet (im Servermanifest als `omitted` geführt), zeigt das Info-Sheet der App mit dem Hinweis „nur in der App“ ([UIX-APP-022](../../spec/ui/22-rahmen.md)).

Falsch und richtig im Vergleich:

```dart
// Nicht konform: Plattformweiche im Tool (verletzt ARC-015)
if (kIsWeb) return const Text('Nur auf dem Handy');
// Konform: Fähigkeit als Daten deklarieren, der Rahmen entscheidet (Zielbild)
// definition.dart: capabilities: {Capability.fileSystem}  (Stufe requires)
// Der Rahmen zeigt bei fehlender Fähigkeit die Hinweiskarte.
```

**So setzt du es um.** Braucht ein neues Tool eine Plattformfähigkeit, trägst du sie in der `definition.dart` ein, statt im Widget zu prüfen. Gibt es die Fähigkeit noch nicht, ist das eine Erweiterung des **App-Pakets** (ein Adapter, der die Fähigkeit liefert, plus ein Eintrag in der Fähigkeitenliste) und kein Eingriff in andere Tools. Die Bibliothek hinter der Fähigkeit steht nach [Q4](../../anforderungen.md) hinter einem eigenen Wrapper ([Kapitel 75](75-abhaengigkeiten.md)).

## 11. Merkhilfe: Was gehört wohin?
| Du willst … | Du änderst … | Nicht anfassen |
|---|---|---|
| Tabs öffnen, kopieren, schließen, speichern | `tabs_controller.dart` | Tool-Ordner, `ToolPage` |
| das Tabs-Sheet umbauen | `tabs_sheet.dart` | Controller |
| die Seitenleiste oder die untere Leiste ändern | `tab_host.dart` | Tool-Ordner |
| einen Eintrag im Menü ergänzen | `_openMenu` in `tab_host.dart`, später das Menü im App-Paket | Tool-Ordner |
| eine App-Einstellung ergänzen | `settings_page.dart`, Schlüssel `v1/settings/<name>` | andere Einstellungen |
| Sprache, Design, Schrift ändern | `main.dart` (`PrototypeApp`), `app_scope.dart`, `theme.dart` | Tool-Ordner |
| das Standard-Koordinatenformat ändern | Einstellung und `ToolForm` (Rangfolge) | Koordinatenfeld, Tools |
| eine neue Capability anbieten | App-Paket (Adapter) und `definition.dart` des Tools | andere Tools |
| prüfen, ob ein Tab-Fall funktioniert | `tabs_controller_test.dart`, `app_test.dart` | – |

**Welche Spezifikationsregeln der Prototyp noch nicht erfüllt.** Damit du den Stand einschätzen kannst: „Alle schließen“, „In neuem Tab öffnen“ (leer) und die Capability-Stufen fehlen. Auswahl über die ID ([STATE-033](../../spec/03-zustand.md)), Kopie hinter dem Original ([APP-139](../../../ui/doc/spec/05-app-rahmen.md)) und Startseite nach dem Neustart ([STATE-036](../../spec/03-zustand.md)) sind erfüllt. Die fehlenden Teile sind Lücken im Prototyp, keine offenen Architekturfragen.

Weiter geht es mit dem Design in [Kapitel 09](09-ui-design.md) und der Technik des Rahmens in [Kapitel 55](55-ui.md). Den Zustand im Ganzen erklärt [Kapitel 30](30-zustand.md), Navigation und Deeplinks [Kapitel 35](35-navigation.md). Im UI-Handbuch stehen die Bildschirme unter [Bildschirme](ui/50-bildschirme.html) und die Konzepte des Rahmens unter [Konzepte Rahmen](ui/11-konzepte-rahmen.html).
