# 06 · Willkommen, Startseite, Suche, Werkzeuglisten, Favoriten
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: [U1](../../anforderungen.md), [U2](../../anforderungen.md), [U4](../../anforderungen.md), [U5](../../anforderungen.md), [T3](../../anforderungen.md)
Verbindlich: [`spec/ui/22-rahmen.md`](../../spec/ui/22-rahmen.md) (UIX-APP-005 bis 010), [`spec/02-tool.md`](../../spec/02-tool.md) (TOOL-012, TOOL-018), [`spec/03-zustand.md`](../../spec/03-zustand.md) (STATE-023, STATE-034, STATE-038), [`spec/07-i18n.md`](../../spec/07-i18n.md) (L10N-012, L10N-013), [ADR-0008](../../adr/ADR-0008-i18n-suche.md), [UI-Spezifikation 05 §2 bis §5](../../../ui/doc/spec/05-app-rahmen.md)

**Worum es geht und was du danach kannst.** Dieses Kapitel führt durch alles, was man vor dem eigentlichen Tool sieht: die Willkommensseite mit Profilwahl, die Startseite in zwei Varianten, die Suche, die Werkzeuglisten und die Favoriten. Du verstehst, welche Daten dafür gebraucht werden, wo sie im Tool-Ordner stehen (Suchbegriffe, Gruppen, Reihenfolge) und was davon der Prototyp schon zeigt. Danach kannst du ein neues Tool so beschreiben, dass es ohne Zutun in Suche, Gruppen und Listen auftaucht.

> **Lesehinweis.** Der Flutter-Prototyp zeigt von diesem Kapitel nur einen Ausschnitt: eine Startseite mit Suchfeld und Liste, eine Tools-Seite mit Gruppen und eine Favoritenseite. Willkommensseite, Profile, Blöcke und Kategorieseiten sind **Zielbild** der UI-Spezifikation. Sie werfen keine neue Architekturfrage auf und stehen deshalb nicht im Prototyp ([DELTA-033](../../spec/13-ui-delta.md)).

## 1. Willkommensseite und Profile

Beim ersten Start sieht die Nutzerin eine **Willkommensseite**. Sie fragt nach dem Vorwissen und stellt damit ein **Profil** ein: **„Neu hier“** zeigt Erklärungen, Beispiele und Tipps, **„Erfahren“** ist kompakter und schneller. Das Profil beeinflusst, wie Startseite und Listen aussehen, nicht, welche Tools es gibt.

!shot[ui](willkommen-handy "Zielbild: Willkommensseite mit zwei Auswahlkarten, Schalter und dem Knopf Los geht's")

Die wichtigsten Regeln der UI-Spezifikation ([APP-23 bis APP-33](../../../ui/doc/spec/05-app-rahmen.md)):

| Regel | Inhalt |
|---|---|
| APP-23 | Die Seite ist eine **Route** (`/welcome`) außerhalb des Rahmens, kein Dialog. Sie erscheint, wenn `AppMetaRepository.needsWelcome` wahr ist und die App `/` ohne Query aufruft. |
| APP-24 | Ein Link auf ein Tool (`/tool/<id>`) umgeht die Seite. Wer einen geteilten Link öffnet, will das Tool sehen und keine Begrüßung. |
| APP-27, 28 | Genau eine Karte ist gewählt, vorausgewählt ist „Neu hier“. „Nie wieder anzeigen“ ist anfangs aus. |
| APP-29 | „Los geht's“ ist der einzige Ausgang. Es gibt kein „Überspringen“. |
| APP-30 | „Los geht's“ setzt das Profil **und** die Startseitenblöcke auf deren Standardwerte. |
| APP-25 | Nach einem Update aus der Altapp erscheint die Seite erneut. Daten bleiben erhalten, ein Profil wird nicht automatisch vergeben (D4). |

**Warum ist das eine Route und kein Dialog?** Eine Route hat eine Adresse. Damit kann die Architektur den Erststart wie jede andere Seite behandeln: Ein Test kann direkt dorthin navigieren, und der Rahmen (Seitenleiste, Leiste) liegt gar nicht erst darüber ([APP-8](../../../ui/doc/spec/05-app-rahmen.md)). Das Profil selbst liegt in den Einstellungen als kleiner Datensatz und ist später im Hauptmenü und unter „Einstellungen“ änderbar ([APP-33](../../../ui/doc/spec/05-app-rahmen.md)). Wie diese Datensätze gespeichert werden, erklärt [Kapitel 30](30-zustand.md).

## 2. Startseite: zwei Varianten

Die Startseite hängt vom Profil ab ([D19](../../../ui/doc/spec/ai/ENTSCHEIDUNGEN.md)).

