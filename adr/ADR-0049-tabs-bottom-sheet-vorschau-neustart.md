# ADR-0049: Tabs – Bottom-Sheet, Vorschau, Neustart, Menü, QR

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: B   Datum: 2026-12-07   [R6-S3]
Betrifft: U1, U3, P3, Q2
Verfeinert: ADR-0038 (Tabs-Vorschau), ADR-0005 (Navigation). Review R6 Punkte 5, 16, 18, 19, 20.

## Entscheidung

1. **Das Ziel „Tabs“ öffnet ein Bottom-Sheet** (modal, über der aktuellen Ansicht) mit derselben Tab-Ansicht wie heute die Tabs-Seite; keine eigene Seite. Der **aktuelle Tab ist hervorgehoben**.
   **„Neuer Tab“ und „Alle schließen“ sind immer sichtbar** (feste Kopfzeile, scrollen nicht weg); darunter scrollt die Liste. Tabs haben keine Obergrenze (Q-25).
2. **„Neuer Tab“ öffnet die vollständige Werkzeugliste („Alle Tools“) im Auswahlmodus**; die Wahl legt direkt einen **Tab** an (nicht die Vorschau von ADR-0038) und zeigt ihn. Abbrechen lässt alles unverändert.
3. **Tab-Vorschau:** `TabPreview(title, subtitle?, lines?, icon?)` ist reiner Text (keine Live-Darstellung einer View). Vorrang: (a) `ToolViewBuilder.previewOf(values)` bei `CustomBody` (Karte: Mittelpunkt und Zoom; Formelrechner: Gruppenname und Anzahl Formeln);
   (b) optional `Tool.preview(model)` in `run.dart`; (c) Standard: Titel des Tools, erster Text-Feldwert als Untertitel, `display` des letzten Ergebnisses als Zeile.
   **Abweichung vom Auftrag (ANNAHME A-34):** die Funktion liegt am `Tool` (`run.dart`, nachladbar), **nicht** an `ToolDefinition`, weil Definitionen nur Daten sind und beim Start eager geladen werden (TOOL-023, ADR-0020 Nachtrag).
4. **Review-Punkt 19, Befund (gelesen):** Der Prototyp zeigt in der Tabs-Seite nur Titel und Kategorie-Symbol (`destination_pages.dart` Z. 113–135); `TabSnapshot` und der Record `v1/tabs/<id>` enthalten nur `toolId` und `values`
   (`tabs_controller.dart` Z. 14–19, 206–215). Weder Vorschau noch Ergebnistext wird gespeichert oder neu berechnet; `preview`/`resultPreview` in STATE-012 sind Zielbild. Der Verlauf speichert dagegen `summary`
   (`history.dart`, `tool_page.dart` Z. 171, auf 80 Zeichen gekürzt). **Entscheidung:** Beim Anzeigen des Sheets wird die Vorschau **aus dem Snapshot berechnet** (reine, schnelle Funktion, nur für **sichtbare** Tabs) und **startet nie einen Lauf**.
   Der Ergebnistext (`display`) wird beim Snapshot-Schreiben (mit Entprellung) **als `resultPreview` im Tab-Record mitgespeichert** und nach dem Neustart angezeigt; fehlt er (noch nie gelaufen, Lauf aktiv), zeigt die Zeile „berechnet …“ bzw. nichts (ANNAHME A-35).
5. **Menü-Eintrag in der unteren Leiste (Punkt 20), Experiment:** „Menü“ als fünftes Ziel der `NavigationBar` (Start, Tools, Favoriten, Tabs, Menü). Quellen: Material 3 nennt für die Navigationsleiste **drei bis fünf** Ziele
   ([m3.material.io](https://m3.material.io/components/navigation-bar/guidelines)); die Flutter-API verlangt mindestens zwei ([api.flutter.dev](https://api.flutter.dev/flutter/material/NavigationBar/NavigationBar.html)). Fünf Ziele sind also zulässig.
   **Nicht verifiziert:** ob fünf Ziele mit deutschen Beschriftungen bei 360 dp und Textskala 3.0 ohne Abschneiden passen (UI-016); ob ein „Ziel“, das nur ein Sheet öffnet und die Auswahl nicht ändert, den M3-Hinweis „Ziele bleiben konsistent“ verletzt.
   Test im Prototyp (Schritt 5a) mit Rückfall: Menü bleibt oben (heutiger Zustand, `_openMenu`).
6. **Teilen-Dialog, QR (Punkt 16):** Die Option „QR-Code“ erscheint **nur, wenn der Link in einen QR-Code passt**: UTF-8-Länge des Links ≤ `qrMaxBytes` (Startwert **1.000 Bytes**, ANNAHME A-42, bewusst unter der harten Kapazität von 2.953 Bytes bei Version 40-L, damit der Code scanbar bleibt); sonst wird sie **ausgeblendet** (Link/Text teilen bleibt).
   Die Zahl nennen mehrere Quellen übereinstimmend (u. a. [qr-code-generator.com](https://www.qr-code-generator.com/blog/qr-code-data-capacity/), [bitly.com](https://bitly.com/blog/how-much-data-can-a-qr-code-store/)); die Norm ISO/IEC 18004 wurde **nicht** geöffnet: **teilweise verifiziert**.
   Lesbarkeit nahe der Grenze ist schlecht (177 × 177 Module); eine niedrigere praktische Grenze ist nicht gemessen (Q-31).

## Kontext

ADR-0038: Vorschau ohne Tab, Tab nur auf Wunsch. UI-Spec ST-105/111 nennt höchstens 20 Tabs (Q-25 widerspricht, `ui-abgleich.md`). Der Prototyp hat 4 Ziele in `NavigationBar` (`tab_host.dart` Z. 361–385) und das Menü als Bottom-Sheet aus dem Kopf.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A. Tabs-Seite (heute) | U3 | einfach | keine | – | – |
| B. **Bottom-Sheet, Textvorschau, Ergebnis mitspeichern** | U1, U3 | ein Sheet, eine Vorschau-Funktion | keine | Record um `resultPreview` erweitern (rückwärts lesbar) | Vorschau billig, kein Lauf |
| C. Live-Miniaturen der Views | U3 | teuer | – | – | Läufe beim Öffnen des Sheets |

## Begründung

B lässt das Sheet leicht und vorhersagbar, hält den Neustart schnell und verbietet Läufe im Sheet (ADR-0044). C scheitert an Kosten und Nebenwirkungen.

## Konsequenzen und Risiken

- Prototyp (Schritt 5a): `TabsPage` → `TabsSheet`; `TabPreview` (Kern, Datenklasse); `resultPreview` im Tab-Record; Schalter „Auswahlmodus“ der Tool-Liste; QR-Prüfung als reine Funktion (`fitsQr(link)`).
- Das Sheet zeigt bei Stapeln (ADR-0048) den obersten Frame plus Tiefe.

## Umkehrbarkeit / Überprüfen, wenn

Hoch. Überprüfen, wenn die Menü-Variante bei 360 dp abschneidet (Rückfall oben) oder die QR-Lesbarkeit im Gerätetest schlechter als erwartet ist.

## Annahmen (→ [`offene-fragen.md`](../offene-fragen.md))

A-34 Vorschau-Funktion am `Tool`; A-35 `resultPreview` mitspeichern; A-38 Menü als fünftes Ziel (Experiment); Q-31 praktische QR-Grenze.
