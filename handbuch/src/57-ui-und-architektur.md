# 57 · UI-Handbuch und Architektur: wer regelt was
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: U1, U2, U3, U5, U6, U7, T1, T2, T5, Q1, Q2, P2
Verbindlich: [`spec/13-ui-delta.md`](../../spec/13-ui-delta.md) (DELTA-001–037), [`spec/ui/README.md`](../../spec/ui/README.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md), [`ui-abgleich.md`](../../ui-abgleich.md)

Die UI-Spezifikation und das UI-Handbuch beschreiben, wie GC Wizard 4.0 aussieht, sich anfühlt und (in Entwürfen) technisch gebaut werden könnte. Die Architektur-Spezifikation dieses Handbuchs legt fest, wie es **wirklich** gebaut wird, damit alle Anforderungen von T1 bis P5 erfüllt sind. Beide Dokumente überschneiden sich stark, und an einigen Stellen sagen sie Verschiedenes. Dieses Kapitel beantwortet für jedes Thema des UI-Handbuchs drei Fragen: Was übernimmt die Architektur unverändert? Was präzisiert sie? Und was löst sie anders, und warum? Du lernst außerdem, die 33 Einträge der Delta-Liste (`DELTA-001` bis `DELTA-033`) zu lesen, und was zu tun ist, wenn du einen Widerspruch entdeckst. Die zwei wichtigsten Abweichungen, `DELTA-025` (Reaktivität) und `DELTA-032` (Feldarten), bekommen jeweils einen eigenen Abschnitt mit Code.

Kurz vorweg: Wo Nutzerinnen etwas **sehen und bedienen**, gilt immer die UI-Spezifikation. Wo es um die **technische Umsetzung** geht, gilt die Architektur-Spezifikation, sobald sie etwas anderes festlegt. Das ist keine Geschmacksfrage, sondern die Rangfolge der Quellen ([Kapitel 05, Abschnitt 1](05-ui-ueberblick.md), [DELTA-015 bis 017](../../spec/13-ui-delta.md)).

## 1. Die Spielregel: wer hat wo das letzte Wort

Es gibt vier Quellen mit unterschiedlichem Gewicht. Für dieses Kapitel reichen die Regeln, die in der Delta-Spezifikation stehen:

| Frage | Es gilt | Regel |
|---|---|---|
| Was sehen Nutzerinnen, wie bedienen sie es? | UI-Spezifikation und UI-Prototyp | [DELTA-017](../../spec/13-ui-delta.md), Q-01 |
| Wie ist es technisch gebaut (Klassen, Felder, Mechanismen)? | Architektur-Spezifikation, **sobald** sie etwas festlegt; sonst die UI-Spezifikation | [DELTA-017](../../spec/13-ui-delta.md) |
| Konflikt zwischen einer UI-Regel und einer Architekturregel | die Architekturregel; der Konflikt muss in der Delta-Liste stehen | [DELTA-015](../../spec/13-ui-delta.md) |
| Neue Abweichung | zuerst als Zeile in die Delta-Tabelle, dann in den Code | [DELTA-016](../../spec/13-ui-delta.md) |

Der Grund für die Trennung liegt in den Anforderungen des Auftrags. Die UI-Spezifikation ist als Entwurf einer reinen GUI-App gedacht ([`ui-abgleich.md`, Abschnitt 1](../../ui-abgleich.md)). Die Architektur muss aber zusätzlich einen Server ohne Flutter ([P2](../../anforderungen.md)), Tool-Ordner als einzige Quelle ([T1](../../anforderungen.md), [T2](../../anforderungen.md)), Build-Varianten ([P1](../../anforderungen.md)) und explizite Reihenfolgen ([T3](../../anforderungen.md)) leisten. Wo die UI-Spezifikation dem im Weg steht, weicht die Architektur ab, und zwar **nur** in der Technik, nie im sichtbaren Verhalten.

```mermaid
%% caption: Entscheidungsweg bei einem Widerspruch. Sichtbares Verhalten folgt der UI-Quelle, Technik der Architektur, jede Abweichung steht in der Delta-Liste.
flowchart TB
  A["Widerspruch zwischen UI-Quelle und Architektur"]
  B{"Betrifft es, was Nutzerinnen sehen oder bedienen?"}
  C["UI-Spezifikation und Prototyp gelten"]
  D{"Legt die Architektur-Spezifikation die Technik fest?"}
  E["Architektur-Regel gilt"]
  F["UI-Technik gilt, soweit nichts anderes steht"]
  G{"Steht der Konflikt in 13-ui-delta.md?"}
  H["Delta-Zeile ergaenzen vor dem Code"]
  I["fertig"]
  A --> B
  B -->|ja| C
  B -->|nein| D
  D -->|ja| E
  D -->|nein| F
  E --> G
  G -->|nein| H
  G -->|ja| I
  H --> I
```

!shots[ui](start-neu-handy "Zielbild: Startseite Neu hier. Dieses Bild ist führend und bleibt es, egal wie die Technik darunter gebaut ist"; liste-alle-handy "Zielbild: die Liste Alle Tools")

## 2. Überblick: die Kapitel des UI-Handbuchs gegen die Architektur

Das UI-Handbuch (eingebettet unter [UI-Handbuch: Start](ui/00-start.html)) hat Kapitel für Konzepte, Tool-Modell, Design, Flutter-Grundlagen, den Objektkatalog, Bildschirme, Tool-Bauen, Tests, AI-Arbeit und eine Kurzreferenz. Die Tabelle sagt je Kapitel, ob die Architektur **übernimmt**, **präzisiert** oder **anders löst**. Die Abschnitte danach erklären jede Zeile.

| UI-Handbuch | Thema | Urteil | Architektur-Regeln und Deltas | Abschnitt |
|---|---|---|---|---|
| [10 Konzepte](ui/10-konzepte.html) | Aufbau eines Tools, Lebenszyklus, Tabs, Zwischenablage, Teilen, Lazy-Loading | übernommen, Mechanik präzisiert | [STATE-012 bis 016](../../spec/03-zustand.md), [NAV-003 bis 011](../../spec/04-navigation.md), DELTA-008/009/018/026 | 3.1 |
| [11 Konzepte Rahmen](ui/11-konzepte-rahmen.html) | Fehler, Profile, Listen, Sprachen, Registry, Speicher | teils anders gelöst | [ERR-001 bis 021](../../spec/06-fehler.md), [L10N](../../spec/07-i18n.md), DELTA-001/002/003/004/010/012/019/030 | 3.2 |
| [12 Tool-Modell](ui/12-tool-modell.html) | `ToolField`, `ToolModel`, Definition, Eintrag, Host | **anders gelöst** | [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md), [TOOL-001 bis 044](../../spec/02-tool.md), DELTA-005/022/025/031/032 | 4 und 5 |
| [20 Design](ui/20-design.html) | Palette, Formen, Typografie, `style: auto` | übernommen | [UIX-THM-001 bis 012](../../spec/ui/20-theme.md), [UI-011 bis 016](../../spec/05-ui.md), DELTA-014 | 3.3 |
| [30 Flutter-Grundlagen](ui/30-flutter-grundlagen.html) | Widgets, Zustand, `material_ui`, Routing, Texte, Isolates | teils anders gelöst | [DEP-018](../../spec/10-abhaengigkeiten.md), [NAV-001](../../spec/04-navigation.md), DELTA-010/019/028 | 3.4 |
| [40 bis 49](ui/40-objektkatalog.html) | Objektkatalog (61 Bausteine, Fachwidgets, Ablöse) | übernommen, Bindung präzisiert | [UI-006 bis 010](../../spec/05-ui.md), [UI-022/023](../../spec/05-ui.md), [UIX-KIT-001 bis 015](../../spec/ui/21-ui-kit.md), DELTA-025/029/032 | 3.5 |
| [50 Bildschirme](ui/50-bildschirme.html) | Navigation, Willkommen, Start, Suche, Listen, Tool-Seite, Sheets, Tabs, Menü, Einstellungen, Zwischenablage | übernommen | [UIX-APP-001 bis 022](../../spec/ui/22-rahmen.md), [UIX-SCR-001 bis 012](../../spec/ui/23-bildschirme.md), DELTA-013/033 | 3.6 |
| [60 Tools bauen](ui/60-tools-bauen.html) | Schritte, Beispiele, Familien, Symboltabellen, Migration | **anders gelöst** (Ablage und Dateien) | [TOOL-001 bis 024](../../spec/02-tool.md), [ARCH-004](../../spec/18-architekturqualitaet.md), DELTA-006/031 | 3.7 |
| [61 Ausnahmen-Liste](ui/61-ausnahmen-liste.html) | Tools mit eigener View | übernommen, begrenzt | [UI-009](../../spec/05-ui.md), [ADR-0033](../../adr/ADR-0033-body-varianten.md), DELTA-022 | 3.8 |
| [70 Testen](ui/70-testen.html) | Testarten, Harnisch, Testfälle, Matrix, Konzepttests | übernommen, Umfang präzisiert | [UIX-TST-001 bis 014](../../spec/ui/24-tests.md), [TEST-001 bis 030](../../spec/08-tests.md), DELTA-011 | 3.9 |
| [80 Mit AI arbeiten](ui/80-mit-ai-arbeiten.html) | Aufgaben, Vorlagen, Prüfung | übernommen | [`spec/16-ai.md`](../../spec/16-ai.md), DELTA-027 | 3.10 |
| [90 Referenz](ui/90-referenz.html) | Prototyp, Kapitelverzeichnis, Ordner, Befehle, Regeln | übernommen, Ordner und Befehle anders | [TOOL-001](../../spec/02-tool.md), [BUILD](../../spec/09-build-server.md), DELTA-023/024 | 3.11 |