**„Neu hier“** hat eine **feste** Startseite ([APP-41 bis APP-47](../../../ui/doc/spec/05-app-rahmen.md)): eine Tipp-Karte, dann „Beliebte Einstiege“ (acht Karten mit festen Tool-IDs wie `caesar`, `morse`, `rotation_rot13`) und „Kategorien“ (sechs Kacheln). Sie lässt sich nicht anpassen, weil Einsteiger nicht vor zu vielen Wahlmöglichkeiten stehen sollen.

!shots[ui](start-neu-handy "Zielbild: Startseite Neu hier mit Tipp, Einstiegen und Kategorien"; start-neu-web "Zielbild Web: dieselbe Startseite breit")

**„Erfahren“** hat **konfigurierbare Blöcke** ([APP-48 bis APP-52](../../../ui/doc/spec/05-app-rahmen.md)): `intents`, `recent`, `favs`, `freq` und `cats`. Jeder Block steht auf „Aus“, „Liste“ oder „Kacheln“, die Reihenfolge ist frei, und eine gemeinsame Länge (3 oder 5) gilt für alle. Standard beim ersten Wechsel: „Zuletzt benutzt“ als Liste, „Favoriten“ und „Häufig benutzt“ als Kacheln.

!shots[ui](start-erfahren-handy "Zielbild: Startseite Erfahren mit Blöcken"; start-erfahren-web "Zielbild Web: mit der Spalte Offene Tools rechts")

!shot[ui](start-anpassen-sheet-handy "Zielbild: Sheet Startseite anpassen mit Ziehgriff, Aus/Liste/Kacheln und Länge")

Das Anpassen-Sheet wirkt sofort und speichert sofort ([APP-60](../../../ui/doc/spec/05-app-rahmen.md)). Ein Profilwechsel setzt die Blöcke zurück; wurde die Startseite angepasst, fragt die App vorher nach ([APP-63, APP-64](../../../ui/doc/spec/05-app-rahmen.md)). Auf `expanded` steht rechts neben den Blöcken die Spalte „Offene Tools“ ([APP-53](../../../ui/doc/spec/05-app-rahmen.md)); das zeigt auch der Prototyp.

**Im Prototyp** ist die Startseite einfacher: ein Suchfeld und eine Liste aller Tools, sortiert nach A–Z (mit Buchstabentrennern) oder „Zuletzt“ (Abschnitt 6).

!shots[proto](proto-start-compact "Prototyp: Startseite auf dem Handy"; proto-start-de "Dieselbe Seite auf Deutsch")

**Architektur-Sicht.** Die Startseite kennt keine Tabs. Sie meldet nur „öffne dieses Tool“ nach oben; der Rahmen (`TabHost`) entscheidet, was daraus wird. Das hält die Seite klein und testbar:

```dart
// packages/gcw_app/lib/src/home_page.dart
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onOpen, required this.tools, this.usage = const {}});

  /// Die Startseite kennt keine Tabs; sie meldet nur „öffne dieses Tool“.
  final void Function(ToolDefinition tool) onOpen;
  final List<ToolDefinition> tools;

  /// Nutzungszähler je Tool-ID (STATE-023) für „Nach Nutzung sortieren“.
  final Map<String, int> usage;
```

`final void Function(ToolDefinition tool) onOpen;` ist ein **Rückruf** (Callback): ein Parameter, der selbst eine Funktion ist. Die Seite ruft ihn bei einem Tipp auf, ohne zu wissen, was er tut. So ist die Seite von der Tab-Logik entkoppelt.

## 3. Suche

Die Suche ist der schnellste Weg zu einem der rund 800 Tools. Sie lebt in der Startseite: Das Suchfeld der Startseite ist eigentlich eine Schaltfläche in Feldoptik, die die **Suchansicht** öffnet ([APP-36](../../../ui/doc/spec/05-app-rahmen.md)).

**Leere Suche.** Bei leerem Feld zeigt die Ansicht „Zuletzt benutzt“ (drei Tools mit „Fortsetzen“-Pille) und „Zuletzt gesucht“ (höchstens fünf Begriffe, neuester zuerst, gespeichert mit Enter, [APP-66 bis APP-68](../../../ui/doc/spec/05-app-rahmen.md)).

!shot[ui](suche-leer-handy "Zielbild: Suche ohne Eingabe, Zuletzt benutzt und Zuletzt gesucht")

!shot[ui](liste-suche-handy "Zielbild: Suchfeld in der Werkzeugliste filtert die Einträge")

**Treffer.** Mit Eingabe erscheint der Zähler „N Treffer“ und eine flache Liste. Die **Rangfolge** ([APP-71](../../../ui/doc/spec/05-app-rahmen.md)): erst Treffer im Namen, dann in einem Stichwort (Zeile „gefunden über …“), dann in einem Wort der Beschreibung oder des Beispiels (mindestens drei Zeichen), innerhalb eines Rangs alphabetisch. Die Suche ignoriert Groß- und Kleinschreibung und Akzente ([APP-72](../../../ui/doc/spec/05-app-rahmen.md)) und reagiert nach höchstens 150 ms Tippause ([APP-73](../../../ui/doc/spec/05-app-rahmen.md)).

