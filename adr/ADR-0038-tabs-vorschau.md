# ADR-0038: Tabs – Vorschau beim Öffnen, Tab nur auf Wunsch

Status: Vorschlag (verfeinert durch ADR-0049) · Klasse: C · Datum: 2026-12-01
Betrifft: U3, STATE-012/013/014, NAV-008

## Entscheidung

Ein Tool öffnet sich als **Vorschau ohne Tab** (STATE-013). Ein Tab entsteht ausschließlich durch
„In neuem Tab öffnen“ bzw. „Kopie“ (STATE-014). Tabs und Vorschau sind getrennte Zustände; die
Vorschau wird beim Öffnen eines anderen Tools ersetzt, nicht gestapelt.

## Kontext

Der Prototyp legte bei jedem Tool-Tipp einen Tab an. Das widersprach der UI-Spezifikation (D16) und
skalierte nicht: Die Leiste wuchs mit jedem geöffneten Tool. Gleichzeitig braucht der Nutzer einen
Ort für „erst mal nachsehen“, ohne die Tab-Liste zu fluten.

## Optionen

| Option | Deckt U3 | Wartbarkeit | Risiko |
|---|---|---|---|
| A: jedes Öffnen = Tab (Status quo) | ja | einfach, aber Leiste wächst | widerspricht D16 |
| **B: Vorschau + explizite Tabs** | ja | ein Zustand mehr, klare Semantik | gering |
| C: nur ein Tool gleichzeitig, keine Tabs | nein | einfach | verfehlt U3 |

## Begründung

B erfüllt D16 und U3 ohne Sonderweg: Die Vorschau ist derselbe `ToolPage`-Aufbau mit anderem
Lebenszyklus. „Kopie“ ist der einzige Übergang von Vorschau zu Tab und damit testbar.

## Konsequenzen

- `TabHost` führt `_preview` (kein Tab) und `_open` (Tabs).
- Start/Zurück schließt die Vorschau; Schließen eines Tabs bleibt unverändert.
- Tests: Öffnen erzeugt keinen Tab; Kopie erzeugt genau einen.
- **Persistenz (umgesetzt):** Tabs liegen als Records `v1/tabs/<id>`, die Reihenfolge in
  `v1/tabs/index`, der aktive Tab in `v1/tabs/active`. Ungültige Einträge werden übersprungen.

## Umkehrbarkeit / Überprüfen, wenn

Wenn die Vorschau in der Praxis als „verlorener Zustand“ empfunden wird (Nutzer erwartet Tab), wird
die Entscheidung über einen neuen ADR ersetzt – nicht durch stilles Ändern des Hosts.

## Annahmen

- Die UI-Spezifikation bleibt führend (D16); der Prototyp wird angepasst, nicht die Spec.
- Tab-Persistenz ist unabhängig von der Vorschau und inzwischen umgesetzt (Records, Index, aktiver Tab).
