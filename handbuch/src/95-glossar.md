# 95 · Glossar
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: alle
Verbindlich: Dieses Kapitel enthält keine Regeln. Die Regeln stehen in [`spec/README.md`](../../spec/README.md); die Anforderungen T1 bis P5 stehen in [`anforderungen.md`](../../anforderungen.md).

**Worum es geht und was du danach kannst.** Das Glossar erklärt die Fachbegriffe aus Architektur und Oberfläche in ein bis drei Sätzen und sagt, in welchem Kapitel du die ausführliche Erklärung findest. Du nutzt es, wenn ein Wort im Handbuch, in der Spezifikation oder im Prototyp-Code auftaucht und du es nicht einordnen kannst. Jeder Begriff steht **einmal** hier. Die Kapitel verlinken auf diese Seite und erklären nichts doppelt.

Reine Dart- und Flutter-Begriffe (`final`, `sealed`, `StatefulWidget`, `Stream`, `pumpAndSettle` und andere) stehen mit Beispielen in der [Dart- und Flutter-Referenz](96-dart-flutter-referenz.md). Hier stehen sie nur, wenn sie im Projekt eine eigene Bedeutung haben. Die Namen der Klassen sind so geschrieben, wie sie im Code stehen. Die Liste ist alphabetisch, Umlaute zählen wie ihr Grundbuchstabe.

