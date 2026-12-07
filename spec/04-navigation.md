# 04 · Navigation, Tabs, Deeplinks, Web

Status: Entwurf (Runde 4) · Datum: 2026-12-01 · Betrifft: U3, P3, P4

## 1. Router und Routen

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| NAV-001 | `go_router` MUSS ausschließlich in `packages/gcw_app/lib/app/` verwendet werden. | P3, ADR-0005 | `imports_test.dart` |
| NAV-002 | Die Routen MÜSSEN lauten: `/`, `/tool/<id>`, `/tool/<id>/<subpath>`, `/group/<id>`, `/settings`, `/about`, `/clipboard`, `/tabs`, `/404`. | P3, ADR-0005 | `router_test.dart` |
| NAV-003 | Ein Teilen-Link MUSS `https://gcwizard.net/tool/<id>?<fieldId>=<wert>` entsprechen. | P3, D10 | `deeplink_test.dart` |
| NAV-004 | Alte Hash-Links `/#/<id>…` MÜSSEN per Redirect auf `/tool/<id>` abgebildet werden. | P3 | `deeplink_test.dart` |
| NAV-005 | Unbekannte IDs und Aliase MÜSSEN über `aliases` aufgelöst werden; erfolglos → `/404` mit Suche. | P3, A-08 | `deeplink_test.dart` |
| NAV-006 | ENTFALLEN (Maintainer 2026-12-02: GC Wizard hat keine vertraulichen Eingabefelder). | Q1 | – |
| NAV-007 | Die Parameter `_tab` und `_resume` sind reserviert; Feld-IDs dürfen nicht mit `_` beginnen. | U3, D16 | `router_test.dart` |

## 2. Tabs und Übergabe

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| NAV-008 | Der aktive Tab MUSS als `_tab` in der URL stehen; eine unbekannte Tab-ID wird ignoriert. | U3, ST-120 | `tabs_test.dart` |
| NAV-009 | „Werte aus Tab … übernehmen“ MUSS nur Felder mit gleicher ID und kompatiblem Typ kopieren; danach darf keine Verbindung bestehen. | U3, Q-05 | `tabs_test.dart` |
| NAV-010 | `_resume` MUSS den letzten Stand ohne Tab laden. | U3, D16 | `router_test.dart` |
| NAV-011 | ENTFALLEN (siehe RUN-016, RUN-017): Ein Tab-Wechsel bricht den Lauf nicht ab (Review R6 Punkt 17); Tab schließen bricht ab. | U3, ADR-0044 | – |
| NAV-019 | Jede Unterseite (`subRoutes`) MUSS als `/tool/<id>/<subpath>` erreichbar sein und den Body des Elterntools wechseln; sie ist kein eigener Server-Endpunkt. Bei Familien ist das dritte Segment stattdessen das Mitglied (EXT-033); Familien haben keine `subRoutes` (EXT-036). | P3, UI TL-67, ADR-0029 | `deeplink_test.dart` |

## 3. Web und App Links

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| NAV-012 | `web/` MUSS versioniert sein; `.gitignore` darf weder `web` noch `/pubspec.lock` enthalten. | P4, ARC-36 | `repo_test.dart` |
| NAV-013 | Die Web-URL-Strategie MUSS Pfad-URLs nutzen; der Host MUSS `/tool/*` auf `index.html` rewriten. | P4 | `web_test.dart`, Betrieb |
| NAV-014 | ENTFALLEN (siehe BUILD-016): Der Web-Build wird als JS erzeugt; Wasm ist optional und ohne Code-Splitting. Der Basis-Pfad ist konfigurierbar. | P4, ARC-2, S-3 | – |
| NAV-015 | Tool-Module MÜSSEN per `deferred` geladen werden; die Importe stehen ausschließlich in `tool_summaries.g.dart` (TOOL-031). | P4, ARC-54 | Web-Build (Teildateien) |
| NAV-016 | CustomBody-Views MÜSSEN über das generierte `packages/gcw_app/lib/tools/generated/custom_views.g.dart` deferred geladen werden; der Start-Bundle enthält keinen Sonder-View-Code. | P4, ADR-0021 | `bundle_report` |
| NAV-017 | Android MUSS `assetlinks.json` und einen `VIEW`-Intent-Filter mit `autoVerify` nutzen; iOS MUSS Associated Domains und `apple-app-site-association` nutzen. | P3 | `app_links_test.dart`, Betrieb |
| NAV-018 | Fehlt die Verifikation auf dem Host, MUSS der Web-Fallback funktionieren; die App darf den Link nicht verschlucken. | P3 | `deeplink_test.dart` |

## 4. Prüfmatrix

| Fall | Erwartung | Prüfweg |
|---|---|---|
| `/tool/rotation_rot13?input=abc` | Tool öffnet, Feld gefüllt | `deeplink_test.dart` |
| `/#/rot13?input=abc` | Redirect, Feld gefüllt | `deeplink_test.dart` |
| unbekannte ID | `/404` mit Suche | `deeplink_test.dart` |
| installierte App + Link | App öffnet Tool | Gerätetest (Runde 6) |

