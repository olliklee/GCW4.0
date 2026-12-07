# 03 · Identität, Zustand, Persistenz, Tabs

Status: Entwurf (Runde 4) · Datum: 2026-12-01 · Betrifft: U2, U3, U4, P3

## 1. Identität und Modell

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| STATE-001 | `tool_id` und `field_id` sind Vertrag; Umbenennung MUSS einen Alias und eine Migration haben. | U2, A-08 | `migration_test.dart` |
| STATE-002 | Eingabewerte einer Tool-Seite MÜSSEN in `ToolForm` (App) liegen; `State`-Felder der Seite dürfen sie nicht halten. | U2, ADR-0004, ADR-0042 | Review, `tool_form_test.dart` |
| STATE-003 | `ToolForm` MUSS `values()` (Rohwerte für den Kern), `snapshot()` (Stand für Tab und Verlauf) und `hasInput` liefern; im Zielbild zusätzlich `preview`, `resultPreview` und `isPristine` (ui:APP-143). | U2, ADR-0004, ADR-0042 | `tool_form_test.dart` |
| STATE-004 | ENTFALLEN (Maintainer 2026-12-02: GC Wizard hat keine vertraulichen Eingabefelder; `FieldSpec.sensitive` entfällt). Ein `SecretStore` ist nicht Teil des Umfangs (ADR-0043). | Q1 | – |
| STATE-005 | Ein Tool MUSS `ToolStateRepository` und `HistoryRepository` nur über den Host ansprechen. | U2 | `imports_test.dart` |

## 2. Records und Speicher

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| STATE-006 | Jeder Record MUSS `{"v": <int>, "data": …}` enthalten und einzeln unter einem Schlüssel liegen. | U4, ADR-0004 | `storage_test.dart` |
| STATE-007 | Ein Sammel-JSON aller Tool-Zustände ist unzulässig. | U2, ADR-0004 | `storage_test.dart` |
| STATE-008 | Schlüssel MÜSSEN dem Schema `v1/<bereich>/<id>` folgen (`settings`, `tool_state`, `history`, `tabs`, `favorites`, `recents`, `tool_data`, `usage`, `meta`); Familien nutzen `v1/<bereich>/<familie>/<member>`. | U4 | `storage_test.dart` |
| STATE-009 | ENTFALLEN (siehe ADR-0043): Es gibt keine eigene Größenobergrenze für Records. Ein Schreibfehler (z. B. Browser-Quota, Platte voll) MUSS als typisierter Fehler gemeldet werden (STATE-040), nie verschluckt. | U4, ADR-0043 | `storage_test.dart` |
| STATE-010 | ENTFALLEN (siehe ADR-0043): Der Verlauf hat keine feste Obergrenze (Anzahl oder Bytes); aufgeräumt wird nur nach Nutzereinstellung (ersetzt durch STATE-041). Die Messung S-7 (Browser-Quota ~4,7 MB) bleibt eine Tatsache, kein eigenes Limit (STATE-040). | U4, S-7, ADR-0043 | `history_test.dart` |
| STATE-011 | Unbekannte Schema-Versionen MÜSSEN in den Safe-Mode führen; der Speicher bleibt unverändert. | Q1, ADR-0004 | `migration_test.dart` |

## 3. Tabs und Verlauf

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| STATE-012 | Ein Tab MUSS einen Snapshot, `pristine`, `preview`, `resultPreview` und `touchedAt` führen. | U3, ST-101 | `tabs_test.dart` |
| STATE-013 | Tabs entstehen nur durch „In neuem Tab öffnen“ oder „Tab kopieren“; Tippen auf ein Tool öffnet keinen Tab. | U3, D16 | `tabs_test.dart` |
| STATE-014 | Zwei Tabs desselben Tools MÜSSEN unabhängig sein; Werte werden einmalig kopiert, nicht synchronisiert. | U3, Q-05 | `tabs_test.dart` |
| STATE-015 | Der Verlaufseintrag MUSS beim Verlassen oder Schließen entstehen, nicht bei jeder Eingabe. | U3, Q-05 | `tabs_test.dart` |
| STATE-016 | ENTFALLEN (siehe ADR-0043): Es gibt keine Obergrenze für die Zahl offener Tabs (Q-25 beantwortet: „ja, keine Begrenzung“, entschieden 2026-12-02); bleibt ENTFALLEN, Tabs werden nie aufgeräumt (STATE-041 gilt nur für Verlauf und Zwischenablage). Der Prototyp hat `maxTabs` entfernt. | U3, ST-105 | `tabs_controller_test.dart` |

