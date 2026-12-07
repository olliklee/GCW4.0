# ADR-0050: Persistenz – einheitlich `shared_preferences`

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag   Klasse: B   Datum: 2026-12-07   [R6-S3]
Betrifft: U2, U4, Q1, P4, P5
Verfeinert: ADR-0004 (Persistenz), ADR-0043 (Schreibfehler, Aufräumen). Belege: [`spikes/s13-persistence/README.md`](../spikes/s13-persistence/README.md), Review R6 Punkt 22 und 4 aus 0.6.

## Entscheidung

1. **Ein Mechanismus, kein plattformspezifischer Pfad** (Maintainer-Wunsch): `shared_preferences` (flutter.dev) hinter dem Port `KeyValueStore` auf **allen** Plattformen. Der Kern kennt nur den Port; ein Adapter in `gcw_app` kennt das Paket (DEP, Wrapper-Pflicht).
2. **API-Wechsel:** von der Legacy-API `SharedPreferences.getInstance()` (heute) auf `SharedPreferencesWithCache` (ohne `allowList`: die Schlüssel `v1/tabs/<id>` sind dynamisch). Die Migration erledigt das Paket:
   `migrateLegacySharedPreferencesToSharedPreferencesAsyncIfNecessary(...)` aus `package:shared_preferences/util/legacy_to_async_migration_util.dart`, bei jedem Start ohne Datenverlust aufrufbar, solange `migrationCompletedKey` unverändert bleibt
   (Quelle: [pub.dev/packages/shared_preferences](https://pub.dev/packages/shared_preferences), Abschnitt „Migration and Prefixes“, geöffnet).
3. **Kein `RecordStore`/IndexedDB jetzt.** Er wird nur eingeführt, wenn in der Praxis ein `QuotaExceededError` auftritt (Auslöser, siehe unten). Aufräumen nach `keepDays`/`keepEntries` (STATE-041/042) und der typisierte Schreibfehler (STATE-040) bleiben die Schutzschicht.
4. **`HistoryStore.add` lädt nie alle Sätze neu.** Der Store hält den Index (Liste der IDs) im Speicher, setzt den neuen Eintrag vorn ein und schreibt nur Satz + Index (S-13: ≈ 100× schneller als Neu-Laden).
5. Schlüsselschema, Umschlag `{"v":N,"data":…}`, ein Satz je Eintrag, kein Sammel-JSON bleiben (ADR-0004, STATE-006–008).

## Migration der echten App (ein Absatz)

Die 4.0-App behält die Application-ID, deshalb liegen in Android-XML, iOS-`NSUserDefaults` und Web-`localStorage` die **alten 3.x-Schlüssel** (mit dem Legacy-Präfix `flutter.`). Beim ersten Start (a) läuft die Paket-Migration auf die neue API (einmalig, idempotent),
(b) liest die Schema-Migration (STATE-017, `migration_test.dart`) die 42 alten Schlüssel und schreibt `v1/…`-Sätze; alte Schlüssel werden nicht gelöscht, bis (b) fehlerfrei lief. **Nicht verifiziert:** wie das Präfix bei der Paket-Migration auf den Plattformen abgebildet wird (Schlüssel mit/ohne `flutter.`)
und ob die Migration im Web etwas anderes tut als ein Umbenennen; vor Umsetzung mit einem echten 3.x-Datenbestand prüfen (Schritt 4/7, Q-32).

## Was liegt wo (Quelle: pub.dev, geöffnet; Details der Plattformpakete nicht gelesen)

| Plattform | alte API (heute) | neue API (Ziel) |
|---|---|---|
| Android | `SharedPreferences` (XML-Datei) | DataStore Preferences oder `SharedPreferences` (welche, **nicht verifiziert**) |
| iOS / macOS | `NSUserDefaults` | `NSUserDefaults` |
| Web | `localStorage` (Präfix `flutter.`) | `localStorage` |
| Windows / Linux | Datei (AppData / `XDG_DATA_HOME`) | Datei |

## Gemessene Zahlen (S-13; Web = Nachbau des Plugin-Musters, nicht das echte Plugin; Windows, Dart 3.14)

| Messung | Ergebnis |
|---|---|
| Web `localStorage`-Grenze | ≈ **5.081 Sätze à 1 KiB** (5.242.482 Zeichen), Fehler `QuotaExceededError` |
| Web, `add` mit Neu-Laden / Start alles lesen | 2,1 ms (N=1.000), 5,6 ms (N=3.000) / 5,8 ms für 5,1 Mio. Zeichen |
| Web, IndexedDB (nicht gewählt) | 50.000 Sätze = 8,7 MB, Quota ≈ 10,7 GB; `getAll` 641 ms |
| VM, Datei je Satz, `add` mit Neu-Laden | 309 ms (N=1.000), 1,8–3,5 s (N=10.000); ohne Neu-Laden 6–22 ms |
| Android (Emulator, Legacy-API, **Teilmessung**) | 9,3 ms je Schreibvorgang bei 1.000 Sätzen; `add` mit Neu-Lesen 31,8 ms, ohne 10,7 ms; `getInstance` 224,5 ms leer; eine XML-Datei mit `fsync` je Schreibvorgang |

**Nicht verifiziert (offen, Schritt 2b zurückgestellt):** Android mit 10.000 Sätzen, Kaltstart, `SharedPreferencesWithCache`/`Async` auf Android, iOS, Firefox/Safari, das echte Web-Plugin bei `QuotaExceededError` (kommt als `AppException` oder roher Browserfehler?).

## Auslöser für einen `RecordStore`

Ein in der Praxis gesehener `QuotaExceededError` (Fehlerdialog `error_storage_write`, STATE-040), oder Android-Schreibzeiten, die die Bedienung spürbar bremsen (Messung auf Gerät). Dann neuer ADR (Web: IndexedDB über `package:web`, ca. 70 Zeilen Adapter, S-13).

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| A. `shared_preferences` einheitlich (Legacy-API behalten) | U2, U4 | ein Pfad | `shared_preferences` | keine | wie heute; API soll laut Paket veralten |
| B. **`shared_preferences` einheitlich, `WithCache`** | U2, U4, Q1 | ein Pfad, Paket-Migration | `shared_preferences` | einmalig, Paket-Funktion | Web ≈ 5 MiB Grenze |
| C. `KeyValueStore` + `RecordStore` (IndexedDB/Datei, S-13) | U2, U4, Q1 | zwei Pfade, 300–500 Zeilen | `web` (dart.dev) | Umbau 3 Dateien | Web 10 GB |

## Begründung

Die Maintainer wollen **einen** Pfad; die Abwägung gegen B ist das Web-Limit (≈ 5.000 Sätze à 1 KiB), das durch Aufräumen, typisierten Fehler und Index im Speicher abgefedert wird und einen klaren Auslöser hat. C bleibt als geprüfter Rückweg bestehen (S-13), weil der Port `KeyValueStore` async ist.

## Konsequenzen und Risiken

- Prototyp (Schritt 4): `prefs_key_value_store.dart` auf `SharedPreferencesWithCache` umstellen, Migration beim Start; `HistoryStore.add` ohne `load()`.
- Risiko: Sehr aktive Web-Nutzer mit großem Verlauf stoßen an 5 MiB: Fehlerdialog bietet „Verlauf aufräumen“ an (STATE-040).
- Das Paket warnt: Schreiben kann asynchron enden, keine Garantie nach Rückgabe („nicht für kritische Daten“, S-13). Für Nutzereingaben akzeptiert.

## Umkehrbarkeit / Überprüfen, wenn

Hoch (Port bleibt). Überprüfen bei `QuotaExceededError` in Praxis oder nach der Android-Messung.

## Annahmen (→ [`offene-fragen.md`](../offene-fragen.md))

Q-32 Präfix-Abbildung der Paket-Migration an echten 3.x-Daten prüfen; A-40 `WithCache` ohne `allowList`.

## Erklärung „Wie wird gespeichert“ (für das Handbuch, ≤ 40 Zeilen)

**Was benutzt die App?** Das Flutter-Paket `shared_preferences`. Nur eine Datei der App (`prefs_key_value_store.dart`) kennt es. Der Rest spricht mit dem Port `KeyValueStore` (lesen, schreiben, entfernen, Schlüssel auflisten, alles asynchron). Tests nutzen eine Fassung im Speicher.

**Wie sind die Daten geordnet?** Jeder Satz hat einen Schlüssel der Form `v1/<bereich>/<name>`; der Wert ist ein Text mit Umschlag `{"v":1,"data":{…}}`. Ein Eintrag, ein Satz: Es gibt kein Sammel-JSON.

| Bereich | Schlüssel (Beispiel) | Inhalt |
|---|---|---|
| Einstellungen | `v1/settings/locale`, `…/theme`, `…/history.keep_days` | je ein einfacher Wert |
| Favoriten | `v1/favorites` | Liste von Tool-IDs |
| Verlauf | `v1/history/index`, `v1/history/<id>` | Index (neueste zuerst) + ein Satz je Eintrag |
| Tabs | `v1/tabs/index`, `v1/tabs/<id>`, `v1/tabs/active` | Index + ein Satz je Tab (mit Stapel, ADR-0048) |
| Zwischenablage | `v1/tool_data/clipboard` | ein Satz mit allen Einträgen |
| Nutzungszähler | `v1/usage/<toolId>` | ein Satz je Tool |

**Wo liegt es?** Android: Android-Einstellungen (XML) bzw. DataStore; iOS/macOS: `NSUserDefaults`; Web: `localStorage` des Browsers; Windows/Linux: Datei im Benutzerverzeichnis.

**Wann wird geschrieben?** Sofort bei Einstellung, Favorit, Tab-Änderung; Verlaufseintrag beim Verlassen eines Tools; Aufräumen beim Start und nach Änderung der Einstellung, nicht bei jedem Schreiben.

**Was nie gespeichert wird:** Ergebnisse (werden neu berechnet), Dateien/Bilder (nur Name, Typ, Größe), Geheimnisse (es gibt keine).

**Was kann schiefgehen?** Das Web hat etwa 5 MiB (≈ 5.000 Sätze à 1 KiB). Ist der Platz voll, wirft der Browser `QuotaExceededError`; die App meldet den typisierten Fehler `error_storage_write`, verschluckt ihn nie und bietet Aufräumen an. Ein kaputter Satz wird übersprungen, nicht gelöscht; eine neuere Version (`v`) bleibt unberührt.