!shots[ui](suche-treffer-handy "Zielbild: Treffer im Namen"; suche-treffer-stichwort-handy "Zielbild: Treffer über ein Stichwort, Zeile gefunden über")

### 3.1 Wo die Suchbegriffe liegen (U5)

Im Bestand lagen die Suchbegriffe in 24 zentralen Dateien. Ein neues Tool hätte also zusätzlich eine zentrale Datei ändern müssen. Im Neubau steht alles **im Tool-Ordner**, in der `ToolDefinition` ([TOOL-018](../../spec/02-tool.md), [L10N-012](../../spec/07-i18n.md)). Daraus erzeugt der Build zur Bauzeit einen Suchindex je Sprache ([L10N-013](../../spec/07-i18n.md)). Eine zentrale Suchdatei gibt es nicht mehr.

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
  keywords: ['rotation_rot13.keywords'], // ARB-Schlüssel (L10N-012)
  groups: ['group.letter_codes'],
  order: 10,
);
```

> **Suchbegriffe sind ARB-Schlüssel.** [L10N-012](../../spec/07-i18n.md) und [DELTA-003](../../spec/13-ui-delta.md): `keywords` in der Definition nennen den Schlüssel `<toolId>.keywords`; der Text steht in der `en.arb` des Tool-Ordners (`"rotation_rot13.keywords": "rot13 caesar rot"`, Wörter durch Leerzeichen getrennt) und wird wie alle Texte übersetzt (Crowdin). Gesucht wird in der aktuellen Sprache und zusätzlich auf Englisch.

Die Suche im Prototyp ist bewusst klein. Sie prüft ID, Kategorie, übersetzten Titel und die übersetzten Suchbegriffe auf Teilstrings:

```dart
// packages/gcw_app/lib/src/home_page.dart
bool _matches(ToolDefinition tool, String needle, String locale) =>
    needle.isEmpty ||
    tool.id.contains(needle) ||
    tool.category.contains(needle) ||
    tr(locale, tool.titleKey).toLowerCase().contains(needle) ||
    // `keywords` sind ARB-Schlüssel: aktuelle Sprache und Englisch (L10N-012)
    tool.keywords.any(
      (key) => '${tr(locale, key)} ${tr('en', key)}'.toLowerCase().contains(needle),
    );
```

Was fehlt gegenüber dem Zielbild: Rangfolge, Akzent-Normalisierung (`normalizeSearch`, [THM-93](../../../ui/doc/spec/02-theme-schrift-sprache.md)), Beschreibungs- und Beispieltexte, „gefunden über“, „Zuletzt gesucht“. Der Aufbau des Suchindex ist in [Kapitel 50](50-i18n.md) beschrieben.

```mermaid
%% caption: Von den Suchbegriffen im Tool-Ordner zur Trefferliste.
flowchart TB
  Ordner["Tool-Ordner: definition.dart mit keywords"] --> Gen["Generator im Build"]
  Arb["Tool-Ordner: l10n mit Titel und Keywords je Sprache"] --> Gen
  Gen --> Index["Suchindex je Sprache"]
  Eingabe["Eingabe im Suchfeld"] --> Norm["Normalisieren: klein, ohne Akzente"]
  Norm --> Suche["Teilstring-Suche im Index"]
  Index --> Suche
  Suche --> Rang["Rang: Name, Stichwort, Beschreibung"]
  Rang --> Liste["Trefferliste mit gefunden über"]
