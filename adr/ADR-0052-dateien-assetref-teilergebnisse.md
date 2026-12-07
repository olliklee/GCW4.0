# ADR-0052: Dateien, Bilder, `AssetRef` und Teilergebnisse
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: C   Datum: 2026-12-09   [R6-S6b-B]
Betrifft: T1, T4, U2, U3, U7, Q1, Q2, Q4, P2, P4
Verfeinert: ADR-0042 (Feldarten, A-24 „Datei“), ADR-0044 (Lauf-Vertrag, `RunPartial`), ADR-0046 (Ausgabe, A-33), ADR-0048 Nr. 9 (Binärdaten zwischen Tools, A-37), ADR-0030/0051 Nr. 5 (Symboltabellen im Server). Ersetzt keinen ADR. Anlass: Offene-Punkte-Prüfung nach Schritt 6, Teil 6b-B (`uebergabe.md` §0).

## Entscheidung
1. **Neue Feldart `FileFieldKind`** (sealed Erweiterung von `FieldKind`): Das Tool bekommt über `values.file(id)` eine `FileValue(name, bytes, mime?)`. Filter (`extensions`, `mimeTypes`) arbeiten wie das HTML-Attribut `accept` (Endung **oder** MIME), `maxBytes` ist eine harte Grenze. Alles liegt in `gcw_core/lib/src/files.dart` und `fields.dart` und ist flutterfrei.
2. **`AssetRef` + `AssetStore`:** Zwischen Tools, in Tab-Records, Frames und Verlauf wandert nie der Inhalt, nur ein kleiner Verweis `AssetRef(id, name, size, mime?)`. Die Bytes liegen in einem **RAM-Speicher je Tab** (`TabSnapshot.assets`), werden nie serialisiert und beim Schließen des Tabs freigegeben. Nach einem Neustart bleibt der Verweis, die Datei ist weg: Das Feld zeigt „Datei nicht mehr da“, es gibt **keinen** Lauf, **keinen** Fehler-Dialog.
3. **`OpenToolAction` trägt Dateien in `values`:** Ein Tool legt eine `FileValue` (z. B. `BinaryOutput.toFile()`) in `values`; der Rahmen (`TabsController.push`) legt sie im Speicher des Tabs ab und übergibt dem Ziel den `AssetRef`. Es gibt **kein** getrenntes Feld `OpenToolAction.assets` (Abweichung von ADR-0048 Nr. 9, siehe Begründung).
4. **`BinaryOutput(bytes, mime, name?)`** als neue `ToolOutput`-Variante: `copy == null` (A-33, OUT-006), `display` beschreibt die Datei (`name · 123 B`, ohne Locale). Die App zeichnet `image/*` per `Image.memory`, blendet „Kopieren“ aus und zeigt sonst nur die Beschreibung. Server: `{"type":"binary","value":{"name","mime","size","data":<Base64>}}`.
5. **Dateiauswahl hinter `FilePickerPort`** (App-Paket): Der Prototyp hat **keine** Auswahl-Bibliothek. Standard ist `UnwiredFilePicker` („Prototyp: Dateiauswahl nicht verdrahtet“, Knopf gesperrt); Tests speisen Bytes über `FakeFilePicker` ein. Ein späteres Paket (z. B. `file_picker`) gehört hinter diese Schnittstelle (Q4, Wrapper-Pflicht).
6. **Server: Datei als Base64 im JSON** (`{"name","data","mime"?}`), nicht Ablehnung. Der Kern prüft sie wie jede Eingabe; zu große Dateien → `413 error_file_too_large`, zu große Bodies → `413 payload_too_large` (Konfiguration `GCW_MAX_BODY_BYTES`, Standard 2 MiB). Fehlende oder kaputte Dateien → `422`.
7. **Teilergebnisse über `ctx.partial(output)`** (nicht über `Stream<RunEvent>`): `RunContext.partial` meldet ein `RunPartial` auf demselben Weg wie `progress`. Die Oberfläche zeigt das **letzte** Teilergebnis, solange der Lauf sichtbar läuft (`runningVisible`). **Ende ersetzt es; Abbruch, Fehler und Zeitlimit verwerfen es** (die Fläche verhält sich nach `cancelled` wie `idle`, RUN-026). Der Server liefert es im Job-Abruf als **`partial`**, getrennt von `output`; es bleibt nach Abbruch abrufbar.
8. **`flag_lookup` ist `server: omitted`** (Maintainer-Entscheidung, BODY-011, ADR-0030): `POST /tools/flag_lookup` → 404. Der Asset-Port des Servers (T6) bleibt durch einen eigenen Test belegt (`FileAssetSource` liest `flags.json`). ADR-0051 Nr. 5 („Prototyp heute: exposed“) ist damit überholt.