## 3. Kapitel für Kapitel

### 3.1 Konzepte (UI-Handbuch 10): Aufbau, Lebenszyklus, Tabs, Zwischenablage, Teilen, Lazy-Loading

**Was die Nutzerin sieht.** Tool öffnen, tippen, App verlassen und wiederkommen: Der Stand ist da. Tabs entstehen nur auf Wunsch, die Zwischenablage hat eine eigene Seite, ein Teilen-Link öffnet das Tool mit den Eingaben.

**Was die Architektur übernimmt.** Das Verhalten komplett. Die Tabregeln des UI-Handbuchs (Tabs nur auf Wunsch, Snapshot, Kopie, Persistenz) deckt die Anforderung U3 vollständig ab. Sie stehen als [STATE-012 bis 016](../../spec/03-zustand.md) und [NAV-008 bis 011](../../spec/04-navigation.md) in der Architektur-Spezifikation ([DELTA-008](../../spec/13-ui-delta.md) „übernommen“). Dasselbe gilt für die Teilen-Links ([DELTA-009](../../spec/13-ui-delta.md), [NAV-003 bis 007](../../spec/04-navigation.md)) und für Unterseiten am Eltern-Tool ([DELTA-018](../../spec/13-ui-delta.md), [NAV-019](../../spec/04-navigation.md)).

**Was die Architektur präzisiert.** Drei Mechanismen:

- **Die Tab-Logik liegt in einem eigenen Controller außerhalb des Widget-Baums** ([STATE-032](../../spec/03-zustand.md)). Im UI-Handbuch heißt er `TabsController` mit `TabsScope`; im Prototyp ist es [`tabs_controller.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tabs_controller.dart) (`ChangeNotifier`, Vorschau getrennt von Tabs). Ein Tab wird über seine **stabile ID** angesprochen, nie über einen Listenindex ([STATE-033](../../spec/03-zustand.md)); dafür gibt es den Regressionstest `tabs_close_regression_test.dart`.
- **Werte an ein anderes Tool** übergibt ein typisierter `ToolHandoff(toolId, fields)` statt `ToolLink` und `ToolHost.extra` ([DELTA-026](../../spec/13-ui-delta.md), [UIX-APP-021](../../spec/ui/22-rahmen.md)). Ein „extra“-Sack aus beliebigen Objekten ist nicht serialisierbar und damit für Server und Neustart unbrauchbar.
- **Lazy-Loading** gilt nicht „nur im Web“, sondern für alle Tool-Module über `deferred`-Importe, die ausschließlich der Generator schreibt ([NAV-015](../../spec/04-navigation.md), [TOOL-040](../../spec/02-tool.md)). Das ist die Voraussetzung dafür, dass keine Datei alle Tools kennt ([T2](../../anforderungen.md)).

**Im Prototyp.** `TabsController` (Vorschau, Tabs per ID, `closeTab`, `leaveTool`), Speicherung unter `v1/tabs/…`, ein Neustarttest („Tab überlebt einen Neustart“ in `app_test.dart`). **Nicht vorhanden:** Teilen-Sheet, QR-Code, Zwischenablage-Seite.

!shots[ui](tabs-handy "Zielbild: die Tabs-Seite mit Vorschau und offenen Tabs"; sheet-teilen-link-handy "Zielbild: Teilen als Link, die Eingaben stehen in der Adresse")
!shots[proto](proto-tabs-sheet "Prototyp: Tabs-Sheet mit zwei Tabs und Schließen-Knöpfen"; proto-tabs-compact "Prototyp: geöffneter Tab auf dem Handy mit Zurück-Pfeil, Stern und Schließen")

### 3.2 Konzepte Rahmen (UI-Handbuch 11): Fehler, Profile, Listen, Sprachen, Registry, Speicher

Dieses Kapitel des UI-Handbuchs hat sechs Teile, und die Urteile unterscheiden sich.

| Teil im UI-Handbuch | Urteil | Was in der Architektur gilt |
|---|---|---|
| 8 Fehlerbehandlung: `AppException`, `Result`, `ErrorBoundary`, `ErrorCenter` | übernommen (Zielbild; `ErrorBoundary` und `ErrorCenter` sind im Prototyp nicht gebaut) | [ERR-001 bis 009](../../spec/06-fehler.md); `AppException` mit `code`, `fields`, Art; der Rahmen entscheidet über die Anzeige |
| 8 `ToolErrorState` | **ersetzt** | [DELTA-030](../../spec/13-ui-delta.md): `AppException` und `GcwErrorView`, kein eigener Zustandstyp |
| 8 `ToolJobController`, `JobSink` | **Mechanik ersetzt** | [DELTA-019](../../spec/13-ui-delta.md): Logik liefert `Stream<RunEvent>`, Abbruch ist `cancel()` ([ADR-0044](../../adr/ADR-0044-einheitlicher-lauf-vertrag.md), ersetzt ADR-0034); das **UI-Verhalten** (inline, Fortschritt, Abbruch) bleibt |
| 9 Profile, Startseite | übernommen | [UIX-APP-005 bis 007](../../spec/ui/22-rahmen.md), [UIX-SCR-001, 010](../../spec/ui/23-bildschirme.md) |
| 10 Listen, Suche, Favoriten | präzisiert | [UIX-APP-009/010](../../spec/ui/22-rahmen.md), [STATE-034](../../spec/03-zustand.md); Suchbegriffe sind ARB-Schlüssel ([DELTA-003](../../spec/13-ui-delta.md)) |
| 11 Sprachen, Texte | **ersetzt** (Mechanik) | [DELTA-010](../../spec/13-ui-delta.md), [DELTA-004](../../spec/13-ui-delta.md), [DELTA-021](../../spec/13-ui-delta.md): Katalog je Locale statt `gen-l10n`; Fehlertexte über Katalog-Lookup ([DELTA-002](../../spec/13-ui-delta.md)) |
| 12 Registry, Familien, Gruppen | **anders gelöst** | [TOOL-008, 009, 012, 013, 031](../../spec/02-tool.md): generiert, nicht von Hand ([T2](../../anforderungen.md)); Familienmitglieder ohne Registry-Eintrag ([DELTA-031](../../spec/13-ui-delta.md)) |
| 13 Speicherschicht, Repositories, Scopes | übernommen, Schlüssel anders | [STATE-006 bis 011](../../spec/03-zustand.md): `{"v","data"}` und `v1/…` statt `gcw.v1.…` ([DELTA-001](../../spec/13-ui-delta.md)) |

Zwei dieser Punkte lohnen eine Erklärung, weil sie im Alltag auffallen.

**Fehlertexte (DELTA-002).** Das UI-Handbuch sieht `messageKey` vor, der Text wird **nicht** nachgeschlagen. Die Architektur legt stattdessen fest, dass `AppException.code` ein stabiler Textschlüssel ist, den die UI über den Katalog (`tr(locale, code)`) in Text umsetzt ([ERR-003](../../spec/06-fehler.md), [ADR-0019](../../adr/ADR-0019-textkatalog.md)). Der Grund: Der **Server** liefert denselben Code als JSON und löst den Text über `Accept-Language` auf ([L10N-016](../../spec/07-i18n.md)); die Logik bleibt sprachfrei ([L10N-021](../../spec/07-i18n.md)). Im Prototyp sieht man das in [`result_view.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/result_view.dart): `tr(locale, error!.code)`; fehlt der Schlüssel, zeigt die UI den Code selbst, nie einen leeren Text.

