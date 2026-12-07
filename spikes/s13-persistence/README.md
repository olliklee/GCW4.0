# Spike S-13: Persistenz (Speicher, Kapazität, Kosten)

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag · Datum: 2026-12-07 · Betrifft: U2, U4, Q1 · Bezug: ADR-0004, ADR-0043, STATE-041/042, Spike S-7

Frage: Wie speichert der Prototyp heute, was trägt das auf den Plattformen, und reichen
`KeyValueStore` plus „Aufräumen nach Tagen/Anzahl“ ohne feste Obergrenzen?

## Teil A: Erklärung (für das Handbuch)

### Was der Prototyp heute benutzt

- Paket `shared_preferences` (`^2.5.6`, nur in `packages/gcw_app`, `pubspec.yaml` Zeile 13).
- Die **alte API** `SharedPreferences.getInstance()` (nicht `SharedPreferencesAsync`/`WithCache`).
  Sie lädt beim ersten Aufruf alle Werte in einen Cache im Speicher. Lesen kommt danach aus dem Cache,
  Schreiben geht in den Cache und an die Plattform.
- Nur eine Datei kennt das Paket: `packages/gcw_app/lib/src/prefs_key_value_store.dart`.
  Der Kern kennt nur den Port `KeyValueStore` (`packages/gcw_core/lib/src/key_value_store.dart`).
- Der Port ist **asynchron** (`Future`), hat `readString`, `writeString`, `readStringList`, `writeStringList`,
  `remove`, `keys`. Tests nutzen `InMemoryKeyValueStore`.

### Schlüssel und Datensatz

- Schema `v1/<bereich>/<name>`. Optional ein Präfix je Build-Kanal (z. B. `gold/`, BUILD-020).
- Strukturierte Daten stehen als String mit Umschlag `{"v":1,"data":{...}}` (`jsonEncode`).
- Einfache Werte (Einstellungen) stehen als nackter String, Favoriten als `List<String>`.

| Daten | Schlüssel | Form |
|---|---|---|
| Einstellungen | `v1/settings/locale`, `theme`, `font.level`, `coord.default`, `history.keep_days` u. a. | String |
| Favoriten | `v1/favorites` | Liste von Tool-IDs |
| Verlauf | `v1/history/index` + `v1/history/<id>` | Index (IDs, neueste zuerst) + 1 Satz je Eintrag |
| Tabs | `v1/tabs/index`, `v1/tabs/<id>`, `v1/tabs/active`, `v1/tabs/preview` | Index + 1 Satz je Tab |
| App-Zwischenablage | `v1/tool_data/clipboard` | **ein** Satz mit allen Einträgen |
| Nutzungszähler | `v1/usage/<toolId>` | 1 Satz je Tool |

Nicht verifiziert: ob „letzte Zustände“ je Tool außer den Tab-Sätzen einen eigenen Schlüssel haben.
Nicht gespeichert werden: Eingaben ohne Tab, Ergebnisse (werden berechnet), Geheimnisse
(`SecretStore` ist entfernt), Cache der Sprachdateien.

### Wo liegt es je Plattform

