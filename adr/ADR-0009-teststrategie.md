# ADR-0009: Teststrategie (Logik und UI)

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag (Job-Teststrategie ersetzt durch TEST-031–036, ADR-0044)   Klasse: C   Datum: 2026-12-01
Betrifft: Q2, Q3

## Entscheidung

Testpyramide mit vier festen Ebenen:

1. **Kern-Unit-Tests** (`package:test`, reines Dart): Logik, Parser, Formatierung, Modelle.
2. **Contract-Tests**: gleiche Eingabe → gleiches `Result` in Kern, UI-Harnisch und REST (ADR-0010).
3. **Widget-Tests** über **einen** Harnisch `pumpTool(tester, toolId, start: {...})`; je Tool
   mindestens ein Smoke-Test (öffnen, Beispieleingabe, Ergebnis/Fehler sichtbar, kein Überlauf).
4. **Architektur- und Integrationstests**: Importregeln, Registry-Drift, Assets, Links, Startsequenz.

Determinismus: feste Locale `en`, feste Größe (360 × 640 und 800 × 900), Textskala 1.0 und 3.0,
gefälschte Uhr, kein Netz, keine Zufallswerte ohne Seed. Golden-Tests nur für kritische
`ui_kit`-Bausteine, **nicht** für jedes Tool (zu brüchig).

## Kontext

Der Bestand hat 874 `test(`-Aufrufe, aber **0 aktive UI-Tests**: die beiden `testWidgets` und der
Helfer `test/_test_utils/test_widget_utils.dart` sind vollständig auskommentiert. Logiktests sind
tabellengetrieben (`List<Map<String, Object?>>`) und brauchen `flutter_test`, auch für reine Logik.
Q2 verlangt ein einfach bedienbares UI-Testkonzept, Q3 zeitgemäße Logiktests.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. Nur Unit-Tests (Status quo) | Q2 nein | GUI ungeschützt | `flutter_test` | keine | keine |
| 2. **Harnisch + Smoke-Test je Tool + Architekturtests** | Q2, Q3 | ein Muster, skalierbar | `flutter_test`, `integration_test` | Tests neu schreiben | langsam, aber selektiv |
| 3. Golden-Test je Tool | Q2, Q3 | sehr brüchig, hohe Pflege | wie 2 | sehr hoch | langsam |

## Begründung

Der Harnisch ist der kleinste gemeinsame Nenner: Er kennt die Feldarten (Text, Zahl, Schalter,
Auswahl, Datum, Liste, Schlüssel/Wert, Koordinate), setzt `start` wie ein Link und erlaubt
Fehlerprüfungen über `h.errors.take<T>()`. Ein Smoke-Test je Tool fängt die häufigen Brüche durch
Flutter-Updates und zentrale Widgets ab (Q2), ohne 1.056 individuelle Testdateien zu pflegen.
Golden-Tests lohnen nur dort, wo Aussehen Vertrag ist (`ui_kit`), nicht für jede Tool-Seite.

## Konsequenzen und Risiken

- **Test-Harnisch ist Teil des Produkts**: Er liegt in der App und wird von jedem Tool-Test genutzt;
  Änderungen daran sind Querschnitt (eigener Test).
- **Laufzeit**: `flutter test` bleibt schnell, weil pro Tool ein Smoke-Test läuft; die vollen
  Familienläufe (375 Mitglieder) sind ein eigener, langsamer Lauf.
- **Finder-Stabilität**: Tests nutzen semantische Schlüssel/Feld-IDs, keine Textsuche in der
  Zielsprache; sonst brechen Übersetzungen die Tests.
- **Kein Netz, keine Zeit**: Tests mit echten Uhren/APIs sind verboten; dafür Fakes (ADR-0010/0011).
- **Server** hat eigene Tests, nutzt aber dieselben Contract-Fälle wie der UI-Harnisch.

## Umkehrbarkeit / Überprüfen, wenn

Hoch: Der Harnisch ist eine Test-Utility; Golden-Tests lassen sich später ergänzen. Überprüfen, wenn
die Smoke-Tests mehr als ~2 s je Tool brauchen oder wenn ein Flutter-Update mehr als 5 % der Tests
bricht (dann Harnisch stabilisieren, nicht Tests abschalten).

## Annahmen

D12 (Harnisch-Signatur), Q2/Q3. Keine neuen Annahmen.

## Nachtrag Runde 5.1 (Jobs testbar machen, ADR-0034)

Der **Job-Runner ist eine Schnittstelle** (`JobRunner.run(toolId, model) → Stream<JobEvent>`), die App
und Server injizieren. Damit gilt für Tests:

- **Logik-Test:** ruft `runJob` direkt und sammelt die Ereignisse in einer Liste; keine Timer, keine
  echten Wartezeiten, Laufzeit < 50 ms je Fall. Abbruch wird über `subscription.cancel()` geprüft:
  danach dürfen keine Ereignisse mehr kommen.
- **Widget-Test:** bekommt einen `FakeJobRunner`, der einen `StreamController<JobEvent>` hält. Der Test
  pumpt Ereignisse gezielt (`add(JobProgress(...))`, `pump()`), prüft Balken/Zähler/„Cancel“ und
  schließt mit `JobDone`/`JobFailed`/`cancel()`. **Echte Isolates sind im Widget-Test unzulässig**
  (Timing, Flakiness, Plattformunterschiede).
- **Golden:** nur für `GcwJobArea` im Zustand `running` (deterministisch/undeterministisch); die übrigen Zustände (fertig/Fehler) werden funktional getestet, nicht als Golden, und nie je Tool.
- **Server-Test:** `runJob` wird durch einen geskripteten Stream ersetzt; geprüft werden `202` →
  `running` → `done`, `DELETE` → `cancelled`, zweites `DELETE` → `409` und dass `/health` antwortet.
  TTL-Test mit gefälschter Uhr.
- **Isolate-Integration:** ein einzelner Test mit Tag `isolate` (Nachtlauf) belegt, dass der echte
  Adapter Ereignisse spiegelt und `cancel()` das Isolate beendet.

Folge: Q2 bleibt „teilweise“, bis der Harnisch im Prototyp läuft; die Regeln TEST-021…025 und
UIX-TST-013/014 halten den Rahmen fest.

## Nachtrag 2026-12-01: Falltabellen

**Entscheidung:** Das tabellengetriebene Muster bleibt. Jeder Fall ist ein eigener Test. Neue oder
inhaltlich geänderte Tabellen nutzen einen Record/eine Klasse statt `Map<String, Object?>`
(TEST-026); Widget-Fälle mit mehreren Werten laufen über `ValueVariant` (TEST-029). Bestehende
Map-Tabellen bleiben unverändert – **kein Massenumbau**. Ein zusätzliches Paket
(`parameterized_test`) wird nicht eingeführt (Q4).

**Begründung:** Die 874 Bestandstests sind bereits fallgetrieben und isoliert ausführbar; das Problem
ist die untypisierte Verpackung, nicht das Konzept. Typisierte Records verhindern Tippfehler zur
Compile-Zeit, `ValueVariant` ist Flutter-Bordmittel ohne neue Abhängigkeit. Ein Umbau aller Tests
ändert kein Verhalten und kostet nur Review-Zeit.

**Konsequenzen:** Bei jeder Teständerung wird die Tabelle mitgezogen (Boy-Scout). Große Tabellen
dürfen als `*_cases.dart` ausgelagert werden (TEST-030). Der Formelrechner-Test ist Beispiel, kein
Sonderfall.