# ADR-0002: Schichten, flutterfreier Kern und Paketstruktur

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: C   Datum: 2026-12-01
Betrifft: P2, Q3, T1, T2, U1

Nachtrag (Runde 4.1): Die Alternative „View im Tool-Ordner, Flutterfreiheit per Erreichbarkeit“ wird nach den Spikes geprüft (Q-11); bis dahin gilt diese Entscheidung.
Nachtrag (Runde 4.6): Q-11 ist entschieden – drei Pakete bleiben, Tool-Ordner im Kern, `ToolBody`-Varianten (ADR-0033).

## Entscheidung

Drei Pakete in **einem Pub-Workspace**; Abhängigkeiten zeigen nur nach innen:

```
pubspec.yaml                  Workspace-Wurzel (nur workspace/resolution)
packages/gcw_core/            reines Dart: Tool-Vertrag, Definitionen, Modelle, Logik,
                              Assets, Texte, Fehler, Storage-Schnittstellen, i18n-Katalog
packages/gcw_app/             Flutter: app/, ui_kit/, platform/, nur CustomBody-Views
packages/gcw_server/          reines Dart: REST-Einstieg, hängt nur von gcw_core ab
```

Hinweis: Es gibt **kein** Dart-Paket `ui_kit`, sondern den **Ordner** `ui_kit/` in `gcw_app`
(Prototyp: `gcw_app/lib/src/ui_kit/`; Zielbild: `lib/ui_kit/<kategorie>/`).

`gcw_core` importiert **kein** `package:flutter/*`, kein `dart:ui`, kein `dart:io` (Web-Kompatibilität)
und kein Paket der Klasse a (Definition in ADR-0011, Runde 2). `gcw_app` und `gcw_server` dürfen
`gcw_core` importieren, nie umgekehrt. Die Verdrahtung (Composition Root) liegt ausschließlich in
`gcw_app` bzw. `gcw_server`.

## Kontext

P2 verlangt eine GUI-lose Server-Variante mit demselben Kern. Der Bestand zeigt, warum Ordnerdisziplin
allein nicht reicht: `gcw_server` importiert heute `application/webapi/deeplinks/deeplinks.dart`, eine
Datei mit Flutter-UI; nur 5 von 1.056 Tools sind erreichbar. Zusätzlich verbietet die UI-Spec
`package:flutter/foundation.dart` im Modell nicht (ARC-42), was einem `dart run` im Weg steht
(unverifiziert, Spike Runde 6).

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. Ein Paket, Trennung nur per Ordner + Architekturtest | P2 nur auf dem Papier | einfach, aber keine Garantie | unverändert | keine | unverändert |
| 2. **Core + App + Server im Workspace** | P2, Q3, T1 (Regelfall) | klare Grenze, 3 Pakete | Workspace statt Einzelpaket | mittel (Neubau) | gut, Lazy Loading möglich |
| 3. Vier Pakete (zusätzlich `gcw_ui_kit`) | wie 2 | mehr Zeremonie | mehr Pflege | höher | kein Zusatznutzen |

## Begründung

Nur eine echte Paketgrenze macht „flutterfrei" prüfbar: Ein Architekturtest kann Imports prüfen, aber
keinen transitiven Flutter-Import verhindern, der über eine gemeinsam genutzte Datei entsteht. Der
Workspace hält den Aufwand klein: ein Lockfile, ein `dart pub get`, gemeinsame Auflösung und ein
Analyzer-Kontext (Dart 3.6+, Glob 3.11+; Projekt: Dart 3.14 — Quellen in [`stand-der-technik.md`](../stand-der-technik.md)).
Ein eigenes UI-Kit-Paket bringt dem Server nichts und erhöht nur die Pflege (Option 3 verworfen).

Der Regelfall eines Tools (FormBody) liegt **vollständig** in `gcw_core`, inklusive Texten und Assets.
Nur CustomBody-Ausnahmen (Painter, Karte, Dateien) haben zusätzlich eine View in `gcw_app`. Damit gilt
T1 für den Regelfall; die Ausnahmen sind ohnehin einzeln zu dokumentieren (D23/`09a`).

## Konsequenzen und Risiken

- **Tool-Ordner geteilt** bei CustomBody: `definition/model/logic` im Kern, `view.dart` in der App.
  Das ist die einzige Stelle, an der T1 „ein Ordner" nicht wörtlich gilt; sie wird in ADR-0003 und in
  der Ausnahmenliste geführt.
- **`ToolBody` wird Daten-Deskriptor**, kein Widget-Builder (Abw-13); die App rendert generisch.
- **Assets** liegen im Tool-Ordner des Kerns; die App lädt sie über `packages/gcw_core/…`. Der
  `pubspec`-Block wird generiert (ADR-0003).
- **Workspace-Risiko:** Flutter-Unterstützung für Workspaces und `flutter:`-Assets in einem reinen
  Dart-Paket sind im Prototyp zu verifizieren (Runde 6). Rückfall: Pfadabhängigkeiten ohne
  Workspace, Assets im App-Paket.
- **Testaufteilung:** Kern-Tests im Kern, GUI-Tests in der App, Architekturtests im App-Paket; der
  Server hat Contract-Tests gegen denselben Kern.
- **Lockfile:** Der Workspace-Lockfile wird eingecheckt; das Alt-Repo ignoriert `pubspec.lock` heute
  (`.gitignore`), das wird für 4.0 korrigiert.

## Umkehrbarkeit / Überprüfen, wenn

Mittel: Pakete lassen sich wieder zusammenführen (Verzeichnisse verschieben, Imports anpassen); der
umgekehrte Weg (nachträgliche Teilung) ist teurer. Überprüfen, wenn der Workspace in Flutter nicht
stabil läuft oder wenn die Tool-Ordner-Teilung bei CustomBody in der Praxis mehr als ~10 % der Tools
betrifft.

## Spikergebnis

S-1 (2026-12-01): Workspace baut, `dart compile exe` des Servers läuft. **Bestanden mit Einschränkung**:
kein eigenständiges Dart-SDK installiert, daher „ohne Flutter-SDK“ nicht voll bewiesen (S-1b offen).

## Annahmen

A-02 (Definition „flutterfrei"), A-04 (mehrere Dateien je Tool-Ordner), A-13 (Symboltabellen als
Datenfamilie). Q-09 ist die zugrunde liegende Maintainer-Entscheidung.