## 4. Migration und Verbote

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| STATE-017 | Die Altlasten (42 Pref-Schlüssel, Zwischenablage, Multitool-/Formel-/Kartenlisten) MÜSSEN migriert oder bewusst verworfen werden; jeder Schlüssel hat eine Zuordnung. | U4, P5 | `migration_test.dart` |
| STATE-018 | `provider`, `prefs` und `universal_html` MÜSSEN im Zielcode fehlen. | U4, D2 | `imports_test.dart` |
| STATE-019 | Im Safe-Mode darf kein Schreibzugriff erfolgen. | Q1, ARC-019 | `bootstrap_test.dart` |
| STATE-020 | Sicherung/Laden MUSS das versionierte Record-Format nutzen; ein unverschlüsselter Dump ist zulässig (A14). | U4 | `backup_test.dart` |
| STATE-021 | „Alle Daten löschen“ MUSS Einstellungen, Tool-Zustände, Verlauf, Tabs, Favoriten, Nutzungszähler, geteilte Daten und Zwischenablage entfernen. | U4, ui:ST-233–236 | `privacy_test.dart` |
| STATE-022 | Beim Wechsel in `paused`, `hidden` oder `detached` MUSS der Host offene Änderungen schreiben (Flush); laufende Läufe laufen weiter (RUN-016). | U4, ui:ST-233–236 | `lifecycle_test.dart` |
| STATE-023 | Nutzungszähler (`v1/usage/<familie>/<member>` bzw. `<toolId>`: `count`, `lastUsed`) MÜSSEN geführt werden, damit „Häufig“ (`count`) und „Zuletzt“ (`lastUsed`) sortieren können; sie zählen nicht als Verlauf. | U4, ui:ST-D18 | `usage_test.dart` |
| STATE-024 | ENTFALLEN (siehe ADR-0043): Alles, was Nutzer eingeben, ist öffentlich; es gibt keine vertraulichen Werte. | Q1, U2 | – |
| STATE-025 | ENTFALLEN (Maintainer 2026-12-02: GC Wizard hat keine vertraulichen Eingabefelder). Der Verlauf speichert die Werte-Map unverändert. | Q1 | – |
| STATE-026 | ENTFALLEN (siehe ADR-0043): `SecretStore` und Keystore-Adapter (`flutter_secure_storage`) werden nicht gebaut. Spätere Idee: Nutzer-API-Schlüssel (nicht Teil des Umfangs). Dann wäre ein `SecretStore` hinter einer Schnittstelle sinnvoll; bis dahin nicht gebaut. | Q1, Q4, ADR-0043 | – |
| STATE-027 | Der Mapbox-Token ist ein **öffentlicher** Client-Token und MUSS per Build-Konfiguration (`--dart-define`) einkompiliert werden; er wird nicht exportiert und nicht in den Einstellungen gespeichert. Es DARF nur ein öffentlicher Token (`pk.`) einkompiliert werden, ein geheimer (`sk.`) NIE. | Q1, P4, ADR-0043 | Review, `config_test.dart` |
| STATE-028 | ENTFALLEN (siehe ADR-0043): Keine Keystore-Speicherung, daher keine Web-Sonderregel. | Q1, P4, ADR-0043 | – |
| STATE-029 | Geteilte Nutzerdaten (z. B. eigene Alphabete) MÜSSEN unter `v1/tool_data/shared/<art>` liegen, nicht in Tool-Einstellungen; sie sind toolübergreifend lesbar und migrierbar. | U4, ui:06 ST-127 | `shared_data_test.dart` |
| STATE-030 | Die Zwischenablage hat KEINE feste Obergrenze für Einträge oder Größe (ADR-0043). Aufgeräumt wird ausschließlich nach den Nutzereinstellungen `keepDays`/`keepEntries` (STATE-041, Q-24 beantwortet). | U4, ui:06 ST-133, ADR-0043 | `clipboard_test.dart` |
| STATE-031 | Bei Familien MÜSSEN Favoriten, „Zuletzt“, Nutzungszähler und Verlauf den Verbund `<familie>/<member>` als ID verwenden, damit die 185 alten Mitglieds-Einträge migrierbar bleiben. | U2/U4, EXT-031 | `family_state_test.dart` |
| STATE-032 | Tab-Zustand (Vorschau, offene Tabs, aktiver Tab, Persistenz) MUSS in einem eigenen Controller außerhalb des Widget-Baums liegen; der Host ist reine Darstellung. | U3, ADR-0038 | `tabs_controller_test.dart`, Review |
| STATE-033 | Ein Tab MUSS über seine stabile ID adressiert werden (Snapshot, Schließen, Auswahl); Rückrufe mit Listenindex sind unzulässig. Ein Snapshot für eine unbekannte oder geschlossene ID MUSS wirkungslos sein. | U3, ADR-0041 | `tabs_controller_test.dart`, `tabs_close_regression_test.dart` |
| STATE-034 | Favoriten MÜSSEN eine **Menge** von Tool-IDs unter `v1/favorites` sein, ohne eigene Reihenfolge (ui:ST-121, D17); angezeigt wird alphabetisch nach Titel. Stern, Favoritenseite und Rahmen lesen dieselbe Quelle (`FavoritesStore`). Unbekannte IDs werden übersprungen, nicht gelöscht. | U2, U4, ui:APP-1, ui:ST-121 | `app_test.dart` (Favorit) |
| STATE-035 | Das Standard-Koordinatenformat aus den Einstellungen MUSS gelten, wenn ein Tool ohne gespeichertes `format` geöffnet wird; ein gespeicherter Wert hat Vorrang. | U4, ui:D2.1 | `app_test.dart`, `tool_form_test.dart` |
| STATE-036 | Nach einem Neustart MÜSSEN die Tabs geladen sein, wenn `restore_tabs` an ist (Standard), sonst startet die Tab-Liste leer; angezeigt wird keiner. Die App beginnt auf dem Ziel aus „Beim Start“ (Startseite, zuletzt besuchtes Ziel oder festes Ziel; Standard Startseite). Eine Vorschau (Tool ohne Tab) überlebt den Neustart nicht. | U3, ui:ST-113, ui:APP-167, DELTA-037 | `app_test.dart` (Neustart); Einstellungen im Prototyp nicht umgesetzt |
| STATE-037 | „Tab kopieren“ MUSS die Kopie direkt hinter dem Original anlegen und die angezeigte Seite stehen lassen; aus der Vorschau entsteht ein neuer Tab am Ende, der angezeigt wird. Es gibt keine Obergrenze für Tabs (STATE-016). | U3, ui:APP-139, STATE-016 | `app_test.dart`, `tabs_controller_test.dart` |
| STATE-038 | Verlauf und Nutzungszähler MÜSSEN `v1/history/index` + `v1/history/<id>` bzw. `v1/usage/<toolId>` mit Umschlag `{v, data}` nutzen; kaputte Datensätze werden übersprungen, nie mit erfundenen Werten gefüllt. Bei App-Pause entsteht kein Verlaufseintrag, nur der Tab-Stand wird gesichert. | U4, STATE-006/008/010, ui:ST-68, ERR-004 | `history_test.dart` |
| STATE-039 | Die **App-Zwischenablage** MUSS ein Kern-Dienst (`ClipboardService`, reines Dart) sein: Einträge `{id, text, created}` neueste zuerst unter `v1/tool_data/clipboard` mit Umschlag `{v, data}`, ohne feste Obergrenze für Anzahl und Größe (STATE-030; Aufräumen nach Einstellung, STATE-041), doppelter Text rückt nach vorn statt sich zu wiederholen, der neueste Eintrag bleibt immer. Jeder Kopierknopf (`GcwResult`) MUSS in System- **und** App-Zwischenablage schreiben. Ein aus der Systemzwischenablage eingefügter Wert MUSS im selben Moment in die App-Zwischenablage aufgenommen werden (ADR-0043). | U4, ui:ST-131–137, D7 | `clipboard_test.dart`, `ui_kit_test.dart` |
| STATE-040 | Ein Schreibfehler des Speichers (Browser-Quota, Platte voll) MUSS als typisierter Fehler (`ErrorKind.io`) gemeldet werden, nie verschluckt; die App setzt dafür kein eigenes Limit. | Q1, U4, ADR-0043 | `storage_test.dart` |
| STATE-041 | Verlauf und App-Zwischenablage MÜSSEN je Bereich zwei Einstellungen für das Aufräumen haben: `keepDays` (Tage) und `keepEntries` (Anzahl); `0` = aus (nie). Ein Eintrag wird entfernt, wenn er älter als `keepDays` Tage ist (`keepDays > 0`) **oder** nicht unter den neuesten `keepEntries` liegt (`keepEntries > 0`). Es gibt keine feste Obergrenze und keine Größenbegrenzung für JSON, Tabellen oder Zwischenablage-Einträge; Tabs werden nie aufgeräumt. **ANNAHME** Standardwerte: Verlauf 30 Tage / 0 Einträge, Zwischenablage 7 Tage / 0 Einträge. | U2, U4, ADR-0043, Q-24 | `retention_test.dart`, `history_cleanup_test.dart`, `clipboard_cleanup_test.dart`, `settings_retention_widget_test.dart` |
| STATE-042 | Das Aufräumen MUSS beim App-Start und nach Änderung von `keepDays`/`keepEntries` laufen (**ANNAHME**), nicht bei jedem Hinzufügen. Die Regel MUSS eine reine, Flutter-freie Funktion im Kern sein (`retention.dart`, z. B. `List<T> expired<T>(entries, now, keepDays, keepEntries)`) mit injizierbarer Uhr (`Clock`); Verlauf und Zwischenablage MÜSSEN dieselbe Funktion nutzen. Technische Schreibfehler bleiben typisierte Fehler (STATE-040, S-7 ~4,7 MB). | U2, U4, Q3, ADR-0043 | `retention_test.dart` (Grenzfälle 0/0, nur Tage, nur Anzahl, beides; feste Uhr), `history_cleanup_test.dart`, `clipboard_cleanup_test.dart` |

