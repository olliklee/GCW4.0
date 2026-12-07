# ADR-0033: Body-Varianten und ein Tool-Ordner

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag (erweitert durch ADR-0047; Grenze „≤ 15“ entfällt)   Klasse: C   Datum: 2026-12-01
Betrifft: T1, T4, U1, P2, P5
Ersetzt teilweise: ADR-0006

## Entscheidung

Es bleibt bei **drei Paketen** und einem **Tool-Ordner im Kern**. `ToolBody` wird zu einer festen
Familie:

| Body | Daten | Renderer |
|---|---|---|
| `FormBody` | Felder, Gruppen, Layout, Aktionen | `ui_kit` generisch |
| `FamilyBody` | Mitgliederliste + Felder des Untertools | `ui_kit` generisch (Familie) |
| `MapBody` | `MapScene` (Punkte, Linien, Kamera) | `GcwMap` |
| `PainterBody` | `PainterScene` (Segmente, Pixel, Raster) | `GcwPainter` |
| `TableBody` | `TableData` | `GcwTable` |
| `FileBody` | Dateioperationen, Typen | generische Datei-UI |
| `EditorBody` | Code/Formel-Text, Sprache | generischer Editor |
| `CustomBody` | tool-eigene View | `view.dart` in `gcw_app` |

`CustomBody` ist die **Ausnahme**, nicht der Regelfall. Ziel: **≤ 15 Tools**; die Liste wird aus
`body: CustomBody` generiert (`exceptions.g.dart`) und im Test geprüft. Wird die Liste größer, ist das ein Architektur-
Signal (neuer Body-Typ oder neuer ADR).

## Kontext

Der Voll-Review zählt 72 UI-Ausnahmen + 33 Karten-Tools. Mit nur `FormBody` hätten 105 Tools eine
getrennte App-View; T1 „ein Ordner“ wäre für einen großen Teil nicht erfüllt, P5 würde 105 Einzel-
Views erzeugen. Map/Painter/Table haben bereits Datenmodelle (ADR-0013/0014/0015); File/Editor sind
ebenfalls als Daten beschreibbar. Damit lässt sich die Ausnahmemenge auf ~15 senken, ohne den Kern
mit Flutter zu belasten.

## Optionen

| Option | T1 | P2 | P5 | Aufwand |
|---|---|---|---|---|
| A: nur FormBody | ~309 Tools + 105 getrennt | stark | 105 Views | niedrig jetzt, hoch später |
| **B: Body-Varianten** | ~98 % ein Ordner, ~15 Ausnahmen | stark | ~15 Views | mittel |
| C: View im Tool-Ordner | 100 % | schwach (Build braucht Flutter) | leicht | mittel |

## Begründung

B ist der einzige Weg, T1 und P2 gleichzeitig zu erfüllen. Die Deskriptorfläche wächst, aber die
Teile sind fachlich klar: Karte, Painter, Tabelle, Datei, Editor. Der Kern bleibt frei von Flutter;
der Server baut mit einem Dart-SDK. Nur echte Interaktionssonderfälle bleiben CustomBody.

## Konsequenzen und Risiken

- **Tool-Ordner** enthält `definition.dart`, `model.dart`, `run.dart`, `logic/`, `l10n/`, `assets/`
  und den Body als Daten; keine View für Standard-Bodies.
- **Renderer** liegen zentral im `ui_kit`; ein Theme-/Rahmen-Tausch berührt keinen Tool-Ordner.
- **CustomBody** erhält `view.dart` in `gcw_app` unter gespiegeltem Pfad; die Liste ist begrenzt.
- **Tests** je Body-Typ: Formular, Karte, Painter, Tabelle, Datei, Editor; CustomBody zusätzlich.
- **P5:** Standard-Views werden aus Bodies gebaut; nur ~15 CustomViews werden umgezogen.
- **Risiko:** Ein komplexes Tool passt nicht in eine Body-Variante; dann CustomBody oder neuer Body.
- **Grenze:** > 15 CustomBody-Tools ⇒ Entscheidung überdenken (neuer ADR).

## Umkehrbarkeit / Überprüfen, wenn

Mittel: Body-Typen sind additiv; ein Tool kann zwischen Body und CustomBody wechseln. Überprüfen,
wenn die CustomBody-Liste > 15 wird oder ein Body-Typ zu viele Sonderfelder braucht.

## Annahmen

Q-11 entschieden, A-04 (mehrere Dateien), P2. Review M3/M4.