## Kontext
- **A-24/A-37:** Datei und Bild waren nur als Absicht beschrieben (`ToolAssetSlot` stand nur in der UI-Spezifikation, NAV-029 ohne Beleg). Ohne Beleg im Prototyp bleibt offen, ob Tabs, Persistenz, Server und Tool→Tool-Navigation mit Bytes zusammenpassen.
- **Zwänge:** Der Kern bleibt flutterfrei (ARCH-017). Tab-Records und Verlauf sind JSON in `shared_preferences` (ADR-0050): Bytes gehören dort nicht hin (Größe, Datenschutz). Tabs sind Mehrfachinstanzen (U3); „Tab kopieren“ und „In neuem Tab öffnen“ dürfen keine Datei verlieren.
- **Server (P2):** Ein GUI-loser Weg braucht serialisierbare Ein- und Ausgaben. Eine Binärausgabe ohne JSON-Form würde den Server-Switch über `ToolOutput` (sealed) nicht kompilieren lassen; das ist gewollt.
- **RunPartial** stand seit ADR-0044 im Vertrag und in `GcwRunArea`, aber ohne Tool, das es nutzt, und ohne Festlegung, was Abbruch damit macht (RUN-026 sagt „`cancelled` wie `idle`“).
- **Maintainer (Schritt 6):** Symboltabellen haben keinen Serverweg.

## Optionen (je Teilfrage höchstens 3)
**a) Datei im Tab-Zustand**

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A. **`FileValue` im Lauf, `AssetRef` im Zustand, RAM-Speicher je Tab** | U2, U3, U7, P2, Q4 | klein: drei Typen in einer Datei, ein `switch`-Fall je Stelle | keine | Tools mit Datei: ein `FileFieldKind`-Feld | Bytes nur im RAM, nichts auf der Platte |
| B. Bytes als Base64 direkt in Tab-Record und Verlauf | U2 (ID-Schema ok) | einfach, aber `shared_preferences` wird zum Datenspeicher | keine | trivial | Speicher voll, Web-Quote (`QuotaExceededError`) |
| C. Plattform-Handle (Pfad/URI/Blob) in den Werten | P2 nicht erfüllt | je Plattform anders, im Server sinnlos | Plattform-Pakete | hoch | Web ohne Pfade |

**b) Teilergebnis im Vertrag**

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A. **`ctx.partial(output)`** (wie `ctx.progress`) | Q2, P2 | eine Zeile im Tool, Signatur bleibt `Future<Result<ToolOutput>>` | keine | ein Tool ändert nur seinen Körper | Ereignis je Aufruf; Tool wählt die Häufigkeit |
| B. `Stream<RunEvent>` aus `run` | Q2, P2 | Tool wird `async*`, `CalcTool`/`CodecTool` bräuchten zwei Rückgabearten | keine | jedes Teilergebnis-Tool schreibt um | gleich |

**c) Datei im Server**

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A. **Base64 im JSON** | P2, Q1 | ein Format für Ein- und Ausgabe, im Kern geprüft | keine (`dart:convert`) | – | ca. 33 % größer, Body-Grenze nötig |
| B. Dateifelder ablehnen (`omitted` für Tools mit `FileFieldKind`) | P2 teilweise | am einfachsten | keine | – | Datei-Tools fehlen im Server |
| C. `multipart/form-data` | P2 | eigener Parser nötig | Paket oder Eigenbau | hoch | Streaming möglich |

