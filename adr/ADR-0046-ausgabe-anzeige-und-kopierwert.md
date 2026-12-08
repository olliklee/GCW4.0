# ADR-0046: Ausgabe – Anzeigewert und Kopierwert, komplexe Ausgaben

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: B   Datum: 2026-12-07   [R6-S3]
Betrifft: U1, U2, Q1, Q2, P2, T5
Verfeinert: ADR-0020 (`ToolOutput`), ADR-0030 (Server-JSON). Review R6 Punkte 11 und 12.

## Entscheidung

1. **`ToolOutput` trägt Anzeige und Kopie getrennt:** `String? copy` ist der **exakte, ungerundete, unformatierte** Wert; `String display` darf gerundet/formatiert sein (Standard: `display == copy`).
   `copy` ist **nie verlustbehaftet** (Zahl: Wert, der zurückgelesen denselben Wert ergibt; keine Tausender-, keine Dezimalkomma-Formatierung).
2. **Folgeoperationen nutzen `copy`:** Kopieren, „Als Eingabe verwenden“, App-Zwischenablage (STATE-039), Teilen-Text. `display` ist nur für Bildschirm, Verlaufszeile und Tab-Vorschau.
   Sprachabhängige Zahlenformatierung (Dezimalkomma) ist App-Sache aus `display`; der Kern kennt keine Locale.
3. **Mehrere Ergebnisse:** `SectionsOutput` mit je Abschnitt eigenem `copy`/`display`; „Alles kopieren“ = Abschnitts-`copy` getrennt durch eine Leerzeile, ohne Beschriftung (ANNAHME A-32).
4. **Komplexe Ausgabe** (Türme von Hanoi: Visualisierung + Zugliste): neue Variante `CustomOutput(kind, data, copy, display)`. `data` ist **JSON-serialisierbar** (Server, Tab, Verlauf);
   die Darstellung zeichnet eine registrierte Ausgabe-View (`ToolViewBuilder.buildOutput`, ADR-0047). Der Vertrag Anzeige/Kopie/Teilen bleibt gleich.
5. **Was bei einer Grafik kopiert wird:** ein **Text** (Hanoi: die Zugliste, Tabellen: TSV mit Kopfzeile, Koordinate: Standardformat). Rein bildhafte Ausgaben (`Bytes`, `PainterScene` ohne Text)
   haben `copy == null`: der Kopieren-Knopf entfällt, es bleiben Speichern/Teilen über Bytes (ANNAHME A-33).
6. **Server-JSON:** `value` ist **immer der exakte `copy`-Wert**; `display` wird **nur geliefert, wenn er abweicht**. Tabellen liefern exakte Zellen, kein `display`.
   `CustomOutput`: `{"type":"custom","kind":"…","value":"<copy>","data":{…},"display":"…"?}`. Bestehende Form `{"type":"text","value":"…"}` bleibt gültig.
7. **Verlauf:** der Eintrag speichert `values` und `summary` (= `display`, gekürzt nur für die Anzeige); der Kopierwert wird bei Bedarf neu berechnet, nicht gespeichert.
   **Tab-Vorschau** nutzt `display` (ADR-0049).

## Kontext

Prototyp vor dieser Entscheidung (`gcw_core/lib/src/job.dart`, heute `output.dart`): `TextOutput(value)`, `NumberOutput(num)`, `TableOutput`, `SectionsOutput`; die App formatiert mit `formatToolOutput` und kopiert den
angezeigten Text. Dadurch kann eine gerundete Anzeige in die Zwischenablage gelangen (Datenverlust). Die UI-Spec kennt Ergebnis-Bausteine mit Kopieren und Teilen, aber nicht die Trennung.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A. nur ein Wert (Status quo) | Q1 teils | einfach, aber Verlust möglich | keine | – | – |
| B. **`copy` + `display`** | Q1, U1, P2 | zwei Felder, Standard identisch | keine | gering (Standard `display == copy`) | klein |
| C. UI formatiert nur beim Zeichnen, Kern liefert Rohwert | P2 | Locale/Rundung verteilt über Tools | keine | mittel | – |

## Begründung

B macht den Kopierwert zur Einzelquelle und bleibt für 95 % der Tools unsichtbar (Standard identisch). C verteilt Rundungsregeln auf die App und lässt den Server ohne Anzeige.

## Konsequenzen und Risiken

- Prototyp (Schritt 4): `ToolOutput` bekommt `copy`/`display`; `GcwResult` kopiert `copy`; `CustomOutput` und Server-Mapper ergänzen.
- Test (Property): `copy` einer `NumberOutput` liest sich als derselbe Wert zurück; Kopieren liefert `copy`, nicht `display`.
- Risiko: Tools liefern zwei leicht verschiedene Texte; Review-Prüfung nötig. `CustomOutput.data` darf nicht beliebig groß sein? Keine Grenze (ADR-0043); Schreibfehler typisiert.

## Umkehrbarkeit / Überprüfen, wenn

Hoch (additiv). Überprüfen, wenn ein Tool ein Ausgabe-Bild braucht, das zugleich Text sein soll.

## Annahmen (→ [`offene-fragen.md`](../offene-fragen.md))

A-32 Alles-kopieren-Format; A-33 Grafik ohne Text hat `copy == null`; A-39 Tabelle kopiert als TSV mit Kopfzeile, Koordinate im Standardformat.