**Speicherschlüssel (DELTA-001).** Das UI-Handbuch nennt `gcw.v1.…` und einen Umschlag `{"v","t","d"}`. Die Architektur verlangt `v1/<bereich>/<id>` und `{"v","data"}` ([STATE-006, 008](../../spec/03-zustand.md)). Das ist reine Technik: Ob ein Schlüssel mit Punkt oder Schrägstrich geschrieben wird, sieht keine Nutzerin. Wichtig ist, dass ein Sammel-JSON aller Tools unzulässig bleibt ([STATE-007](../../spec/03-zustand.md)), das ist die Antwort auf „kein gigantisches JSON-File“ ([U2](../../anforderungen.md)).

!shots[proto](proto-divide-error "Prototyp: Fehler am Feld und im Ergebnis, die UI entscheidet über die Darstellung"; proto-divide-error-de "Prototyp deutsch: derselbe Fehlercode, anderer Text aus dem Katalog")

### 3.3 Design (UI-Handbuch 20): Farben, Formen, Schrift, `style: auto`

**Urteil: übernommen.** Palette, Radien, Tippziele, Typografie und die Regel `style: auto` stehen als [UIX-THM-001 bis 012](../../spec/ui/20-theme.md) und [UI-011 bis 016](../../spec/05-ui.md) in der Architektur-Spezifikation. Die einzige formale Abweichung ist die Rangfolge selbst ([DELTA-014](../../spec/13-ui-delta.md), „Prototyp-Vorrang“ präzisiert): Das **Aussehen** folgt dem Prototyp, der **Unterbau** der Spezifikation. Beispielsweise bestimmt die Spezifikation, dass `GcwTokens` eine `ThemeExtension` ist, während der Hex-Wert der Akzentfarbe aus der UI-Palette kommt.

Eine ergänzende Regel hat nur die Architektur: Die drei Schriftstufen mal Systemskala sind in UIX-THM-012 ausdrücklich festgeschrieben, **inklusive** „sofort wirksam, auch in offenen Tabs“ ([UIX-THM-011](../../spec/ui/20-theme.md)). Die ganze Technik (Token-Kette, `buildTheme`, `GcwTextScale`, Szenario 13) erklärt [Kapitel 09](09-ui-design.md).

### 3.4 Flutter-Grundlagen (UI-Handbuch 30)

Dieses Kapitel erklärt Flutter-Begriffe und legt dabei einige Technikentscheidungen fest. Hier die Entscheidungen im Vergleich:

| Thema | UI-Handbuch | Architektur | Beleg |
|---|---|---|---|
| Material-Import | `material_ui` statt `material.dart` | **gleich**, als Pflicht | [DEP-018](../../spec/10-abhaengigkeiten.md), [Kapitel 55, Abschnitt 7](55-ui.md) |
| Zustand teilen | `ChangeNotifier`, `ValueNotifier`, `InheritedNotifier`; `provider` gestrichen | **gleich** im App-Paket; im Kern kein `ChangeNotifier`/`ValueNotifier` | [STATE-018](../../spec/03-zustand.md), [ARCH-002](../../spec/18-architekturqualitaet.md), DELTA-025 |
| Routing | `go_router` | **gleich**, nur im Ordner `app/` | [NAV-001](../../spec/04-navigation.md) |
| Texte | `gen-l10n` und ARB | **anders**: Generator erzeugt je Locale einen reinen Dart-Katalog; ARB bleibt Austauschformat zu Crowdin | [DELTA-010](../../spec/13-ui-delta.md), [L10N-006, 026](../../spec/07-i18n.md) |
| Lange Rechnungen | `compute` / Isolates, ohne Fortschritt | **anders**: ein `run` für jedes Tool, Fortschritt über `ctx.progress`, Abbruch über `ctx.checkpoint()` | [DELTA-019](../../spec/13-ui-delta.md), [ADR-0044](../../adr/ADR-0044-einheitlicher-lauf-vertrag.md) |
| Web-Ziel | WebAssembly primär, JavaScript als Rückfall | **anders**: JavaScript primär (Code-Splitting), Wasm optional | [DELTA-028](../../spec/13-ui-delta.md), [BUILD-016](../../spec/09-build-server.md) |

Der Web-Punkt verdient eine Erklärung, weil er auf [P4](../../anforderungen.md) („Web als schnelle Variante mit Lazy Loading“) zurückgeht. Das Aufteilen in einzelne Teile (Code-Splitting über `deferred`) ist im Web nur mit JavaScript-Ausgabe möglich; die Wasm-Ausgabe lädt als ein Block. Die UI-Spezifikation wollte Wasm primär, die Architektur dreht das um ([DELTA-028](../../spec/13-ui-delta.md), Entscheidung S-3). Das ist unabhängig vom Aussehen.

### 3.5 Objektkatalog (UI-Handbuch 40 bis 49)

**Urteil: Bausteine übernommen, Bindung präzisiert.** Alle 61 Bausteine, ihre Konfiguration, Farben, Formen und die gemeinsamen Regeln (Label oben, 48 dp, `style: auto`, Fehleranzeige, Web-Verhalten, Barrierefreiheit, Eigentexte) gelten unverändert ([UIX-KIT-001 bis 014](../../spec/ui/21-ui-kit.md)). Was sich ändert, ist **wie ein Tool diese Bausteine benutzt**.

Das UI-Handbuch zeigt `GcwTextInput(field: m.input, label: …)`: ein Baustein, gebunden an ein `ToolField` des Modells. Die Architektur ersetzt das durch eine Beschreibung. Ein Tool sagt `FieldSpec('input', 'rot13.input', TextFieldKind(multiline: true))`, und `buildField` wählt den Baustein ([UI-023](../../spec/05-ui.md), [Kapitel 55](55-ui.md)). Die Abschnitte 4 und 5 dieses Kapitels erklären das Warum. Daraus folgen kleine Änderungen im Katalog:

| Stelle im Katalog | UI-Handbuch | Architektur |
|---|---|---|
| Bindung (Seite 40, „Bindung an ToolField“) | `field: m.input` mit `ToolField<T>` | Renderer erhält `FieldSpec` und `ToolForm`; die Regel „kein Wert im Widget“ gilt unverändert ([UIX-KIT-003](../../spec/ui/21-ui-kit.md)) |
| Schlüssel der Eingaben | `ValueKey('field:<id>')` | gleich: Prototyp und Tests nutzen `field:<id>` ([TEST-006](../../spec/08-tests.md)) |
| Fachwidgets (Seite 48) | `GcwPainterView`, `GcwMapView` in `lib/tools/_shared/` | `GcwPainter`, `GcwMap` im `ui_kit`, je Body ein Renderer ([DELTA-029](../../spec/13-ui-delta.md), [TOOL-032](../../spec/02-tool.md)); Karte, Tabelle, Painter als Bausteine im `ui_kit`, tool-spezifische Fachwidgets bleiben in `tools/_shared/` (präzisiert, [DELTA-035](../../spec/13-ui-delta.md)) |
| Zahl der Body-Varianten | `FormBody`, `CustomBody` | sechs Daten-Bodies und `CustomBody` höchstens 15 ([DELTA-022](../../spec/13-ui-delta.md)) |
| Ablöse (Seite 49) | Tabelle der 101 Altklassen | übernommen; die Migration übernimmt sie als Muster ([Kapitel 85](85-migration.md)) |