```

**So setzt du es um.** Für ein neues Tool trägst du nur in `definition.dart` Suchbegriffe ein, die ein Rätsellöser tippen würde: Name in der Landessprache, Synonyme, Abkürzungen (`"rot13 caesar rot"`). Dazu gehört ein Eintrag `<toolId>.keywords` in der `en.arb` des Tool-Ordners; keine zentrale Datei ändert sich ([T1](../../anforderungen.md)). Die vollständige Anleitung steht in [Kapitel 20](20-neues-tool.md).

## 4. Die Tools-Wurzel und die Kategorien

Das Ziel „Tools“ ist die **Wurzel** der Werkzeuglisten ([APP-77 bis APP-80](../../../ui/doc/spec/05-app-rahmen.md)). Ganz oben steht „Alle Tools (A–Z)“, darunter folgen die **Kategorien** in fester Reihenfolge (Verschlüsselungen und Codes, Koordinaten, Symboltabellen, Wissenschaft und Technik, Bilder und Dateien, Spiele, Allgemeine Codelöser, Verschiedenes) und der „Formelrechner“ als Einzelzeile.

!shot[ui](tools-wurzel-handy "Zielbild: Tools-Wurzel mit Alle Tools und Kategorien")

Eine Kategorie ist eine Seite mit den **direkten Mitgliedern**: Tools und Untergruppen ([APP-81, APP-82](../../../ui/doc/spec/05-app-rahmen.md)). Eine Besonderheit ist die Kategorie „Symboltabellen“, die zwischen Liste und Raster umschaltet. Im Raster zeigt jede Kachel das Zeichen der Tabelle ([APP-84](../../../ui/doc/spec/05-app-rahmen.md)).

!shot[ui](symboltabellen-raster-handy "Zielbild: Symboltabellen als Raster")

**Im Prototyp** ist `category` ein einfacher Textwert (`'crypto'`, `'math'`, `'coords'` …) pro Definition, der nur ein Symbol und die Unterzeile in der Liste bestimmt. Kategorieseiten gibt es nicht; die Tools-Seite zeigt stattdessen **Gruppen** (siehe nächster Abschnitt). Ein neues Tool braucht auch hier keine zentrale Änderung: Der Wert steht in der Definition.

## 5. Gruppen und ihre Reihenfolge (T3)

Eine **Gruppe** fasst verwandte Tools zusammen, zum Beispiel „Buchstabencodes“. Gruppen unterscheiden sich von Kategorien: Eine Kategorie ist eine Hauptrubrik der App, eine Gruppe eine Auswahlliste innerhalb davon ([APP-83](../../../ui/doc/spec/05-app-rahmen.md): Eine Gruppe mit genau einem Tool wird übersprungen).

**Warum ist die Reihenfolge ein eigenes Thema?** Im Bestand ergibt sich die Reihenfolge mancher Unterlisten aus der Position in der 5000 Zeilen langen `registry.dart`. Werden Listen automatisch erzeugt, wäre die Reihenfolge sonst vom Zufall abhängig (zum Beispiel von der Reihenfolge, in der das Dateisystem Ordner liefert). Anforderung [T3](../../anforderungen.md) verlangt deshalb, Reihenfolgen **ausdrücklich zu modellieren**. Die Regel ist [TOOL-012](../../spec/02-tool.md): Gruppen entstehen aus `groups` der Definitionen, die Reihenfolge **innerhalb** einer Gruppe ist `order`, bei Gleichstand `id`, die Gruppen untereinander sortiert nach ID. Eine Gruppen-ID ist zugleich der Textschlüssel `group.<name>`.

Der Prototyp implementiert genau das in einer kurzen Funktion des Kerns, ohne Generator und ohne handgepflegte Liste:

```dart
// packages/gcw_core/lib/src/groups.dart
Map<String, List<ToolDefinition>> toolGroups(List<ToolDefinition> tools) {
  final groups = <String, List<ToolDefinition>>{};
  for (final tool in tools) {
    for (final group in tool.groups) {
      (groups[group] ??= []).add(tool);
    }
  }
  for (final list in groups.values) {
    list.sort((a, b) {
      final byOrder = a.order.compareTo(b.order);
      return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
    });
  }
  // Auch die Gruppen selbst stabil sortieren (nach ID).
  return {for (final key in groups.keys.toList()..sort()) key: groups[key]!};
}
```

`??=` bedeutet „weise nur zu, wenn noch nichts da ist“. Die Zeile legt also beim ersten Tool einer Gruppe die Liste an und hängt danach nur noch an. Die Tools-Seite des Prototyps zeigt dann je Gruppe einen Abschnitt, gefolgt von allen Tools:

```dart
// packages/gcw_app/lib/src/destination_pages.dart (ToolsPage.build, Ausschnitt)
for (final MapEntry(key: group, value: members) in groups.entries) ...[
  // Die Gruppen-ID ist selbst der statische Textschlüssel (L10N-002).
  _SectionTitle(tr(locale, group)),
  for (final tool in members) ...[
    ToolTile(tool: tool, locale: locale, onTap: () => onOpen(tool)),
    const SizedBox(height: 8),
  ],
],
```

!shot[proto](proto-nav-tools "Prototyp: Tools-Seite mit Gruppen in fester Reihenfolge")

```mermaid
%% caption: Gruppenreihenfolge entsteht aus order und id, nie aus der Dateireihenfolge.
flowchart TB
  D1["Definition A: groups, order 20"] --> TG["toolGroups"]
  D2["Definition B: groups, order 10"] --> TG
  D3["Definition C: groups, order 10"] --> TG
  TG --> S1["je Gruppe sortieren: order, dann id"]
  S1 --> S2["Gruppen sortieren: nach Gruppen-ID"]
  S2 --> UI["ToolsPage: Abschnitt je Gruppe"]
