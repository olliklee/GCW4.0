# ADR-0013: Kartenansicht

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: C   Datum: 2026-12-01
Betrifft: U7

## Entscheidung

Die Karte wird in **Daten** und **Adapter** getrennt:
- `MapScene`: Punkte, Linien, Polygone, Kamera, Auswahl (reines Dart, im Kern).
- `MapSurface`: Schnittstelle (Adapter) für Kacheln, Zoom, Treffer, Zeichnen; liegt in
  `platform/map/`, Implementierung `FlutterMapSurface` ebenda.
- `GcwMap`: `ui_kit`-Widget, das `MapScene` + `MapSurface` rendert.
- Standort, Token, Persistenz und GPX/KML-Import liegen **außerhalb** des Widgets (Adapter/Tool-Logik).

## Kontext

`GCWMapView` hat 1.241 Zeilen und mischt OSM/Mapbox-Layer (Token aus `assets/tokens/`),
Standortberechtigung, Marker-Popups, Zeichnen, Persistenz (`MapViewPersistenceAdapter`) und
Datei-Import (GPX/KML/KMZ/JSON). Ein Test ohne echtes Karten-Backend ist unmöglich; ein Wechsel der
Kartenbibliothek berührt alle Tools.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. Monolithisches `GCWMapView` (Status quo) | U7 nein | eine Riesendatei | `flutter_map` überall | keine | unverändert |
| 2. **`MapScene` + `MapSurface` + `GcwMap`** | U7 | testbar, austauschbar | `flutter_map` nur im Adapter | Karte neu | gleich |
| 3. Kartenbibliothek wechseln | U7 teilweise | neuer Adapter | neue Lib | hoch | unklar |

## Begründung

Option 2 trennt Fachdaten von Darstellung und macht die Karte mit einer Fake-`MapSurface` testbar
(Q2). Der Token-/Layer-Wechsel und ein späterer Bibliothekswechsel bleiben lokal. Option 1 ist der
heutige Zustand; Option 3 ohne Anlass wäre ein Risiko ohne Nutzen.

## Konsequenzen und Risiken

- **Web-Token**: Mapbox-Token bleibt Konfiguration (nicht im Repo); fehlt er, bleibt OSM.
- **Fähigkeiten**: Standort ist `Capability.location`; ohne Berechtigung zeigt die Karte nur Punkte.
- **Persistenz** (Kartenpunkte, Marker-Icon) läuft über Repositories (ADR-0004), nicht im Widget.
- **Import** (GPX/KML) ist Tool-Logik im Kern; Export bleibt Tool-Funktion.
- **Performance**: Große Szenen brauchen Clustering/Virtualisierung; der Adapter kapselt das.

## Umkehrbarkeit / Überprüfen, wenn

Hoch: `MapSurface` ist die Wechselstelle; `GcwMap` bleibt gleich. Überprüfen, wenn `flutter_map` eine
Breaking Change liefert oder im Web-Wasm nicht läuft (dann Adapter wechseln, ADR-0011).

## Annahmen

A-06 (widerlegt durch S-3: JS ist Primärziel), D5 (Mapbox-Token offen). Keine neuen Annahmen.

## Nachtrag Runde 4.4 (Voll-Review)

Der Mapbox-Token ist ein **öffentlicher** Client-Token und wird per Build-Konfiguration (`--dart-define`)
einkompiliert; er wird nicht exportiert und nicht in den Einstellungen gespeichert. Es darf nur ein
öffentlicher Token (`pk.`) einkompiliert werden, ein geheimer (`sk.`) nie. Ohne Token bleibt OSM
(BUILD-023, ADR-0043).