### 3.6 Bildschirme (UI-Handbuch 50)

**Urteil: übernommen.** Navigation, Willkommen, Startseite, Suche, Listen, Tool-Seite, Sheets, Tabs, Menü, Einstellungen, Zwischenablage: Das sichtbare Verhalten kommt aus der UI-Quelle, die Architektur-Regeln [UIX-APP-001 bis 022](../../spec/ui/22-rahmen.md) und [UIX-SCR-001 bis 012](../../spec/ui/23-bildschirme.md) wiederholen es als prüfbare Regeln. Drei Ergänzungen kommen aus der Architektur: [UIX-APP-019/020](../../spec/ui/22-rahmen.md) (Ladefehler mit „Erneut versuchen“ und Platzhalter während `deferred` lädt, wegen P4), [UIX-APP-021](../../spec/ui/22-rahmen.md) (typisiertes `ToolHandoff`) und [UIX-APP-022](../../spec/ui/22-rahmen.md) (Info-Sheet zeigt den REST-Pfad aus dem Server-Katalog, wegen P2). Die Fensterklassen sind [DELTA-013](../../spec/13-ui-delta.md) „übernommen“ ([UI-002](../../spec/05-ui.md)).

**Im Prototyp** gibt es fünf Ziele (Start, Tools, Favoriten, Tabs, Menü; das Menü als fünftes Ziel ist ein Experiment, NAV-033). Die Suche liegt auf der Startseite, Kategorien und Gruppen sind Abschnitte der Tools-Seite. Das ist die einzige bewusste Reduktion gegenüber der UI-Vorgabe ([DELTA-033](../../spec/13-ui-delta.md), „reduziert, nur Prototyp“). Der Prototyp zeigt nicht: Willkommensseite mit Profilen, Aktionsleiste, Teilen/QR, Zwischenablage, Sichern und Laden, Fähigkeiten (Capabilities).

!shots[ui](willkommen-handy "Zielbild: Willkommen mit Profilwahl (im Prototyp nicht gebaut)"; suche-treffer-handy "Zielbild: Suche mit Treffern")
!shots[proto](proto-nav-tools "Prototyp: das Ziel Tools mit Gruppen in fester Reihenfolge (T3)"; proto-favorites "Prototyp: Favoriten, eine gefilterte Liste aus derselben Quelle")
!shots[ui](tool-caesar-handy "Zielbild: Tool-Seite mit Kopf, Eingabe, Optionen, Ergebnis und Aktionsleiste"; sheet-verlauf-handy "Zielbild: Verlauf als Sheet")
!shots[proto](proto-history "Prototyp: Verlauf, gespeichert beim Verlassen des Tools"; proto-settings "Prototyp: Einstellungen mit Sprache, Theme und Schriftstufe")

### 3.7 Tools bauen (UI-Handbuch 60)

**Urteil: anders gelöst bei Ordner und Dateien, gleich bei der Reihenfolge der Gedanken.** Das UI-Handbuch lässt ein Tool aus `logic/`, `model.dart`, `definition.dart` und `view.dart` bestehen. Die Architektur verlangt im Tool-Ordner `definition.dart`, `model.dart`, `run.dart` und `l10n/en.arb`, optional `logic/`, `members_data.dart`, `members.dart` und `contrib/` ([TOOL-001](../../spec/02-tool.md)). Die View entfällt im Regelfall ([UI-008](../../spec/05-ui.md)), `run.dart` ersetzt das Ergebnis-Getter des Modells.

| UI-Handbuch | Architektur |
|---|---|
| `model.dart`: Felder als `ToolField`, Ergebnis als Getter | `definition.dart`: `FieldSpec`s als Daten; `model.dart`: reine Datenklasse; `run.dart`: `create(FieldValues)` und `run` |
| `view.dart` aus `ui_kit`-Bausteinen | entfällt im Regelfall; `buildField` und die Body-Renderer erzeugen die Oberfläche |
| Eintrag in der Registry | entfällt; der Generator findet `createEntry()` ([TOOL-038](../../spec/02-tool.md)) |
| Texte in der zentralen `app_en.arb` | `l10n/en.arb` im Tool-Ordner ([TOOL-016](../../spec/02-tool.md), [DELTA-010](../../spec/13-ui-delta.md)) |
| Assets unter `assets/` zentral | im Tool-Ordner, `pubspec`-Block wird generiert ([DELTA-006](../../spec/13-ui-delta.md), [TOOL-014](../../spec/02-tool.md)) |
| ein Eintrag je Familienmitglied | `memberId` ohne Registry-Eintrag, alte IDs als Aliase ([DELTA-031](../../spec/13-ui-delta.md)) |

Die Schritt-für-Schritt-Anleitungen im Handbuch sind [Kapitel 20](20-neues-tool.md) (neues Tool), [21](21-familien.md) (Familien), [22](22-symboltabellen.md) (Symboltabellen). Sie ersetzen für den Neubau die entsprechenden Seiten des UI-Handbuchs; **das UI-Handbuch bleibt für Aussehen und Baustein-Parameter die Quelle**.

### 3.8 Ausnahmen-Liste (UI-Handbuch 61)

**Urteil: übernommen, mit Obergrenze.** Das UI-Handbuch führt Tools auf, die nicht in `FormBody` passen (Painter und Raster 31, Datei 21, Karte 1, Spiele-Solver 5, Jobs und Interpreter 3, Unterseiten 4, App-Seiten 9, Sonstige 7). Die Architektur verschiebt einen großen Teil davon in Daten-Bodies: Painter, Karte, Tabelle, Datei und Editor sind eigene Body-Varianten mit generischem Renderer ([UI-022](../../spec/05-ui.md), [DELTA-022](../../spec/13-ui-delta.md)). Übrig bleibt `CustomBody` für echte Interaktionssonderfälle, **höchstens 15 Tools**; die Liste wird aus den Definitionen generiert und im Test geprüft ([ADR-0033](../../adr/ADR-0033-body-varianten.md), [UI-009](../../spec/05-ui.md)). Wächst sie darüber hinaus, ist das nach ADR-0033 ein Anlass, die Architektur zu überdenken.

### 3.9 Testen (UI-Handbuch 70)

**Urteil: übernommen, Umfang präzisiert.** Der Harnisch (`pumpTool`, `pumpApp`), die Trennung Logik/Widget/Golden, deklarierte Testfälle und die Darstellungsmatrix gelten ([UIX-TST-001 bis 014](../../spec/ui/24-tests.md)). Die Architektur beschränkt den Standardlauf: Ein **generischer** Smoke-Test über alle Tools, die volle Matrix läuft nur in der CI ([DELTA-011](../../spec/13-ui-delta.md), [TEST-002, 009](../../spec/08-tests.md)). Im Prototyp ist das gebaut: `field_renderer_test.dart` testet jedes Tool aus `toolEntries` automatisch ([Kapitel 55, Abschnitt 8](55-ui.md), [Kapitel 60](60-tests.md)). Auf Ebene des Kerns kommen Contract-Tests hinzu, die dieselbe Eingabe gegen Logik, UI-Harnisch und REST prüfen ([TEST-004](../../spec/08-tests.md)). Das gibt es in der UI-Quelle nicht, weil sie keinen Server kennt.

### 3.10 Mit AI arbeiten (UI-Handbuch 80)

**Urteil: übernommen** ([DELTA-027](../../spec/13-ui-delta.md)). Die Arbeitsregeln für AI-Agents des UI-Handbuchs gelten; die Architektur ergänzt sie um kanonische Namen, Verbote und eine Kapitelvorlage in [`spec/16-ai.md`](../../spec/16-ai.md). Wie ein Agent mit der Architektur arbeiten soll, steht in [Kapitel 88](88-ai.md).