## 5. R6 Schritt 3: Tab-Record v2, einheitliche Persistenz (ADR-0048, ADR-0049, ADR-0050)

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| STATE-043 | Ein Tab-Record MUSS `{"v":2,"data":{"frames":[{"toolId","values"}…],"resultPreview"?}}` sein; `v:1`-Sätze `{toolId, values}` MÜSSEN als Stapel mit einem Frame lesbar bleiben; unbekannte Versionen werden übersprungen (STATE-011). Nur IDs und Snapshots werden gespeichert, keine Bytes. | U3, U4, ADR-0048 | `tabs_controller_test.dart`, `migration_test.dart` |
| STATE-044 | `resultPreview` (der `display`-Text, OUT-009) MUSS beim Snapshot-Schreiben (entprellt) im Tab-Record mitgespeichert werden und nach dem Neustart ohne Lauf erscheinen; fehlt er, MUSS die Zeile leer bleiben oder „berechnet …“ zeigen (A-35). | U3, ADR-0049 | `tab_preview_test.dart` |
| STATE-045 | `KeyValueStore` MUSS auf **allen** Plattformen mit `shared_preferences` (`SharedPreferencesWithCache`, ohne `allowList`, da Schlüssel dynamisch sind) umgesetzt sein; ein plattformspezifischer Speicherpfad (`kIsWeb`-Zweig im Speicher, eigener Web-Adapter) DARF NICHT existieren. Das Paket MUSS nur der Adapter in `gcw_app` kennen. | U4, DEP, ADR-0050 | `imports_test.dart`, Review |
| STATE-046 | Beim Start MUSS vor der Schema-Migration (STATE-017) die Legacy-API über `migrateLegacySharedPreferencesToSharedPreferencesAsyncIfNecessary` auf die neue API migriert werden; alte 3.x-Schlüssel DÜRFEN erst gelöscht werden, wenn die Schema-Migration fehlerfrei lief. | U4, P5, ADR-0050 | `migration_test.dart` (mit 3.x-Daten, Q-32) |
| STATE-047 | `HistoryStore.add` DARF NICHT alle Sätze neu laden; der Store MUSS den Index im Speicher halten und nur den neuen Satz plus Index schreiben. | U4, ADR-0050, S-13 | `history_test.dart` (Schreibzähler) |
| STATE-048 | Ein `RecordStore` (IndexedDB/Datei) DARF NICHT ohne neuen ADR eingeführt werden; Auslöser ist ein in der Praxis gesehener `QuotaExceededError`. Bis dahin gilt `error_storage_write` (STATE-040) und das Aufräumen (STATE-041/042). | U4, Q1, ADR-0050 | Review |