Sprungmarken: [A](#a) · [B](#b) · [C](#c) · [D](#d) · [E](#e) · [F](#f) · [G](#g) · [I](#i) · [J](#j) · [K](#k) · [L](#l) · [M](#m) · [N](#n) · [O](#o) · [P](#p) · [R](#r) · [S](#s) · [T](#t) · [U](#u) · [V](#v) · [W](#w) · [Z](#z)

## A

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Abhängigkeitsregel** | Abhängigkeiten zeigen nur nach innen. Der Kern (`gcw_core`) kennt weder die App noch den Server, die App und der Server kennen den Kern. Ein Architekturtest prüft das mit einer Importsuche. | [Kapitel 10](10-architektur.md) |
| **acceptedKeys** | Menge der Schlüssel, die ein Tool annimmt. Sie wird aus den Feldern, der Familie (`member`), dem Codec (`mode`) und den Koordinatenfeldern (`format`, `subtype`) abgeleitet und nie von Hand gepflegt. Jeder andere Schlüssel ergibt `error_field_unknown`. | [Kapitel 12](12-tool-modell.md) |
| **Adapter** | Klasse, die einen Port mit einer konkreten Technik erfüllt. Beispiel: `PrefsKeyValueStore` erfüllt `KeyValueStore` mit `SharedPreferences`. Nur der Adapter kennt das Plugin. | [Kapitel 10](10-architektur.md) |
| **ADR** | Architecture Decision Record: kurze, nummerierte Entscheidung mit Kontext, Optionen und Folgen. Die Dateien liegen unter `refactoring/arc/adr/`; eine Entscheidung ändert sich nur durch einen neuen ADR. | [Kapitel 00](00-einstieg.md) |
| **Aktionsleiste** | Leiste der Tool-Seite mit vier festen Zielen: Teilen, Verlauf, Tabs (n) und Mehr. Auf `compact` liegt sie unter dem Inhalt, auf `medium` und `expanded` im Kopf. Im Prototyp gibt es sie nicht, dort stehen Symbole in der Kopfzeile. | [Kapitel 07](07-ui-tool-seite.md) |
| **Aktionsspalte** | Ab 600 dp Breite hat eine Listenzeile (`ToolTile`) eine eigene Spalte, in der ihre Aktionen („In neuem Tab öffnen“, Favorit) als sichtbare Knöpfe stehen, ohne ⋮ und ohne Langdruck. Darunter (kompakt) öffnet der Langdruck ein Sheet mit denselben Aktionen. Ersetzt das frühere „Seitenmenü“. | [Kapitel 06](06-ui-start-listen.md) |
| **Alias** | Alternativer Bezeichner für eine umbenannte Tool- oder Feld-ID. Er hält alte Links, Tabs und gespeicherte Werte gültig. | [Kapitel 35](35-navigation.md) |
| **App Link / Universal Link** | Betriebssystem-Mechanismus, der einen HTTPS-Link direkt in der installierten App öffnet (Android: App Link, iOS: Universal Link). Ohne App öffnet derselbe Link die Web-Variante. | [Kapitel 35](35-navigation.md) |
| **AppException** | Typisierter Fehler der Logik mit `code` (Übersetzungsschlüssel), `kind` (Fehlerart), optional `limitKind` und kleinen `fields` (zum Beispiel der Feldname). Sie wird als `Err` zurückgegeben, nicht geworfen. | [Kapitel 40](40-fehler.md) |
| **ARB** | Application Resource Bundle: JSON-Datei mit Übersetzungen (`app_en.arb`, `app_de.arb`). Sie ist die Quelle des Textkatalogs und der Austauschformat zu Crowdin. | [Kapitel 50](50-i18n.md) |
| **Asset** | Mitgelieferte Datei, die nicht Code ist (Bild, JSON-Daten). Die Logik liest Assets nicht direkt, sondern über den Port `AssetSource`. | [Kapitel 22](22-symboltabellen.md) |
| **AssetRef** | Verweis auf eine Datei, die im Arbeitsspeicher des Tabs liegt (`AssetStore`, nie serialisiert). Tool-zu-Tool-Aktionen reichen Dateien so weiter, ohne Bytes zu kopieren. | [Kapitel 26](26-dateien-bilder-teilergebnisse.md) |
| **AssetSource** | Port des Kerns mit der Methode `loadString(path)`. Die App liest aus dem Bundle, der Server aus dem Dateisystem, Tests aus dem Speicher. | [Kapitel 22](22-symboltabellen.md) |

## B

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Barrierefreiheit** | Bedienbarkeit für alle, zum Beispiel durch Semantik-Beschriftungen, ausreichenden Kontrast und Tippziele von mindestens 48 dp. Das Design-System legt die Werte zentral fest. | [Kapitel 09](09-ui-design.md) |
| **Beitrag (contrib)** | Datei `contrib/<punkt>.dart` im Tool-Ordner mit einer Liste (`<punkt>Contributions`), die der Generator in die Liste eines Erweiterungspunkts einsammelt. Ein neues Koordinatenformat, eine Einheit oder ein Alphabet ist ein solcher Beitrag. | [Kapitel 58](58-erweiterungen.md) |
| **Build-Pipeline** | Die Stufen, die bei jeder Änderung automatisch laufen (Setup, Generator, Analyse, Tests, Builds). Sie sorgt dafür, dass generierte Dateien nicht eingecheckt werden müssen. | [Kapitel 90](90-build-pipeline.md) |
| **BuildContext** | Position eines Widgets im Baum. Über ihn findet man `Theme`, `MediaQuery` und Scopes oberhalb. | [Kapitel 96](96-dart-flutter-referenz.md) |
| **Builder (Flutter)** | Widget oder Parameter, der eine Funktion bekommt und das Kind erst **später** baut, wenn Platz, Kontext oder Daten bekannt sind (`LayoutBuilder`, `Builder`, `builder:`). Nicht zu verwechseln mit dem Builder-Entwurfsmuster. | [Kapitel 96](96-dart-flutter-referenz.md) |

## C

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **CalcTool** | Tool-Art für eine Berechnung mit einem Ergebnis. Sie hat `run(model, ctx)` und liefert `FutureOr<Result<ToolOutput>>`, ist also synchron oder asynchron. Beispiel: Division. | [Kapitel 12](12-tool-modell.md) |
| **Capability** | Fähigkeit des Geräts oder der Plattform (Beispiele, unverifiziert: Dateisystem, Standort; Kamera und Mikrofon nutzt GC Wizard nicht). Ein Tool deklariert sie als Daten, und der Rahmen zeigt bei fehlender Fähigkeit eine Hinweiskarte, statt dass das Tool eine Plattformweiche enthält. Im Prototyp nicht gebaut. | [Kapitel 08](08-ui-tabs-menue.md) |
| **ChangeNotifier** | Flutter-Klasse, die Hörer benachrichtigt (`notifyListeners()`). Im Prototyp erben `ToolForm`, `TabsController` und `FavoritesStore` davon (der Lauf liegt in `RunController`/`ToolSession`, ohne Flutter). | [Kapitel 96](96-dart-flutter-referenz.md) |
| **checkpoint** | `await ctx.checkpoint()`: kooperativer Haltepunkt im Tool. Gibt dem Event-Loop alle ca. 8 ms Luft und wirft `RunCancelled`, wenn abgebrochen wurde. Synchroner Code ohne `checkpoint()` ist nicht unterbrechbar. | [Kapitel 45](45-jobs.md) |
| **Choice** | Auswählbarer Wert mit stabiler `id` und Textschlüssel `labelKey`. Sie wird für Auswahlfelder, Familienmitglieder und Decoder benutzt. | [Kapitel 13](13-feldmodell.md) |
| **Chunk** | Teildatei eines Web-Builds (JavaScript), die erst bei Bedarf geladen wird. Jedes Tool-Modul und jede Sprache der Texte ist ein eigener Chunk, weil sie per `deferred` importiert werden. | [Kapitel 15](15-generator.md) |
| **Clean Architecture** | Schichtenmodell, bei dem Abhängigkeiten nur nach innen zeigen: Kern mit Logik, außen Oberfläche und Plattform. Im Projekt eine Leitplanke, kein Dogma. | [Kapitel 16](16-architektur-qualitaet.md) |
| **CodecTool** | Tool-Art mit zwei reinen Funktionen `encode` und `decode`. Der Kern wählt die Richtung anhand des Schlüssels `mode`, das Tool sieht sie nie. Die Definition führt `codec: true`. | [Kapitel 12](12-tool-modell.md) |
| **Composition Root** | Die eine Stelle, an der Implementierungen verdrahtet werden. In der App ist das `AppServices.standard()`, im Server `startServer`. Widgets erzeugen keine Stores selbst. | [Kapitel 10](10-architektur.md) |
| **createEntry** | Top-Level-Funktion in jedem `run.dart`, die den `ToolEntry` liefert. Sie ist die Naht zum Generator: Er sucht genau diesen Namen. | [Kapitel 12](12-tool-modell.md) |
| **Crowdin** | Übersetzungsplattform, auf der die Übersetzungen gepflegt werden. Die Quelle bleiben die ARB-Dateien im Tool-Ordner. | [Kapitel 50](50-i18n.md) |

## D

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Deeplink** | Link der Form `/tool/<id>/<member>?feld=wert`, der ein Tool mit Eingaben öffnet, im Browser und in der installierten App. Das Parsen ist eine eigene Funktion (`parseToolLink`). | [Kapitel 35](35-navigation.md) |
| **deferred** | Dart-Importform `import '…' deferred as d;`. Der Code wird erst durch `await d.loadLibrary()` geladen. Im Web erzeugt das einen eigenen Chunk, und genau darauf beruht das Lazy Loading. | [Kapitel 15](15-generator.md) |
| **Delta (DELTA-nnn)** | Dokumentierte Abweichung zwischen UI-Spezifikation und Architektur-Spezifikation. Jede Abweichung steht zuerst als Zeile in der Delta-Liste, danach im Code. | [Kapitel 57](57-ui-und-architektur.md) |
| **Design-Token** | Benannter Designwert (Farbe, Abstand, Radius, Schriftstufe), den Widgets über das Theme abrufen, statt feste Zahlen zu schreiben. Ein Redesign ändert die Tokens, nicht die Tool-Ordner. | [Kapitel 09](09-ui-design.md) |
| **dp** | Density-independent Pixel: geräteunabhängige Längeneinheit in Flutter. Die Fensterklassen und Tippziele sind in dp angegeben. | [Kapitel 05](05-ui-ueberblick.md) |

## E

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **erschöpfender switch** | Ein `switch` über einen `sealed`-Typ oder ein Enum, der alle Fälle behandelt. Der Compiler meldet jeden fehlenden Fall, und ein `default` ist dann unnötig und sogar schädlich. | [Kapitel 96](96-dart-flutter-referenz.md) |
| **Erweiterungspunkt** | Datenliste, die der Generator aus den Beiträgen der Tool-Ordner einsammelt (Koordinatenformate, Einheiten, Konstanten, Alphabete). Ein neuer Eintrag ist eine Zeile Daten, keine Codeänderung an zentraler Stelle. | [Kapitel 58](58-erweiterungen.md) |

## F

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Falltabelle** | Liste typisierter Testfälle, zum Beispiel als Records. Jeder Fall wird ein eigener `test`, nicht ein Durchlauf in einer Schleife. | [Kapitel 60](60-tests.md) |
| **Familie (FamilyBody)** | Ein Tool mit mehreren Mitgliedern, die eine gemeinsame Oberfläche teilen (Zahlenfolgen). Die Mitglieder sind Daten (`Choice`) und Funktionen, keine Ordner. `FamilyBody(members, fields)` beschreibt die Oberfläche. | [Kapitel 21](21-familien.md) |
| **Favoriten** | Menge von Tool-IDs unter dem Schlüssel `v1/favorites`, alphabetisch angezeigt. Stern, Favoritenseite und Seitenleiste lesen dieselbe Quelle. | [Kapitel 06](06-ui-start-listen.md) |
| **Fensterklasse** | Grober Breitenbereich mit eigenem Namen: `compact` (unter 600 dp), `medium` (unter 1100 dp), `expanded` (darüber). Der Rahmen richtet sich danach, die Tool-Ordner kennen sie nicht. | [Kapitel 05](05-ui-ueberblick.md) |
| **FieldKind** | `sealed class` der Feldarten (`TextFieldKind`, `IntegerFieldKind`, `DecimalFieldKind`, `FlagFieldKind`, `ChoiceFieldKind`, `MultiFieldKind`, `CoordinateFieldKind`, `UnitFieldKind`, `AlphabetFieldKind`). Sie bestimmt Prüfung, Widget und Schema. | [Kapitel 13](13-feldmodell.md) |
| **FieldSpec** | Beschreibung eines Eingabefeldes als Daten: `id`, `labelKey`, `kind` und `defaultValue`. Ein Tool beschreibt seine Eingaben so, statt sie selbst zu prüfen. | [Kapitel 13](13-feldmodell.md) |
| **FieldValues** | Geprüfte, typisierte Eingabewerte, die nur der Kern erzeugt. Getter wie `text`, `integer`, `decimal`, `flag`, `choice`, `mode` liefern den Wert ohne weitere Typprüfung. | [Kapitel 13](13-feldmodell.md) |
| **FilePickerPort** | Port der App zum Auswählen von Dateien. Im Prototyp nicht verdrahtet (`UnwiredFilePicker`); Tests nutzen `FakeFilePicker`. | [Kapitel 26](26-dateien-bilder-teilergebnisse.md) |
| **Flavor** | Build-Variante mit eigener App-ID und eigenem Namen: Normal, Gold, Nightly. Android nutzt Product Flavors, der Code liest `appFlavor`. Die Varianten unterscheiden sich per Konfiguration, nicht per Code. | [Kapitel 70](70-varianten.md) |
| **FormBody** | Regelfall der Oberfläche: Felder untereinander und darunter das Ergebnis. `FormBody(fields)` ist die einfachste `ToolBody`-Variante. | [Kapitel 12](12-tool-modell.md) |
| **FutureOr** | Dart-Typ für „entweder ein Wert oder ein `Future` davon“. `CalcTool.run` nutzt ihn, damit Tools synchron oder asynchron sein dürfen. | [Kapitel 96](96-dart-flutter-referenz.md) |

## G

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Generator** | Das Dart-Programm `gcw_core/tool/gen.dart`, das aus den Tool-Ordnern die Registrierung erzeugt: Definitionsliste, Lader mit `deferred`-Importen, Textkataloge und die Listen der Erweiterungspunkte. Es läuft im Setup und in der Pipeline automatisch. | [Kapitel 15](15-generator.md) |
| **Gold** | Eine der drei Build-Varianten (neben Normal und Nightly). Die Variante hat im Web ein eigenes Speicherpräfix `gold/`. | [Kapitel 70](70-varianten.md) |
| **Gruppe** | Sammlung von Tools in der Tools-Liste. Die Gruppen-ID ist ein Textschlüssel `group.<name>`, die Reihenfolge ergibt sich aus `order` und danach der `id`. | [Kapitel 06](06-ui-start-listen.md) |

## I

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **i18n / l10n** | Internationalisierung (die App auf mehrere Sprachen vorbereiten) und Lokalisierung (eine konkrete Sprache liefern). Texte stehen als statische Schlüssel im Tool-Ordner. | [Kapitel 50](50-i18n.md) |
| **IndexedStack** | Flutter-Widget, das ein Kind zeigt, aber alle Kinder gebaut und lebendig hält. Der Rahmen nutzt es, damit jeder Tab seine Eingaben behält. | [Kapitel 96](96-dart-flutter-referenz.md) |
| **InheritedWidget** | Flutter-Mittel, Daten im Baum nach unten zu reichen, ohne Parameter durch jede Ebene. Im Prototyp ist `AppScope` so gebaut (Sprache, Theme, Schriftstufe). | [Kapitel 96](96-dart-flutter-referenz.md) |
| **Isolate** | Dart-Ausführungseinheit mit eigenem Speicher. Im Zielbild laufen lange Jobs in einem Isolate, im Prototyp läuft der Job im Hauptthread. | [Kapitel 45](45-jobs.md) |

## J

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Job** | Nur noch ein **Server-Begriff**: Ein Lauf, der länger als `GCW_RUN_SYNC_MS` (500 ms) dauert, bekommt `202` und wird unter `GET /jobs/<id>` abrufbar. Es gibt keine Job-Tool-Art mehr; jedes Tool hat denselben `run`. | [Kapitel 45](45-jobs.md) |
| **JobEvent** | **Entfallen (R6)**, ersetzt durch `RunEvent` (`RunProgress`, `RunPartial`, `RunDone`, `RunError`). | [Kapitel 45](45-jobs.md) |
| **JobTool** | **Entfallen (R6)**: Es gibt keine Tool-Art für lange Läufe. Ein langsames Tool ist ein `CalcTool` mit `async`, `ctx.progress` und `await ctx.checkpoint()` (Beispiel: der langsame Zähler). | [Kapitel 45](45-jobs.md) |

## K

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Kern (gcw_core)** | Flutterfreies Dart-Paket mit Verträgen, Feldmodell, Tools, Generator und Ports. App und Server benutzen denselben Kern. Er importiert weder Flutter noch `dart:io`. | [Kapitel 10](10-architektur.md) |
| **KeyValueStore** | Speicher-Port des Kerns (`readString`, `writeString`, `readStringList`, …). Die App erfüllt ihn mit `SharedPreferences`, Tests mit `InMemoryKeyValueStore`. | [Kapitel 30](30-zustand.md) |
| **Konsistenztest** | Test, der zwei Dateien gleich hält, die zusammengehören (zum Beispiel `members_data.dart` und `members.dart`). Er ersetzt eine zentrale Liste. | [Kapitel 60](60-tests.md) |

## L

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **latest wins** | Bei mehreren Läufen zählt nur das Ergebnis des neuesten. Der `RunController` merkt sich eine Lauf-ID und verwirft verspätete Ereignisse eines älteren Laufs. | [Kapitel 45](45-jobs.md) |
| **Lazy Loading** | Code erst laden, wenn er gebraucht wird. Im Web geschieht das über `deferred`-Importe und Chunks. | [Kapitel 15](15-generator.md) |

## M

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **material_ui** | Paket, aus dem die App die Material-Widgets importiert (`package:material_ui/material_ui.dart`). Der Import von `package:flutter/material.dart` ist abgelöst. | [Kapitel 55](55-ui.md) |
| **Modell** | Unveränderliche Klasse mit den geprüften Eingaben eines Tools, zum Beispiel `Rot13Model`. `create(FieldValues)` baut sie aus den geprüften Werten. | [Kapitel 12](12-tool-modell.md) |
| **MUSS / SOLL / KANN** | Normative Wörter der Spezifikation mit der Bedeutung wie in RFC 2119. Nur diese Verben begründen Pflichten. Das Handbuch selbst enthält keine neuen Regeln. | [Kapitel 00](00-einstieg.md) |
| **Multitool** | Ein Werkzeug, das viele kleine Decoder unter einer Oberfläche bündelt. Ein neuer Decoder ist ein Beitrag im Tool-Ordner. | [Kapitel 23](23-coord-multitool.md) |

## N

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Nightly** | Eine der drei Build-Varianten, gedacht für den täglichen Test. Sie unterscheidet sich von Normal und Gold durch App-ID und Namen. | [Kapitel 70](70-varianten.md) |

## O

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Objektkatalog** | Beschreibung aller Bausteine des UI-Kits (`Gcw*`) im UI-Handbuch, mit Namen, Zweck und Entstehungsplan. Er gehört zur UI-Quelle, nicht zu diesem Handbuch. | [Kapitel 55](55-ui.md) |
| **OpenAPI** | Maschinenlesbare Beschreibung der REST-Schnittstelle. Der Server erzeugt sie aus den Tool-Definitionen (`/openapi.json`), das Eingabeschema je Tool aus den `FieldSpec`. | [Kapitel 65](65-server.md) |
| **OpenToolAction** | Aktion eines Tools, die ein anderes Tool mit Werten öffnet („Tool zu Tool“). Ziele stehen als IDs in `ToolDefinition.opensTools`. | [Kapitel 35](35-navigation.md) |

## P

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Pattern Matching** | Dart-3-Fähigkeit, Werte nach ihrer Form zu prüfen und gleichzeitig zu zerlegen (`case Ok(:final value)`). Zusammen mit `sealed` prüft der Compiler die Vollständigkeit. | [Kapitel 96](96-dart-flutter-referenz.md) |
| **Port** | Schnittstelle des Kerns zur Außenwelt, als `abstract interface class` geschrieben (`KeyValueStore`, `AssetSource`). App und Server liefern die Adapter. | [Kapitel 10](10-architektur.md) |
| **problem+json** | Standardformat für Fehler einer HTTP-Schnittstelle (`application/problem+json`). Der Server bildet `AppException` darauf ab, mit Status je Fehlerart. | [Kapitel 65](65-server.md) |
| **Profil** | Auswahl auf der Willkommensseite: „Neu hier“ zeigt Erklärungen und Tipps, „Erfahren“ ist kompakter. Das Profil ändert die Darstellung, nicht die Menge der Tools. | [Kapitel 06](06-ui-start-listen.md) |
| **Prototyp** | Lauffähige Anschauung unter `refactoring/arc/prototype/` mit den Paketen `gcw_core`, `gcw_app` und `gcw_server`. Er belegt die Architektur, ist aber keine Vorlage für das Aussehen. | [Kapitel 02](02-prototyp.md) |
| **pumpTool** | Test-Hilfe, die eine Tool-Seite ohne Rahmen aufbaut. Ihr Gegenstück `pumpApp` baut die ganze App mit Rahmen und Tabs. | [Kapitel 60](60-tests.md) |

## Q

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **qrMaxBytes** | Obergrenze (1.000 Bytes, ANNAHME A-42) für einen Teilen-Link, der noch als QR-Code taugt; `fitsQr` prüft sie im Kern. | [Kapitel 35](35-navigation.md) |

## R

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Rahmen** | Die App-Hülle mit Navigation, Tabs, Menü und Seitenleiste. Er enthält keine Tool-Logik und lässt sich tauschen, ohne einen Tool-Ordner zu ändern. | [Kapitel 05](05-ui-ueberblick.md) |
| **Record** | Dart-Typ für mehrere Werte ohne eigene Klasse, zum Beispiel `(String, Map)` oder `({String name, int n})`. | [Kapitel 96](96-dart-flutter-referenz.md) |
| **Renderer** | Funktion, die zu einer Feldart das passende Widget liefert (`buildField` mit einem `switch` über `FieldKind`). Eine neue Feldart bricht den Build, bis sie hier ergänzt ist. | [Kapitel 55](55-ui.md) |
| **Reservierte Schlüssel** | Die Namen `member`, `mode`, `format` und `subtype` neben den Feld-IDs. Sie dürfen keine Feld-ID sein. | [Kapitel 13](13-feldmodell.md) |
| **Result (Ok, Err)** | `sealed`-Rückgabetyp der Logik: `Ok(value)` oder `Err(AppException)`. Erwartete Fehler kommen so zurück, ohne Ausnahme und ohne stillen Standardwert. | [Kapitel 40](40-fehler.md) |
| **retention** | Aufbewahrungsregel für Verlauf und App-Zwischenablage: reine Funktion `retentionDrops` im Kern, gesteuert von `keepDays`/`keepEntries`. | [Kapitel 30](30-zustand.md) |
| **RunContext** | Was ein Tool vom Host braucht: `assets`, `catalogs`, `isCancelled`, `progress`, `progressIndeterminate`, `partial` und `checkpoint()` (der Browser darf zeichnen, Abbruch wird geprüft). Keine Sprache, keine Oberfläche, kein Isolate. | [Kapitel 45](45-jobs.md) |
| **RunController** | Führt **einen** Lauf je Tab aus und hält den `RunState` (`idle`, `running`, `runningVisible`, `done`, `error`, `cancelled`). Nur der neueste Lauf schreibt; ein Tab-Wechsel bricht nichts ab, das Schließen schon. Im flutterfreien Kern. | [Kapitel 45](45-jobs.md) |
| **RunMode** | `auto` (live rechnen, 250 ms Entprellung) oder `manual` (Berechnen-Knopf). Hinweis in `ToolDefinition.runMode`, keine Tool-Art; unter `auto` schaltet die Sitzung bei langsamen Läufen selbst auf `manual` und nie zurück. | [Kapitel 45](45-jobs.md) |
| **RunPartial** | `RunEvent` mit einem Teilergebnis (`ctx.partial(output)`). Nur das letzte zählt; nach Ende, Abbruch oder Fehler verwirft die Oberfläche es. | [Kapitel 45](45-jobs.md) |

## S

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **sealed class** | Dart-Klasse mit fester Variantenliste in einer Datei. iin `switch` darüber muss alle Varianten behandeln. `Result`, `Jobivent`, `FieldKind` und `ToolBody` sind so gebaut. | [Kapitel 96](96-dart-flutter-referenz.md) |
| **Server-Variante** | GUI-lose Ausführung des Kerns: RiST-Aufruf, Logikfunktion, JSON-Antwort. Sie liegt in `gcw_server`, braucht nur `dart:io` und beweist, dass der Kern ohne Flutter läuft. | [Kapitel 65](65-server.md) |
| **Sheet** | ibene über der Seite. Auf `compact` ist es ein Bottom Sheet (von unten), auf `medium` und `expanded` ein Dialog oder Seitenpanel. Der Inhalt ist derselbe Baustein. | [Kapitel 07](07-ui-tool-seite.md) |
| **Snapshot** | Kopie des iingabestands. `ToolForm.snapshot()` liefert sie für Tab und Verlauf, `TabSnapshot` ist ein iintrag des `TabsController` (ID, Tool, Werte). | [Kapitel 30](30-zustand.md) |
| **Spike** | Kleiner Wegwerf-Versuch, der eine technische Frage klärt, bevor eine Entscheidung fällt. Beispiel: S-3 misst, was `deferred` im Web-Build bewirkt. Das Ergebnis steht in `spikes/<name>/README.md`. | [Kapitel 15](15-generator.md) |
| **Stream** | Folge von Werten über die Zeit. Jobs liefern einen `Stream<Jobivent>`, erzeugt mit `async*` und `yield`. | [Kapitel 45](45-jobs.md) |
| **SymbolPainterBuilder** | Schnittstelle der App, die zu einer Symboltabelle die Zeichnung der Symbole liefert (`SymbolPaintRequest`). Wird, wie eigene Views, `deferred` geladen. | [Kapitel 25](25-views-und-maler.md) |
| **Symboltabelle** | Nachschlagewerk mit Bildern oder Texten (zum Beispiel Flaggen). Sie ist ein Ordner mit Daten und Assets. Das Zielbild führt sie im Server als `omitted` (kein RiST-Aufruf), der Prototyp bietet `flag_lookup` über den Asset-Port auch im Server an. | [Kapitel 22](22-symboltabellen.md) |

## T

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Tab** | Offenes Tool mit eigenem Eingabestand, das die App festhält, bis es geschlossen wird. Tabs überleben den Neustart. Ein Tab hat eine stabile ID. | [Kapitel 08](08-ui-tabs-menue.md) |
| **TabPreview** | Vorschau eines Tabs im Tabs-Sheet (Titel, Eingabetext, Ergebnistext). Wird aus dem Snapshot berechnet und startet nie einen Lauf. | [Kapitel 08](08-ui-tabs-menue.md) |
| **Theme / ThemeData** | Flutter-Objekt mit Farbrollen, Schriftstufen und Komponenten-Aussehen. Widgets lesen es mit `Theme.of(context)`. `buildTheme` ist die einzige Stelle mit Farbwerten. | [Kapitel 09](09-ui-design.md) |
| **Tool-ID** | Stabiler Bezeichner (snake_case) eines Tools. Er steht in Links, Verlauf, Tabs und REST. Eine Umbenennung braucht einen Alias. | [Kapitel 30](30-zustand.md) |
| **Tool-Ordner** | Ein Ordner `tools/<kategorie>/<tool_id>/` mit Definition, Logik, Modell, Texten und Assets. Ein neues Tool ist genau ein neuer Ordner, ohne Änderung an zentralen Dateien. | [Kapitel 20](20-neues-tool.md) |
| **ToolBody** | `sealed class`, die die Oberfläche eines Tools als Daten beschreibt. Im Prototyp gibt es `FormBody` und `FamilyBody`, das Zielbild sieht weitere Varianten vor. | [Kapitel 12](12-tool-modell.md) |
| **ToolDefinition** | Nur-Daten-Klasse eines Tools: `id`, `titleKey`, `category`, `body`, `codec`, `runMode`, `timeLimit`, `server`, `keywords`, `groups`, `order`. Sie wird beim Start für Liste und Suche geladen, das Tool selbst erst beim Öffnen. | [Kapitel 12](12-tool-modell.md) |
| **ToolEntry** | Typgelöschter Adapter um ein `Tool<M>`. Seine Methode `runValues` prüft die Werte, baut das Modell und führt das Tool je nach Art aus. App und Server rufen nur diese Methode auf. | [Kapitel 12](12-tool-modell.md) |
| **ToolForm** | Eingabezustand einer Tool-Seite in der App: Startwerte, Controller, Modus, `values()` und `snapshot()`. Er ist ein `ChangeNotifier` und ohne Widget testbar. | [Kapitel 07](07-ui-tool-seite.md) |
| **ToolFrame** | Ein Eintrag im Tool-Stapel eines Tabs (Tool-ID, Werte). Tool zu Tool legt einen weiteren Frame an; „Zurück“ entfernt ihn. | [Kapitel 35](35-navigation.md) |
| **ToolOutput** | `sealed`-Ergebnis eines Tools (zum Beispiel `TextOutput`, `NumberOutput`). UI und Server stellen dieselbe Form dar. | [Kapitel 12](12-tool-modell.md) |
| **ToolSession** | Tab-Sitzung eines Tools: besitzt den `RunController`, die Werte, die Betriebsart (`RunMode`), die Entprellung und das Flag `stale`. | [Kapitel 45](45-jobs.md) |
| **Typ-Löschung** | Das statische Vergessen eines Typarguments. Die Liste `toolEntries` enthält Tools mit verschiedenen Modellen, und der Aufrufer sieht nur `ToolEntry`. In Dart bleiben Typargumente zur Laufzeit erhalten. | [Kapitel 96](96-dart-flutter-referenz.md) |

## U

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **UI-Kit** | Sammlung der generischen Bausteine (`Gcw*`), die Felder, Tabellen und Dialoge zeichnen. Sie kennt keine Tool-Logik. Im Prototyp stehen die wenigen Bausteine direkt in `gcw_app`. | [Kapitel 55](55-ui.md) |
| **UnknownToolException** | Eigener Ausnahmetyp, den `loadTool` wirft, wenn eine ID nicht existiert (alter Tab, veralteter Link). Er ist eine `Exception`, kein `Error`. | [Kapitel 12](12-tool-modell.md) |

## V

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **validateValues** | Zentrale Prüfung des Kerns. Sie vergleicht Rohwerte mit den `FieldSpec` und liefert `FieldValues` oder genau einen Fehler mit dem Feldnamen. | [Kapitel 13](13-feldmodell.md) |
| **keepDays / keepEntries** | Zwei Einstellungen je Bereich (Verlauf, App-Zwischenablage): Einträge älter als X Tage bzw. jenseits der neuesten Y Einträge werden beim App-Start und nach einer Änderung entfernt; `0` = aus. Standard (Annahme): Verlauf 30 Tage / 0, Zwischenablage 7 Tage / 0. Tabs werden nie aufgeräumt. | [Kapitel 30](30-zustand.md), [STATE-041](../../spec/03-zustand.md) |
| **Verlauf** | Liste der letzten Läufe mit Zusammenfassung und Werten. iin iintrag entsteht beim Verlassen eines Tools, nicht bei jeder iingabe. | [Kapitel 07](07-ui-tool-seite.md) |
| **Vorschau** | iin Tool, das ohne Tab geöffnet ist. iin Tab entsteht erst durch „In neuen Tab kopieren“. Die Vorschau wird beim Verlassen verworfen. | [Kapitel 08](08-ui-tabs-menue.md) |

## W

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Wasm (WebAssembly)** | Binäres Format für Browser, ein Ziel des Flutter-Web-Builds. Der Wasm-Build bündelt `deferred`-Module in eine Datei, deshalb ist JavaScript das Primärziel für Lazy Loading. | [Kapitel 15](15-generator.md) |
| **Werte-Map** | `Map<String, Object?>` mit den Rohwerten einer Tool-Seite, Schlüssel sind die Feld-IDs. Sie geht in `runValues`, in Tabs, in den Verlauf und in den REST-Aufruf. | [Kapitel 30](30-zustand.md) |
| **Widget** | Unveränderliche Beschreibung eines Teils der Oberfläche in Flutter. Flutter baut daraus einen Baum und zeichnet ihn. | [Kapitel 96](96-dart-flutter-referenz.md) |
| **WithCache** | `SharedPreferencesWithCache`: die neue API von `shared_preferences`, die alle Werte im Speicher hält (schnelles Lesen); Basis des Adapters `PrefsKeyValueStore`. | [Kapitel 30](30-zustand.md) |
| **Workspace** | Mehrere Dart-Pakete in einem Repository mit gemeinsamer Auflösung (`workspace:` in der `pubspec.yaml`). Der Prototyp hat drei. | [Kapitel 02](02-prototyp.md) |

## Z

| Begriff | Erklärung | Kapitel |
|---|---|---|
| **Zahlenfolge** | Familie von Mitgliedern „n-te Zahl“ und „Vorkommen suchen“. Eine neue Folge ist eine Zeile Daten plus eine Funktion. | [Kapitel 21](21-familien.md) |
| **Zielbild** | Das, was die Spezifikation und die UI-Spezifikation verlangen. Der Prototyp zeigt davon einen Ausschnitt. Das Handbuch kennzeichnet beides mit „Zielbild:“ und „Im Prototyp:“. | [Kapitel 05](05-ui-ueberblick.md) |
