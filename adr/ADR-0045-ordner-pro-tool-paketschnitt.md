# ADR-0045: Ordner pro Tool und Paketschnitt

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: C   Datum: 2026-12-07   [R6-S3]
Betrifft: T1, T2, T6, P2, P4, Q2, Q3, P5
Verfeinert: ADR-0002, ADR-0003, ADR-0026, ADR-0033 (keine ersetzt). Belege: [`spikes/s11-tool-folder/README.md`](../spikes/s11-tool-folder/README.md), Review R6 Punkt 8.

## Entscheidung

1. **Regelfall wie heute:** Der Tool-Ordner liegt in `gcw_core` (`definition.dart`, `model.dart`, `run.dart`, `l10n/`, `assets/`, optional `logic/`). Die GUI ist **Daten** (`ToolBody`,
   ADR-0033/0047); die App zeichnet sie. Es gibt keine Datei in `gcw_app` für dieses Tool. T1 („ein Ordner“) gilt dort **ohne Einschränkung**.
2. **Nur Tools mit eigener View oder eigenen View-Assets** nutzen Variante **V5**: Workspace-Pakete `tools/<id>/logic` (reines Dart, der Server hängt nur daran) und
   `tools/<id>/ui` (Flutter, Views, Assets in diesem Paket, geladen über `packages/<paket>/assets/…`, kein Eintrag im App-`pubspec.yaml`).
3. **Bis zur Messung (Spike S-14) ist V5 nicht der Standard.** Übergangsweise bleibt die eigene View ein `CustomBody` mit View in `gcw_app` (wie ADR-0033). V5 wird für
   höchstens ein Pilot-Tool erprobt (ANNAHME A-30). Auslöser, V5 breiter einzuführen: S-14 zeigt akzeptable `pub get`-/IDE-Zeiten bei der erwarteten Zahl `CustomBody`-Tools.
4. **Architekturtest** (Importscanner, Vorschlag; vollständig in Schritt 6): Logik importiert nie `package:flutter*`/`dart:ui`; der Server importiert nie eine View.
   Regeln ARC-032/033, Prüfweg `architecture_test.dart`. In V5 erzwingt zusätzlich die Paketgrenze (`logic` hat keine Flutter-Abhängigkeit in der `pubspec.yaml`).

## Kontext: was S-11 zeigt (gemessen, Flutter 3.50.1 / Dart 3.14.0) und was nicht

| Variante | Ergebnis |
|---|---|
| V1/V2 lose Dateien außerhalb von Paketen | **scheitert:** `uri_does_not_exist`, AOT-Fehler, Analyse erbt Root-Optionen |
| V3/V6 ein gemeinsames Tools-Paket mit Flutter | kompiliert, aber **Auflösung des Servers zieht `flutter: sdk`** (Server nicht flutterfrei) |
| **V5** `logic`/`ui`-Unterpakete je Tool | grün: Server `{"hanoi":7}`, `dart compile exe` ok, Asset als `packages/tool_hanoi_ui/assets/config.txt` gefunden (der Testfehler war CRLF, kein Flutter-Limit) |
| V4 Generator-Kopie | nicht umgesetzt |

**Kosten von V5:** zwei `pubspec.yaml` je Tool, bei 800 Tools ≈ 1.600 Pakete; **`pub get`-Dauer und IDE-Last sind nicht gemessen** (offen: Spike S-14, siehe unten).
Nicht verifiziert: `../`-Asset-Pfade, Generator-Kopie der Assets, `flutter build bundle` (hing), `deferred as` über Paketgrenzen im Web.

## Zur Sorge „Logik und GUI getrennt“ (ehrlich)

Ein Tool mit eigener View ist in V5 **kein einzelner Ordner im Sinne einer Datei-Nachbarschaft** mehr: Logik und View stehen zwar im selben Ordner `tools/<id>/`, aber in zwei Paketen.
Das ist Mehrlast (zwei `pubspec.yaml`, Workspace-Eintrag), die eine Vorlage zum Kopieren mildert, aber nicht beseitigt. Das Versprechen T1 hält trotzdem, weil im **Regelfall**
(Formular, Tabelle, Karte, Painter, Datei, Editor, Symboltabelle) die GUI Daten ist und keine Dateien außerhalb des Tool-Ordners entstehen. Das Aufteilungsproblem betrifft nur die
Tools mit `CustomBody` (Richtwert wenige, ADR-0047). Es ist die ehrliche Gegenrechnung: Wer die GUI als Code im Tool-Ordner haben will, bezahlt mit dem Paketschnitt.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A. V5 für alle Tools sofort | T1, P2 | 1.600 Pakete, ungemessen | Pub-Workspace | hoch (jedes Tool zwei Pakete) | unbekannt |
| B. **Regelfall Core + GUI-Daten, V5 nur für Eigen-View** | T1 (Regelfall), P2, P4 | niedrig, wenig Pakete | keine | niedrig | gut (`deferred` je Modul, TOOL-031) |
| C. alles in `gcw_core`/`gcw_app` getrennt (V-Split) | P2 | Tool über zwei Bäume verteilt, hohes Drift-Risiko | keine | mittel | gut |

## Begründung

B behält das Heutige, das bereits läuft (95 Kern-Tests), und löst die einzige belegte Lücke (Tools mit eigener View) mit dem einzigen Modell, das S-11 als tragfähig zeigt.
A wäre ein Massenumbau auf eine **ungemessene** Skalierung. C erzeugt genau die Streuung, die T1 verhindern soll.

## Konsequenzen und Risiken

- **Spike S-14 (offen, Auslöser):** Workspace mit z. B. 100/400/800 leeren `logic`/`ui`-Paaren: `dart pub get` (kalt/warm), `dart analyze`, IDE-Ladezeit, Server-`pub get` ohne Flutter. Starten, wenn A-30 (Pilot) ein positives Bild liefert oder mehr als ~15 `CustomBody`-Tools absehbar sind.
- Ohne Generator-Eintrag pro Tool gibt es keine zentrale Liste: der Workspace-Glob `tools/*/logic` reicht; die App braucht je V5-Tool eine Abhängigkeit (generierbar, Prüfweg `gen.dart --check`).
- `TOOL-001` bleibt gültig für den Regelfall; neue Regeln TOOL-045–048.
- Migration (P5): Standard-Tools werden Daten, nur die wenigen Eigen-View-Tools brauchen eine View.

## Umkehrbarkeit / Überprüfen, wenn

Hoch (V5 ist additiv). Überprüfen, wenn S-14 vorliegt oder die `CustomBody`-Zahl deutlich über dem Richtwert (ADR-0047) liegt.

## Annahmen (→ [`offene-fragen.md`](../offene-fragen.md))

A-30: Ein Pilot-Tool in V5 genügt als Erprobung; Q-30: S-14 in Schritt 6/7 oder später?