## Begründung
- **a) A** hält die Bytes aus allem, was gespeichert, verglichen oder geteilt wird, und braucht trotzdem nur drei kleine Typen. `FileValue.toJson` liefert **absichtlich nur Metadaten**: Ein versehentliches `jsonEncode(values)` kann so nie Inhalt in den Speicher schreiben. Der Namensraum je Speicher (`tabId.<Zeit>`) und der Abgleich von Name und Größe verhindern, dass ein alter Verweis nach einem Neustart auf eine fremde Datei zeigt.
- **Werte statt `assets`-Feld (Abweichung von ADR-0048 Nr. 9):** Das Ziel liest die Datei über seine **Feld-ID** (`values['file']`), genau wie jede andere Eingabe. Ein getrenntes `assets`-Feld bräuchte eine zweite Zuordnung „Asset → Feld“ und eine zweite Prüfung. So gelten TOOL-039/041 unverändert, und `OpenToolAction` bleibt eine Datenklasse. Der Rahmen tauscht `FileValue` gegen `AssetRef`; das Tool importiert weder den Speicher noch das Ziel.
- **b) A:** `ctx.progress` ist der vorhandene Weg für „Lauf meldet etwas“. Ein Strom würde jedes Tool mit Teilergebnis in `async*` zwingen und den engen Rückgabetyp (A-29) aufbrechen. Der Aufwand pro Tool ist eine Zeile.
- **Abbruch verwirft das Teilergebnis (UI):** Ein Teilergebnis ist **kein Ergebnis zu den Eingaben**: Es kann unvollständig oder für diese Eingaben schlicht falsch sein (Suche „bisher 3 Treffer“). Bleibt es nach „Abbrechen“ stehen, sieht es aus wie ein Ergebnis. Das passt zu RUN-026 (`cancelled` wie `idle`) und zum bestehenden Test „Nutzer-Abbruch leert“. **Server:** Dort fragt ein Client bewusst ab und kennt den Zustand (`state: cancelled`); das letzte `partial` kann ihm helfen und täuscht niemanden. Darum bleibt es im Job-Abruf.
- **c) A:** Ein Format für Ein- und Ausgabe, der Kern prüft es einmal (`validateValues`), und `dart:convert` genügt. Das Kostenrisiko (Speicher, Größe) begrenzt `GCW_MAX_BODY_BYTES`. Der Server liest zu große Bodies zu Ende, ohne sie zu halten, weil Dart sonst die Verbindung schließt, bevor der Client die 413-Antwort sieht (im Test belegt).
- **Warum `image/png` ohne Paket?** Das Beispiel soll Q4 nicht belasten. `checker_image` schreibt ein PNG aus ca. 80 Zeilen reinem Dart (Signatur, drei Blöcke, unkomprimiertes zlib). Der Test prüft CRC-32 und Adler-32 selbst.
- **Eingabe `FilePickerPort` statt Paket:** `file_picker` ist ein Einzelpaket mit vielen Plattformanteilen; die Checkliste 5.6 (Maintainer, Pflege, transitive Last) ist **nicht** durchlaufen (A-45). Der Port kostet 40 Zeilen und lässt die Entscheidung offen.

