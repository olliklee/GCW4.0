# ADR-0004: Identität, Zustand und Persistenz

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag (Persistenz verfeinert durch ADR-0050, Tab-Record durch ADR-0048)   Klasse: C   Datum: 2026-12-01
Betrifft: U2, U3, U4, P3

## Entscheidung

**Identität:** Jedes Tool hat eine stabile `toolId` (`snake_case`), jedes Eingabeelement eine stabile
`fieldId`. Alte `longId` (`className + '_' + id`) und alte Deeplink-IDs werden als `aliases` geführt.
IDs sind Vertrag; Umbenennung nur mit Alias und Migration.

**Zustand:** Eingaben liegen ausschließlich in einem typisierten `ToolModel` aus `ToolField<T>`.
Das Modell liefert `snapshot()` (teilbar), `preview`, `resultPreview`
und `isPristine`. Kein Tool hält Eingaben in `State`-Feldern.

**Persistenz:** `KeyValueStore` (Schnittstelle im Kern) mit `SharedPreferencesWithCache`-Adapter.
Records sind JSON mit Schema-Version, **ein Schlüssel je Record**, kein Sammel-JSON. SQLite bleibt
vertagt (D8).

## Kontext

Der Bestand hat keine Feld-IDs, keinen zentralen Eingabespeicher und keine Tab-Persistenz: 42
Pref-Schlüssel, 303 `Prefs.`-Aufrufe, Eingaben in `State`, Tabs nur im RAM, Sicherung als Dump aller
Prefs. U2 verlangt zentrale Speicher- und Wiederherstellbarkeit ohne „gigantisches JSON"; U4 bessere
Bordmittel; U3 Tabs über Neustart; P3 Links mit vorausgefüllten Feldern.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. Strings/JSON in Prefs (Status quo) | U2/U3 nein | einfach, aber strukturlos | `prefs` | keine | klein, aber ungeprüft |
| 2. **Typisierte Records hinter `KeyValueStore`** | U2, U3, U4, P3 | ein Format, versioniert | `shared_preferences` | 42 Schlüssel + Altlisten | gut, klein |
| 3. SQLite (D8 vorziehen) | wie 2 | mächtiger, mehr Code | `sqflite`/Drift, Web-Sonderweg | höher | Web-kompliziert |

## Begründung

Option 2 erfüllt alle Muss-Anforderungen mit einem Bordmittel und bleibt im Web tragfähig. Ein
Record je Tool/Verlauf/Tab verhindert das gefürchtete Sammel-JSON und hält die Schreiblast klein. Die
Schema-Version je Record macht Migrationen lokal und rückrollbar. SQLite (Option 3) bringt für die
heutigen Datenmengen keinen Vorteil und kostet Web-Kompatibilität und eine zusätzliche Abhängigkeit;
die Entscheidung bleibt offen, falls Messungen anderes zeigen.

## Datenmodell (Auszug)

```
toolId:    numbersequence_fibonacci_nth
fieldId:   index            (reserviert: _tab, _resume)
Record:    { "v": 1, "data": { ... } }
```

| Schlüssel | Inhalt | Grenze |
|---|---|---|
| `v1/settings` | Sprache, Theme, Schriftgröße, Startseite | klein |
| `v1/tool_state/<toolId>` | letzter Stand („Fortsetzen") | ein Snapshot |
| `v1/history/<toolId>/<entryId>` | Verlaufseintrag | keine Obergrenze (ADR-0043) |
| `v1/tabs/session` | Tab-Liste + Snapshots | keine Größenobergrenze (ADR-0043); Tab-Anzahl siehe Q-25 |
| `v1/favorites`, `v1/recents` | IDs, Zeitstempel | klein |
| `v1/tool_data/<toolId>` | tool-eigene Sammlungen (Multitool, Formeln, Karten) | keine Obergrenze (ADR-0043) |
| `v1/meta` | Schema, Startzähler, letzte Version | klein |

Der Verlaufseintrag entsteht beim Verlassen/Schließen (Q-05), nicht bei jeder Eingabe. Alle Eingaben
sind öffentlich und werden unverändert gespeichert (ADR-0043).

Spätere Idee: Nutzer-API-Schlüssel (nicht Teil des Umfangs). Dann wäre ein `SecretStore` hinter einer
Schnittstelle sinnvoll; bis dahin nicht gebaut.

## Konsequenzen und Risiken

- **303 Aufrufstellen** müssen weichen; `Prefs` und `provider` verschwinden (D2/ARC-10).
- **Migration der Altdaten** (42 Schlüssel, Zwischenablage, Multitool-/Formel-/Kartenlisten) braucht
  eine Mapping-Tabelle; ein Fehlschlag führt in den Safe-Mode (keine Schreibzugriffe), nicht in einen
  Datenverlust.
- **Schreibfehler** (Browser-Quota, Platte voll) sind technische Fehler, kein eigenes Limit: sie werden
  als typisierter Fehler gemeldet, nie verschluckt (STATE-040, ADR-0043).
- **Tab-Anzahl** (UI-Spec ST-105/111): volle Liste ⇒ Hinweis, kein stilles Löschen; Status offen (Q-25).
- **Kein Tool darf `Prefs` sehen**; der Zugriff läuft über Repositories/Scope.

## Umkehrbarkeit / Überprüfen, wenn

Hoch: Der Adapter ist austauschbar (SQLite später), das Record-Format ist versioniert. Überprüfen,
wenn Schreibfehler im Web (Quota) häufig auftreten (Spike S-13 geplant) oder wenn Schreiblast auf langsamen Geräten sichtbar wird.

## Annahmen

A-08 (IDs stabil). Q-05 (Tab-Kopie/Verlauf). D8 (SQLite vertagt) aus der UI-Spezifikation.

## Nachtrag Runde 5.1 (S-7, Web-Speicher)

Gemessen in Chrome (`localStorage`, 2026-12-01): 20 Tabs à 12 KiB schreiben **1,4 ms**, 1.000
Verlaufsschlüssel (103 B) **10,7 ms**; Lesen 1,9 ms bzw. 1,1 ms; Payload 335 KiB; Quota bei **~4,7 MB**.

Damit ist Option 2 bestätigt. Die Quota ist eine technische Tatsache, **kein eigenes Limit**: Verlauf
und Tabs haben keine Obergrenze (ADR-0043, STATE-009/010 ENTFALLEN); ein Schreibfehler wird typisiert
gemeldet (STATE-040). Ein Sammel-JSON wäre bei jeder Änderung neu zu schreiben und bleibt unzulässig (STATE-007).

## Nachtrag 2026-12-02 (Review R5, Maintainer)
Es gibt keine vertraulichen Eingabefelder. `sensitive`, `sensitiveSnapshot()` und die Regeln dazu entfallen
(STATE-004/025, NAV-006 ENTFALLEN, DELTA-036). Das gilt auch für die Erwähnungen in ADR-0005, ADR-0007 und ADR-0042.
