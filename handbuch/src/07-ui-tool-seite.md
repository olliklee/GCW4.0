# 07 · Die Tool-Seite: Eingabe, Ergebnis, Aktionsleiste, Verlauf, Zwischenablage, Teilen
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: [U1](../../anforderungen.md), [U2](../../anforderungen.md), [U7](../../anforderungen.md), [T5](../../anforderungen.md), [Q1](../../anforderungen.md), [P3](../../anforderungen.md), [U4](../../anforderungen.md)
Verbindlich: [`spec/05-ui.md`](../../spec/05-ui.md) (UI-001, UI-004, UI-018, UI-023 bis UI-026), [`spec/03-zustand.md`](../../spec/03-zustand.md) (STATE-004, STATE-015, STATE-020, STATE-025, STATE-030), [`spec/04-navigation.md`](../../spec/04-navigation.md) (NAV-003, NAV-006, NAV-007), [`spec/06-fehler.md`](../../spec/06-fehler.md) (ERR-002, ERR-004, ERR-006), [`spec/ui/22-rahmen.md`](../../spec/ui/22-rahmen.md) (UIX-APP-011, UIX-APP-022), [ADR-0006](../../adr/ADR-0006-ui-rahmen-komponenten.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md), [UI-Spezifikation 05 §6](../../../ui/doc/spec/05-app-rahmen.md)

**Worum es geht und was du danach kannst.** Die Tool-Seite ist die Seite, auf der die Nutzerin tatsächlich arbeitet: Sie tippt etwas ein, wählt Optionen, sieht ein Ergebnis oder eine Fehlermeldung, teilt den Stand oder holt einen alten Stand aus dem Verlauf zurück. Dieses Kapitel erklärt Stück für Stück, wie diese Seite aufgebaut ist, welche Teile der Rahmen liefert und welche das Tool nur beschreibt, und es sagt bei jedem Thema ehrlich dazu, was der Flutter-Prototyp schon zeigt und was nur im Zielbild der UI-Spezifikation steht. Danach kannst du erklären, warum ein Tool keine einzige Zeile Oberflächencode braucht, ein neues Eingabefeld oder eine neue Feldart an der richtigen Stelle ergänzen, einen Fehler so melden, dass er am richtigen Feld erscheint, und du weißt, wo Verlauf, Zwischenablage, Teilen und Sichern in der Architektur ihren Platz haben.

> **Wie du dieses Kapitel liest.** „Zielbild:“ steht für das, was die UI-Spezifikation verlangt und was die Architektur-Spezifikation übernimmt. „Im Prototyp:“ steht für das, was der Code unter `refactoring/arc/prototype/` heute tut. Der Prototyp ist ein Beleg, dass die Architektur trägt, und zeigt bewusst nur einen Ausschnitt. Bei Widerspruch gilt für Sichtbares die UI-Spezifikation, für Technik die Architektur-Spezifikation ([DELTA-017](../../spec/13-ui-delta.md)). Fachbegriffe wie `StatefulWidget` oder `ChangeNotifier` erklärt dieses Kapitel an der Stelle, an der sie zum ersten Mal vorkommen; ausführlicher stehen sie in der [Dart- und Flutter-Referenz](96-dart-flutter-referenz.md).

## 1. Aufbau der Seite und wer wofür zuständig ist
Öffnet die Nutzerin ein Tool, sieht sie im Zielbild von oben nach unten einen **Kopf** (Zurück-Pfeil, Name des Tools, Stern für Favoriten), darunter den **Inhalt** (Umschalter Encode/Decode, Eingabefelder, Ergebnis) und auf dem Handy ganz unten eine **Aktionsleiste** mit vier Zielen. Im Web stehen dieselben vier Ziele als Knöpfe im Kopf, und Eingabe und Ergebnis liegen nebeneinander.

!shots[ui](tool-caesar-handy "Handy: Kopf, Segmente, Eingabe, zugeklappte Einstellungen, Ergebnis, unten die Aktionsleiste"; tool-caesar-web "Web: vier Knöpfe und Stern im Kopf, Eingabe und Ergebnis nebeneinander, rechts das Verlauf-Panel")
!shots[proto](proto-rot13-result "Umschalter, Eingabe, Run-Knopf und Ergebnis auf einer Seite"; proto-tool-medium "Bei 900 dp: Eingabe links, Ergebnis rechts")

!shot[ui](tool-neu-handy "Zielbild: Tool im Leerzustand (Profil Neu hier) mit der Aktionsleiste Teilen, Verlauf, Tabs und Mehr")

Die wichtigste Entwurfsidee dahinter steht in einem Satz: **Ein Tool beschreibt, der Rahmen zeichnet.** Das Tool liefert eine `ToolDefinition` (Daten: Felder, Texte, Gruppen) und eine `run.dart` (reine Logik). Die Seite baut daraus Widgets, ohne ein einziges Tool beim Namen zu kennen. Dadurch kann man das Aussehen komplett austauschen, ohne einen Tool-Ordner zu öffnen ([U1](../../anforderungen.md), Szenario 13), und ein neues Tool braucht keinen Oberflächencode ([T1](../../anforderungen.md)). Die Regeln dazu sind [UI-001](../../spec/05-ui.md) (kein eigenes `Scaffold` im Tool) und [ARCH-008](../../spec/18-architekturqualitaet.md) (eine Tool-Seite setzt nur zusammen).

Im Prototyp übernimmt diese Aufgabe die Klasse `ToolPage` in [`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/tool_page.dart). Sie hält keine Eingabewerte selbst, sondern setzt Bausteine zusammen, die jeweils genau eine Verantwortung haben:

| Baustein | Datei | Aufgabe |
|---|---|---|
| `ToolForm` | [`tool_form.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/tool_form.dart) | hält die Eingabewerte, Startwerte und den Modus; liefert `values()` und `snapshot()` |
| `buildField` | [`fields/field_renderer.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/fields/field_renderer.dart) | wählt zu jeder Feldart genau ein Widget |
| `ToolSession` | [`run_contract.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/src/run_contract.dart) | Betriebsart (`auto`/`manual`), Entprellung, `stale`; besitzt den `RunController` (Zustand, Abbruch). Gehört dem **Tab**, nicht dem Widget |
| `GcwRunArea` | [`run_area.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/run_area.dart) | zeigt im Ergebnisbereich Berechnen-Knopf, Fortschritt, Abbrechen, „veraltet“ ([Kapitel 45](45-jobs.md)) |
| `GcwResultView` | [`result_view.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/result_view.dart) | stellt `ToolOutput` oder `AppException` dar |

```mermaid
%% caption: Die Tool-Seite setzt vier Bausteine zusammen und kennt kein einzelnes Tool.
classDiagram
  class ToolPage {
    +ToolEntry entry
    +build() Widget
  }
  class ToolForm {
    +values() Map
    +snapshot() Map
    +hasInput bool
  }
  class ToolSession {
    +RunMode mode
    +bool stale
    +inputChanged(values)
    +runNow()
  }
  class GcwResultView {
    +output ToolOutput
    +error AppException
  }
  class ToolDefinition {
    +List fields
    +bool codec
  }
  ToolPage --> ToolForm : hält Eingaben
  ToolPage --> ToolSession : hört den Lauf ab
  ToolPage --> GcwResultView : zeigt Ergebnis
  ToolPage ..> ToolDefinition : liest
```

Ein Blick in den Anfang der Klasse zeigt, wie das im Code aussieht. `initState` und `dispose` sind die beiden Stellen, an denen Flutter einem `State`-Objekt sagt, dass es jetzt eingehängt beziehungsweise ausgehängt wird. Alles, was in `initState` entsteht (Controller, Listener), muss in `dispose` wieder freigegeben werden, sonst bleibt Speicher belegt:

```dart
// packages/gcw_app/lib/src/tool_page.dart
@override
void initState() {
  super.initState();
  WidgetsBinding.instance.addObserver(this);
  _form = ToolForm(
    _definition,
    initial: widget.initialValues,
    defaultCoordinateFormat: widget.defaultCoordinateFormat,
  )..addListener(_onFormChanged);
  _session = widget.session ?? createToolSession(widget.services, widget.entry);
  _runSub = _session.controller.states.listen(_onRunState); // nur zuhören
}
```

`initialValues` sind die Startwerte aus einem Tab, einem Verlaufseintrag oder einem Link (leer bedeutet: neues Tool mit Standardwerten). `_onFormChanged` baut die Seite neu und meldet den Stand **entprellt** (400 ms nach der letzten Eingabe) an den Tab-Zustand weiter, damit nicht bei jedem Tastendruck geschrieben wird. Die Zweispaltigkeit entscheidet ein `LayoutBuilder`: Ab 600 dp verfügbarer Breite stehen Eingabe und Ergebnis nebeneinander (`constraints.maxWidth >= 600`), sonst untereinander. Die Seite fragt also die Breite, die ihr der Rahmen übrig lässt, und nicht die Fensterklasse; so funktioniert sie auch dann richtig, wenn die Seitenleiste Platz wegnimmt ([Kapitel 05](05-ui-ueberblick.md)).