## 5. R6 Schritt 3: Tabs-Sheet, Tool-zu-Tool, Vorschau, Teilen (ADR-0048, ADR-0049)

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| NAV-020 | Das Ziel „Tabs“ MUSS ein modales Bottom-Sheet über der aktuellen Ansicht öffnen; eine eigene Tabs-Seite DARF NICHT existieren. Es gibt keine Tab-Obergrenze (Q-25). | U1, U3, ADR-0049 | `tabs_sheet_test.dart` |
| NAV-021 | Das Sheet MUSS den aktuellen Tab hervorheben und „Neuer Tab“ sowie „Alle schließen“ in einer festen Kopfzeile zeigen, die nicht mitscrollt; die Tab-Liste darunter scrollt. | U3, ADR-0049 | `tabs_sheet_test.dart` |
| NAV-022 | „Neuer Tab“ MUSS die vollständige Werkzeugliste („Alle Tools“) im Auswahlmodus öffnen; die Wahl MUSS direkt einen **Tab** anlegen und anzeigen (nicht die Vorschau, STATE-013); Abbruch ändert nichts. | U3, ADR-0049 | `tabs_sheet_test.dart` |
| NAV-023 | Ein Tool KANN ein anderes über `OpenToolAction(toolId, values, {assets})` öffnen (Daten). Der Rahmen MUSS Ziele ablehnen, die nicht in `opensTools` des Quelltools stehen (TOOL-051); `values` MÜSSEN wie jede Eingabe nach TOOL-039 geprüft werden. | U1, T1, ADR-0048 | `open_tool_test.dart` |
| NAV-024 | Jeder Tab MUSS einen Navigationsstapel `List<ToolFrame(frameId, toolId, values)>` führen; der oberste Frame wird gezeigt. Die Vorschau (STATE-013) ist ein ungespeicherter Tab und KANN ebenfalls einen Stapel haben. | U3, ADR-0048 | `tabs_stack_test.dart` |
| NAV-025 | „Zurück“ MUSS bei mehr als einem Frame den obersten entfernen und den Zustand des Eltern-Frames (Werte, Ergebnis, laufender Lauf) wiederherstellen; bei einem Frame verlässt es das Tool wie bisher. | U3, ADR-0048 | `tabs_stack_test.dart` |
| NAV-026 | „In neuem Tab öffnen“ im Kind MUSS **nur das Kind** (Frame ohne Elternstapel) als neuen Tab kopieren; das Original bleibt unverändert (STATE-014). | U3, ADR-0048 | `tabs_stack_test.dart` |
| NAV-027 | Link, Teilen und Deeplink MÜSSEN nur das oberste Tool mit seinen Werten tragen (A-36); der Stapel ist lokal. | P3, ADR-0048 | `deeplink_test.dart` |
| NAV-028 | Der Verlaufseintrag MUSS je Frame beim Verlassen (Push, Pop, Schließen) unter der Tool-ID des Frames entstehen (STATE-015); Favoriten und Nutzungszähler beziehen sich auf die Tool-ID, ein Kind zählt als Nutzung. | U3, ADR-0048 | `tabs_stack_test.dart`, `history_test.dart` |
| NAV-029 | Binärdaten zwischen Tools MÜSSEN als `AssetRef(id, name, mime, size)` auf einen Arbeitsspeicher-Sitzungsspeicher des Tabs übergeben werden, nie serialisiert; sie MÜSSEN beim Schließen des Tabs freigegeben werden. Nach einem Neustart bleiben nur Name, Typ, Größe. Umsetzung und Feinregeln: NAV-035–039 (ADR-0052). | U2, ADR-0048, A-37 | `files_test.dart`, `files_app_test.dart` (statt `asset_ref_test.dart`) |
| NAV-030 | Das Tabs-Sheet MUSS bei einem Stapel den obersten Frame und die Tiefe zeigen. | U3, ADR-0048 | `tabs_sheet_test.dart` |
| NAV-031 | Die Tab-Vorschau `TabPreview(title, subtitle?, lines?, icon?)` MUSS reiner Text sein und nach Vorrang entstehen: `ToolViewBuilder.previewOf` (BODY-004) → `Tool.preview` (TOOL-052) → Standard (Titel, erster Text-Feldwert, `display` des letzten Ergebnisses, OUT-009). Das Sheet DARF sie nur für **sichtbare** Tabs berechnen und DARF dabei **nie** einen Lauf starten. Der Kern liefert Textschlüssel (z. B. Tabellenköpfe im `display`); die App MUSS Schlüssel in der Vorschau übersetzt anzeigen (nie roh). | U3, ADR-0049 | `tab_preview_test.dart` |
| NAV-032 | Der Teilen-Dialog MUSS die Option „QR-Code“ nur anbieten, wenn die UTF-8-Länge des Links ≤ `qrMaxBytes` ist (Konstante, Startwert 1.000, ANNAHME A-42; die harte Kapazität von QR V40-L Byte-Modus ist 2.953); sonst MUSS die Option ausgeblendet werden. | P3, ADR-0049 | `share_dialog_test.dart` (`fitsQr`) |
| NAV-033 | „Menü“ SOLL als fünftes Ziel der unteren `NavigationBar` getestet werden (Start, Tools, Favoriten, Tabs, Menü; M3: drei bis fünf); es DARF die Auswahl nicht ändern, sondern öffnet das Menü-Sheet. Passt es bei 360 dp/Textskala 3.0 nicht (UI-016), bleibt das Menü oben. | U1, ADR-0049, A-38 | `tab_host_test.dart`, Review |
| NAV-034 | Die eigene View (BODY-012) und der Symbol-Maler (BODY-014) MÜSSEN erst beim **Öffnen** des Tools geladen werden (`ensureCustomView`/`ensureSymbolPainter` → `loadLibrary()`); solange eine eigene Eingabe lädt, MUSS die Tool-Seite einen Platzhalter (`view.loading`) zeigen. Ein Ladefehler MUSS gemeldet werden (`FlutterError.reportError`, globaler Abfang, Q1), die Seite MUSS auf das Standardformular zurückfallen und DARF den Fehler nicht cachen (nächstes Öffnen versucht erneut). Die Tab-Vorschau DARF eine View nur nutzen, wenn sie schon geladen ist; nach einem Neustart SOLL der `TabsController` die Views offener Tabs im Hintergrund nachladen. [R6-S6b] | P4, U3, Q1, ADR-0051 | `custom_views_test.dart`, `flutter build web` (je View ein `main.dart.js_<n>.part.js`) |