### 3.11 Referenz (UI-Handbuch 90) und Gesamtbild

Die Kurzreferenz des UI-Handbuchs listet Ordner und Befehle der Neuentwicklung. Hier gilt die Architektur: Pakete `gcw_core`, `gcw_app`, `gcw_server` als Pub-Workspace, Generator `tool/gen.dart`, Befehle nach [Kapitel 90](90-build-pipeline.md). Dass die UI-Quelle als eigene Quelle neben der Architektur steht, ist als „zusammengeführt“ gebucht ([DELTA-023](../../spec/13-ui-delta.md), [DELTA-024](../../spec/13-ui-delta.md)): Teil B der Architektur-Spezifikation ([`spec/ui/`](../../spec/ui/README.md)) bindet die UI-Regeln, die UI-Quelle bleibt der Detailkatalog.

## 4. Die Deltas im Überblick: 30 Abweichungen und 3 Regeln

[`spec/13-ui-delta.md`](../../spec/13-ui-delta.md) führt die Stellen, an denen die Architektur eine UI-Regel ersetzt, präzisiert oder erweitert. Die Nummern gehen von 001 bis 033. Davon sind **030 Einträge Abweichungen oder Übernahmen** (001 bis 014 und 018 bis 033) und **drei Einträge Regeln** (015, 016, 017). Die Tabelle gruppiert die Abweichungen nach dem Thema. Der Status in der Spalte rechts ist die Wortwahl der Spezifikation.

| Gruppe | Delta | Thema | Status |
|---|---|---|---|
| A Tool-Modell und Eingabe | 005 | Formular-Ausgabe | ersetzt |
| | 022 | Body-Modell | erweitert |
| | 025 | Reaktivität (`ToolField` als `ValueNotifier`) | **ersetzt** |
| | 029 | Namen der Fachwidgets | ersetzt |
| | 030 | Fehlerzustand der Tool-Seite | ersetzt |
| | 031 | Familienmitglieder | abweichend |
| | 032 | Feldarten | **abweichend** |
| B Zustand, Navigation | 001 | Speicher-Schlüssel und Umschlag | ersetzt |
| | 008 | Tabs | übernommen |
| | 009 | Links | übernommen |
| | 013 | Fensterklassen | übernommen |
| | 018 | Unterseiten | übernommen und ergänzt |
| | 026 | Werte an anderes Tool übergeben | präzisiert |
| | 033 | Ziele im Rahmen | reduziert (nur Prototyp) |
| C Texte und Suche | 002 | Fehlertexte | ersetzt |
| | 003 | Suchbegriffe | präzisiert |
| | 004 | Locale-Liste | präzisiert |
| | 010 | i18n-Mechanik | ersetzt |
| | 021 | Mehrsprachigkeit | präzisiert |
| D Build, Assets, Varianten | 006 | Asset-Ablage | abweichend |
| | 007 | Varianten | erweitert |
| | 020 | Symboltabellen-Ausgabe | präzisiert |
| | 028 | Web-Ziel | ersetzt |
| E Tests, Fehler, Jobs | 011 | Testumfang | präzisiert |
| | 012 | Fehlerbericht | präzisiert |
| | 019 | Job-Modell | übernommen, Mechanik ersetzt |
| F Dokumente | 014 | Prototyp-Vorrang | präzisiert |
| | 023 | UI/UX-Integration | zusammengeführt |
| | 024 | restliche UI-Kapitel | übernommen |
| | 027 | Arbeitsregeln für AI-Agents | übernommen |
| Regeln | 015, 016, 017 | Vorrang, neue Delta-Zeile, Standardfall | siehe Abschnitt 1 |

Die sechs Gruppen werden nun erklärt. Wo möglich, steht das Warum in einem Satz, die ausführliche Erklärung der beiden wichtigsten Deltas folgt in den Abschnitten 5 und 6.

### 4.1 Gruppe A: Tool-Modell und Eingabe (005, 022, 025, 029, 030, 031, 032)

**Die gemeinsame Idee.** Ein Tool ist in der Architektur eine **Beschreibung**, die der Kern prüft und ausführt, ohne ein Widget zu kennen. Das ist die Voraussetzung dafür, dass derselbe Code in App und Server läuft ([P2](../../anforderungen.md)). Fast jedes Delta dieser Gruppe folgt daraus.

- **DELTA-005, Formular-Ausgabe.** Die UI-Quelle ließ ein Formular seine Ausgabe als Widget bauen (FW-51/137). Die Architektur lässt das Tool ein `ToolOutput` liefern; die UI rendert ([ADR-0020](../../adr/ADR-0020-ausgabe-vertrag.md), [UI-018](../../spec/05-ui.md)). Der Server kann ein Widget nicht senden, aber ein `ToolOutput` als JSON.
- **DELTA-022, Body-Modell.** Statt nur `FormBody` und `CustomBody` gibt es sechs Daten-Bodies und `CustomBody` (höchstens 15). Der Grund: Je mehr Tool-Arten als Daten beschreibbar sind, desto weniger Tool-Views gibt es, die ein Redesign anfassen müsste ([ADR-0033](../../adr/ADR-0033-body-varianten.md)).
- **DELTA-029, Namen der Fachwidgets.** `GcwMapView` und `GcwPainterView` heißen im `ui_kit` `GcwMap` und `GcwPainter`; sie stehen dort, weil sie die Renderer der Bodies `MapBody` und `PainterBody` sind ([TOOL-032](../../spec/02-tool.md)).
- **DELTA-030, Fehlerzustand.** Das UI-Handbuch kennt `ToolErrorState`; die Architektur braucht keinen eigenen Typ, weil `AppException` und `GcwErrorView` genügen ([ERR-001, 006](../../spec/06-fehler.md)).
- **DELTA-034, ungültige Werte aus Links.** Die UI-Quelle ([FW-12](../../../ui/doc/spec/02-framework.md)) lässt einen ungültigen Wert still auf den Standard zurückfallen. Die Architektur **weicht ab** (kein stiller Default, [Q1](../../anforderungen.md)): Der Wert bleibt im Feld sichtbar, der Kern meldet den Feldfehler ([TOOL-041](../../spec/02-tool.md), [ERR-004](../../spec/06-fehler.md)).
- **DELTA-035, Ort der Fachwidgets.** Siehe die Tabelle in Abschnitt 3: Bausteine im `ui_kit`, tool-spezifische Fachwidgets in `tools/_shared/`.
- **DELTA-031, Familienmitglieder.** In der UI-Quelle ist ein Mitglied (zum Beispiel „Primzahlen“) ein eigener Registry-Eintrag mit ID. In der Architektur ist es eine `Choice` mit `memberId` innerhalb **einer** Familie. Deeplinks und Persistenz bleiben adressierbar (`<familie>/<member>`), die alten 185 IDs werden Aliase ([TOOL-034](../../spec/02-tool.md), [STATE-031](../../spec/03-zustand.md)). Der Gewinn: Eine neue Zahlenfolge ist eine Zeile Daten statt ein neuer Ordner ([T4](../../anforderungen.md)).
- **DELTA-025 und DELTA-032** folgen in den nächsten zwei Abschnitten.

### 4.2 Gruppe B: Zustand, Navigation, Rahmen (001, 008, 009, 013, 018, 026, 033)

Bis auf zwei Einträge sind diese Deltas **Übernahmen**: Die Architektur macht das gleiche wie die UI-Quelle und schreibt es als prüfbare Regel auf (008 Tabs, 009 Links, 013 Fensterklassen, 018 Unterseiten). **DELTA-001** ändert nur das Schlüsselformat (Punkt gegen Schrägstrich, `data` gegen `t/d`). **DELTA-026** ersetzt den untypisierten `ToolHost.extra`-Sack durch das typisierte `ToolHandoff`, weil Übergaben serialisierbar sein müssen (für Tabs, Neustart, Server). **DELTA-033** beschreibt, wo der **Prototyp** die vier Ziele der UI-Quelle reduziert; im Zielbild gilt die UI-Quelle voll.

### 4.3 Gruppe C: Texte und Suche (002, 003, 004, 010, 021)