## Konsequenzen und Risiken
- **Neue Regeln** ohne Umnummerierung: TOOL-054–057 ([`02-tool.md`](../spec/02-tool.md)), OUT-010–012 ([`20-ausgabe-body.md`](../spec/20-ausgabe-body.md)), NAV-035–039 ([`04-navigation.md`](../spec/04-navigation.md)), RUN-031–033 ([`19-lauf.md`](../spec/19-lauf.md); RUN-006 und RUN-029 präzisiert), BUILD-029/030 ([`09-build-server.md`](../spec/09-build-server.md)), UI-029 ([`05-ui.md`](../spec/05-ui.md)), TEST-041 ([`08-tests.md`](../spec/08-tests.md)), CHK-046 ([`12-checklisten.md`](../spec/12-checklisten.md)).
- **Neue Beispiel-Tools:** `hex_dump` (Kategorie `files`, Datei → Text), `checker_image` (Kategorie `images`, Parameter → Bild, bietet „In Hex-Dump öffnen“). Beide sind Beleg, keine Produktentscheidung über Tool-Inhalte.
- **Gefundener Fehler (behoben):** `tab_host.dart` las `tab.top.frameId` erst beim Aufruf des `onSnapshot`-Rückrufs. Beim Entsorgen der Eltern-Seite schrieb sie ihren Stand deshalb in den **neuen Kind-Frame**. Bis dahin blieb das unbemerkt, weil Eltern- und Kind-Werte in den Tests gleich waren. Der Frame wird jetzt beim Bauen festgehalten (NAV-039). Der gleiche Lesezeitpunkt steckt in `_duplicate` (`tab.entry`) und `snapshotPreview`; beides ist **nicht** angefasst (außerhalb des Auftrags, siehe `prototype/README.md`).
- **Speicher je Tab ist nicht begrenzt:** Nur `FileFieldKind.maxBytes` begrenzt eine Datei; eine Summe je Tab oder App gibt es nicht, einzelne Dateien werden nicht freigegeben (A-46). Bei vielen großen Dateien wächst der RAM bis zum Schließen des Tabs.
- **`BinaryOutput` hat im Prototyp weder „Speichern“ noch „Teilen“** (A-33 verspricht beides). Es braucht einen Dateiport zum Schreiben (A-49).
- **Teilergebnis-Rate:** `ctx.partial` ist nicht gedrosselt. Das Tool wählt die Häufigkeit; `slow_counter` meldet alle 1000 Schritte wie den Fortschritt. Bei teuren Ausgaben (große Tabellen) sollte das Tool seltener melden (Hinweis im Handbuch).
- **Verlauf und Tab-Vorschau** zeigen nur `display` (`checker-8x8.png · 88 B`), nie Bytes (OUT-009).
- **Deeplinks** tragen keine Dateien (NAV-038): `buildToolLink` überspringt `FileValue` und `AssetRef`.
- **Web:** Die Bytes liegen im Dart-Heap; `Image.memory` dekodiert im Browser. Gemessen wurde nur, dass `flutter build web` das neue Tool in einen eigenen deferred Teil legt (siehe `uebergabe.md`); Laufzeit und Speicher im Browser sind **nicht gemessen**.

## Umkehrbarkeit / Überprüfen, wenn
Mittel: `FileFieldKind` und `BinaryOutput` sind additive Varianten; die sealed `switch` zwingen jede Stelle zu einer Entscheidung, entfernen lässt sich beides nur mit allen Fällen. Überprüfen, wenn (1) ein echtes Auswahlpaket eingebunden wird (Checkliste 5.6, Wrapper), (2) Dateien > ca. 5 MiB vorkommen (dann Streaming/`multipart`, Option c C), (3) die Maintainer wollen, dass ein Teilergebnis nach „Abbrechen“ sichtbar bleibt (A-47) oder (4) eine Speichergrenze je Tab nötig wird (A-46).

## Annahmen (→ [`offene-fragen.md`](../offene-fragen.md))
A-45 Dateiauswahl nicht verdrahtet, Paket später hinter `FilePickerPort`; A-46 Speicher je Tab ohne Summengrenze, Verweise werden nur durch Namensraum und Name/Größe abgesichert; A-47 Abbruch verwirft das Teilergebnis in der UI (Server behält es); A-48 Server-Dateien als Base64, 1 MiB je Feld und 2 MiB je Body als Startwerte, kein Streaming; A-49 `BinaryOutput` ohne Speichern/Teilen im Prototyp. A-37 ist aktualisiert (belegt, Abweichung `values` statt `assets`).