```

**So setzt du es um.** Willst du ein Tool in eine bestehende Gruppe aufnehmen, trägst du in der `definition.dart` `groups: ['group.letter_codes']` und eine `order` ein. Die Zahlen liegen mit Lücken (10, 20, 30), damit später ein Tool dazwischenpasst, ohne andere Dateien zu ändern. Eine **neue** Gruppe braucht zusätzlich einen Titeltext `group.<name>` im Textkatalog. Ein Test (`fields_test.dart`, siehe [TOOL-012](../../spec/02-tool.md)) prüft die Reihenfolge.

## 6. Alle Tools, Zuletzt, Häufig

„Alle Tools“ ist **eine einzige** Werkzeugliste (`GcwToolList`) über alle Tools ([APP-86](../../../ui/doc/spec/05-app-rahmen.md)). Dieselbe Liste dient als Grundlage für Kategorien, Gruppen und Favoriten. Das spart Code und garantiert gleiches Verhalten.

!shots[ui](liste-alle-handy "Zielbild Handy: Alle Tools mit Buchstabengruppen"; liste-alle-web "Zielbild Web: A–Z-Leiste und Detailpanel")

Ihr Verhalten ([APP-90 bis APP-96](../../../ui/doc/spec/05-app-rahmen.md)):

| Merkmal | Regel |
|---|---|
| Sortierung | drei Segmente: **A–Z**, **Häufig** (Nutzungszähler absteigend), **Zuletzt** (letzte Benutzung absteigend) |
| Filter | Chips „Alle“ und „★ Favoriten“ |
| Schwelle | Suchfeld, Chips und Sortierung erscheinen erst ab **13 Einträgen** |
| Buchstabengruppen | bei A–Z und mindestens 13 Einträgen je Anfangsbuchstabe eine Karte mit angeheftetem Kopf |
| Navigation in der Liste | Handy: Buchstabenleiste rechts ab 40 Einträgen. Web: A–Z-Leiste oben |
| Zustand | Sortierung, Filter und Suchtext sind Ansichtszustand und verfallen beim Verlassen ([APP-100](../../../ui/doc/spec/05-app-rahmen.md)) |

!shots[ui](liste-haeufig-handy "Zielbild: Sortierung Häufig"; liste-zuletzt-handy "Zielbild: Sortierung Zuletzt mit Fortsetzen-Pille")

Eine Zeile hat bis zu vier Bedienziele: die Zeile selbst (öffnet das Tool **ohne Tab**), die Pille „Fortsetzen“ (öffnet mit dem letzten Stand), den Stern (Favorit) und langes Drücken beziehungsweise Rechtsklick (Optionen-Sheet, [APP-98, APP-103](../../../ui/doc/spec/05-app-rahmen.md)).

!shot[ui](liste-optionen-sheet-handy "Zielbild: Optionen-Sheet mit Fortsetzen, Leer öffnen, In neuem Tab öffnen und Favorit")

**Woher kommen „Häufig“ und „Zuletzt“?** Aus einem **Nutzungseintrag** je Tool ([STATE-023](../../spec/03-zustand.md)) mit Zähler (`count`) und Zeitpunkt (`lastUsed`). Er zählt nicht als Verlauf und überlebt dessen Löschen. Der Prototyp schreibt ihn, wenn ein Tool mit Inhalt verlassen wird.

**Im Prototyp** hat die Startseite zwei Segmente (`GcwChoice`): **A–Z** und **Zuletzt**. „Häufig“ lässt der Prototyp bewusst weg (Maintainer-Entscheidung, nur Anschauung); der Zähler wird trotzdem geführt. „Zuletzt“ sortiert nach `lastUsed` absteigend, nie genutzte Tools stehen am Ende in A–Z:

```dart
// packages/gcw_app/lib/src/home_page.dart (Sortierung)
if (_sort == ToolSort.recent) {
  final ta = widget.lastUsed[a.id], tb = widget.lastUsed[b.id];
  if (ta != null && tb != null && ta != tb) return tb.compareTo(ta);
  if ((ta == null) != (tb == null)) return ta == null ? 1 : -1;
}
return tr(locale, a.titleKey).compareTo(tr(locale, b.titleKey));
```

Die letzte Zeile ist der Gleichstand-Fall: A–Z, so wie [APP-90](../../../ui/doc/spec/05-app-rahmen.md) es verlangt.

> **Änderung (Review R6, Schritt 5a, korrigiert in 5a-Korrektur):** Jede Zeile der Listen („Alle Tools“, „Zuletzt“, Favoriten, Suchtreffer) ist ein `ToolTile` ([`tool_tile.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/tool_tile.dart)). Er hat zwei Zusätze, die es im Bestand nicht gab:
>
> **1. Die Pille „Fortsetzen“.** Gibt es einen Stand zum Tool, erscheint unter dem Titel eine zweite Zeile mit eigenem Tippbereich (Testschlüssel `resume.<toolId>`). Der Stand ist der des **offenen Tabs**, sonst der **letzte Verlaufsstand** (`lastSavedAt`, [Kapitel 07](07-ui-tool-seite.md)). Die Pille ist ein `ActionChip` mit Play-Symbol („Fortsetzen · vor 3 min“); die Altersangabe kommt aus der reinen Funktion `resumeLabel` (Schlüssel `resume_now`, `resume_min`, `resume_hour`, `resume_day`, Platzhalter `{n}`). Tippen auf die Pille ruft `onResume` des Rahmens; Tippen auf die Zeile ruft `onTap` wie bisher. Manuelle Tools (`RunMode.manual`) zeigen rechts ein Uhr-Symbol statt des Pfeils.
>
> **2. Die Zeilenaktionen** („In neuem Tab öffnen“, Favorit). Wie du sie erreichst, hängt von der Breite ab:
>
> | Breite | Wo sind die Aktionen? | Testschlüssel |
> |---|---|---|
> | ab 600 dp | in einer eigenen **Aktionsspalte** rechts in der Zeile: jede Aktion ist ein **sichtbarer Knopf** (48 dp Trefferfläche, Tooltip mit dem Namen). **Kein ⋮, kein Langdruck nötig.** | `tool.menu.<actionId>` (je Knopf) |
> | unter 600 dp (kompakt) | **Langdruck** auf die Zeile öffnet ein Bottom-Sheet mit denselben Aktionen. Auf dem Handy ist die Zeile zu schmal für Knöpfe. | `tool.menu.<actionId>` (je Eintrag im Sheet) |
>
> Der Langdruck ist ab 600 dp **abgeschaltet** (`onLongPress` ist dann `null`). So gibt es nie zwei Wege nebeneinander, und auf Maus und Tastatur ist alles ohne Langdruck erreichbar. Das früher geplante „Seitenmenü“ ist als diese Aktionsspalte umgesetzt, nicht als Seitenleiste (die gab es schon). Test: `tool_tile_test.dart` („breit: Aktionen als offene Spalte“, Textskala 3,0). Begriff: [Glossar](95-glossar.md).
!wide[proto](start-liste-aktionsspalte-breit "Ab 600 dp: Aktionsspalte mit In neuem Tab öffnen und Favorit in jeder Zeile")