Hier treffen drei Anforderungen zusammen: Texte pro Tool-Ordner ([T1](../../anforderungen.md)), statisch auffindbare Schlüssel ([U5](../../anforderungen.md)) und ein Crowdin-Workflow, der bedienbar bleibt. Die UI-Quelle ging von einer zentralen `app_en.arb` mit `gen-l10n` aus. Eine zentrale 8000-Schlüssel-Datei per Hand pflegen verletzt T1. Deshalb liegen Texte im Tool-Ordner ([TOOL-016](../../spec/02-tool.md)), ein Generator führt sie zu einem Katalog zusammen, und ARB bleibt das Austauschformat zu Crowdin ([DELTA-010](../../spec/13-ui-delta.md), [L10N-006, 009](../../spec/07-i18n.md)). Weitere Deltas der Gruppe: Suchbegriffe sind ARB-Schlüssel in `keywords` ([DELTA-003](../../spec/13-ui-delta.md), [L10N-012](../../spec/07-i18n.md)); die Locale-Liste wird aus vorhandenen Dateien abgeleitet ([DELTA-004](../../spec/13-ui-delta.md), [L10N-010](../../spec/07-i18n.md)); beim Start laden nur die aktuelle Sprache und Englisch, der Rest kommt beim Wechsel ([DELTA-021](../../spec/13-ui-delta.md), [L10N-019](../../spec/07-i18n.md)); Fehlertexte laufen über den Katalog ([DELTA-002](../../spec/13-ui-delta.md)). Mehr in [Kapitel 50](50-i18n.md).

### 4.4 Gruppe D: Build, Assets, Varianten, Web (006, 007, 020, 028)

Diese Deltas gehören zu [P1](../../anforderungen.md), [P4](../../anforderungen.md) und [T6](../../anforderungen.md). **DELTA-006:** Assets liegen im Tool-Ordner, ein Generator schreibt den `pubspec`-Block; die UI-Quelle wollte sie zentral und flach unter `assets/` ([Q-06](../../offene-fragen.md)). **DELTA-007:** Normal, Gold und Nightly haben je eine eigene App-ID, die Normal-Variante behält die Alt-ID für den Update-Pfad ([BUILD-001/002](../../spec/09-build-server.md), [ADR-0022](../../adr/ADR-0022-native-varianten.md)). **DELTA-020:** Symboltabellen-Ausgabe (Bilder) gibt es nur in der UI, der Server exponiert sie nicht ([ADR-0030](../../adr/ADR-0030-server-katalog.md)). **DELTA-028:** JavaScript primär statt Wasm (siehe Abschnitt 3.4).

### 4.5 Gruppe E: Tests, Fehlerbericht, Jobs (011, 012, 019)

**DELTA-011** macht den Standardtestlauf klein (ein generischer Smoke-Test), damit er schnell bleibt; die volle Matrix läuft in der CI. **DELTA-012** präzisiert, dass der Fehlerbericht über einen `ReportSink` läuft, dessen Standard „tut nichts“ ist; nur die App darf nach Opt-in senden ([ERR-016](../../spec/06-fehler.md), [Q1](../../anforderungen.md)). **DELTA-019** ersetzt `JobSink` und `ToolJobController` durch `Stream<RunEvent>` und den `RunController`; das **sichtbare** Verhalten (inline Fortschritt, „Abbrechen“, „letzte Anfrage gewinnt“, Zeitlimit) übernimmt die Architektur aus der UI-Quelle ([RUN-013 bis RUN-019](../../spec/19-lauf.md); die alten JOB-Regeln sind entfallen). Das ist das Muster aller Deltas: Das Verhalten bleibt, der Mechanismus wird so gewählt, dass er ohne Flutter funktioniert.

### 4.6 Gruppe F: Dokumente und Prozess (014, 023, 024, 027)

Diese vier Einträge verwalten die Beziehung der Dokumente selbst. **DELTA-014** hält fest, dass das Aussehen dem Prototyp folgt, der Unterbau der Spezifikation. **DELTA-023/024** ordnen die Kapitel der UI-Quelle den Kapiteln der Architektur-Spezifikation zu, damit nichts doppelt gepflegt wird. **DELTA-027** übernimmt die AI-Arbeitsregeln.

## 5. DELTA-025 im Detail: Reaktivität gehört in die App

### 5.1 Was die UI-Quelle vorsieht

Die UI-Spezifikation ([FW-11](../../../ui/doc/spec/02-framework.md)) definiert `ToolField<T>` als `ValueNotifier<T>` mit `id`, `defaultValue` und `meta`. Ein Tool-Modell deklariert seine Felder als Objekte, die sich selbst melden, wenn sich der Wert ändert, und die Bausteine des Katalogs binden sich mit `field: m.input` daran. Das ist ein verbreitetes und elegantes Muster, wenn man **nur eine App** baut: Die Felder sind der Zustand, die Widgets hören zu, der Rahmen speichert die Felder.

```dart
// UI-Handbuch (40-objektkatalog.md): Felder als reaktive Objekte im Modell
class CaesarModel extends ToolModel {
  CaesarModel() {
    input = text('input');                           // ToolField<String>, ein ValueNotifier
    shift = integer('shift', 3, min: 1, max: 25);
  }
  late final ToolField<String> input;
  late final ToolField<int> shift;
  Result<String> get result => runCatching(() => caesarShift(input.value, shift.value));
}
```

### 5.2 Warum das mit dem Auftrag kollidiert

`ValueNotifier` stammt aus `package:flutter/foundation.dart`. Ein Modell, das davon erbt, ist nicht mehr reines Dart. Der Kern von GC Wizard 4.0 muss aber **ohne Flutter** laufen, weil der Server dieselbe Logik ausführt ([P2](../../anforderungen.md), [ARCH-002](../../spec/18-architekturqualitaet.md)). Das hat [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md) als Optionen b gegen a abgewogen und b als K.-o. bewertet („P2 verletzt“). Die Prüfung war nicht theoretisch: Der Bestand zeigt, wie ein Server, der Flutter-Code berührt, Teile nicht liefern kann ([`ui-abgleich.md`, Abw-01](../../ui-abgleich.md)).

### 5.3 Wie der Neubau es löst

Die Architektur trennt, **was ein Feld ist** (Beschreibung, im Kern) von **was ein Feld gerade enthält** (Zustand, in der App):

```mermaid
%% caption: Links die UI-Quelle, rechts der Neubau. Der reaktive Zustand wandert vom Modell in die App, der Kern behält nur Daten.
flowchart TB
  subgraph UIQ["UI-Quelle: ToolModel mit ToolField"]
    M1["ToolModel"]
    F1["ToolField als ValueNotifier"]
    W1["Gcw-Widget gebunden an field"]
    M1 --> F1
    W1 --> F1
  end
  subgraph NEU["Neubau: Beschreibung im Kern, Zustand in der App"]
    D2["ToolDefinition mit FieldSpec"]
    V2["validateValues und FieldValues"]
    T2["Tool mit create und run"]
    FM["ToolForm in gcw_app"]
    R2["buildField"]
    D2 --> V2
    V2 --> T2
    R2 --> FM
    FM --> V2
  end
```

