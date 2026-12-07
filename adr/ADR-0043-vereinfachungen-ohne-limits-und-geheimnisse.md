# ADR-0043: Vereinfachungen: keine Limits, keine vertraulichen Daten

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: B   Datum: 2026-12-02
Betrifft: Q1, U2, U4, U7, P2, P4
Ersetzt: ADR-0037 (vollständig). Ändert: ADR-0004, ADR-0005 (Tab-Hinweis), ADR-0013, ADR-0014, ADR-0016, ADR-0020, ADR-0030.

## Entscheidung

1. **Keine festen Größen- oder Mengenlimits, Aufräumen nach Einstellung:** Zwischenablage, Verlauf,
   JSON-Objekte, Tabellen, Records und Server-`Bytes` haben keine feste Obergrenze und keine
   Größenbegrenzung; Tabs haben keine Obergrenze. Verlauf und App-Zwischenablage werden über je zwei
   Nutzereinstellungen aufgeräumt: nach X Tagen (`keepDays`) **oder** jenseits von Y Einträgen
   (`keepEntries`), je Bereich, `0` = aus. Einträge werden entfernt, wenn sie älter als X Tage sind
   (X>0) oder nicht unter den neuesten Y liegen (Y>0). **ANNAHME** Standardwerte: Verlauf 30 Tage / 0,
   Zwischenablage 7 Tage / 0. **ANNAHME** Aufräumen beim App-Start und nach Änderung der Einstellung,
   nicht bei jedem Hinzufügen. Die Regel ist eine reine Funktion im Kern (`retention.dart`, flutterfrei,
   Uhr injizierbar), von Verlauf und Zwischenablage gemeinsam genutzt (STATE-041/042). Schreibfehler der
   Plattform (Browser-Quota ~4,7 MB, S-7; Platte voll) bleiben typisierte Fehler, nie verschluckt.
2. **Keine vertraulichen Nutzerdaten:** Alles, was Nutzer eingeben, ist öffentlich. Kein `sensitive`-Flag,
   kein `SecretStore`, kein Keystore-Adapter.
3. **Systemzwischenablage:** Ein aus der Systemzwischenablage eingefügter Wert wird in diesem Moment in
   der App-Zwischenablage gespeichert.
4. **Capabilities** bleiben als Konzept für künftigen Bedarf, beschreiben aber nur reale Unterschiede.
   GC Wizard nutzt weder Kamera noch Mikrofon; Teilen (Link, QR) funktioniert auch auf Desktop.
5. **Mapbox-Token** ist ein öffentlicher Client-Token (`pk.`), per Build-Konfiguration (`--dart-define`)
   einkompiliert, nicht exportiert, nicht in den Einstellungen. Ein geheimer (`sk.`) Token darf nie
   einkompiliert werden.

## Kontext

Maintainer-Review 2026-12-02. Die Entwürfe hatten Obergrenzen (Verlauf 1.000 Einträge/512 KiB, Tabs
20 × 16 KiB, Zwischenablage 10 Einträge/20 KB, Tabellen 150 Zeilen, Server-Bytes 1 MB) und einen
`SecretStore` samt Keystore-Adapter (ADR-0037) vorgesehen. Beides erzeugt Pflegelast ohne Nutzen für
ein Werkzeug, dessen Eingaben öffentlich sind.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A. Limits und `SecretStore` behalten | Q1, U4 | mehr Regeln, Tests, Plugin | `flutter_secure_storage` | keine | Quota geschützt, Daten gekürzt |
| B. **Limits entfernen, `SecretStore` verschieben** | Q1, U2, U4 | weniger Regeln, kein Plugin | keine | keine | Quota kann Schreibfehler auslösen |

## Begründung

Option B ist die einfachere (AGENTS 5.1). Stilles Kürzen verliert Nutzerdaten; ein typisierter
Schreibfehler ist ehrlicher und nutzt das Fehlerkonzept (ADR-0007). Nutzer-API-Schlüssel gibt es nicht;
ein `SecretStore` wäre Vorrat ohne Bedarf.

Spätere Idee: Nutzer-API-Schlüssel (nicht Teil des Umfangs). Dann wäre ein `SecretStore` hinter einer
Schnittstelle sinnvoll; bis dahin nicht gebaut.

## Konsequenzen und Risiken

- **Browser-Quota** (~4,7 MB, gemessen in Spike S-7) ist ein technischer Fehler, kein eigenes Limit:
  Schreibfehler → `ErrorKind.io` (STATE-040). Spike **S-13** (Verhalten bei voller Quota, Fehlerpfad
  und Anzeige) ist geplant, nicht ausgeführt.
- Beantwortet (2026-12-02, Maintainer): Q-24 (Aufbewahrung nach Tagen/Anzahl als Einstellung, s. o.),
  Q-25 („ja, keine Begrenzung“, keine Tab-Obergrenze). Neue Annahmen A-25 (Standardwerte), A-26 (Zeitpunkt).
- Offen (offene-fragen.md): Q-26 Job-Begrenzung im Server (Parallelität/TTL), Q-27 fachliche
  Grenzen der Zahlenfolgen (`maxIndex`, `maxDigits`).
- Die UI-Spec nennt Zahlen für Zwischenablage (ST-133) und Tabs (ST-105/111); Abweichung in `ui-abgleich.md`.

## Betroffene Regeln

| Wirkung | Regel-IDs |
|---|---|
| ENTFALLEN | STATE-004, STATE-009, STATE-010, STATE-024, STATE-025, STATE-026, STATE-028, NAV-006, CHK-021, COMP-011 |
| neu gefasst | STATE-008, STATE-021, STATE-027 (Mapbox-Token), STATE-030, STATE-039, BUILD-022, BUILD-023, ERR-003, EXT-023, ARCH-005, ARC-003, ARC-015 |
| ersetzt durch STATE-041 | STATE-010 (bleibt ENTFALLEN; STATE-016 Tabs ohne Obergrenze bleibt ENTFALLEN) |
| neu | STATE-040 (Schreibfehler typisiert), STATE-041 (Aufräumen nach `keepDays`/`keepEntries`), STATE-042 (Zeitpunkt, `retention.dart`) |

## Umkehrbarkeit / Überprüfen, wenn

Hoch. Überprüfen, wenn Spike S-13 häufige Quota-Fehler zeigt (dann ein eigenes, dokumentiertes Limit
per neuem ADR) oder wenn Nutzer-API-Schlüssel gebraucht werden (dann `SecretStore` per neuem ADR).

## Annahmen (→ refactoring/arc/offene-fragen.md)

Q-24/Q-25 entschieden; A-25, A-26 (Standardwerte, Zeitpunkt des Aufräumens); Q-26, Q-27 offen. Capabilities: welche realen Unterschiede es gibt, ist **unverifiziert** (bestand.md
und Spec nennen Standort/Berechtigung, Audio/MIDI, Dateizugriff).
