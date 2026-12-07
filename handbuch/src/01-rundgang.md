# 01 · Rundgang durch den Prototyp
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: T1, T3, T4, T5, U1, U2, U3, U5, Q1, P2
Verbindlich: [`spec/05-ui.md`](../../spec/05-ui.md) (UI-001 bis UI-028), [`spec/03-zustand.md`](../../spec/03-zustand.md) (STATE-001 bis STATE-039), [`spec/06-fehler.md`](../../spec/06-fehler.md) (ERR-001 bis ERR-021), [ADR-0006](../../adr/ADR-0006-ui-rahmen-komponenten.md), [ADR-0038](../../adr/ADR-0038-tabs-vorschau.md)

> **Quellcode des Prototyps:** [github.com/S-Man42/GCW4.0](https://github.com/S-Man42/GCW4.0) (Flutter-App, Kern und Server mit Tests). Den UI-Prototyp zum Durchklicken gibt es unter [s-man42.de/gcwizard/ui/prototyp](https://s-man42.de/gcwizard/ui/prototyp/gcw-paper-prototype.html).

Dieses Kapitel führt dich durch jeden Bildschirm der Flutter-App des Prototyps. Zu jedem Bild steht, was du
siehst, welches Konzept der Architektur dahintersteckt und in welchem Kapitel es erklärt wird. Du musst
dafür nichts installieren; wenn du die App selbst startest ([Kapitel 00](00-einstieg.md#5-den-prototyp-starten)), kannst du jeden Schritt
nachklicken. Nach dem Rundgang kannst du die Oberfläche des Prototyps einem Konzept zuordnen und weißt, welche
Teile Zielbild sind.

> Alle Bilder stammen aus dem laufenden Prototyp, in Hell und Dunkel; welche Fassung du siehst, hängt von
> deinem Browser ab. Der Prototyp ist bewusst schlichter als das Zielbild der Oberfläche in
> [`refactoring/ui/`](../../../ui/doc/spec/00-plan-und-entscheidungen.md). Die Unterschiede stehen in [Kapitel 05](05-ui-ueberblick.md) und [57](57-ui-und-architektur.md).

## 1. Start und Toolliste

### 1.1 Startseite auf dem Handy

!shot[proto](proto-start-compact "Startseite im Handy-Format: Suchfeld, alphabetische Toolliste, fünf Ziele unten")

Oben stehen der Titel, rechts die Knöpfe für den Verlauf und das Menü. Darunter kommt die Überschrift „Start“,
ein Suchfeld und eine Liste aller Tools als Kacheln mit Symbol, Name und Kategorie. Ganz unten sitzt die
**Navigationsleiste** mit den vier festen Zielen Start, Tools, Favorites und Tabs. Das Zählerfeld bei „Tabs“
zeigt, wie viele Tools gerade geöffnet sind.

Dahinter stecken drei Konzepte:

- **Ein Rahmen für alle Tools.** Die Seite ist in [`tab_host.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/tab_host.dart) und
  [`home_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/home_page.dart) gebaut. Kein Tool zeichnet Kopf, Leiste oder Kachel; die Tools sind nur Daten
  ([Kapitel 05](05-ui-ueberblick.md), [12](12-tool-modell.md)).
- **Die Liste kommt aus dem Generator.** Die App kennt `toolDefinitions` und zeigt sie an, ohne ein Tool zu laden
  ([Kapitel 15](15-generator.md)).
- **Die Suche** arbeitet auf Titel und Suchbegriffen der Definitionen ([Kapitel 50](50-i18n.md), [06](06-ui-start-listen.md)).

### 1.2 Startseite im breiten Fenster

!wide[proto](proto-start-expanded "Breites Fenster: Seitenleiste mit Zielen, Liste, rechts die Spalte Offene Tools mit zwei Tabs")

Dieselbe App ab 600 dp Fensterbreite (medium und expanded; expanded beginnt bei 1100 dp): Statt der unteren Leiste steht links eine **Seitenleiste** mit denselben vier
Zielen, dem Eintrag „Menu“ und einem Abschnitt „Open tools“ mit den geöffneten Tabs. Es ist **keine zweite App**, sondern
dieselbe Seite in einer anderen Fensterklasse. Das ist die Antwort auf die Forderung „eine UI für alle
Bildschirmgrößen“ ([U1](../../anforderungen.md)). Die Fensterklassen erklärt [Kapitel 05](05-ui-ueberblick.md), die Umsetzung [Kapitel 55](55-ui.md).

### 1.3 Startseite auf Deutsch

!shot[proto](proto-start-de "Dieselbe Startseite mit deutschen Texten")

Alle Texte kommen aus Textschlüsseln. Die App ersetzt sie je nach Sprache, ohne Neustart. Der Schlüssel steht im
Code als Text (`'start'`), nie zusammengesetzt, damit man Verwendungsstellen findet ([Kapitel 50](50-i18n.md), [U5](../../anforderungen.md)).

### 1.4 Tools-Seite mit Gruppen

!shot[proto](proto-nav-tools "Tools-Seite: Tools sind in Gruppen wie Calculators, Coordinates und Letter codes einsortiert")

Das Ziel „Tools“ zeigt dieselben Tools **nach Gruppen** sortiert (Calculators, Coordinates, Letter codes, Numbers,
Science and technology). Gruppe und Reihenfolge stehen als Daten in der Tool-Definition (`groups`, `order`). Eine
Zufallsreihenfolge wie bei einer automatisch erzeugten Liste gibt es nicht: erst `order`, dann ID ([T3](../../anforderungen.md),
[Kapitel 06](06-ui-start-listen.md) §5, [15](15-generator.md), Datei [`groups.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/groups.dart)).

### 1.5 Favoriten

!shot[proto](proto-favorites "Favoriten: drei Tools, ROT-13, Unit converter und Division")

Ein Stern am Tool merkt es sich. Die Seite listet die gemerkten Tools. Gespeichert wird eine Liste von Tool-IDs
unter einem versionierten Schlüssel ([`favorites.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/favorites.dart), [STATE-034](../../spec/03-zustand.md), [Kapitel 30](30-zustand.md)).

### 1.6 Aktionsspalte und „Fortsetzen“ in jeder Listenzeile

> **Änderung (Review R6, Schritt 5a):** Jede Zeile einer Toolliste (`ToolTile`) hat zwei Neuerungen. **Ab 600 dp Breite** stehen die Zeilenaktionen („In neuem Tab öffnen“, Favorit) als **sichtbare Knöpfe** in einer eigenen Spalte rechts, ohne ⋮ und ohne Langdruck. **Auf dem Handy** öffnet der Langdruck ein Sheet mit denselben Aktionen. Gibt es zu einem Tool einen Stand (offener Tab, sonst letzter Verlauf), erscheint unter dem Titel die **Pille „Fortsetzen · vor 3 min“**: ein Tipp darauf öffnet das Tool mit diesem Stand. Mehr in [Kapitel 06](06-ui-start-listen.md) §6.
!wide[proto](start-liste-aktionsspalte-breit "Breite Liste: rechts in jeder Zeile In neuem Tab öffnen und Favorit")

!shots[proto](start-liste-langdruck-sheet-kompakt "Handy: Sheet nach Langdruck auf ROT-13"; start-liste-fortsetzen-pille "Pille Resume unter ROT-13, weil ein Tab offen ist")

## 2. Die Tool-Seite

### 2.1 Zweispaltig im mittleren Fenster

!wide[proto](proto-tool-medium "ROT-13 in 900 dp Breite: links Eingabe, rechts Ergebnis")

Hat der Inhaltsbereich mindestens 600 dp Breite, stehen Eingabe und Ergebnis nebeneinander, darunter einspaltig
([`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_page.dart), `LayoutBuilder`, [Kapitel 55](55-ui.md) §6). Die Seite
zeichnet **nur das, was die Definition beschreibt**: Das Tool liefert Felder als Daten, die Seite macht Widgets daraus.

### 2.2 Ein Codec: ROT-13 und Base64

!shots[proto](proto-rot13-result "ROT-13 mit Ergebnis"; proto-base64-decode "Base64 in Richtung Decode")

Beide Tools haben oben einen **Umschalter Encode und Decode**. Er ist nicht im Tool programmiert, sondern entsteht,
weil die Definition `codec: true` sagt. Das Tool selbst liefert zwei Funktionen (`encode`, `decode`), und der Kern wählt
anhand des Schlüssels `mode` ([T5](../../anforderungen.md), [Kapitel 12](12-tool-modell.md) §4, [20](20-neues-tool.md)). Bei Base64 sind die zwei Richtungen
verschieden; bei ROT-13 ist es dieselbe Rechnung.

### 2.3 Ein Fehler am Feld

!shots[proto](proto-divide-error "Division durch null: Fehler am Feld Denominator und im Ergebnis"; proto-divide-error-de "Derselbe Fehler auf Deutsch")

Die Division durch null ist ein **Logikfehler**, kein Absturz. Der Kern liefert ein `Err` mit Code und benennt das
Feld, das schuld ist. Die Seite markiert genau dieses Feld und zeigt den übersetzten Text im Ergebnis. Die **Logik
entscheidet nicht über die Darstellung**; das tut die Oberfläche ([Q1](../../anforderungen.md), [Kapitel 40](40-fehler.md), [07](07-ui-tool-seite.md) §6,
[ERR-001–021](../../spec/06-fehler.md)). Das Ergebnis kommt aus [`divide/run.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/math/divide/run.dart).

### 2.4 Eine Familie: Zahlenfolgen

!shots[proto](proto-family-members "Mitgliederliste der Zahlenfolgen"; proto-family-result "Fibonacci mit n gleich 10 ergibt 55")

Das Tool „Number sequences“ hat keine eigene Eingabemaske, sondern erst eine **Liste von Mitgliedern**
(Fibonacci, Primzahlen …). Wer eines wählt, bekommt dessen Maske. Jedes Mitglied ist **eine Zeile in
`members_data.dart` plus eine Funktion**. Alles andere, auch die Abfragen „n-te Zahl“ und „Vorkommen suchen“,
entsteht automatisch ([T4](../../anforderungen.md), [Kapitel 21](21-familien.md)).

!shots[proto](proto-sequence-find "Primzahlen: Find value 11 ergibt Position 4"; proto-sequence-error "Position 1,5 ergibt den Fehler am Feld")

Die Abfrage „Find value“ sucht ein Vorkommen. Eine ungültige Position (1,5 statt einer ganzen Zahl) weist die
**zentrale Prüfung** ab, bevor das Tool sie sieht: „Please enter a whole number.“ am Feld
([Kapitel 13](13-feldmodell.md) §6, Datei [`fields.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/fields.dart)).

### 2.5 Koordinaten

!shots[proto](proto-coord-dmm "Koordinateneingabe im Format DMM mit vorbefüllten Teilfeldern"; proto-coord-gk "Gauß-Krüger mit Untertyp")

Die Koordinateneingabe wechselt je nach **Format**: DMM hat Teilfelder für Grad und Minuten, Gauß-Krüger zusätzlich
einen Untertyp. Die Felder sind Daten des Formats, nicht Code der Seite. Ein neues Format ist eine Datei im
Beitragsordner ([T4](../../anforderungen.md), [U7](../../anforderungen.md), [Kapitel 23](23-coord-multitool.md), [80](80-spezial.md)). Das
Standardformat ist eine Einstellung ([STATE-035](../../spec/03-zustand.md), [Abschnitt 4.3](#43-einstellungen)). Das Beispiel
für die Liste der Formate steht in [`coordinate_formats.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/tools/coords/coordinate_format/contrib/coordinate_formats.dart).

### 2.6 Multitool

!shot[proto](proto-multitool "Multitool: Auswahl mehrerer Decoder und Ergebnisliste")

Das Multitool probiert mehrere Decoder auf demselben Text. Jeder Decoder ist ein Eintrag in einer Liste; das
Tool selbst kennt keinen einzeln. Die Auswahl ist das Feld `MultiFieldKind` ([T4](../../anforderungen.md), [Kapitel 23](23-coord-multitool.md) §2).

### 2.7 Einheiten, Konstanten, Alphabete

!shot[proto](proto-unit-converter "Einheitenumrechner: 100 Grad Celsius ergeben 212 Grad Fahrenheit")

Der Einheitenumrechner zeigt 100 °C als 212 °F. Die Einheiten stammen aus **Beiträgen**
(`UnitCategory`, `UnitInfo(factor, offset)`); das zweite Einheitenfeld hängt von der gewählten Kategorie ab
(`categoryField`, [Kapitel 24](24-daten-erweiterungen.md) §2, [Kapitel 13](13-feldmodell.md) §9).

!shots[proto](proto-constants "Konstante c ergibt 299792458 Meter pro Sekunde"; proto-alphabet-values "Buchstabenwerte von GRÜSSE im deutschen Alphabet")

Konstanten (hier die Lichtgeschwindigkeit) und Alphabete (hier das deutsche, mit Umlauten) funktionieren genauso:
eine Datei im Ordner des Tools, die ein Datenobjekt zur Liste beiträgt. Das Tool „Letter values“ nutzt das Alphabet
aus dem Feld `AlphabetFieldKind` ([T4](../../anforderungen.md), [Kapitel 24](24-daten-erweiterungen.md) §3 und §4).

### 2.8 Ein langsames Tool: Fortschritt und Abbruch

!shot[proto](proto-job-progress "Langsamer Zähler mit Fortschrittsbalken und Cancel")

Der langsame Zähler läuft, bis er fertig ist. Ein Balken zeigt den Fortschritt, „Cancel“ bricht ab. Das Tool meldet
nur per `ctx.progress(...)` den Fortschritt und ruft `await ctx.checkpoint()`; **Abbruch, Balken und Wiederaufnahme gehören dem Rahmen**
([`run_contract.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/run_contract.dart), [`run_area.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/run_area.dart), [Kapitel 45](45-jobs.md)). Es ist ein ganz normales Tool: Dauert der Lauf im Server länger als 500 ms, antwortet derselbe Endpunkt `POST /tools/<id>` mit `202` und einer Job-Adresse ([Kapitel 65](65-server.md)).

> **Änderung (Review R6):** Es gibt kein „Job-Tool“ mehr; jedes Tool hat denselben `run` ([Kapitel 45](45-jobs.md)).

**Was du dabei siehst (Stand R6, `GcwRunArea`, [Kapitel 07](07-ui-tool-seite.md) §7.2).** Die Fläche liegt unter den Eingabefeldern und zeigt erst ab **500 ms** etwas: einen Balken mit Zähler (`3 / 10 · 30 %`, ohne bekannte Gesamtzahl unbestimmt) und den Knopf „Abbrechen“. Ein Tool, das Teilergebnisse liefert, zeigt sie schon während des Laufs. Ist ein Tool bekannt langsam (`runMode: manual`, Uhr-Symbol in der Liste), gibt es von Anfang an den Knopf „Berechnen“; ändert sich danach die Eingabe, steht über dem abgedimmten Ergebnis „veraltet“. Wird ein normales Tool zweimal hintereinander langsam, schaltet die Sitzung selbst auf „Berechnen“ um und sagt es dir in einem Hinweis; zurück auf live geht es nicht.
!shots[proto](tool-lauf-fortschritt-bestimmt "Lauf sichtbar: Balken 5 %, Cancel, Teilergebnis"; tool-lauf-manuell-veraltet "Eingabe geändert: Run und Hinweis veraltet")

### 2.9 Ein Tool mit Datei: Hex-Dump und Bild

Die Tools `hex_dump` (Datei → Hexansicht) und `checker_image` (erzeugt ein Schachbrett-PNG) zeigen **Dateien** als Ein- und Ausgabe. Das Dateifeld zeigt Name und Größe der gewählten Datei; die Bildausgabe zeigt das Bild und eine kurze Beschreibung. Unter dem Bild steht die Aktion „In Hex-Dump öffnen“: Sie gibt die Datei an das andere Tool weiter ([Abschnitt 3.4](#34-von-tool-zu-tool)). Die Dateiauswahl des Betriebssystems ist im Prototyp **nicht verdrahtet** (A-45): Die Tests nutzen einen Fake. Nach einem Neustart steht dort „Datei nicht mehr da“, ohne Fehlerdialog, weil Dateien nur im Arbeitsspeicher des Tabs liegen. Alles dazu: [Kapitel 26](26-dateien-bilder-teilergebnisse.md).
!shots[proto](tool-bild-aktion-oeffnen "Schachbrett-Bild mit Dateiname, Größe und Aktion Open in Hex dump"; tool-datei-hexdump "Hex-Dump als zweite Ebene: das übergebene PNG im Dateifeld und als Hexansicht")

## 3. Tabs

Mehrere Tools sind **gleichzeitig offen**, jedes mit eigenem Stand. Der Prototyp zeigt dafür drei Ansichten.

### 3.1 Das Tabs-Sheet

> **Änderung (Review R6, Schritt 5b):** „Tabs“ ist keine Seite mehr, sondern ein **Bottom-Sheet** über deiner aktuellen Ansicht. Es hat eine **feste Kopfzeile** („Neu“, „Alle schließen“), darunter die scrollende Liste. Der **aktuelle Tab** ist hervorgehoben. Jede Zeile zeigt eine **Textvorschau** aus dem gespeicherten Stand (sie rechnet nie), bei Tool→Tool-Navigation die **Tiefe**, und ✕ schließt den Tab samt Lauf. Details: [Kapitel 08](08-ui-tabs-menue.md) §4.1.
!shot[proto](tabs-sheet-handy "Tabs-Sheet auf dem Handy: Kopfzeile Neu und Alle schließen, zwei Tabs mit Textvorschau")

!wide[proto](tabs-sheet-tiefe "Tabs-Sheet über einem Tool (900 dp): der aktuelle Tab ist hervorgehoben und zeigt Ebene 2")


Das Ziel „Tabs“ listet alle offenen Tools mit einem Knopf zum Schließen. Ein Tab hat eine **ID** und einen
Eingabestand; er überlebt einen Neustart, die App beginnt dann aber auf der Startseite und zeigt keinen Tab
([`tabs_controller.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tabs_controller.dart),
[STATE-033](../../spec/03-zustand.md), [STATE-036](../../spec/03-zustand.md), [U3](../../anforderungen.md), [Kapitel 08](08-ui-tabs-menue.md), [30](30-zustand.md)).

### 3.2 Ein geöffneter Tab auf dem Handy

!shot[proto](proto-tabs-compact "Geöffneter Tab auf dem Handy: Zurück-Pfeil, Stern und Schließen im Kopf")

Im Kopf stehen Zurück-Pfeil, Stern (Favorit) und Schließen. Zurück verlässt das Tool, **ohne den Tab zu schließen**
(`leaveTool`). Erst „Schließen“ beendet ihn. Unterschieden wird zwischen einer **Vorschau** (kurz angesehen, noch kein
Tab) und einem Tab ([ADR-0038](../../adr/ADR-0038-tabs-vorschau.md), [Kapitel 08](08-ui-tabs-menue.md) §1).

### 3.3 Dasselbe Tool zweimal

!wide[proto](proto-tabs-expanded "Seitenleiste mit Open tools: zwei Tabs ROT-13, der aktive ist markiert")

Zweimal ROT-13: Der erste Tab hat einen anderen Text als der zweite. Die Seitenleiste zeigt beide unter „Open tools“,
der aktive ist hervorgehoben. Über das Kopier-Symbol rechts neben dem Titel (**In neuen Tab kopieren**) übernimmt man
die Eingaben in einen neuen Tab: Aus einem Tab liegt die Kopie direkt hinter dem Original und die Seite bleibt stehen,
aus der Vorschau entsteht ein neuer Tab am Ende; eine Obergrenze für Tabs gibt es nicht (Review R6)
([STATE-037](../../spec/03-zustand.md)). Das ist Szenario 7 der Architektur: dasselbe Tool in zwei Tabs, Eingaben übernehmen,
Neustart, Zustand ist da ([Kapitel 08](08-ui-tabs-menue.md) §2, §3).

### 3.4 Von Tool zu Tool

Unter manchen Ergebnissen stehen Aktionsknöpfe wie „In ROT-13 öffnen“ (Alphabetwerte → ROT-13, Bild → Hex-Dump). Sie öffnen das andere Tool mit dem Ergebnis als Eingabe, aber **im selben Tab**: Das Ziel legt sich als neue Ebene auf einen **Stapel** des Tabs. „Zurück“ nimmt die oberste Ebene weg und zeigt das erste Tool so, wie du es verlassen hast, auch mit einem noch laufenden Lauf. Im Tabs-Sheet zeigt der Tab die Tiefe. „In neuem Tab öffnen“ in der oberen Ebene macht daraus einen eigenen Tab. Ein Tool darf nur Ziele öffnen, die seine Definition vorab nennt (`opensTools`). Mehr: [Kapitel 35](35-navigation.md) §11.
!shots[proto](tool-aktion-oeffnen-in "Alphabetwerte mit der Aktion In ROT-13 öffnen unter dem Ergebnis"; tool-kind-zurueck "ROT-13 als zweite Ebene im selben Tab, mit der Eingabe und dem Zurück-Pfeil")

## 4. Verlauf, Menü und Einstellungen

### 4.1 Verlauf

!shot[proto](proto-history "Verlauf mit einem Eintrag: ROT-13, Uhrzeit und Ergebnis")

Der Verlauf listet, was du zuletzt gerechnet hast: Tool, Zeit und eine Kurzfassung des Ergebnisses. Der Pfeil rechts
stellt die Eingaben wieder her. Gespeichert wird **beim Verlassen** des Tools, nicht bei jeder Eingabe
([`history.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/history.dart), [STATE-015](../../spec/03-zustand.md), [Kapitel 30](30-zustand.md) §8). Der Titel
kommt aus dem Textschlüssel der Definition, nicht aus der technischen ID.

### 4.2 Menü

> **Änderung (Review R6, Experiment A-38):** Auf dem Handy ist „Menü“ jetzt das **fünfte Ziel** der unteren Leiste (Start, Tools, Favoriten, Tabs, Menü). Es öffnet das Sheet, ohne die Auswahl zu ändern ([Kapitel 08](08-ui-tabs-menue.md) §4.3). Der Teilen-Dialog der Tool-Seite bietet „QR-Code“ nur an, wenn der Link höchstens 1.000 Bytes lang ist ([Kapitel 08](08-ui-tabs-menue.md) §4.4).
!shots[proto](leiste-fuenf-ziele-handy "Ziel Tools gewählt: untere Leiste mit fünf Zielen bis Menu"; teilen-dialog-qr "Teilen-Dialog von ROT-13: Link, Link kopieren, Text kopieren und QR-Code")

Der Knopf mit den drei Punkten oben rechts (Handy, früherer Stand) oder „Menu“ in der Seitenleiste öffnet ein Blatt (Bottom Sheet) mit Verlauf, Einstellungen,
Sprache und Theme ([`tab_host.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/tab_host.dart), `_openMenu`). Das Menü des Zielbilds ist größer
([Kapitel 08](08-ui-tabs-menue.md) §8).

### 4.3 Einstellungen

!shot[proto](proto-settings "Einstellungen: Sprache, Theme, Standard-Koordinatenformat, Textgröße, Verlauf löschen, Zähler zurücksetzen")

Die Einstellungen enthalten Sprache (EN oder DE), Theme (Anzeige des Modus, Standard „system“), das **Standard-Koordinatenformat**,
die Textgröße (Small, Medium, Large) und zwei Aufräum-Aktionen. Alle Eingaben der Nutzerin gelten als öffentlich; es gibt keinen Speicher für vertrauliche Werte ([ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)). Sprache, Theme und Schriftstufe wirken **sofort**
([U8](../../anforderungen.md)): Der oberste Zustandshalter `PrototypeApp` hält sie, und `AppScope` reicht sie nach unten
([`app_scope.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/app_scope.dart), [`settings_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/settings_page.dart), [Kapitel 08](08-ui-tabs-menue.md) §9).

> **Änderung (Review R6):** Die frühere Karte „Demo-Token (geheim)“ entfällt, weil alle Nutzereingaben öffentlich sind und es keinen `SecretStore` mehr gibt ([ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)).

## 5. Was du im Prototyp nicht siehst

Die folgenden Bildschirme des Zielbilds gibt es **nur in der UI-Spezifikation**, nicht als Flutter-Code. Sie sind mit
Bildern in den Kapiteln 05 bis 09 erklärt, dort als „Zielbild“ gekennzeichnet.

| Bildschirm im Zielbild | Kapitel |
|---|---|
| Willkommensseite und Profile | [06](06-ui-start-listen.md) §1 |
| Startseite mit Favoriten und Kategorien, Suche mit Stichwort-Treffern | [06](06-ui-start-listen.md) |
| Aktionsleiste, Info- und Mehr-Sheet | [07](07-ui-tool-seite.md) §2 und §3 |
| Sichern und Laden (Zwischenablage und Teilen per Link/QR gibt es im Prototyp, siehe Abschnitt 4.2) | [07](07-ui-tool-seite.md) §9 bis §11 |
| Tool-Einstellungen, Capabilities | [07](07-ui-tool-seite.md) §12, [08](08-ui-tabs-menue.md) §10 |
| Symboltabellen-Raster | [22](22-symboltabellen.md) |
| Design-Tokens und Typografie | [09](09-ui-design.md) |

Vorbild für alles Sichtbare ist die [UI-Spezifikation](../../../ui/doc/spec/00-plan-und-entscheidungen.md) und das [UI-Handbuch](ui/00-start.html). Wo du
die Konzepte dieses Rundgangs in einer Tabelle mit allen Fundstellen findest, zeigt [Kapitel 03](03-konzepte.md).

## 6. Weiter

- Wo liegt der Code zu jedem Bild: [Kapitel 02](02-prototyp.md).
- Alle Konzepte mit Links: [Kapitel 03](03-konzepte.md).
- Ein eigenes Tool bauen: [Kapitel 20](20-neues-tool.md).