## Dateien zwischen Tools und Tabs (ADR-0052) [R6-S6b-B]
Präzisiert NAV-029. Es gibt **kein** getrenntes Feld `OpenToolAction.assets`: Dateien stehen in `values` unter der Feld-ID des Ziels.

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| NAV-035 | Die Bytes einer Datei MÜSSEN in einem `AssetStore` im Arbeitsspeicher **je Tab** liegen (`TabSnapshot.assets`, alle Frames des Tabs teilen ihn). Sie DÜRFEN NICHT serialisiert werden: nicht in Tab-Record, Verlauf, Link oder Zwischenablage. `FileValue.toJson` MUSS nur Metadaten (Name, Größe, MIME) liefern; `AssetRef.toJson` nur `{asset, name, size, mime?}`. | U2, A-37, ADR-0052 | `files_test.dart`, `files_app_test.dart` („push“, Tab-Record) |
| NAV-036 | Ein Tool, das eine Datei weitergibt, MUSS sie als `FileValue` in `OpenToolAction.values` legen (z. B. `BinaryOutput.toFile()`); der Rahmen MUSS sie im Speicher **dieses** Tabs ablegen und dem Ziel nur den `AssetRef` geben (`AssetStore.keep`). Beim Schließen des Tabs (`closeTab`, `closeCurrent`, `closeAll`, Vorschau verwerfen, `dispose`) MUSS der Speicher geleert werden (`clear`); einzelne Dateien DÜRFEN NICHT beim Ersetzen freigegeben werden (ein Verweis kann in einem anderen Frame stehen). „In neuen Tab kopieren“ MUSS die verwiesenen Dateien in den Speicher der Kopie kopieren (`adopt`); ein Verweis aus Tab A DARF in Tab B nichts auflösen (Namensraum). | U3, ADR-0048, ADR-0052 | `files_app_test.dart` („Tab schließen“, „Tab kopieren“, Knopf) |
| NAV-037 | Nach einem Neustart MÜSSEN Verweise im Record bleiben und `AssetStore.resolve` MUSS `null` liefern (auch bei gleicher ID, aber anderem Namen oder anderer Größe). Das Feld MUSS „Datei nicht mehr da“ zeigen; es DARF weder rechnen noch einen Fehler-Dialog oder eine Fehlerkarte zeigen. Wählt der Nutzer die Datei neu, gilt der Normalfall. Läuft der Kern trotzdem mit einem unaufgelösten Verweis (z. B. Server-JSON `{asset…}`), gilt TOOL-055 (`error_file_gone`). | U2, Q1, ADR-0052, A-46 | `files_test.dart` (resolve), `files_app_test.dart` („Neustart“, „Verweis ohne Datei“) |
| NAV-038 | Ein Teilen-Link (NAV-003/027) DARF keine Datei und keinen Verweis enthalten; `buildToolLink` MUSS `FileValue` und `AssetRef` auslassen. Der Verlauf MUSS nur den Verweis speichern (`snapshot()`), nie Bytes. | P3, ADR-0052 | `files_app_test.dart`, Review |
| NAV-039 | Rückrufe, die eine Seite an ihren Frame binden (`onSnapshot`), MÜSSEN die Frame-ID beim **Bauen** der Seite festhalten, nicht beim Aufruf lesen. Sonst schreibt eine entsorgte Eltern-Seite ihren Stand in den neuen Kind-Frame (Befund bei Schritt 6b-B). | U3, ADR-0048, ADR-0052 | `files_app_test.dart` („Knopf Open in Hex dump“: Eltern-Werte bleiben beim Eltern-Frame) |