Quelle: [pub.dev/packages/shared_preferences](https://pub.dev/packages/shared_preferences) und
[shared_preferences_android](https://pub.dev/packages/shared_preferences_android) (beide geöffnet).

| Plattform | alte API (genutzt) | neue APIs |
|---|---|---|
| Android | Android `SharedPreferences` (XML) | DataStore Preferences oder `SharedPreferences` |
| iOS / macOS | `NSUserDefaults` | `NSUserDefaults` |
| Web | `localStorage` (Präfix `flutter.`) | `localStorage` |
| Windows | roaming AppData | roaming AppData |
| Linux | `XDG_DATA_HOME` | `XDG_DATA_HOME` |

Das Paket warnt: Schreiben kann asynchron auf die Platte gehen, es gibt keine Garantie nach der Rückgabe.
„Nicht für kritische Daten.“ Das Dateiformat auf Android/iOS ist nicht verifiziert (Details der Plattformpakete nicht gelesen).

### Wann wird geschrieben

- Einstellung ändern, Favorit umschalten, Tab ändern/öffnen/schließen: sofort, ein Schreibaufruf.
- Tool ausführen: Verlaufseintrag (`HistoryStore.add`), Nutzungszähler.
- Aufräumen (`retentionDrops`) läuft nach Einstellung (Tage/Anzahl), nicht bei jedem Schreiben.
- Tab-Schreiben geschieht ohne `await` (feuer und vergessen). Ein Fehler läuft bis `PlatformDispatcher.onError`.

### Lesen, Migration, kaputte Sätze

- Beim Start: Einstellungen, `v1/tabs/index` und die Tab-Sätze, `v1/history/index` samt Sätzen (bei Bedarf).
- Kaputter JSON-Satz (`FormatException`) oder unbekannte Version: Satz wird **übersprungen**, nicht gelöscht.
- Neue Datenform = neue Version im Umschlag (`v`) oder neues Präfix `v2/`. Alte Sätze bleiben lesbar.

### Schreibfehler

`PrefsKeyValueStore._checked` macht aus „Plugin meldet `false`“ einen `AppException('error_storage_write')`.
Auf dem Web wirft `localStorage.setItem` bei voller Quota **selbst** (siehe Teil B). Ob der Fehler dort
als `AppException` oder als roher Browserfehler ankommt, hängt vom Plugin ab: **nicht verifiziert** (Plugin-Quelle nicht gelesen).

```mermaid
flowchart TD
  W[Widget oder Store] --> P[KeyValueStore Port]
  P --> A[PrefsKeyValueStore]
  A --> C[Cache im Speicher]
  C --> N{Plattform}
  N --> AND[Android SharedPreferences]
  N --> IOS[iOS NSUserDefaults]
  N --> WEB[Web localStorage]
  N --> DSK[Desktop Datei]
  WEB --> Q[Quota ca. 5 MiB]
```

## Teil B: Messwerte

Messweise: gleiche Muster wie `HistoryStore` (1 Satz je Eintrag, ca. 1 KiB, Index, `add` mit `load()`).
Code: `lib/common.dart`, `bin/vm_bench.dart`, `webbench/test/bench_test.dart`.

### VM (Windows, gemessen)

| N | Fake im Speicher: add mit reload | Datei je Satz: add + reload | add ohne reload |
|---|---|---|---|
| 1.000 | 4,4 ms | 309 ms | 6–14 ms |
| 10.000 | 19,9 ms | 3,5 s (direkt) / 1,8 s (atomar) | 14–22 ms |
| 50.000 | 135 ms | 8,8 s (direkt) | 25 ms |

Roh: `vm_results.md`. Ein Schreiben von 10.000 Dateien dauert 19–34 s. Datei je Satz taugt **nicht**
für große Listen auf dem Desktop, wenn jeder `add` neu lädt.

### Web (Edge 156 headless, gemessen mit `dart test -p chrome`)

**Wichtig:** `localStorage` wurde mit einem Nachbau des Paketmusters gemessen (Präfix `flutter.`,
Cache im Speicher, `jsonEncode` je Wert), **nicht** mit dem echten Plugin. Grund: `flutter test --platform chrome`
blieb zweimal beim Laden hängen (Abbruch nach 3 Minuten, „Iframe JS Execution Stalled“). Die Zahlen
sind für die Größenordnung gültig, nicht für jedes Detail des Plugins.

| Messung | Ergebnis |
|---|---|
| `localStorage`-Grenze | 5.081 Sätze à 1 KiB, **5.242.482 Zeichen** (≈ 5 MiB als Zeichen, 10 MB UTF-16) |
| Fehler beim Überschreiten | `QuotaExceededError` (JS-`DOMException`, Dart-Typ `JSObject`), Text „Setting the value of '…' exceeded the quota“ |
| Prototyp-Muster bis Fehler | erster Fehler bei Satz 4.852, danach liefert Cache **und** `localStorage` den Wert nicht (kein halber Zustand) |
| `localStorage`, add mit reload | 1,4 ms (N=100), 2,1 ms (N=1.000), 5,6 ms (N=3.000) |
| `localStorage`, Startkosten alles lesen | 5,8 ms für 5,1 Mio. Zeichen |
| `estimate()` bei `localStorage` | `usage=0` (zählt `localStorage` nicht mit), Quota ≈ 10,7 GB |

IndexedDB über `package:web` (ein Objektspeicher, Schlüssel = String, Wert = JSON-String):

| N | N schreiben (1 Transaktion) | 1 Satz (eigene Tx) | add + reload, Einzelzugriffe | add + reload, `getAll` | add ohne reload | `estimate().usage` |
|---|---|---|---|---|---|---|
| 1.000 | 50 ms | 0,3 ms | 184 ms | 12 ms | 1,2 ms | 1,8 MB |
| 10.000 | 567 ms | 0,5 ms | 1,4 s | 93 ms | 3,7 ms | 4,0 MB |
| 50.000 | 3,4 s | 0,8 ms | 7,0 s | 641 ms | 42 ms | 8,7 MB |

- Machbar: ja, `package:web` genügt (ca. 70 Zeilen Adapter in `webbench/test/bench_test.dart`, `IdbKv`). Kein Drittpaket.
- Quota: laut `navigator.storage.estimate()` ≈ 10,7 GB in diesem Browser. Das ist die Obergrenze des Browsers,
  sie schwankt je Browser und Plattenplatz (nur dieser Browser gemessen). Faktor ≈ 2.000 über `localStorage`.
- Alles ist **asynchron**. Der Port ist es schon, ein `IdbKv` passt ohne Schnittstellenänderung (gemessen: Adapter implementiert `KeyValueStore`).
- `reload` über Einzelzugriffe ist auch hier teuer (N Transaktionen). Mit `getAll` ist es ein Aufruf.

## Empfehlung

Jeweils mit Kennzeichnung: **(gemessen)** oder **(Schluss)**.

| Plattform | Empfehlung |
|---|---|
| Desktop/Android/iOS | `shared_preferences` bleibt für **kleine** Werte (Einstellungen, Favoriten, Tab-Index, Zähler). Für große Listen ist es unpassend (Schluss: Android-XML und `NSUserDefaults` laden alles beim Start, auf diesen Plattformen **nicht gemessen**). |
| Web | `localStorage` reicht für Einstellungen. Bei ca. 5 MiB endet es hart **(gemessen)**: rund 5.000 Sätze à 1 KiB, andere Daten mitgezählt. Für Verlauf/Tabs ist IndexedDB nötig, sonst droht `error_storage_write` bei normaler Nutzung. |

1. **Zwei Speicher-Ports statt eines (Schluss, aus Messwerten):** `KeyValueStore` bleibt (kleine Werte, Einstellungen).
   Neu ein `RecordStore` für **Sammlungen** (Verlauf, Tabs, Zwischenablage): `put(collection, id, json)`, `remove`, `list(collection)` (alle, ein Aufruf), `clear`.
   Implementierungen: Web = IndexedDB (`package:web`), Android/iOS/Desktop = eine Datei je Sammlung oder SQLite
   (nicht gemessen), Tests = im Speicher. Der Port ist `Future`-basiert, wie heute.
2. **Aufwand (Schätzung):** Port + 3 Adapter + Tests ca. 300–500 Zeilen. Umbau von `HistoryStore`, `TabsController`, `ClipboardStore` auf `RecordStore` ist lokal (3 Dateien).
3. **Checkliste 5.6:** `web` (dart.dev, Dart-Team), `shared_preferences`/`path_provider` (flutter.dev) bleiben Bordmittel.
   Kein Drittpaket für IndexedDB oder SQL nötig. Wrapper-Pflicht erfüllt, weil nur die Adapter die Pakete kennen.
   Ein SQLite-Paket (falls für mobile Sammlungen gewünscht) wäre **neu zu prüfen**, nicht bewertet.
4. **Reicht „Aufräumen nach X Tagen / Y Einträgen“?** Auf Web mit `localStorage`: **nein** ohne Obergrenze,
   Auf Web mit IndexedDB und auf mobil: ja, praktisch **(Schluss)**: 50.000 Sätze à 1 KiB belegen 8,7 MB, weit unter der Quota.
   Bei Quotafehler bleibt `error_storage_write` plus ein gezieltes „Verlauf aufräumen“ im Fehlerdialog sinnvoll.
5. **Kosten von `HistoryStore.add` (gemessen):** Das Neuladen aller Sätze nach jedem `add` kostet auf Datei-Speicher
   1,8–3,5 s bei 10.000 Einträgen, auf IndexedDB 1,4 s (Einzelzugriffe) bzw. 93 ms (`getAll`). Ohne Reload 6–25 ms (Datei),
   3,7 ms (IDB). Lösung: `add` liefert nicht `load()`. Der Store hält Liste/Index **im Speicher**, setzt den neuen Eintrag vorn ein
   und schreibt nur den Satz plus Index. Geladen wird einmal beim Start (und `getAll` auf IDB). Der Index (Liste der IDs) wird je `add`
   komplett neu geschrieben: bei 10.000 IDs ca. 100 KB, das ist weiterhin klein, bei Bedarf ein Index je Tag.

## Ergebnis in höchstens 5 Zeilen

- Web: `localStorage` endet bei ca. 5 MiB (≈ 5.000 Verlaufssätze), Fehler `QuotaExceededError`; IndexedDB trägt 50.000 Sätze (8,7 MB, Quota ≈ 10 GB).
- Datei je Satz (Desktop) ist bei 10.000 Sätzen mit Reload unbrauchbar (1,8–3,5 s je `add`).
- `HistoryStore.add` darf nicht alles neu laden: Liste im Speicher halten (ca. 100x schneller).
- Empfohlen: `KeyValueStore` für Kleines + neuer `RecordStore` (IDB im Web). Aufräumen nach Tagen/Anzahl genügt dann.
- Plattformen mobil: **nicht gemessen** (siehe unten).

## Unverifiziert

- Verhalten des echten `shared_preferences_web` bei `QuotaExceededError` (Nachbau gemessen; `flutter test --platform chrome` hing zweimal, siehe oben).
  Zum Nachprüfen: in einer Web-App `SharedPreferences.getInstance()` und `setString` in einer Schleife (`lib/main.dart` tut das, nach `flutter build web` und eigenem Start).
- Android/iOS: Speichergrenzen und Zeiten von `SharedPreferences`/`NSUserDefaults` bei vielen Sätzen. Kein Gerät, nichts gemessen.
- Desktop-Messung nur Windows (Datei je Satz, Dart-VM). Nicht mit dem echten Plugin.
- Browser: nur Edge (Chromium) headless. Firefox/Safari haben andere Quoten (Annahme, nicht gemessen).
- „Letzte Zustände“ je Tool: Schlüsselschema nicht gelesen.
- Auf iOS/Android: Zusicherung des Pakets „keine Garantie nach Rückgabe“ bleibt, wurde nicht geprüft.

## Dateien

`lib/common.dart` (Port, Fake, `HistoryLike`), `lib/main.dart` (Web-App-Variante, Plugin), `bin/vm_bench.dart`,
`webbench/` (Web-Messung, `dart test -p chrome`), `test/web_bench_test.dart` (gescheiterter Versuch mit `flutter test`),
`vm_results.md`, `web_raw2.txt` (Rohausgabe Web).

Web-Messung wiederholen (Vordergrund, beendet sich selbst):

```
$env:PATH="$env:USERPROFILE\dev\flutter\bin;$env:PATH"; $env:CI='true'
$env:CHROME_EXECUTABLE='C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
cd webbench; dart pub get; dart test -p chrome
```

## Teil C: Android (Teilmessung, abgebrochen, 2026-12-02)

Hinweis: KI-unterstützter Entwurf, nicht reviewt. **Der Android-Test wurde auf Wunsch der Maintainer zurückgestellt** (Aufwand/Budget); es gibt nur diese
Teilmessung. Gerät: Android-16-Emulator (API 36, x86_64, headless, Hyper-V/WHPX) auf Windows; absolute Zeiten sind nur Richtwerte.
Rohdaten: [`android_bench/run_a.txt`](android_bench/run_a.txt), Quelle: [`android_bench/lib/main.dart`](android_bench/lib/main.dart).

| Messung (Legacy-API `SharedPreferences.getInstance()`) | Ergebnis |
|---|---|
| `getInstance()` auf leerem Speicher | 224,5 ms |
| 1.000 Sätze à 1 KiB schreiben (je `await setString`) | 9.309 ms gesamt, 9,3 ms je Schreibvorgang |
| `add` mit Neu-Lesen aller Sätze (N = 1.000) | 31,8 ms (Mittel aus 3) |
| `add` ohne Neu-Lesen (N = 1.000) | 10,7 ms (Mittel aus 20) |

Befund aus dem Log: Die Legacy-API schreibt auf Android in **eine** XML-Datei
(`/data/user/0/<app-id>/shared_prefs/FlutterSharedPreferences.xml`) und macht bei jedem Schreiben ein `fsync`. Jeder Schreibvorgang schreibt also die ganze Datei
neu; die Kosten wachsen mit der Datenmenge. Die Messung brach ab (`Lost connection to device`), deshalb fehlen: 10.000 Sätze, Kaltstart mit vielen Sätzen,
`SharedPreferencesWithCache`/`SharedPreferencesAsync`, Schlüssel-Präfix `flutter.` und Migration, große Einzelwerte. **Nicht verifiziert.**
Wiederholung später: eigener Schritt 2b (Android-SDK liegt in `C:\Users\MarkLorenz\dev\android-sdk`, AVD `gcw_test` in `C:\Users\MarkLorenz\dev\android-avd`).