**Prototyp und Zielbild bei der Seitenstruktur.** Die UI-Spezifikation nennt den Rahmen der Tool-Seite `ToolHost`, die Architektur-Spezifikation nennt `ToolPage`/`ToolScaffold` ([UI-001](../../spec/05-ui.md)). Gemeint ist dasselbe. Im Prototyp ist der Kopf auf zwei Dateien verteilt: Titel und der Knopf „In neuen Tab kopieren“ stehen im `_Header` von `tool_page.dart`, Stern, Schließen, Verlauf und Menü stehen in der `AppBar` des Rahmens (`tab_host.dart`). Die Aktionsleiste mit „Teilen“, „Verlauf“, „Tabs (n)“ und „Mehr“ gibt es im Prototyp nicht ([Abschnitt 2](#2-kopf-und-aktionsleiste)). Der Baustein `GcwActionBar` für die Aktionsleiste ([APP-114](../../../ui/doc/spec/05-app-rahmen.md)) ist im Zielbild vorgesehen, aber im Prototyp noch nicht geschrieben.

### 1.1 Die Tipp-Karte und das Laden des Moduls
Zwei kleine Bausteine der Tool-Seite fehlen im Prototyp, haben aber eine klare Regel. **Zielbild:** Im Profil „Neu hier“ ([Kapitel 06](06-ui-start-listen.md)) steht über dem Inhalt eine Tipp-Karte („Gib einen Text ein. Das Ergebnis steht darunter.“), solange alle Eingaben auf ihren Standardwerten stehen. Sie verschwindet bei der ersten Eingabe und erscheint nach „Eingaben zurücksetzen“ wieder ([APP-143](../../../ui/doc/spec/05-app-rahmen.md)). Entscheidend ist dafür die Eigenschaft `isPristine` („unberührt“) des Modells: Sie ist wahr, wenn jedes Feld seinen Standardwert hat ([STATE-003](../../spec/03-zustand.md)). Dieselbe Eigenschaft entscheidet auch, ob ein Verlaufseintrag entsteht ([Abschnitt 8](#8-verlauf-state-015)).

Zweitens lädt der Rahmen das Tool-Modul **beim Öffnen nach** (`deferred`-Import, [UIX-APP-012](../../spec/ui/22-rahmen.md)). Bis es da ist, zeigt er sofort den Kopf und einen Fortschrittsbalken, „Teilen“, „Verlauf“ und „Mehr“ sind dann deaktiviert ([APP-144, APP-145](../../../ui/doc/spec/05-app-rahmen.md)). Scheitert das Laden, erscheint eine Fehleransicht mit „Erneut versuchen“ ([UIX-APP-019](../../spec/ui/22-rahmen.md)). Wie das Nachladen technisch funktioniert, steht in [Kapitel 35](35-navigation.md); im Prototyp lädt `services.loadTool(id)` das Tool asynchron, ohne Fortschrittsanzeige.

## 2. Kopf und Aktionsleiste
**Was die Nutzerin sieht (Zielbild).** Im Kopf stehen Zurück-Pfeil, der Name des Tools (fett, bis zu zwei Zeilen) mit einem kleinen Chevron und rechts der Stern ([APP-109](../../../ui/doc/spec/05-app-rahmen.md)). Ein Tipp auf Titel oder Chevron öffnet das Info-Sheet. Der Stern schaltet den Favoriten und zeigt kurz „Zu Favoriten hinzugefügt“ ([APP-111](../../../ui/doc/spec/05-app-rahmen.md)). Hat das Tool die Marke Beta, steht „BETA“ neben dem Titel ([APP-112](../../../ui/doc/spec/05-app-rahmen.md)).

Die **Aktionsleiste** hat vier Ziele in fester Reihenfolge, von denen keines entfallen darf ([APP-114](../../../ui/doc/spec/05-app-rahmen.md)):

| Ziel | Öffnet | Zielbild | Im Prototyp |
|---|---|---|---|
| Teilen | Teilen-Sheet ([Abschnitt 10](#10-teilen-per-link-und-qr-code)) | [APP-117](../../../ui/doc/spec/05-app-rahmen.md) | nicht vorhanden |
| Verlauf | Sheet (compact), Dialog (medium), Seitenpanel 352 dp (expanded) | [APP-118](../../../ui/doc/spec/05-app-rahmen.md) | Symbol in der Kopfzeile, öffnet eine eigene Seite |
| Tabs (n) | Tabs-Sheet ([Kapitel 08](08-ui-tabs-menue.md)), Zahl aus `TabsController.count` | [APP-115, APP-116](../../../ui/doc/spec/05-app-rahmen.md) | Zähler am Ziel „Tabs“ der Rahmenleiste |
| Mehr | Mehr-Sheet ([Abschnitt 3](#3-info-sheet-und-mehr-sheet)) | [APP-136](../../../ui/doc/spec/05-app-rahmen.md) | Symbol „In neuen Tab kopieren“ im Tool-Kopf |

!shots[ui](tool-caesar-handy "Handy: Aktionsleiste unten mit Teilen, Verlauf, Tabs und Mehr"; tool-caesar-web "Web: dieselben vier Ziele als umrandete Knöpfe im Kopf")

Die Leiste liegt auf `compact` unter dem Inhalt, auf `medium` und `expanded` im Kopf. Das ist eine reine Frage der **Fensterklasse**, also des Rahmens; das Tool bekommt davon nichts mit. Dasselbe gilt für das Verlauf-Ziel: Je nach Fensterklasse erscheint ein Bottom Sheet, ein Dialog oder ein Seitenpanel, aber der Inhalt ist immer derselbe Baustein.

```mermaid
%% caption: Die Fensterklasse entscheidet, wie dieselbe Aktionsleiste und dasselbe Verlauf-Ziel erscheinen.
flowchart TB
  Klasse["Fensterklasse"] --> C["compact"]
  Klasse --> M["medium"]
  Klasse --> E["expanded"]
  C --> LC["Leiste unten, Verlauf als Sheet"]
  M --> LM["Leiste im Kopf, Verlauf als Dialog"]
  E --> LE["Leiste im Kopf, Verlauf als Seitenpanel"]
  Tool["ToolDefinition und run.dart"] -.->|"nichts davon bekannt"| Klasse
```

Dass die Zahl am Ziel „Tabs“ überall gleich ist, liegt an **einer** Quelle: `TabsController.count` ([APP-5](../../../ui/doc/spec/05-app-rahmen.md)). Die Aktionsleiste liest dieselbe Zahl wie Navigationsleiste und Seitenleiste. Wie der Controller funktioniert, erklärt [Kapitel 08](08-ui-tabs-menue.md).

**Im Prototyp** gibt es keine Aktionsleiste. Der Rahmen setzt die `AppBar` zusammen, und der Stern ist ein ganz normaler `IconButton` mit festem Schlüssel für Tests. Er liest und schreibt denselben `FavoritesStore` wie die Favoritenseite ([Kapitel 06](06-ui-start-listen.md)):

```dart
// packages/gcw_app/lib/tab_host.dart (Ausschnitt aus build, AppBar.actions)
if (toolId != null) ...[
  IconButton(
    key: const ValueKey('favorite'),
    tooltip: tr(locale, _services.favorites.contains(toolId)
        ? 'favorite_remove' : 'favorite_add'),
    onPressed: () => _services.favorites.toggle(toolId),
    icon: Icon(_services.favorites.contains(toolId) ? Icons.star : Icons.star_outline),
  ),
  IconButton(tooltip: tr(locale, 'close'), onPressed: _tabs.closeCurrent,
      icon: const Icon(Icons.close)),
],
```

**So setzt du es um.** Als Tool-Autor tust du hier nichts: Kopf, Stern und Leiste entstehen aus `titleKey` und der Kategorie der Definition. Willst du die Anordnung ändern, ändert sich genau eine Stelle im App-Paket. Willst du eine fünfte Aktion hinzufügen, wäre das eine Änderung der UI-Spezifikation (die vier Ziele sind fest) und kein Tool-Thema.

## 3. Info-Sheet und Mehr-Sheet
**Info-Sheet (Zielbild).** Ein Tipp auf den Titel öffnet ein Sheet mit dem Namen des Tools als Überschrift, der Kategorie-Plakette, der Beschreibung („Keine Beschreibung.“, falls leer), dem Beispiel in einem Kasten mit fester Zeichenbreite und einer Gruppenkarte mit „Handbuch öffnen“ und „Lizenzen“ ([APP-131](../../../ui/doc/spec/05-app-rahmen.md)). Eine Zeile ohne Ziel entfällt ([APP-132](../../../ui/doc/spec/05-app-rahmen.md)): Ein Tool ohne Handbuch zeigt keinen Handbuch-Link. Die Architektur ergänzt eine Zeile: Ist das Tool über REST erreichbar, zeigt das Sheet den Pfad aus dem generierten Servermanifest, sonst den Hinweis „nur in der App“ ([UIX-APP-022](../../spec/ui/22-rahmen.md)). Das Sheet liest also nur Daten aus der Definition und dem generierten Katalog.

!shots[ui](sheet-info-handy "Info-Sheet mit Kategorie, Beschreibung, Beispiel, Handbuch und Lizenzen"; sheet-mehr-handy "Mehr-Sheet mit vier Gruppenkarten")

**Mehr-Sheet (Zielbild).** Die Einträge stehen in vier Gruppenkarten in fester Reihenfolge. Nicht verfügbare Einträge entfallen, sie werden nicht ausgegraut ([APP-136](../../../ui/doc/spec/05-app-rahmen.md)):

| Gruppe | Inhalt | Regel |
|---|---|---|
| 1 | „Zu Favoriten hinzufügen“ beziehungsweise „Aus Favoriten entfernen“ | [APP-137](../../../ui/doc/spec/05-app-rahmen.md) |
| 2 | „In neuem Tab öffnen“ (leer), „Tab kopieren“ (mit Eingaben, nur wenn das Tool in einem Tab läuft), „Eingaben zurücksetzen“ | [APP-138 bis APP-140](../../../ui/doc/spec/05-app-rahmen.md) |
| 3 | „Handbuch“ und „Lizenzen“ | [APP-141](../../../ui/doc/spec/05-app-rahmen.md) |
| 4 | tool-eigene Einträge aus `ToolDefinition.menuItems` | [APP-142](../../../ui/doc/spec/05-app-rahmen.md) |

„Eingaben zurücksetzen“ fragt nicht nach, sichert den bisherigen Stand aber vorher im Verlauf ([APP-140](../../../ui/doc/spec/05-app-rahmen.md), `beforeReset`). Das ist die Sicherheitsleine gegen versehentliches Löschen: Wer zu früh zurücksetzt, findet seine Eingabe im Verlauf wieder.

```mermaid
%% caption: Das Mehr-Sheet entsteht aus Daten der Definition und dem Zustand des Tools.
flowchart TB
  Def["ToolDefinition: allowTabs, menuItems, licenses"] --> Menu["toolMenuGroups"]
  Tab["Läuft das Tool in einem Tab"] --> Menu
  Fav["FavoritesStore"] --> Menu
  Menu --> G1["Gruppe 1: Favorit"]
  Menu --> G2["Gruppe 2: Tabs und Zurücksetzen"]
  Menu --> G3["Gruppe 3: Handbuch, Lizenzen"]
  Menu --> G4["Gruppe 4: tool-eigene Einträge"]
```

**Prototyp und Zielbild bei den Menüdaten.** Die UI-Spezifikation beschreibt dafür Felder `allowTabs`, `menuItems` und `licenses` an der Definition und eine Funktion `toolMenuGroups` ([FW-55 bis FW-60](../../../ui/doc/spec/03-framework.md), [APP-142](../../../ui/doc/spec/05-app-rahmen.md)). Die Aufzählung in [TOOL-002](../../spec/02-tool.md) nennt im Zielbild `licenses`, `isBeta`, `capabilities` und `icon`, aber weder `allowTabs` noch `menuItems`. Die `ToolDefinition` des Prototyps (`id`, `titleKey`, `category`, `body`, `codec`, `runMode`, `timeLimit`, `server`, `keywords`, `groups`, `order`) kennt keines dieser Felder. Der einzige Vorläufer ist der Knopf „In neuen Tab kopieren“ im Tool-Kopf, der `onDuplicate` aufruft. Beim Bau des Mehr-Sheets ist also zu klären, ob `allowTabs` und `menuItems` in TOOL-002 aufgenommen werden; bis dahin gilt für das Verhalten die UI-Spezifikation.

**So setzt du es um.** Ein Tool, das einen eigenen Menüeintrag braucht (zum Beispiel „Beispiel laden“), trägt ihn im Zielbild als Datenzeile in `menuItems` ein. Er erscheint dann in Gruppe 4, mit Symbol, Beschriftung und optionalem Untertitel. Ein eigenes `showModalBottomSheet` im Tool ist verboten ([UI-007](../../spec/05-ui.md)).

## 4. Der Umschalter Encode/Decode (T5)
Viele Tools haben zwei Richtungen: verschlüsseln und entschlüsseln, codieren und decodieren. Im Bestand steckte diese Unterscheidung als `if (switch)` im `build()` jedes Tools. Der Neubau macht daraus eine **Eigenschaft des Tools** ([T5](../../anforderungen.md)): Die Definition führt `codec: true`, und die Logik besteht aus zwei reinen Funktionen `encode` und `decode`.

Der Rahmen zeigt den Umschalter genau dann, wenn `codec` wahr ist ([UI-024](../../spec/05-ui.md)), und ein Tool darf keinen eigenen bauen ([UI-004](../../spec/05-ui.md)). Der Umschalter ist ein `SegmentedButton` mit festem Schlüssel `codec.mode`:

```dart
// packages/gcw_app/lib/src/tool_page.dart (Ausschnitt aus _buildForm)
// Encode/Decode kommt aus der Definition (T5), nicht aus dem Tool.
if (_definition.codec) ...[
  SegmentedButton<String>(
    key: const ValueKey('codec.mode'),
    segments: [
      ButtonSegment(value: 'encode', icon: const Icon(Icons.lock_outline),
          label: Text(tr(locale, 'codec.encode'))),
      ButtonSegment(value: 'decode', icon: const Icon(Icons.lock_open),
          label: Text(tr(locale, 'codec.decode'))),
    ],
    selected: {_form.mode},
    onSelectionChanged: (values) => _form.setMode(values.first),
  ),
```

Die Wahl landet als Wert unter dem reservierten Schlüssel `mode` in `ToolForm`. Beim Lauf reicht `ToolForm.values()` den Modus nur dann weiter, wenn das Tool ihn überhaupt annimmt (`accepted.contains(modeKey)`, [TOOL-041](../../spec/02-tool.md)). Dadurch unterscheiden sich Tools mit und ohne Codec sauber: Wer `codec: false` hat, bekommt weder einen Umschalter noch einen `mode`-Wert. Den Rest erledigt der Kern in `ToolEntry.runValues`:

```dart
// packages/gcw_core/lib/src/tool.dart (Ausschnitt aus ToolEntry.runValues)
result = switch (tool) {
  CalcTool<Object?> t => await t.run(model, ctx),
  CodecTool<Object?> t =>
    valid.mode == 'decode' ? t.decode(model) : t.encode(model),
};
```

Das `switch` ist ein Ausdruck über eine `sealed class`: Der Compiler kennt beide Arten (`CalcTool`, `CodecTool`) und bricht den Build ab, wenn eine fehlt. Das Tool selbst sieht die Richtung nie, es implementiert nur beide Methoden:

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
```

```mermaid
%% caption: Vom Tipp auf Decode bis zum Aufruf der Funktion decode im Tool.
sequenceDiagram
  participant N as Nutzerin
  participant P as ToolPage
  participant F as ToolForm
  participant E as ToolEntry
  participant T as CodecTool
  N->>P: Tippt auf Decode
  P->>F: setMode decode
  N->>P: Tippt auf Run
  P->>F: values()
  F-->>P: input und mode
  P->>E: runValues
  E->>E: validateValues
  E->>T: decode(model)
  T-->>E: Result ToolOutput
  E-->>P: Ergebnis als Ereignis
```

!shots[proto](proto-rot13-result "ROT-13 mit Umschalter und Ergebnis"; proto-base64-decode "Base64 im Modus Decode")

Falsch und richtig im Vergleich (ein typischer Einsteigerfehler ist, die Richtung im Widget zu entscheiden):

```dart
// Nicht konform: Richtung im Widget, eigener Schalter (verletzt UI-004, TOOL-006)
Widget build(BuildContext context) => Column(children: [
  Switch(value: decode, onChanged: (v) => setState(() => decode = v)),
  Text(decode ? rot13(input) : rot13(input)),
]);
// Konform: nur Daten und zwei Funktionen (T5)
const rot13Definition = ToolDefinition(id: 'rotation_rot13', /* … */ codec: true, /* … */);
// run.dart: final class Rot13Tool extends CodecTool<Rot13Model> { encode, decode }
```

**So setzt du es um.** (1) Schreibe `codec: true` in die `definition.dart`. (2) Lasse die Klasse in `run.dart` von `CodecTool<M>` erben und implementiere `encode` und `decode`. (3) Kein Widget, kein `mode`-Feld in `fields`: Der Schlüssel `mode` ist reserviert ([TOOL-006](../../spec/02-tool.md)). Der Test `field_renderer_test.dart` („ROT-13: Decode über den Umschalter“) und `tool_form_test.dart` („Codec sendet mode, andere Tools nicht“) zeigen, wie man das prüft. Eine vollständige Anleitung steht in [Kapitel 20](20-neues-tool.md).

## 5. Eingabefelder: ein Renderer je Feldart (UI-023)
Ein Tool deklariert seine Eingaben als Liste von `FieldSpec(id, labelKey, kind, …)`. Die `kind` ist eine **Feldart**: Text, Ganzzahl, Dezimalzahl, Schalter, Auswahl, Mehrfachauswahl, Koordinate, Einheit oder Alphabet. Zu jeder Feldart gibt es **genau einen** Renderer ([UI-023](../../spec/05-ui.md)), der das passende Widget wählt. Die Tool-Seite wählt nur aus und rendert nicht selbst. Das hat zwei Vorteile: Alle Tools sehen bei gleicher Feldart gleich aus, und ein neues Aussehen betrifft eine Datei statt Hunderte.

| Feldart (Kern) | Prototyp-Widget | Baustein im Zielbild | Beispiel-Tool |
|---|---|---|---|
| `TextFieldKind(multiline)` | `GcwTextInput` (eigenes Kontextmenü, [Kapitel 31](31-zwischenablage.md)) | `GcwTextInput` | ROT-13, Base64 |
| `IntegerFieldKind(min, max)` | `GcwTextInput`, Eingabeart `decimal` | `GcwNumberInput` | Zahlenfolgen, Position |
| `DecimalFieldKind` | `GcwTextInput`, Eingabeart `decimal` | `GcwNumberInput` | Division |
| `FlagFieldKind` | `SwitchListTile` | `GcwSwitch` | Optionen |
| `ChoiceFieldKind(options)` | `GcwChoice` (`auto`-Regel: Segmente oder Auswahlfeld) | `GcwChoice` | Zahlenfolgen-Abfrage |
| `MultiFieldKind(options)` | `GcwMultiSelectField` | Mehrfachauswahl | Multitool |
| `CoordinateFieldKind` | `GcwCoordinateField` | Koordinateneingabe | Koordinatenformate |
| `UnitFieldKind` | Dropdown mit Symbol | `GcwUnitInput` | Einheitenrechner |
| `AlphabetFieldKind` | Dropdown | `GcwAlphabetChoice` | Buchstabenwerte |

!shots[proto](proto-coord-dmm "DMM-Teilfelder, Standardformat aus den Einstellungen"; proto-unit-converter "Einheitenrechner, 100 Grad Celsius ergibt 212 Grad Fahrenheit")
!shots[proto](proto-alphabet-values "Buchstabenwerte mit deutschem Alphabet"; proto-multitool "Multitool mit Mehrfachauswahl")

Das Herzstück ist ein einziges `switch` in `field_renderer.dart`. Weil `FieldKind` eine `sealed class` ist, kennt der Compiler alle Varianten und **bricht den Build ab**, wenn eine neue Feldart hier fehlt. Eine `Map<Type, Renderer>` würde dagegen erst zur Laufzeit scheitern:

```dart
// packages/gcw_app/lib/src/fields/field_renderer.dart (Ausschnitt)
Widget buildField(FieldRenderContext c) => switch (c.field.kind) {
  TextFieldKind(:final multiline) => _textInput(c, singleLine: !multiline),
  IntegerFieldKind(:final min, :final max) => _textInput(
    c, type: GcwInputType.decimal,
    helper: (min != null || max != null) ? '${min ?? '…'} – ${max ?? '…'}' : null,
  ),
  DecimalFieldKind() => _textInput(c, type: GcwInputType.decimal),
  ChoiceFieldKind(:final options) => GcwChoice<String>(
    key: ValueKey('field:${c.field.id}'),
    label: c.text(c.field.labelKey),
    options: [for (final o in options) (o.id, c.text(o.labelKey))],
    value: c.form.picked(c.field.id)! as String,
    onChanged: (id) => c.form.pick(c.field, id),
    errorText: c.errorText,
  ),
  CoordinateFieldKind() => GcwCoordinateField(
    field: c.field, form: c.form, locale: c.locale, errorText: c.errorText),
  // … Flag, Multi, Unit, Alphabet
};
```

`_textInput` reicht nur weiter: Es baut einen `GcwTextInput` mit dem Controller aus `ToolForm`, der App-Zwischenablage und der Eingabeart. Warum Ganzzahlfelder `decimal` bekommen, steht im Code: Der Filter lässt `1,5` durch, damit der Kern es sichtbar ablehnt ([TOOL-041](../../spec/02-tool.md)) statt dass die Taste still nichts tut. Das eigene Kontextmenü des Bausteins erklärt [Kapitel 31](31-zwischenablage.md).

Der Renderer bekommt alles, was er braucht, in einem schmalen Paket, dem `FieldRenderContext` (Feld, Formular, Sprache, Fehlercode). Das ist das Prinzip der **schmalen Schnittstelle**: Der Renderer sieht nicht die ganze Seite. Die Schlüssel `field:<id>` an jedem Widget machen die Felder für Tests auffindbar ([Kapitel 55](55-ui.md) und [TEST-006](../../spec/08-tests.md)).

**Segmente oder Auswahlfeld: die `auto`-Regel von `GcwChoice`.** Segmente sind schneller zu tippen, aber nur, wenn die Beschriftungen nebeneinander passen. Ob sie passen, hängt nicht an der Anzahl allein, sondern an Sprache und Schriftgröße: „Encode / Decode“ passt, „n-te Zahl / Wert suchen“ bei großer Schrift nicht mehr. Deshalb entscheidet der Baustein selbst, und das Tool sagt nur „das ist eine Auswahl“ ([UI-Handbuch 41](ui/41-katalog-eingabe.html#gcwchoice), [Kapitel 09](09-ui-design.md)):

| Fall | Darstellung |
|---|---|
| 2 bis 4 Optionen, alle Beschriftungen passen | Segmente (`SegmentedButton`) |
| bis 4 Optionen, aber eine passt nicht, oder 5 bis 12 Optionen | Auswahlfeld (`DropdownMenu`) |
| mehr als 12 Optionen oder `searchable` | Auswahlfeld mit Suchfilter |

„Passt“ misst ein `TextPainter`: ein Flutter-Objekt, das Text ausmisst, ohne ihn zu zeichnen. Es bekommt den **aktuellen Textskalierer** (`MediaQuery.textScalerOf`), also die gewählte Schriftstufe. Die Regel ist eine reine Funktion und darum ohne Widget testbar (`ui_kit_test.dart`, Gruppe „GcwChoice auto-Regel“):

```dart
// packages/gcw_app/lib/src/ui_kit/gcw_choice.dart (gekürzt)
GcwChoiceStyle resolveChoiceStyle({required List<String> labels, required double maxWidth,
    required TextStyle style, required TextScaler scaler, bool searchable = false}) {
  final n = labels.length;
  if (searchable || n < 2 || n > 4) return GcwChoiceStyle.picker;
  final slot = (maxWidth - 6) / n; // Platz je Segment
  for (final label in labels) {
    final painter = TextPainter(text: TextSpan(text: label, style: style),
        textScaler: scaler, textDirection: TextDirection.ltr, maxLines: 1)..layout();
    final fits = painter.width + 24 <= slot; // 24 = Innenabstand des Segments
    painter.dispose();
    if (!fits) return GcwChoiceStyle.picker;
  }
  return GcwChoiceStyle.segmented;
}
```

Die verfügbare Breite liefert ein `LayoutBuilder` im Widget: Er ruft seinen `builder` mit den echten Grenzen des Platzes auf. Dreht man das Handy oder stellt die Schrift größer, baut Flutter neu, und die Regel entscheidet neu. Ein Aufrufer kann mit `style: GcwChoiceStyle.picker` das Auswahlfeld erzwingen; im Prototyp tut das kein Tool. Auch der Rahmen nutzt den Baustein: Die Sortierung „A–Z / Zuletzt“ der Startseite ist ein `GcwChoice` ([Kapitel 06](06-ui-start-listen.md)).

**Wo bleiben die Werte?** Nicht in der Tool-Seite und nicht im Kern, sondern in `ToolForm` ([UI-023](../../spec/05-ui.md), [DELTA-025](../../spec/13-ui-delta.md)). `ToolForm` ist ein `ChangeNotifier`: ein Objekt, das mit `notifyListeners()` „ich habe mich geändert“ melden kann. Die Seite hört mit `addListener` zu und baut sich neu. Für Textfelder hält `ToolForm` je einen `TextEditingController` (das Flutter-Objekt, das den Text eines `TextField` verwaltet). Controller müssen in `dispose` freigegeben werden, und genau das tut `ToolForm.dispose`. Beim Anlegen vergibt das Formular die Startwerte je Feldart mit einem `switch` (die Auswahl zeigt sichtbar die erste Option als gewählt, Schalter stehen auf `false`, falls kein `defaultValue` gesetzt ist). Der Kern prüft die Werte später **noch einmal** mit `validateValues`; das Formular rät und korrigiert nichts, es wandelt nur `1,5` in `1.5` um (Komma als Dezimaltrenner) und lässt `abc` als Text stehen, damit der Kern den Fehler für genau dieses Feld melden kann:

```dart
// packages/gcw_app/lib/src/tool_form.dart (Ausschnitt aus _raw)
case IntegerFieldKind() || DecimalFieldKind():
  final text = _text[field.id]!.text.trim();
  if (text.isEmpty) return null;
  return num.tryParse(text.replaceAll(',', '.')) ?? text;
```

Leere Zahlenfelder fehlen in `values()`, damit der Startwert oder der Fehler `error_field_missing` greift. Es entsteht nie eine still erfundene `0` ([TOOL-043](../../spec/02-tool.md), [ERR-004](../../spec/06-fehler.md)).

**Sonderfälle der Eingabe.** Bei **Koordinaten** wählt der Renderer Teilfelder nach dem gewählten Format (`coordinateFormats`, `parts`); ein neues Format bringt seine Teilfelder als Daten mit und braucht keine Änderung an dieser Stelle ([Kapitel 23](23-coord-multitool.md)). Das Standardformat stammt aus den Einstellungen und gilt nur, wenn noch kein Wert gespeichert ist ([STATE-035](../../spec/03-zustand.md), [Kapitel 08](08-ui-tabs-menue.md)). Bei **Einheiten** hängt die Liste der Einheiten von der gewählten Kategorie ab; wechselt die Kategorie, setzt `ToolForm.pick` die abhängigen Einheitenfelder auf ihre erste Einheit zurück. Der Dropdown-Schlüssel enthält den Wert (`field:<id>.<wert>`), damit Flutter das Feld neu aufbaut, wenn der Wert von außen wechselt.

**Zielbild-Ergänzungen.** Eingabefelder haben den Einfügen-Knopf und den Löschen-Knopf (je 48 dp, [Abschnitt 9](#9-zwischenablage); im Prototyp vorhanden). Das Zielbild ergänzt die einklappbare Karte „Einstellungen“ ([Abschnitt 12](#12-tool-einstellungen)). Beides gehört in den Baustein, nicht ins Tool.

**So setzt du es um (neue Feldart).** Das kommt selten vor, ist aber die Probe für das Erweiterungsprinzip. Der Compiler führt dich: (1) Lege in `fields.dart` eine neue Unterklasse von `FieldKind` an. (2) Ergänze `validateValues`, die Prüfung im Kern. (3) Ergänze `buildField` und die Anfangs- und Rohwert-Fälle in `ToolForm`. (4) Ergänze den Fall in `fieldSchema` im Server (OpenAPI, [BUILD-015](../../spec/09-build-server.md)). (5) Schreibe einen Test. Jedes `switch` über `FieldKind` ist erschöpfend; das steht ausdrücklich im Kopfkommentar von `fields.dart`. Ein `enum` statt einer `sealed class` wäre unzulässig ([UI-023](../../spec/05-ui.md)). Für **ein neues Tool mit bestehenden Feldarten** brauchst du das alles nicht: Du schreibst nur die `FieldSpec`-Zeilen. Wer wissen will, ob ein Tool seine Felder korrekt rendert, hat den generischen Test in [`field_renderer_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/test/field_renderer_test.dart): Er öffnet jedes Tool und sucht für jedes Feld das Widget mit dem Schlüssel `field:<id>`.

Falsch und richtig im Vergleich:

```dart
// Nicht konform: Feld-Widget im Tool (verletzt UI-007, UI-023)
Widget build(BuildContext context) => TextField(controller: _input);
// Konform: Feld nur beschreiben, der Renderer wählt das Widget
FieldSpec('input', 'rotation_rot13.input', TextFieldKind(multiline: true)),
```

## 6. Fehler am Feld (UI-025)
Ein Fehler ist in einer guten Oberfläche nicht dasselbe wie „es ging etwas schief“. Gibt die Nutzerin bei der Division den Nenner 0 ein, soll die App sagen **welches** Feld das Problem ist. Die Architektur trennt dazu zwei Aufgaben: Die **Logik** meldet den Fehler typisiert und nennt das Feld, die **Oberfläche** entscheidet, wie sie das zeigt ([ERR-006](../../spec/06-fehler.md), [Kapitel 40](40-fehler.md)).

Auf der Seite der Logik sieht das so aus. Ein erwarteter Fehler wird als `Err` **zurückgegeben**, nicht geworfen und nie als stille Null versteckt ([ERR-002](../../spec/06-fehler.md), [ERR-004](../../spec/06-fehler.md)). Der Fehler trägt einen stabilen Textschlüssel und, im Feld `fields`, die ID des betroffenen Eingabefelds:

```dart
// packages/gcw_core/lib/tools/math/divide/run.dart
@override
Result<ToolOutput> run(DivideModel model, RunContext ctx) {
  if (model.denominator == 0) {
    return const Err(
      AppException('error_divide_by_zero', fields: {'field': 'denominator'}),
    );
  }
  return Ok(NumberOutput(model.numerator / model.denominator));
}
```

Auch die zentrale Prüfung des Kerns (`validateValues`) arbeitet so. Sie meldet **genau einen** Fehler pro Lauf, etwa `error_field_missing` oder `error_field_integer`, und trägt ebenfalls `fields: {'field': <id>}`. Dadurch markiert die Oberfläche auch fehlerhafte Eingaben desselben Feldes, ohne dass ein Tool davon wissen muss.

Auf der Seite der Oberfläche liest `ToolPage` die Feld-ID aus dem Fehler und reicht den Fehlercode **nur an dieses Feld** weiter ([UI-025](../../spec/05-ui.md)). Der Renderer übersetzt den Code über den Textkatalog und zeigt ihn als Fehlertext am Feld:

```dart
// packages/gcw_app/lib/src/tool_page.dart (Ausschnitt aus _buildForm)
// Welches Feld hat der Kern beanstandet? Nur dieses wird markiert.
final runError = _session.controller.state.error;
final errorField = runError?.fields['field'];
// …
buildField(FieldRenderContext(
  field: field, form: _form, locale: locale,
  errorCode: errorField == field.id ? runError!.code : null,
)),
```

```mermaid
%% caption: Ein Fehler der Logik erscheint am Feld und im Ergebnisbereich.
sequenceDiagram
  participant N as Nutzerin
  participant P as ToolPage
  participant K as Kern run
  participant R as buildField
  participant V as GcwResultView
  N->>P: Run mit Nenner 0
  P->>K: runValues
  K-->>P: Err error_divide_by_zero, field denominator
  P->>R: errorCode nur für Feld denominator
  R-->>N: Fehlertext am Feld
  P->>V: error
  V-->>N: Fehlerkarte im Ergebnis
```

Das Ergebnis ist zweifach sichtbar: Das Feld bekommt den roten Rahmen mit Text, und im Ergebnisbereich steht dieselbe Meldung in einer Fehlerkarte. Die Sprache wechselt dabei mit der App, denn der Fehler trägt nur den Schlüssel:

!shots[proto](proto-divide-error "Fehler am Feld Denominator und in der Ergebniskarte"; proto-divide-error-de "Dieselbe Seite auf Deutsch, der Fehlertext kommt aus dem Textkatalog")
!shot[proto](proto-sequence-error "Zahlenfolge, Position 1.5 ergibt den Fehler Please enter a whole number am Feld")

Jede Feldart zeigt den Feldfehler ([UI-025](../../spec/05-ui.md)). Text, Zahl, Koordinate und Dropdown (Auswahl, Einheit, Alphabet) haben ein eigenes `errorText` an der Umrandung. Der Schalter `FlagFieldKind`, die Segmente von `ChoiceFieldKind` und die Mehrfachauswahl haben keins; für sie setzt `_withError` in `field_renderer.dart` den Fehlertext in der Fehlerfarbe des Themes unter das Widget. Gelöst ist das im Renderer, nicht im Tool.

Falsch und richtig im Vergleich:

```dart
// Nicht konform: Fehler verschlucken und Standardwert liefern (verletzt ERR-004)
if (model.denominator == 0) return Ok(NumberOutput(0));
// Konform: typisierter Fehler mit Feld-ID, die UI entscheidet (ERR-002, UI-025)
if (model.denominator == 0) {
  return const Err(AppException('error_divide_by_zero', fields: {'field': 'denominator'}));
}
```

**So setzt du es um.** (1) Gib im Tool einen `Err(AppException('error_<name>', fields: {'field': '<fieldId>'}))` zurück, sobald ein Wert fachlich nicht passt. (2) Lege den Text `error_<name>` im Textkatalog des Tools an (Englisch ist Pflicht, [Kapitel 50](50-i18n.md)). (3) Schreibe einen Test, der den **Code** prüft (`runErr(...).code`), nicht den Text ([TEST-007](../../spec/08-tests.md)); für die UI genügt `field_renderer_test.dart` nach dem Muster „Division: Fehler markiert das Feld“. Unerwartete Fehler (Programmfehler) fängt dagegen der globale Fehlerabfang ab; das steht in [Kapitel 40](40-fehler.md).

## 7. Ergebnis und Zahlenformat (UI-018, UI-026)
Die Logik liefert **Daten**, nicht Widgets. Das Ergebnis ist ein `ToolOutput`, eine `sealed class` mit vier Varianten: `TextOutput`, `NumberOutput`, `TableOutput` (Spaltenköpfe als Textschlüssel, Zeilen als Text) und `SectionsOutput` (mehrere benannte Ausgaben, Beispiel in Abschnitt 7.1). Die UI zeichnet es ([UI-018](../../spec/05-ui.md), [ADR-0020](../../adr/ADR-0020-ausgabe-vertrag.md)). Dadurch kann derselbe Rückgabewert im Server als JSON und in der App als Karte erscheinen ([P2](../../anforderungen.md)).

```dart
// packages/gcw_app/lib/src/result_view.dart (Text für Kopieren und Verlauf)
String formatToolOutput(ToolOutput output) => switch (output) {
  TextOutput(:final value) => value,
  NumberOutput(:final value) => formatNumber(value),
  TableOutput(:final rows) => rows.map((r) => r.join('\t')).join('\n'),
  SectionsOutput(:final sections) =>
    sections.isEmpty ? '' : formatToolOutput(sections.first.output),
};
```

**Warum rundet die UI und nicht der Kern?** Weil Rechnen mit Kommazahlen im Computer unscharf ist. `100 °C` in Fahrenheit ergibt in `double` den Wert `212.00000000000003`. Der Kern gibt diesen exakten Rechenwert weiter (der Server schreibt ihn so ins JSON), denn jede Rundung dort würde eine Entscheidung für alle Nutzer treffen. Wie viele Stellen man **sieht**, ist Darstellung und gehört deshalb in die UI. Die Regel lautet: höchstens 12 gültige Stellen, ohne Nullen am Ende ([UI-026](../../spec/05-ui.md)):

```dart
// packages/gcw_app/lib/src/result_view.dart
String formatNumber(num value) => displayNumber(value);

// packages/gcw_core/lib/src/output.dart (flutterfrei im Kern)
String displayNumber(num value) {
  if (value is int) return '$value';
  if (value.isNaN || value.isInfinite) return '$value';
  if (value == value.roundToDouble() && value.abs() < 1e15) {
    return value.toInt().toString();
  }
  final text = value.toStringAsPrecision(12);
  if (text.contains('e')) return text;
  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}
```

| Rohwert aus dem Kern | Anzeige | Grund |
|---|---|---|
| `212.00000000000003` | `212` | zwölf gültige Stellen ergeben `212.000000000`, Nullen am Ende entfallen |
| `55` (int) | `55` | ganze Zahl, keine Änderung |
| `0.5` | `0.5` | keine Nullen am Ende |
| `299792458.0` | `299792458` | ganze Zahl, keine Nachkommastelle |

Die Anzeige in der Karte ist ein `SelectableText`, die Nutzerin kann also Teile markieren und kopieren. Fehler erscheinen als Karte in der Fehlerfarbe des Themes (`errorContainer`) mit dem übersetzten Text; kennt der Katalog den Schlüssel nicht, steht der Schlüssel selbst da, damit man das Problem sieht und nicht eine leere Fläche.

!shots[proto](proto-unit-converter "100 Grad Celsius ergibt 212 Grad Fahrenheit, ohne Rundungsartefakte"; proto-family-result "Fibonacci, n gleich 10 ergibt 55")

**Zielbild.** Die Ergebniskarte erhält einen Kopierknopf (fester Testschlüssel `gcw_copy`, [UI-24](../../../ui/doc/spec/04-ui-kit.md)), der in System- und App-Zwischenablage schreibt ([Abschnitt 9](#9-zwischenablage)), und bei langen Ergebnissen eine angeheftete Zeile, damit das Kopieren beim Scrollen erreichbar bleibt ([UI-005](../../spec/05-ui.md)). **Im Prototyp** hat jeder Abschnitt von `GcwResult` den Kopierknopf ([Kapitel 31](31-zwischenablage.md)); die angeheftete Zeile fehlt. Bei langsamen Läufen zeigt die `GcwRunArea` inline Fortschritt und Abbrechen ([UI-020](../../spec/05-ui.md), [Kapitel 45](45-jobs.md)); diesen Teil beschreibt das Jobs-Kapitel.

**So setzt du es um.** Gib im Tool `Ok(TextOutput(...))` oder `Ok(NumberOutput(...))` zurück und runde nicht. Willst du ein anderes Zahlenformat für alle Tools, änderst du `displayNumber` in `output.dart` an einer Stelle. Ein Test für die Rundung steht in `field_renderer_test.dart` („Einheiten“).

### 7.1 Zwei Ausgaben und eine sortierbare Tabelle: ROT-13

ROT-13 zeigt im Prototyp zur Anschauung **zwei** Ausgaben: das Ergebnis als Text und darunter eine Tabelle mit allen 26 Rotationen (Verschiebung 0 bis 25). Das hilft bei Rätseln, wenn man nicht weiß, um wie viel verschoben wurde. Der Kern liefert dafür reine Daten:

```dart
// packages/gcw_core/lib/tools/crypto/rotation_rot13/codec.dart
SectionsOutput _output(String input) => SectionsOutput([
  (labelKey: 'result', output: TextOutput(rotate13(input))),
  (labelKey: 'rotation_rot13.all_rotations', output: allRotations(input)),
]);

TableOutput allRotations(String input) => TableOutput(
  ['rotation_rot13.col_shift', 'rotation_rot13.col_text'],
  [for (var shift = 0; shift < 26; shift++) ['$shift', rotate(input, shift)]],
);
```

`(labelKey: …, output: …)` ist ein **Record**: ein kleines Wertepaar mit Namen, ohne eigene Klasse. Die Spaltenköpfe sind Textschlüssel aus dem Textkatalog des Tools; übersetzt wird erst in der App. Der Server gibt dieselben Schlüssel unverändert ins JSON ([Kapitel 65](65-server.md)). Encode und Decode liefern dieselbe Form, weil ROT-13 symmetrisch ist.

!wide[proto](proto-tool-medium "Prototyp: ROT-13 mit Ergebnis und Tabelle aller Rotationen")

In der App macht `GcwResultView` daraus Abschnitte eines `GcwResult`: je Ausgabe ein Abschnitt mit eigenem Titel und Kopierknopf, Tabellen als `GcwTable`. Bei mehreren Abschnitten entfällt der Kartentitel „Ergebnis“, sonst stünde er doppelt da.

**Sortieren ist Ansicht, nicht Logik.** Ein Tipp auf einen Spaltenkopf sortiert aufsteigend, der zweite absteigend, der dritte stellt die Originalreihenfolge wieder her. Die Daten des Kerns bleiben dabei unverändert; die Sortierung ist Zustand des Widgets und verfällt beim Neuberechnen. Die Sortierfunktion ist rein und darum einzeln testbar:

```dart
// packages/gcw_app/lib/src/ui_kit/gcw_table.dart (gekürzt)
List<List<String>> sortRows(List<List<String>> rows, int column, GcwSortDirection direction) {
  final numeric = rows.every((r) => num.tryParse(r[column].trim()) != null);
  int compare(List<String> a, List<String> b) => numeric
      ? num.parse(a[column].trim()).compareTo(num.parse(b[column].trim()))
      : a[column].toLowerCase().compareTo(b[column].toLowerCase());
  final sign = direction == GcwSortDirection.ascending ? 1 : -1;
  final indexed = [...rows.indexed]..sort((a, b) {
    final byValue = compare(a.$2, b.$2) * sign;
    return byValue != 0 ? byValue : a.$1.compareTo(b.$1); // stabil
  });
  return [for (final (_, row) in indexed) row];
}
```

Zwei Punkte werden leicht übersehen. Eine Spalte gilt nur als Zahl, wenn **jede** Zelle eine Zahl ist; als Text sortiert stünde „10“ vor „9“. Und Darts `List.sort` ist nicht stabil, gleiche Werte könnten also die Plätze tauschen. Deshalb entscheidet bei Gleichstand die Originalposition (`rows.indexed` liefert Paare aus Index und Zeile). Tests: „sortRows: numerisch, stabil, absteigend“ und „ROT-13: zweite Ausgabe ist eine sortierbare Tabelle“ in `ui_kit_test.dart`, dazu die Tabelle im Logiktest `rot13_test.dart`.

Das ist bewusst nur der erste Schritt zur konfigurierbaren Tabelle des Zielbilds (Spaltenauswahl, Filter, Export: [Katalog GcwTable](56-objektkatalog.md)).

### 7.2 Die Lauf-Fläche `GcwRunArea` (Review R6, Schritt 5a)

> **Änderung (Review R6):** Neu. Verbindlich: [RUN-025](../../spec/19-lauf.md) bis [RUN-027](../../spec/19-lauf.md), [RUN-032](../../spec/19-lauf.md), [ADR-0044](../../adr/ADR-0044-einheitlicher-lauf-vertrag.md). Wie ein Lauf entsteht, steht in [Kapitel 45](45-jobs.md); hier steht nur, **was du auf der Tool-Seite siehst**.

Unter den Eingabefeldern liegt **eine** Fläche für alles, was mit dem Rechnen zu tun hat: [`run_area.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/run_area.dart). Sie liegt **inline** im Ergebnisbereich, es gibt keinen Dialog. Kein Tool baut eine eigene Fortschrittsanzeige (RUN-025). Das Widget kennt weder Tool noch Controller. Es bekommt den `RunState` und die Betriebsart und meldet nur „Berechnen“ und „Abbrechen“ nach oben.

| Zustand (`RunPhase`) | Was du siehst | Testschlüssel |
|---|---|---|
| `idle` | nichts; unter `manual` der Knopf „Berechnen“ | `run` |
| `running` (jünger als 500 ms) | **nichts Neues**, das alte Ergebnis bleibt stehen (kein Flackern bei schnellen Tools) | – |
| `runningVisible` (ab 500 ms) | Fortschrittskarte: Balken, Zähler, „Abbrechen“; ein Teilergebnis, falls das Tool eines liefert | `run.progress`, `cancel` |
| `done` | das Ergebnis (Abschnitt 7), darunter ggf. Aktionsknöpfe „In … öffnen“ ([Kapitel 35](35-navigation.md), Abschnitt 11) | – |
| `error` | der Fehler als Karte ([Kapitel 40](40-fehler.md)) | – |
| `cancelled` | wie `idle`, aber **nur nach „Abbrechen“ durch dich**; bricht eine neue Eingabe den Lauf ab, bleibt das alte Ergebnis stehen | – |
| `stale` (nur `manual`) | altes Ergebnis auf 60 % abgedimmt, aber lesbar und kopierbar, darüber „veraltet“ | `run.stale` |

**Der Balken.** Kennt das Tool die Gesamtzahl (`ctx.progress(3, 10)`), ist der Balken **bestimmt** und der Text lautet `3 / 10 · 30 %`. Kennt es sie nicht (`ctx.progressIndeterminate()`, `total == null`), läuft der Balken **unbestimmt** und zeigt nur die Zahl. Die Karte ist eine Spalte statt einer Zeile, damit bei Textskala 3,0 und 360 dp nichts überläuft.

**Auto wird Manuell.** Rechnet ein `auto`-Tool zweimal hintereinander ≥ 500 ms (oder einmal ≥ 2 s), schaltet die **Sitzung** auf `manual` um ([RUN-023](../../spec/19-lauf.md), [RUN-024](../../spec/19-lauf.md)). Die Fläche zeigt dann einen Hinweis (`run.switched`) und den Knopf „Berechnen“. Ein Zurückschalten auf live gibt es **nicht**, auch wenn spätere Läufe schnell sind (Q-33). Die Umschaltung gilt nur für diese **Sitzung** (den Frame im Tab), nie für die Definition: Ein anderer Tab mit demselben Tool beginnt wieder mit `auto`.

**Teilergebnis.** Es erscheint erst ab `runningVisible`, wird vom Endergebnis ersetzt und verschwindet bei „Abbrechen“ (RUN-032).

**Wem gehört der Lauf?** Dem **Tab**, nicht der Seite. Wechselst du den Tab, wird die Seite zerstört, der Lauf läuft weiter. Erst das **Schließen** des Tabs bricht ab ([RUN-016](../../spec/19-lauf.md), [RUN-017](../../spec/19-lauf.md)).

**Tests.** `gcw_app/test/run_area_test.dart` prüft all das mit dem `FakeRunController` (der Test bestimmt den Zustand, keine echte Zeit): Balken bestimmt und unbestimmt, „Abbrechen“, Teilergebnis, Run-Knopf nur unter `manual`, „veraltet“, Auto→Manuell ohne Rückweg, Tab-Besitz, Textskala 3,0 bei 360 dp. Die Zeitlogik (500 ms, Abbruch) prüft der Kern mit `fake_async` ([Kapitel 60](60-tests.md)).
!shots[proto](tool-lauf-fortschritt-bestimmt "Langsamer Zähler läuft: bestimmter Balken mit Zähler, Abbrechen und Teilergebnis"; tool-lauf-manuell-veraltet "Nach geänderter Eingabe: Knopf Run und Hinweis veraltet über dem alten Ergebnis")

### 7.3 Anzeigewert gegen Kopierwert (`display` und `copy`)

Jedes `ToolOutput` hat **zwei** Texte ([OUT-009](../../spec/20-ausgabe-body.md), [Kapitel 12](12-tool-modell.md)):

| Wert | Wofür | Beispiel (erfunden, zur Illustration) |
|---|---|---|
| `display` | was **du siehst**: Ergebnisfläche, Verlauf (`summary`), Tab-Vorschau; darf gerundet und formatiert sein | `212` |
| `copy` | was **kopiert** wird: der exakte Wert, Kopierknöpfe schreiben nur diesen | `212.0000000001` |

Die Oberfläche zeigt immer `display` (`result_view.dart`), der Kopierknopf bekommt `copy`. So rundet ein Tool die Anzeige, ohne dass dir beim Kopieren Genauigkeit fehlt. Der Verlauf speichert **nur** `display`; den Kopierwert gibt es dort nicht (OUT-009). Der Server liefert in `value` immer `copy` und `display` nur, wenn er abweicht ([OUT-008](../../spec/20-ausgabe-body.md)). Dateien (`BinaryOutput`) haben kein `copy` (`null`), nur eine kurze Beschreibung als `display` ([Kapitel 26](26-dateien-bilder-teilergebnisse.md)). Tests: `result_display_copy_test.dart` („NumberOutput: zeigt 212, kopiert den exakten Wert“, „TextOutput mit abweichendem display: Anzeige ≠ Kopie“).

## 8. Verlauf (STATE-015)
Der **Verlauf** ist die Liste älterer Stände eines Tools. Er entsteht nicht bei jeder Eingabe, sondern erst, wenn die Nutzerin das Tool verlässt oder schließt ([STATE-015](../../spec/03-zustand.md)). Das hat einen praktischen Grund: Ein Eintrag pro Tastendruck würde den Verlauf in Sekunden mit Zwischenständen füllen und den Speicher belasten.

**Was die Nutzerin sieht (Zielbild).** Das Verlauf-Ziel der Aktionsleiste öffnet „Verlauf · <Toolname>“. Jede Zeile zeigt die erste Eingabezeile (fett, höchstens 28 Zeichen), darunter klein den Zeitpunkt und, falls das Tool sie liefert, eine Kurzangabe wie „Verschiebung 3“ ([APP-119, APP-120](../../../ui/doc/spec/05-app-rahmen.md)). Tippen auf eine Zeile sichert zuerst den aktuellen Stand (`beforeRestore`), stellt dann die Eingaben des Eintrags im **selben** Tool wieder her und zeigt „Eingabe wiederhergestellt“ ([APP-121](../../../ui/doc/spec/05-app-rahmen.md)). Ohne Einträge steht ein erklärender Text statt einer leeren Fläche. „Verlauf löschen“ löscht den Verlauf dieses Tools ohne Rückfrage; der letzte Stand für „Fortsetzen“ bleibt ([APP-122, APP-123](../../../ui/doc/spec/05-app-rahmen.md)).

!shots[ui](sheet-verlauf-handy "Verlauf-Sheet mit Zeilen und dem Knopf Verlauf löschen"; tool-caesar-web "Web: Verlauf als Seitenpanel rechts neben dem Tool")
!shot[proto](proto-history "Eigene Verlaufsseite mit Einträgen aller Tools")

**Wann entsteht ein Eintrag?** Die UI-Spezifikation nennt fünf Anlässe, die die Architektur übernimmt ([Zustandsregeln ST-63 bis ST-67](../../../ui/doc/spec/06-zustand.md)): Tool verlassen (`leave`), Tab schließen (`tabClosed`), ausdrückliches Speichern (`explicit`), Zurücksetzen (`beforeReset`) und Wiederherstellen (`beforeRestore`). Nie entsteht ein Eintrag für ein unberührtes Tool (`isPristine`), beim bloßen Öffnen oder bei Tools ohne Felder ([ST-68, ST-61](../../../ui/doc/spec/06-zustand.md)). Ist ein Stand identisch mit einem vorhandenen, wandert der vorhandene Eintrag nach vorn, es entsteht kein zweiter ([ST-71](../../../ui/doc/spec/06-zustand.md)).

**Im Prototyp** setzt `ToolPage` das in `_saveOnLeave` um. Es läuft in `dispose` (die Seite wird ausgehängt) und wenn die App pausiert. Das Flag `_savedOnLeave` verhindert doppeltes Speichern, und ein Tool ohne Eingabe, Ergebnis und Fehler schreibt nichts:

```dart
// packages/gcw_app/lib/src/tool_page.dart
Future<void> _saveOnLeave() async {
  if (_savedOnLeave) return;
  _savedOnLeave = true;
  // Tab-Stand immer melden, damit ein Neustart ihn hat.
  widget.onSnapshot?.call(_form.snapshot());

  final state = _session.controller.state;
  final output = state.output;
  final error = state.error;
  if (!_form.hasInput && output == null && error == null) return;
  final onSaved = widget.onSaved;
  if (onSaved == null) return;
  final text = output == null ? (error?.code ?? '-') : formatToolOutput(output);
  await onSaved(HistoryEntry(
    id: widget.services.newId(), toolId: widget.entry.id, at: widget.services.now(),
    summary: text.length > 80 ? '${text.substring(0, 80)}…' : text,
    values: _form.snapshot(),
  ));
}
```

Beachte `values: _form.snapshot()`: Das ist der Stand für den Verlauf ([STATE-003](../../spec/03-zustand.md)). Der Aufrufer `onSaved` ist im Rahmen `TabHost._saveHistory`: Er schreibt über `HistoryStore.add` den Eintrag und erhöht den Nutzungszähler ([Kapitel 06](06-ui-start-listen.md), Abschnitt „Häufig“).

```mermaid
%% caption: Wann ein Verlaufseintrag im Prototyp entsteht und wohin er geht.
sequenceDiagram
  participant N as Nutzerin
  participant P as ToolPage
  participant H as TabHost
  participant S as HistoryStore
  participant K as KeyValueStore
  N->>P: Verlässt das Tool
  P->>P: dispose ruft saveOnLeave
  P->>P: nichts eingegeben, dann Ende
  P->>H: onSaved HistoryEntry
  H->>S: add
  S->>K: Eintrag und Index schreiben
  H->>H: usage.increment
  H-->>N: Verlauf aktualisiert
```

```dart
// packages/gcw_app/lib/src/history.dart (Ausschnitt aus HistoryStore.add)
final record = jsonEncode({'v': 1, 'data': entry.toJson()});
await _store.writeString(_recordKey(entry.id), record);
final previous = _index ??=
    await _store.readStringList(_indexKey) ?? const [];
final ids = [entry.id, ...previous.where((id) => id != entry.id)];
// Keine Mengen- oder Größengrenze (Maintainer-Entscheid): nichts wird gekürzt.
await _store.writeStringList(_indexKey, ids);
_index = ids;
```

Ein Eintrag liegt als **eigener Datensatz** unter einem eigenen Schlüssel, die Reihenfolge steht in einem kleinen Index. Das ist die Antwort der Architektur auf das „gigantische JSON-File“ ([U2](../../anforderungen.md), [STATE-007](../../spec/03-zustand.md)): Wächst der Verlauf, wächst nicht ein einziger Text, sondern die Zahl kleiner Datensätze. Das Wiederöffnen erledigt `TabHost._openHistory`: Es öffnet die Verlaufsseite, nimmt den gewählten Eintrag entgegen und öffnet das Tool mit den alten Werten als Startwerte ([`history_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/history_page.dart), `Navigator.pop(entry)`).

**Prototyp und Zielbild beim Verlauf.** Schlüssel und Pause-Verhalten setzt der Prototyp nach Spezifikation um (STATE-038); offen sind Darstellung und Wiederherstellen:

| Punkt | Prototyp | Zielbild / Spezifikation |
|---|---|---|
| Darstellung | eigene Seite, alle Tools gemischt | Sheet, Dialog oder Panel, je Tool ([APP-118](../../../ui/doc/spec/05-app-rahmen.md)) |
| Wiederherstellen | öffnet das Tool neu mit den alten Werten | stellt die Werte im selben Tool wieder her ([APP-121](../../../ui/doc/spec/05-app-rahmen.md)) |
| Umfang | keine Obergrenze für Einträge oder Größe | keine feste Obergrenze; Aufräumen nach Einstellung `keepDays`/`keepEntries` ([STATE-041](../../spec/03-zustand.md); STATE-010 ENTFALLEN) |
| Schlüssel | `v1/history/index`, `v1/history/<id>` mit `{v, data}` | `v1/history/<id>` mit Umschlag `{"v", "data"}` ([STATE-006, STATE-008](../../spec/03-zustand.md)) |
| Speichern bei App-Pause | nur Tab-Stand, kein Verlaufseintrag | nein: Bei Pause schreibt der Host offene Änderungen, aber ein Verlaufseintrag entsteht dabei nicht ([ST-68](../../../ui/doc/spec/06-zustand.md), [STATE-022](../../spec/03-zustand.md)) |
| Tabs | Eintrag beim Aushängen der Seite | bei Tabs nur beim Schließen ([ST-63, ST-64](../../../ui/doc/spec/06-zustand.md)) |

Für ein Zielprojekt gilt die Spezifikation. Der Test `history_test.dart` prüft Schlüssel und kaputte Datensätze.

> **Änderung (Review R6):** Der Verlauf hat keine feste Obergrenze mehr (früher 1000 Einträge und 512 KiB). Stattdessen räumen zwei Einstellungen auf: `keepDays` (Einträge älter als X Tage entfallen) und `keepEntries` (nur die neuesten Y bleiben), `0` = aus; Standard (Annahme) 30 Tage / 0 Einträge. Das geschieht beim App-Start und nach einer Änderung der Einstellung ([STATE-041, STATE-042](../../spec/03-zustand.md)). Scheitert das Schreiben technisch (Speicher voll), kommt ein typisierter Fehler und nichts wird verschluckt ([ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)).

**So setzt du es um.** Als Tool-Autor musst du nichts tun: Alle Felder in `fields` landen automatisch im Verlauf. Willst du eine Kurzangabe in der Zeile („Verschiebung 3“), liefert das Tool sie im Zielbild als Teil seiner Vorschau ([STATE-003](../../spec/03-zustand.md), `preview`). Wer den Verlauf selbst ändert, ändert `history.dart`, nicht die Tool-Ordner.

## 9. Zwischenablage
Mit „Zwischenablage“ ist nicht die des Betriebssystems gemeint, sondern eine **eigene Liste der App**. Sie ergänzt das System-Einfügen und ersetzt es nicht ([D7](../../../ui/doc/spec/ai/ENTSCHEIDUNGEN.md)). Der Grund ist das Web: Dort braucht das Lesen der Systemzwischenablage eine Berechtigung des Browsers. Die App-Zwischenablage liegt im eigenen Speicher, braucht keine solche Berechtigung und funktioniert deshalb auch im Web ([ST-135](../../../ui/doc/spec/06-zustand.md)).

**Im Prototyp** gibt es die App-Zwischenablage (`ClipboardService` im Kern), das eigene Kontextmenü mit „Zwischenablage…“ inklusive Rechtsklick im Web und den Kopierknopf am Ergebnis. Konzept und Code erklärt [Kapitel 31](31-zwischenablage.md) ([STATE-039](../../spec/03-zustand.md), [UI-027](../../spec/05-ui.md)). Der Editor `clipboard_editor` fehlt im Prototyp.

**Was die Nutzerin sieht.** An Eingabefeldern gibt es einen sichtbaren Einfügen-Knopf. Langes Drücken (Handy) oder Rechtsklick (Web) öffnet das Kontextmenü mit Ausschneiden, Kopieren, Einfügen und dem Eintrag „Zwischenablage…“ ([UI-74](../../../ui/doc/spec/04-ui-kit.md)). Er öffnet ein Sheet mit „Aus der Geräte-Zwischenablage“ und darunter den gemerkten Einträgen mit Datum; über „Bearbeiten…“ erreicht man die eigene Seite `clipboard_editor`, in der man Einträge ansehen, ändern und löschen kann ([APP-175](../../../ui/doc/spec/05-app-rahmen.md), [UIX-SCR-006](../../spec/ui/23-bildschirme.md)).

!shots[ui](zwischenablage-sheet-handy "Sheet Zwischenablage über einem Eingabefeld"; zwischenablage-editor-handy "Editor mit Speichern und Abbrechen")

**Wie die Architektur es umsetzt.** Jede Kopieraktion des UI-Kits geht über **einen** Dienst, `ClipboardService.copy`, der in die System- und in die App-Zwischenablage schreibt ([UI-79](../../../ui/doc/spec/04-ui-kit.md)). Der Dienst ist reines Dart (`core/clipboard/`, [ST-131](../../../ui/doc/spec/06-zustand.md)) und bekommt die Plattform über einen Adapter und die Fähigkeitsstufe ([UI-44](../../../ui/doc/spec/04-ui-kit.md)). Die wichtigsten Regeln:

| Regel | Inhalt | Quelle |
|---|---|---|
| Aufbewahrung | Aufräumen nach `keepDays` (Standard 7 Tage) und `keepEntries` (Standard 0 = aus), beides einstellbar; keine feste Obergrenze | [STATE-030](../../spec/03-zustand.md), [ST-133](../../../ui/doc/spec/06-zustand.md) |
| Einfügen | ein Wert aus der Systemzwischenablage wird im Moment des Einfügens in die App-Zwischenablage übernommen | [STATE-039](../../spec/03-zustand.md) |
| Datenschutz | Eingaben gelten als öffentlich, die Einträge liegen unverschlüsselt | [ST-137](../../../ui/doc/spec/06-zustand.md) |
| Verlauf | der Editor ist unberührt und erzeugt keinen Verlaufseintrag | [ST-136](../../../ui/doc/spec/06-zustand.md) |

> **Änderung (Review R6):** Keine Größen- und Mengenlimits mehr in der App-Zwischenablage (früher 10 Einträge, 20 KB je Eintrag), stattdessen Aufräumen nach den Einstellungen `keepDays` (Standard 7) und `keepEntries` (Standard 0 = aus, Annahme); eingefügte Systemwerte werden sofort übernommen; kein Sonderfall für Passwortfelder, weil Eingaben öffentlich sind ([ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)).

```mermaid
%% caption: Jede Kopieraktion geht über einen Dienst und schreibt in zwei Zwischenablagen.
flowchart TB
  Knopf["Kopierknopf im Baustein"] --> Svc["ClipboardService.copy"]
  Svc --> Sys["System-Zwischenablage über Adapter"]
  Svc --> Sens{"Passwortfeld"}
  Sens -->|"nein"| App["App-Zwischenablage im Speicher"]
  Sens -->|"ja"| Skip["nicht gemerkt"]
  App --> Prune["Aufräumen: Tage, Anzahl"]
```

Wo genau die Liste im Speicher liegt, legt die Architektur-Spezifikation nicht ausdrücklich fest: [STATE-030](../../spec/03-zustand.md) regelt die Grenzen, [STATE-029](../../spec/03-zustand.md) den Bereich `v1/tool_data/shared/<art>` für geteilte Nutzerdaten. Ob die Zwischenablage dort liegt, ist **unverifiziert**; die UI-Spezifikation nennt `data.clipboard.items` ([ST-131](../../../ui/doc/spec/06-zustand.md)), ihre Schlüsselform wurde durch [DELTA-001](../../spec/13-ui-delta.md) ersetzt.

**So setzt du es um.** Ein Tool, das Text ausgibt, nutzt die Ergebniskarte und bekommt den Kopierknopf kostenlos. Ein Tool darf nicht selbst `Clipboard.setData` aufrufen, weil dann die App-Zwischenablage umgangen würde. Ein Eingabefeld bekommt den Einfügen-Knopf vom Baustein.

## 10. Teilen per Link und QR-Code
Mit „Teilen“ gibt die Nutzerin einen Stand weiter: als **Link**, als **QR-Code** oder als **Text** („Eingabe → Ergebnis“). Das Teilen-Sheet hat oben ein Segment dieser drei Möglichkeiten; beim ersten Öffnen ist „QR-Code“ gewählt, danach gilt die letzte Wahl der Sitzung ([APP-124](../../../ui/doc/spec/05-app-rahmen.md)).

!shots[ui](sheet-teilen-link-handy "Teilen als Link, die Adresse steht vollständig im Kasten"; sheet-teilen-qr-handy "Teilen als QR-Code mit dem Schalter Eingaben mitsenden")

**Aufbau des Links.** Ein Link hat die Form `https://gcwizard.net/tool/<id>?<feld>=<wert>…` ([NAV-003](../../spec/04-navigation.md), [APP-125](../../../ui/doc/spec/05-app-rahmen.md)). Dieselbe Adresse funktioniert im Browser (das Tool öffnet vorausgefüllt) und, wenn die App installiert ist, in der App ([P3](../../anforderungen.md), [Kapitel 35](35-navigation.md)).

| Bestandteil | Bedeutung | Regel |
|---|---|---|
| `/tool/<id>` | Tool-ID (stabil, Alias möglich) | [NAV-002](../../spec/04-navigation.md), [STATE-001](../../spec/03-zustand.md) |
| `?<feld>=<wert>` | Eingaben, jeweils Feld-ID und Wert | [NAV-003](../../spec/04-navigation.md) |
| nicht enthalten | Felder mit Standardwert, nicht teilbare Felder | [APP-125](../../../ui/doc/spec/05-app-rahmen.md) |
| nie enthalten | lokale Parameter `_tab` und `_resume` | [NAV-007](../../spec/04-navigation.md) |
| Grenze | mehr als 8000 Zeichen oder zu groß für einen QR-Code: Hinweis, Link ohne Eingaben | [APP-129](../../../ui/doc/spec/05-app-rahmen.md) |

Der Schalter „Eingaben mitsenden“ (Standard an) entfernt bei „aus“ den Teil nach dem Fragezeichen aus Link und QR-Code ([APP-128](../../../ui/doc/spec/05-app-rahmen.md)). Die Knöpfe „Link kopieren“ und „Teilen …“ stehen darunter; fehlt die Fähigkeit `share`, ist „Teilen …“ deaktiviert und nennt den Grund ([APP-130](../../../ui/doc/spec/05-app-rahmen.md), [Kapitel 08](08-ui-tabs-menue.md), Abschnitt Capabilities).

```mermaid
%% caption: Welche Felder in den Teilen-Link kommen.
flowchart TB
  Snap["ToolForm.snapshot"] --> F2{"Feld teilbar"}
  F2 -->|"nein"| Drop2["weglassen"]
  F2 -->|"ja"| F3{"Wert gleich Standardwert"}
  F3 -->|"ja"| Drop3["weglassen"]
  F3 -->|"nein"| Query["als Query anhängen"]
  Query --> Len{"länger als 8000 Zeichen"}
  Len -->|"ja"| Hint["Hinweis, Link ohne Eingaben"]
  Len -->|"nein"| Link["Link und QR-Code"]
```

> **Änderung (Review R6, Schritt 5b):** Der Prototyp hat jetzt einen **Teilen-Dialog** ([`share_dialog.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/share_dialog.dart), [`buildToolLink`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/deeplink.dart)). Die Option „QR-Code“ erscheint nur, wenn der Link höchstens **`qrMaxBytes` = 1.000 Bytes** (UTF-8) hat (ANNAHME A-42, [NAV-032](../../spec/04-navigation.md)). Die Zahl ist absichtlich klein: Die harte Kapazität eines QR-Codes der größten Version (V40-L, Byte-Modus) ist 2.953 Bytes, aber ein so dichter Code lässt sich mit einer Handykamera schlecht lesen. Der QR wird im Prototyp **nicht gezeichnet** (Platzhalter, keine Abhängigkeit), „Teilen“ heißt dort kopieren; ob 1.000 auf echten Geräten gut lesbar ist, ist nicht geprüft (Q-31 offen). Ein Link enthält nie Dateien oder Verweise darauf ([NAV-038](../../spec/04-navigation.md)).

**Im Prototyp bis R5** gab es kein Teilen-Sheet und keinen QR-Code. Es gibt aber die **Gegenrichtung**: das Lesen eines Links. `parseToolLink` zerlegt eine Adresse in Tool-ID, optionales Familienmitglied und Eingabewerte. Sie ist eine reine Funktion ohne Oberfläche und deshalb leicht testbar ([`deeplink_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/test/deeplink_test.dart)):

```dart
// packages/gcw_app/lib/src/deeplink.dart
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

Der Rahmen ruft sie nach dem ersten Zeichnen auf (`addPostFrameCallback`, erst dann gibt es einen fertigen Baum) und öffnet das Tool mit den Werten aus dem Link als Startwerte der `ToolForm` (`_openFromLink` in `tab_host.dart`). Die QR-Bibliothek, die das Zielbild braucht, legt die Architektur nicht fest; sie müsste nach [Q4](../../anforderungen.md) hinter einem eigenen Wrapper stehen (unverifiziert, kein Eintrag in [ADR-0011](../../adr/ADR-0011-abhaengigkeiten.md) für das Erzeugen von QR-Codes).

**Prototyp und Zielbild bei Links.** Der Prototyp übernimmt **alle** Query-Parameter als Startwerte, auch `_tab` und `_resume`. Das ist unschädlich, weil `ToolForm` nur Schlüssel annimmt, die das Tool kennt; die Regel [NAV-007](../../spec/04-navigation.md) (reservierte Parameter) und die Auflösung alter Hash-Links ([NAV-004](../../spec/04-navigation.md)) setzt erst der Router im Zielbild um.

**So setzt du es um.** Für Tool-Autoren gilt: Eine Feld-ID ist Teil des Links und damit **Vertrag**: Wer sie umbenennt, bricht alte Links; dafür gibt es Aliase und Migration ([STATE-001](../../spec/03-zustand.md)). Fange Feld-IDs deshalb nie mit `_` an ([NAV-007](../../spec/04-navigation.md)).

## 11. Sichern und Laden
Mit **Sichern** schreibt die App alle Einstellungen und Daten in eine Datei, mit **Laden** liest sie sie zurück, zum Beispiel auf einem neuen Gerät. Die Seite `settings_saverestore` erreicht man über das Hauptmenü ([APP-159](../../../ui/doc/spec/05-app-rahmen.md), [Kapitel 08](08-ui-tabs-menue.md)). Sie ist im Safe-Mode nutzbar, weil Sichern dann der einzige Weg ist, Eingaben zu retten ([APP-170](../../../ui/doc/spec/05-app-rahmen.md)).

**Im Prototyp** gibt es Sichern und Laden nicht. Die Architektur legt fest ([STATE-020](../../spec/03-zustand.md)), dass die Funktion das **versionierte Record-Format** nutzt: Jeder Datensatz trägt `{"v": <int>, "data": …}` und liegt unter einem Schlüssel `v1/<bereich>/<id>` ([STATE-006, STATE-008](../../spec/03-zustand.md)). Die Sicherung ist unverschlüsselt und weist darauf hin; es gibt keine vertraulichen Werte, die ausgeschlossen werden müssten ([ST-212](../../../ui/doc/spec/06-zustand.md)).

| Aspekt | Regel | Quelle |
|---|---|---|
| Datei | Endung `.gcw`, JSON, Name `gcwizard_<Datum>.gcw`, höchstens 8 MiB | [ST-207, ST-213](../../../ui/doc/spec/06-zustand.md) |
| Bereiche | Einstellungen, Favoriten, Nutzung, Verlauf, Tool-Daten; nie `last`, `session`, `meta` | [ST-209, ST-210](../../../ui/doc/spec/06-zustand.md) |
| Standard beim Sichern | Einstellungen und Favoriten an, Nutzung und Verlauf aus | [ST-214 bis ST-218](../../../ui/doc/spec/06-zustand.md) |
| Laden | erst prüfen und Vorschau je Bereich, dann Rückfrage, dann alles oder nichts | [ST-219 bis ST-222](../../../ui/doc/spec/06-zustand.md) |
| Modus | `replace` oder `merge`, je Bereich definiert | [ST-225 bis ST-228](../../../ui/doc/spec/06-zustand.md) |

```mermaid
%% caption: Laden prüft zuerst und schreibt erst nach der Rückfrage, alles oder nichts.
sequenceDiagram
  participant N as Nutzerin
  participant S as Seite settings_saverestore
  participant B as Backup parse
  participant R as Repositories
  N->>S: Wählt eine .gcw-Datei
  S->>B: parse, schreibt nichts
  B-->>S: Vorschau je Bereich oder Fehler
  S-->>N: Bereiche, Modus, Rückfrage
  N->>S: Bestätigt
  S->>R: apply
  R-->>S: alles geschrieben oder zurückgerollt
  S-->>N: Ergebnis melden
```

Der Grund für „alles oder nichts“ ist einfach: Würde das Laden mittendrin scheitern, hätte die Nutzerin sonst halb alte, halb neue Daten. Deshalb merkt sich `apply` die bisherigen Werte aller betroffenen Schlüssel und schreibt sie bei einem Fehler zurück ([ST-222](../../../ui/doc/spec/06-zustand.md)). Dass die Daten einzeln unter versionierten Schlüsseln liegen, macht die Sicherung einfach: Sie sammelt Schlüssel mit einem Präfix.

**So setzt du es um.** Wer neue Nutzerdaten ablegt, hält sich an das Schlüsselschema `v1/<bereich>/<id>` und den Umschlag; dann sind sie sicher- und ladbar, ohne dass etwas angepasst wird ([STATE-008](../../spec/03-zustand.md)). Siehe [Kapitel 30](30-zustand.md).

## 12. Tool-Einstellungen
Viele Tools haben **Optionen**, die man selten ändert: das Alphabet, die Verschiebung, ob Groß- und Kleinschreibung zählt. Das Zielbild fasst sie in einer **einklappbaren Karte „Einstellungen“** zusammen, die eingeklappt eine Kurzfassung der aktuellen Wahl zeigt („Deutsch · 3“). So bleibt die Seite auf dem Handy übersichtlich, und man sieht trotzdem, was gerade eingestellt ist.

!shots[ui](tool-caesar-handy "Einstellungen zugeklappt mit Kurzfassung"; tool-caesar-einstellungen-handy "Einstellungen aufgeklappt mit Alphabet und Verschiebung")

Der Baustein heißt `GcwSettings` ([UI-Kit §5.2](../../../ui/doc/spec/04-ui-kit.md)). Eingeklappt zeigt er eine Zeile von mindestens 52 dp mit Titel und Kurzfassung ([UI-234](../../../ui/doc/spec/04-ui-kit.md)), ausgeklappt die Kinder und, wenn vorhanden, einen Knopf „Zurücksetzen“ ([UI-235](../../../ui/doc/spec/04-ui-kit.md)). Auf `compact` ist die Karte anfangs zu, ab `medium` offen ([UI-236](../../../ui/doc/spec/04-ui-kit.md)). Es sind keine neuen Daten: Die Optionen sind gewöhnliche Felder (`FieldSpec`) des Tools, nur die Darstellung ist gruppiert. Sie werden wie alle Felder gespeichert, im Verlauf und in Tabs mitgeführt und landen im Link.

**Im Prototyp** stehen alle Felder in einer einzigen Karte, und die Gruppierung gibt es nicht. Die Spezifikation der Architektur beschreibt auch nicht, wie ein Tool Felder der Karte „Einstellungen“ zuordnet. Dass die Zuordnung aus der Definition kommen muss (zum Beispiel über eine Gruppenangabe am Feld), ist naheliegend, aber **unverifiziert**: Weder [TOOL-002](../../spec/02-tool.md) noch [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md) nennen ein solches Feld. Bis das geklärt ist, bleibt die Karte ein Baustein des UI-Kits, den ein Tool nicht selbst benutzt ([UI-006, UI-022](../../spec/05-ui.md)).

Davon zu unterscheiden sind die **App-Einstellungen** für alle Tools, zum Beispiel das Standard-Koordinatenformat oder die Voreinstellungen der Werkzeugfamilien ([APP-169](../../../ui/doc/spec/05-app-rahmen.md)). Sie liegen unter `settings_coordinates` und `settings_tools` und sind in [Kapitel 08](08-ui-tabs-menue.md) beschrieben.

## 13. Merkhilfe: Was gehört wohin?
| Du willst … | Du änderst … | Nicht anfassen |
|---|---|---|
| ein neues Tool mit bekannten Feldarten | `definition.dart` und `run.dart` im Tool-Ordner | `tool_page.dart`, `field_renderer.dart` |
| Encode/Decode anbieten | `codec: true` und `CodecTool` | eigener Schalter im Widget |
| einen Fehler am Feld zeigen | `Err(AppException(…, fields: {'field': id}))` | `ToolPage`, Feld-Widgets |
| das Aussehen eines Feldtyps ändern | `field_renderer.dart` | Tool-Ordner |
| das Zahlenformat ändern | `formatNumber` in `result_view.dart` | Kern, Tools |
| eine neue Feldart | `fields.dart`, `validateValues`, `buildField`, `ToolForm`, `fieldSchema` | einzelne Tools |
| den Verlauf ändern | `history.dart`, `history_page.dart` | Tool-Ordner |
| Links lesen oder schreiben | `deeplink.dart`, später Router | Tool-Ordner |
| Aktionen im Kopf ändern | `tab_host.dart` (Prototyp), später Aktionsleiste im App-Paket | Tool-Ordner |

Weiter geht es mit [Kapitel 08](08-ui-tabs-menue.md): wie mehrere Tools parallel offen bleiben, was im Menü und in den Einstellungen steht und wie Capabilities fehlende Plattformfähigkeiten abfangen. Die Technik der Renderer erklärt [Kapitel 55](55-ui.md), die Feldarten im Detail [Kapitel 12](12-tool-modell.md), Fehler [Kapitel 40](40-fehler.md), den Zustand [Kapitel 30](30-zustand.md). Im UI-Handbuch stehen die Bildschirme unter [Bildschirme](ui/50-bildschirme.html), die Bausteine unter [Objektkatalog Eingabe](ui/41-katalog-eingabe.html) und die Konzepte unter [Konzepte Rahmen](ui/11-konzepte-rahmen.html).
