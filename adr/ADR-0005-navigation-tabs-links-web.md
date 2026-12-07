# ADR-0005: Navigation, Tabs, Deeplinks und Web-Auslieferung

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag (Tool-zu-Tool: ADR-0048, Tabs-Sheet: ADR-0049)   Klasse: C   Datum: 2026-12-01
Betrifft: U3, P3, P4

## Entscheidung

**Routing:** `go_router` ausschließlich in `gcw_app`; Pfad-URLs statt Hash. Alte Hash-Links
(`/#/<id>`) werden per Redirect auf `/tool/<id>` abgebildet.

**Links (D10):** `https://gcwizard.net/tool/<toolId>?<fieldId>=<wert>` öffnet das Tool mit
vorausgefüllten Feldern. Sensible Felder erscheinen nie im Link. Alte IDs/Aliase werden aufgelöst;
unbekannte IDs führen auf eine 404-Seite mit Suche.

**Tabs (D16 + Q-05):** Tabs entstehen nur auf Wunsch („In neuem Tab öffnen", „Tab kopieren"),
nie automatisch. Jeder Tab hat einen Snapshot; Werte werden kopiert, nicht synchronisiert. Der
zentrale Verlauf schreibt beim Verlassen/Schließen. Der aktive Tab steht als reservierter Parameter
`_tab` in der URL; `_resume` lädt den letzten Stand ohne Tab.

**Web (P4):** `web/` ist versioniert (die `.gitignore`-Zeile `web` entfällt, ebenso `/pubspec.lock`).
Build als JS (Primär, weil nur dort `deferred` splittet, S-3), Wasm optional ohne Code-Splitting;
jedes Tool-Modul wird per `deferred as` nachgeladen; Basis-Pfad konfigurierbar. Ein
Bundle-Report-Test hält die Startgröße im Blick.

**App Links (P3):** Android `assetlinks.json` + `VIEW`-Intent-Filter mit `autoVerify`; iOS
`apple-app-site-association` + Associated Domains. Ist die App installiert, öffnet derselbe Link die
App an der Stelle; sonst die Web-Ansicht.

## Kontext

Der Bestand nutzt `onGenerateRoute` und Hash-URLs; es gibt **keinen** App-Link-Intent-Filter und
keine Associated Domains, `web/` fehlt (gitignored), `deferred as` kommt **0**-mal vor. U3 verlangt
Tabs mit erhaltenem Zustand über Neustart; P3 verlangt Link → App/Web; P4 eine schnelle,
eigenständige Web-Variante. Die UI-Spec liefert Router-/Tab-Details (ST-96–120, ARC-54–61), die hier
übernommen werden.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. `onGenerateRoute` + Hash (Status quo) | U3 teilweise, P3/P4 nein | vertraut, aber Sonderfälle | keine | keine | Monolith |
| 2. **`go_router` + Pfad-URLs + `deferred` + App Links** | U3, P3, P4 | deklarativ, testbar | `go_router`, `web` | Links/Aliase migrieren | gut (Lazy Loading, Wasm) |
| 3. Eigener Router | U3/P3 möglich | mehr Code, mehr Fehler | keine | höher | manuell |

## Begründung

`go_router` ist ein flutter.dev-Paket (Bordmittel im Sinne der Abhängigkeitsregel), liefert
Web-URLs, verschachtelte Routen und Testbarkeit; ein Eigenbau würde genau die Fehlerquelle werden,
die P3 vermeiden soll. Lazy Loading ist ohne statische `deferred`-Importe nicht möglich; der
Generator (ADR-0003) erzeugt sie je Tool-Modul. Pfad-URLs sind Voraussetzung für App Links: Hash-Teile
werden von Android/iOS nicht als Pfad ausgewertet.

## Konsequenzen und Risiken

- **Link-Stabilität ist Vertrag.** Tool-IDs und Feld-IDs dürfen nicht ohne Alias wechseln; Tests
  öffnen jede Form (`/tool/<id>`, alter Hash-Link, Alias).
- **Hosting-Abhängigkeit:** `assetlinks.json` und `apple-app-site-association` müssen unter
  `gcwizard.net/.well-known/` erreichbar sein. Das ist eine Betriebsaufgabe, keine Repo-Aufgabe;
  fehlt sie, bleibt der Web-Fallback.
- **Wasm:** Nicht jedes Paket ist Wasm-fähig (Karte, Audio, Dateien). Der JS-Build ist aus einem
  zweiten Grund **Primärziel**: S-3 zeigt, dass `deferred` nur im JS-Build echte Teildateien erzeugt;
  der Wasm-Build legt alle Module in `main.dart.wasm`. Wasm bleibt optionaler Zusatzbuild (ARC-2).
- **Hosting:** Pfad-URLs brauchen eine Rewrite-Regel (`/tool/*` → `index.html`), sonst liefert der
  Webserver 404. Die Web-Auslieferung dokumentiert das; die Hash-URLs der Altapp bleiben als Redirect.
- **Tabs:** Die Tab-Anzahl folgt der UI-Spec (ST-111, 20); volle Liste ⇒ Hinweis, kein Verdrängen. Ob das bleibt, ist offen (Q-25, ADR-0043).
- **Web-Start:** Zu feine `deferred`-Schnitte erzeugen viele Requests; der Generator kann je
  Kategorie bündeln (A12). Die Entscheidung fällt anhand der Messung (S8).

## Umkehrbarkeit / Überprüfen, wenn

Hoch: Der Router liegt isoliert in `gcw_app/app/`; ein Wechsel auf einen anderen Router ändert keine
Tool-Ordner. Überprüfen, wenn `go_router` die Tab-Semantik nicht sauber abbildet, wenn Wasm für
zentrale Pakete ausfällt oder wenn App Links am Hosting scheitern.

## Annahmen

D10 (Linkformat), D16 (Tabs), D18 (Prototyp für sichtbares Verhalten, Q-01), A-06 (Wasm-Ziel).
`go_router`-Version laut UI-Spec (17.0.0) wird im Spike S10 bestätigt.