Im Kern steht nur Datenbeschreibung ([`fields.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/fields.dart)):

```dart
// gcw_core/lib/tools/math/divide/definition.dart
const divideDefinition = ToolDefinition(
  id: 'divide',
  titleKey: 'tool.divide',
  category: 'math',
  body: FormBody([
    FieldSpec('numerator', 'divide.numerator', DecimalFieldKind()),
    FieldSpec('denominator', 'divide.denominator', DecimalFieldKind()),
  ]),
  keywords: ['divide.keywords'],
  groups: ['group.calculators'],
  order: 10,
);
```

```dart
// gcw_core/lib/tools/math/divide/run.dart (Auszug)
final class DivideTool extends CalcTool<DivideModel> {
  const DivideTool();
  @override
  ToolDefinition get definition => divideDefinition;
  @override
  DivideModel create(FieldValues values) =>
      DivideModel(values.decimal('numerator'), values.decimal('denominator'));
  @override
  Result<ToolOutput> run(DivideModel model, RunContext ctx) {
    if (model.denominator == 0) {
      return const Err(
        AppException('error_divide_by_zero', fields: {'field': 'denominator'}),
      );
    }
    return Ok(NumberOutput(model.numerator / model.denominator));
  }
}
```

Nichts davon kennt `ValueNotifier`, `Widget` oder `BuildContext`. Der **reaktive** Teil, der Moment „die Nutzerin tippt, die Seite aktualisiert sich“, liegt in `ToolForm` (`ChangeNotifier`, [Kapitel 55, Abschnitt 4](55-ui.md)) in der App. Er kennt die `FieldSpec`s der Definition und hält die aktuellen Werte.

### 5.4 Was gleich bleibt, was sich ändert

| Aspekt | UI-Quelle | Neubau | sichtbar für Nutzerinnen? |
|---|---|---|---|
| Widgets (Textfeld, Auswahl, Schalter) | `Gcw…`-Bausteine | dieselben Bausteine, gewählt von `buildField` | nein, gleich |
| Wer hält den Wert | `ToolField` im Modell | `ToolForm` in der App | nein |
| Wer prüft den Wert | jedes Feld bzw. das Modell | `validateValues` einmal zentral im Kern | nein, Fehlertexte gleich |
| Wer ruft die Rechenfunktion | `ToolModel.result` (Getter) | `ToolEntry.runValues` (App und Server) | nein |
| Server | nicht vorgesehen | gleiche Funktion, gleiche Prüfung | neu |
| Tool-Autor schreibt | Modell mit Feldern und Getter und View | Definition und `create` und `run` | nein |

Die Spezifikation hält diese Abweichung in drei Regeln fest: [UI-023](../../spec/05-ui.md) („Den Eingabezustand hält `ToolForm` (App), nicht der Kern“), [UIX-KIT-015](../../spec/ui/21-ui-kit.md) (ein Renderer je Feldart) und [DELTA-025](../../spec/13-ui-delta.md) selbst.

### 5.5 Konsequenzen für das Verständnis des UI-Handbuchs

Wenn du im UI-Handbuch `field: m.input` liest, übersetze es so: Das Handbuch beschreibt **das Aussehen des Bausteins und die Idee „der Baustein hält keinen eigenen Wert“**. Die Idee gilt in der Architektur unverändert, nur der Ort des Wertes heißt `ToolForm`. Für `CustomBody`-Views (die Ausnahme) ist offen, wie sie den Zustand erhalten; der Prototyp hat keinen solchen Fall. Das ist als offener Punkt in Abschnitt 8 vermerkt.

## 6. DELTA-032 im Detail: die Feldarten

### 6.1 Was die UI-Quelle vorsieht

[FW-9](../../../ui/doc/spec/02-framework.md) legt fest: `FieldKind` hat **genau** die Werte `text, integer, decimal, flag, choice, pick, dateTime, stringList, keyValues`, neue Werte nur am Ende. Das ist ein Dart-`enum`. Ein Enum ist einfach, hat aber zwei Schwächen. Es trägt keine Daten (Min und Max, Optionslisten müssten in `FieldMeta` daneben stehen), und ein `switch` darüber ist nur dann vollständig geprüft, wenn man dem Compiler jeden Fall nennt, ohne dass er neue Werte erzwingt.

### 6.2 Was der Neubau daraus macht

Die Architektur ersetzt das Enum durch eine **`sealed class FieldKind`** mit einer Unterklasse je Feldart, jede mit den Daten, die sie braucht ([ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)). Der Wertevergleich:

| UI-Quelle (FW-9, Enum) | Neubau (sealed Klasse) | Bemerkung |
|---|---|---|
| `text` | `TextFieldKind(multiline)` | `multiline` steuert nur die Darstellung |
| `integer` | `IntegerFieldKind(min, max)` | Grenzen am Feld statt in `FieldMeta` |
| `decimal` | `DecimalFieldKind` | |
| `flag` | `FlagFieldKind` | |
| `choice` und `pick` | `ChoiceFieldKind(options)` | ein Typ für beide; Segmente oder Liste entscheidet `style: auto` |
| (nicht vorhanden) | `MultiFieldKind(options)` | Mehrfachauswahl, zum Beispiel im Multitool |
| (nicht vorhanden) | `CoordinateFieldKind` | Format und Teilfelder aus dem Erweiterungspunkt |
| (nicht vorhanden) | `UnitFieldKind(category oder categoryField)` | Einheiten als Daten ([T4](../../anforderungen.md)) |
| (nicht vorhanden) | `AlphabetFieldKind` | Alphabete als Daten |
| `dateTime` | folgt | mit dem ersten Tool, das es braucht ([A-24](../../adr/ADR-0042-feldmodell-tool-arten.md)) |
| `stringList` | folgt | wie oben |
| `keyValues` | folgt | wie oben |

Das ist also eine **Abweichung in beiden Richtungen**: Drei Arten der UI-Quelle fehlen noch, vier Arten (Multi, Coordinate, Unit, Alphabet) sind neu, weil der Bestand sie braucht und weil sie Erweiterungspunkte nutzen ([ADR-0036](../../adr/ADR-0036-erweiterungspunkte.md)). Die Widgets sind dieselben: [UI-023](../../spec/05-ui.md) bildet jede Feldart auf einen Baustein des Katalogs ab.

### 6.3 Was die sealed Klasse bringt

```dart
// gcw_core/lib/src/fields.dart (gekürzt)
sealed class FieldKind { const FieldKind(); }

final class IntegerFieldKind extends FieldKind {
  final int? min;
  final int? max;
  const IntegerFieldKind({this.min, this.max});
}
```

Weil `FieldKind` `sealed` ist, gibt es drei Prüfstellen, an denen der **Compiler** (nicht ein Test, nicht ein Review) dir sagt, wenn eine Feldart fehlt: die Prüfung im Kern, `buildField` und `ToolForm` in der App, `fieldSchema` im Server ([Kapitel 55, Abschnitt 3.7](55-ui.md)). Die Abweichung ist deshalb ein Gewinn an Verlässlichkeit: Neue Feldarten sind teurer als ein Enum-Eintrag (vier Stellen statt einer), aber **kein Stellenvergessen** ist mehr möglich.

Zusätzlich prüft der Kern die Werte zentral ([TOOL-039](../../spec/02-tool.md)): `validateValues` meldet genau einen Fehler mit dem Namen des Feldes (`error_field_missing`, `error_field_type`, `error_field_integer`, `error_field_range`, `error_field_unknown`, `error_choice_unknown`, `error_member_unknown`, `error_coordinate_format`). Die UI markiert dieses Feld ([UI-025](../../spec/05-ui.md)). Startwerte sind ausdrücklich: Ein Feld ohne `defaultValue` ist Pflicht ([TOOL-043](../../spec/02-tool.md)); das setzt Q1 („keine stillen Default-Werte“) um.

!shots[proto](proto-sequence-error "Prototyp: Position 1.5 in der Zahlenfolge ergibt einen Ganzzahl-Fehler am Feld, keine stille Rundung"; proto-family-members "Prototyp: Mitgliederliste der Zahlenfolgen, jede Folge ein Datensatz")

### 6.4 So setzt du es um

Fehlt dir eine Feldart, sprich im Team: Sie ist eine Kern-Änderung. Wenn sie beschlossen ist, folgst du der Schrittliste in [Kapitel 55, Abschnitt 3.7](55-ui.md) und ergänzt die Zeile in [`spec/05-ui.md`](../../spec/05-ui.md) (UI-023) und, falls das Verhalten sichtbar ist, den Katalog des UI-Handbuchs. Falls es eine Alternative gibt (`Choice` mit Daten, `CustomBody`), prüfe zuerst sie. [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md) legt fest: Passt eine Gruppe von Tools nicht zu den neun Feldarten plus `CustomBody`, wird **eine neue Feldart ergänzt**, nicht `parse` zurückgeholt.

## 7. Vorgehen bei Widerspruch

Du liest in der UI-Quelle eine Technikaussage, die der Architektur-Spezifikation widerspricht, oder umgekehrt. So gehst du vor.

1. **Klassifizieren.** Betrifft die Aussage das, was Nutzerinnen **sehen oder bedienen**? Dann gilt die UI-Quelle. Findest du dennoch einen Konflikt mit einer Architekturregel (zum Beispiel Verhalten, das der Server nicht kann), ist das eine Frage an die Maintainer, nicht an dich allein (Eskalationsregel in `AGENTS.md`, Abschnitt 9).
2. **In der Delta-Liste nachsehen.** Steht die Stelle in [`spec/13-ui-delta.md`](../../spec/13-ui-delta.md)? Dann gilt die dort genannte Arc-Regel.
3. **Nicht gelistet, aber technisch?** Dann gilt nach [DELTA-017](../../spec/13-ui-delta.md) die UI-Technik, soweit die Architektur nichts anderes festlegt. Legt sie etwas anderes fest, fehlt die Delta-Zeile: Ergänze sie ([DELTA-016](../../spec/13-ui-delta.md)) **bevor** du den Code änderst.
4. **Dokumentieren.** Lücken und Widersprüche gehören in [`ui-abgleich.md`](../../ui-abgleich.md); offene Entscheidungen in [`offene-fragen.md`](../../offene-fragen.md). Die UI-Quellen selbst (`refactoring/ui/`) werden nicht geändert.
5. **Im Zweifel die Spezifikation.** Bei Widerspruch zwischen **Handbuch** (egal welchem) und Spezifikation gilt die Spezifikation ([HB-04](../anforderungen-handbuch.md)).

Das Beispiel für eine neue Delta-Zeile:

```markdown
| DELTA-036 | Thema | UI-Regel (Quelle, ID) | Arc-Regel (ID, ADR) | **ersetzt** / präzisiert / abweichend |
```

Eine Delta-Zeile braucht zwingend: das Thema, beide Regeln mit ID, den Status und, wenn die Abweichung auf einer Anforderung beruht, deren ID.

## 8. Beim Schreiben aufgefallene Unstimmigkeiten

Beim Abgleich der Quellen für dieses Kapitel sind einige Punkte aufgefallen, die in den Spezifikationen nicht oder nicht einheitlich stehen. Sie sind **Hinweise an die Maintainer**, keine Regeln, und werden hier nicht entschieden.

| Nr. | Befund | Quellen |
|---|---|---|
| 1 | `STATE-002` und `STATE-003` sprechen von `ToolModel` mit `snapshot()`, `preview`, `resultPreview`, `isPristine`. Im Neubau hält `ToolForm` (App) den Eingabezustand und liefert `snapshot()`; ein `ToolModel` mit diesen Methoden gibt es im Prototyp nicht. Der Wortlaut ist veraltet gegenüber [UI-023](../../spec/05-ui.md) und ADR-0042. | [`spec/03-zustand.md`](../../spec/03-zustand.md) Zeilen 10 und 11, [`tool_form.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_form.dart) |
| 2 | Schlüssel der Eingaben: die UI-Quelle sagt `field:<id>` ([FW-122](../../../ui/doc/spec/02-framework.md)), der Prototyp und [TEST-006](../../spec/08-tests.md) nutzen seit der Korrektur dieselbe Schreibweise `field:<id>`. Kein Widerspruch mehr. | [`field_renderer.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/field_renderer.dart) |
| 3 | Ungültige Werte aus einem Link: Die UI-Quelle fällt auf den Standardwert zurück (`ToolLink.apply` mit `shift=abc` ergibt 3; [FW-12](../../../ui/doc/spec/02-framework.md): `fromJson` wirft nie). Die Architektur verbietet stille Korrekturen ([TOOL-041](../../spec/02-tool.md), [Q1](../../anforderungen.md)): ein ungültiger Wert bleibt Text, der Kern meldet den Feldfehler. Das ist ein **sichtbarer** Unterschied, aber kein Delta. | UI-Handbuch 10 (Teilen), [`deeplink.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/deeplink.dart) |
| 4 | `tool_page.dart` verweist für die zwei Spalten ab 600 dp auf „FW-114“. FW-114 regelt aber nur die Zuständigkeit für die Navigation; die Spalten stehen in FW-116/117 (anders gemessen: Fensterbreite, zentriert, 1240 dp). | [`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_page.dart) Zeile 209 |
| 5 | Wie eine `CustomBody`-View ihren Eingabezustand erhält (UI-Quelle: `ToolModel`; Neubau: `ToolForm`), steht in keiner Regel. Der Prototyp hat keinen `CustomBody`. | [UI-009, UI-019](../../spec/05-ui.md), [ADR-0033](../../adr/ADR-0033-body-varianten.md) |
| 6 | Das UI-Handbuch (Seite 40) beschreibt die Bindung noch als `field: m.input` mit `ToolField`. Für den Neubau ist die Aussage nach DELTA-025 überholt, das UI-Handbuch ist aber nicht zu ändern (Rang 1). Der Hinweis gehört in [`ui-abgleich.md`](../../ui-abgleich.md). | `40-objektkatalog.md` (UI-Handbuch, nicht mehr vorhanden) |
| 7 | [`05-ui-ueberblick.md`](05-ui-ueberblick.md) (Abschnitt 8) nennt „Kapitel 57“ als „Katalog der Bausteine, UI-Tests“. Dieses Kapitel heißt anders und behandelt das Verhältnis UI-Quelle und Architektur; Katalog und Renderer stehen in Kapitel 55, UI-Tests in Kapitel 60. Die Zeile sollte angepasst werden. | [`05-ui-ueberblick.md`](05-ui-ueberblick.md) |
| 8 | `nav.json` führt Kapitel 55 mit dem alten Titel „UI-Technik: Renderer, Theme, Fensterklassen“ und enthält Kapitel 57 und 09 noch nicht in dieser Fassung; die Reihenfolge ist vor dem Bau zu prüfen. | [`nav.json`](../nav.json) |

> **Hinweis:** Die Punkte 1 bis 5 betreffen Spezifikation und Prototyp, 6 bis 8 nur die Dokumente. Kein Punkt ändert das sichtbare Verhalten der App.

## 9. Checkliste: Du liest oder schreibst UI-Technik

| Frage | Antwort |
|---|---|
| Geht es um Aussehen oder Verhalten? | UI-Spezifikation und Prototyp gelten ([DELTA-017](../../spec/13-ui-delta.md)) |
| Geht es um eine Klasse, ein Feld, einen Mechanismus? | zuerst `spec/` der Architektur lesen, dann die UI-Technik |
| Du stößt auf `ToolField`, `ToolModel`, `ToolHost`, `ToolErrorState`, `JobSink`? | UI-Quelle; im Neubau heißen die Gegenstücke `FieldSpec`/`ToolForm`, `Tool<M>`, App-Rahmen, `AppException`, `Stream<RunEvent>` |
| Du willst eine Abweichung einführen? | zuerst Delta-Zeile ([DELTA-016](../../spec/13-ui-delta.md)), dann Code |
| Du findest einen Widerspruch? | Abschnitt 7 und [`ui-abgleich.md`](../../ui-abgleich.md) |

## 10. Weiterlesen

- [Kapitel 05](05-ui-ueberblick.md): Rangfolge, Rahmen, Fensterklassen, Tool-Seite im Überblick.
- [Kapitel 55](55-ui.md): wie `buildField`, `ToolForm` und die Renderer arbeiten (Code).
- [Kapitel 09](09-ui-design.md): Tokens, Palette, Schrift, Theme-Tausch.
- [Kapitel 12](12-tool-modell.md): `ToolDefinition`, `FieldSpec`, `Tool<M>`, `ToolEntry` im Detail.
- [`spec/13-ui-delta.md`](../../spec/13-ui-delta.md): die vollständige Delta-Liste.
- [`ui-abgleich.md`](../../ui-abgleich.md): die ausführliche Begründung der Abweichungen.
- [UI-Handbuch: Start](ui/00-start.html) und [Tool-Modell](ui/12-tool-modell.html): die Quelle, die dieses Kapitel mit der Architektur abgleicht.