!shots[proto](start-liste-langdruck-sheet-kompakt "Handy: Langdruck auf ROT-13 öffnet das Sheet mit denselben Aktionen"; start-liste-fortsetzen-pille "ROT-13 mit offenem Tab: Pille Resume unter dem Titel")


### 6.1 Buchstabentrenner: was Flutter mitbringt und was nicht ([UI-028](../../spec/05-ui.md))

Die Frage war, ob es für die Buchstabentrenner ein fertiges Flutter-Widget gibt. Die Antwort hat zwei Teile.

| Teil | Flutter-nativ? | Umsetzung |
|---|---|---|
| Angehefteter Gruppenkopf („A“, „B“ …) | **ja** | je Buchstabe eine `SliverMainAxisGroup` mit `PinnedHeaderSliver` (Kopf) und `SliverList` (Einträge) in einer `CustomScrollView` |
| Buchstabenleiste (zu einer Gruppe springen) | **nein** | Eigenbau: eine Spalte aus Buchstaben; Tippen springt per „springen und nachführen“ zum Kopf der Gruppe (unten) |

Quellen: api.flutter.dev, [`SliverMainAxisGroup`](https://api.flutter.dev/flutter/widgets/SliverMainAxisGroup-class.html) und [`PinnedHeaderSliver`](https://api.flutter.dev/flutter/widgets/PinnedHeaderSliver-class.html) (geprüft 2026-12-02). Ein Widget für eine Buchstabenleiste oder einen Index-Scrubber gibt es in Flutter nicht.

**Warum der Kopf an der richtigen Stelle stehen bleibt.** Ein Sliver ist ein Stück einer scrollbaren Fläche. `PinnedHeaderSliver` bleibt oben stehen, solange er sichtbar ist. Liegt er in einer `SliverMainAxisGroup`, hält die Gruppe ihn in ihren Grenzen: Kommt die nächste Gruppe, schiebt deren Kopf den alten hinaus. Genau das Verhalten von [APP-94](../../../ui/doc/spec/05-app-rahmen.md). Das ältere `SliverPersistentHeader` könnte das auch, braucht aber einen eigenen Delegate mit festen Höhen; `PinnedHeaderSliver` misst sein Kind selbst und ist deshalb einfacher.

```dart
// packages/gcw_app/lib/src/ui_kit/gcw_grouped_list.dart (gekürzt)
CustomScrollView(slivers: [
  for (final MapEntry(key: letter, value: members) in groups.entries)
    SliverMainAxisGroup(slivers: [
      PinnedHeaderSliver(child: Container(key: _headerKeys[letter], child: Text(letter))),
      SliverList.separated(itemCount: members.length, itemBuilder: …),
    ]),
]);
```

**Die Lücke bei der Buchstabenleiste und wie sie geschlossen ist ([Q-23](../../offene-fragen.md)).** Flutter kann nicht „zu Eintrag n“ springen; der Wunsch steht seit 2017 im Flutter-Issue #12319. Man könnte meinen, `Scrollable.ensureVisible` auf den Kopf genügt. Das stimmt bei elf Tools, aber nicht bei 800, und der Grund ist nicht offensichtlich:

- Die **Köpfe sind immer gebaut.** Sliver einer `CustomScrollView` sind nicht faul; faul sind nur die Zeilen in einer `SliverList`.
- Ihre **Lage ist aber geschätzt.** Eine `SliverList` kennt die Höhe ihrer nie gebauten Zeilen nicht und rechnet mit dem Durchschnitt der gebauten. Springt man zu „Z“, stimmt die Schätzung für die Gruppen davor nicht, und man landet daneben. Genau das zeigte der erste Test mit 800 Einträgen.

Die Lösung kommt ohne Paket aus: **springen und nachführen.** Zur geschätzten Lage springen, einen Frame warten (dabei baut Flutter die Zeilen dort und die Schätzung wird genauer), erneut fragen, bis die Lage stillsteht.

```dart
// packages/gcw_app/lib/src/ui_kit/gcw_grouped_list.dart
Future<void> _jumpTo(String letter) async {
  for (var attempt = 0; attempt < 8 && mounted; attempt++) {
    final box = _headerKeys[letter]?.currentContext?.findRenderObject();
    if (box == null) return;
    final p = _scroll.position;
    final target = RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset
        .clamp(p.minScrollExtent, p.maxScrollExtent);
    if ((target - p.pixels).abs() < 1) return; // steht still: angekommen
    _scroll.jumpTo(target);
    await WidgetsBinding.instance.endOfFrame;
  }
}
```

`getOffsetToReveal(box, 0)` fragt den Viewport: „Auf welche Scrollposition muss ich, damit dieser Kopf oben steht?“ `endOfFrame` wartet, bis Flutter den nächsten Frame gebaut hat. Der Test in `ui_kit_test.dart` springt in einer Liste mit 800 Einträgen zu Z, M und B, einmal mit gleich hohen und einmal mit ungleich hohen Zeilen.

Geprüfte Alternativen (Details in Q-23): `scrollable_positioned_list` verträgt keine anderen Sliver und damit keine angehefteten Köpfe. `super_sliver_list` könnte es, stammt aber von einer Einzelperson, und das letzte Release ist von 2024-03. Feste Zeilenhöhen würden die Rechnung exakt machen, brechen aber bei großer Schrift. Das Paket bleibt Rückfallebene, falls der Sprung auf echten Geräten sichtbar ruckelt.

**Die Schwellen.** Die UI-Spec verlangt Gruppen ab 13 und die Leiste ab 40 Einträgen ([APP-94, APP-95](../../../ui/doc/spec/05-app-rahmen.md)). Der Prototyp hat nur elf Tools und setzt auf der Startseite `groupMinItems: 5` und `scrubberMinItems: 8`, damit man beides sieht. Die Standardwerte des Widgets sind die aus der Spec. Bei „Zuletzt“ gibt es keine Trenner, weil die Reihenfolge dann nicht alphabetisch ist.

Die Umlautregel ist eine kleine reine Funktion und deshalb einzeln testbar (`ui_kit_test.dart`):

```dart
String letterOf(String title) { // Ä/Ö/Ü zählen als A/O/U, sonst „#“
  if (title.isEmpty) return '#';
  final first = title[0].toUpperCase();
  final letter = const {'Ä': 'A', 'Ö': 'O', 'Ü': 'U'}[first] ?? first;
  return RegExp('[A-Z]').hasMatch(letter) ? letter : '#';
}
```

Noch nicht im Prototyp: die A–Z-Leiste oben im Web ([APP-96](../../../ui/doc/spec/05-app-rahmen.md)), gedimmte Buchstaben ohne Einträge, Gruppenkarten in Spalten.

> **Prototyp und Zielbild beim Speicher.** `UsageStore` legt je Tool einen eigenen Schlüssel `v1/usage/<toolId>` an, mit dem Umschlag `{v, data}` und `data = {count, lastUsed}` ([STATE-038](../../spec/03-zustand.md), [STATE-023](../../spec/03-zustand.md)). Ein kaputter Datensatz zählt nicht.

## 7. Favoriten (STATE-034)

Favoriten sind **keine eigene Liste**, sondern dieselbe Werkzeugliste, gefiltert auf die Favoriten ([APP-87](../../../ui/doc/spec/05-app-rahmen.md), D17). Es gibt keine eigene Reihenfolge-Verwaltung, kein Ziehen und keine Filter-Chips. Die Anzeige ist alphabetisch nach Titel.

!shots[ui](favoriten-handy "Zielbild: Favoriten als normale Liste"; liste-favoriten-chip-handy "Zielbild: Chip Favoriten in Alle Tools")

!shot[proto](proto-favorites "Prototyp: Favoritenseite, gefüllt aus dem FavoritesStore")

Die technische Regel ist [STATE-034](../../spec/03-zustand.md): Favoriten sind eine **Menge von Tool-IDs** ohne eigene Reihenfolge unter dem Schlüssel `v1/favorites` ([ST-121](../../../ui/doc/spec/06-zustand.md)); angezeigt wird alphabetisch nach Titel. Stern, Favoritenseite und Rahmen lesen **dieselbe Quelle** (`FavoritesStore`). Unbekannte IDs (zum Beispiel ein entferntes Tool) werden bei der Anzeige übersprungen, aber **nicht gelöscht**. Das schützt Favoriten vor einem Update, das ein Tool vorübergehend umbenennt.

```dart
// packages/gcw_app/lib/src/favorites.dart
final class FavoritesStore extends ChangeNotifier {
  FavoritesStore(this._store);

  final KeyValueStore _store;
  static const _key = 'v1/favorites';
  List<String> _ids = const [];

  List<String> get ids => _ids;
  bool contains(String id) => _ids.contains(id);

  Future<void> toggle(String id) async {
    _ids = contains(id) ? [..._ids.where((x) => x != id)] : [..._ids, id];
    notifyListeners();
    await _store.writeStringList(_key, _ids);
  }
}
```

Ein `ChangeNotifier` ist ein Objekt, das „ich habe mich geändert“ melden kann. Der Stern im Tool-Kopf, die Favoritenseite und die Seitenleiste hören auf dasselbe Objekt (`ListenableBuilder` beziehungsweise `addListener`). Darum zeigen alle sofort denselben Stand, ohne dass einer den anderen aufrufen muss. Die Favoritenseite ist dann nur eine Filterung:

```dart
// packages/gcw_app/lib/src/destination_pages.dart (FavoritesPage.build)
// Unbekannte IDs (Tool entfernt) werden übersprungen, nicht gelöscht.
final favorites = tools.where((t) => favoriteIds.contains(t.id)).toList()
  ..sort((a, b) => tr(locale, a.titleKey).compareTo(tr(locale, b.titleKey)));
```

```mermaid
%% caption: Eine Quelle für Stern, Favoritenseite und Seitenleiste.
sequenceDiagram
  participant N as Nutzerin
  participant S as Stern im Tool-Kopf
  participant F as FavoritesStore
  participant K as KeyValueStore
  participant P as Favoritenseite
  N->>S: Tippt auf den Stern
  S->>F: toggle(toolId)
  F->>F: Liste ändern, notifyListeners
  F-->>P: baut neu
  F-->>S: baut neu, Stern gefüllt
  F->>K: writeStringList v1/favorites
```

**So setzt du es um.** Für Tool-Autoren ist nichts zu tun: Ein Tool, das in `toolDefinitions` steht, kann der Rahmen mit einem Stern versehen. Wer die Favoritenlogik ändert, ändert nur `favorites.dart`. Der Test `app_test.dart` („Favorit“) sichert [STATE-034](../../spec/03-zustand.md).

## 8. Was gehört wohin? Eine Merkhilfe

| Du willst … | Du änderst … | Nicht anfassen |
|---|---|---|
| ein Tool auffindbar machen | `keywords` in der `definition.dart` des Tools | zentrale Suchdateien (gibt es nicht mehr) |
| ein Tool in eine Gruppe legen | `groups` und `order` in der Definition | andere Tool-Ordner |
| die Reihenfolge ändern | `order` (mit Lücken) | Generator |
| das Aussehen der Liste ändern | `tool_tile.dart` (ein Baustein für alle Listen) | Tool-Ordner |
| die Startseite umbauen | `home_page.dart` | Tool-Ordner |
| neue Sortierung | Listenbaustein im App-Paket | Tool-Ordner |

Weiter geht es mit [Kapitel 07](07-ui-tool-seite.md), der Tool-Seite. Die Rolle der Bausteine im Zielbild erklärt [Kapitel 55](55-ui.md); die Konzepte im UI-Handbuch stehen unter [Konzepte Rahmen](ui/11-konzepte-rahmen.html) und [Bildschirme](ui/50-bildschirme.html).
