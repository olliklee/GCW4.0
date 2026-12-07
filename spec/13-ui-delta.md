# 13 · Delta zur UI-Spezifikation

Status: Entwurf (Runde 5.2) · Datum: 2026-12-01 · Betrifft: alle

`refactoring/ui/` bleibt für **sichtbares Verhalten** führend (Q-01). Dieses Kapitel listet die
technischen Punkte, in denen die Architektur bewusst abweicht oder eine UI-Regel ersetzt. Für alle
nicht genannten FW-/ST-/ERR-/THM-/WEB-Regeln gilt: **sichtbares Verhalten** übernehmen. Technische
Aussagen der UI-Spezifikation (Klassen, Felder, Mechanismen) gelten nur, wenn die Arc-Spezifikation
nichts anderes festlegt; jede Abweichung braucht eine Zeile in der ersten Tabelle.

## 1. Abweichungen und Übernahmen

| ID | Thema | UI-Regel | Arc-Regel | Status |
|---|---|---|---|---|
| DELTA-001 | Speicher-Schlüssel/Umschlag | ST-14/17 (`gcw.v1.…`, `{"v","t","d"}`) | STATE-006/008 (`v1/…`, `{"v","data"}`) | **ersetzt** |
| DELTA-002 | Fehlertexte | ERR-12/26 (`messageKey`, kein Lookup) | ERR-003 + ADR-0019 (Katalog-`lookup`) | **ersetzt** |
| DELTA-003 | Suchbegriffe | D20 (ARB/Crowdin) | TOOL-018/L10N-012: `keywords` sind ARB-Schlüssel | **präzisiert** |
| DELTA-004 | Locale-Liste | THM-56/D1 (datengetrieben) | L10N-010: aus vorhandenen `app_<locale>.arb` ableiten | **präzisiert** |
| DELTA-005 | Formular-Ausgabe | FW-51/137 (Output als Widget) | ADR-0020: `run()` + `ToolOutput`; UI rendert | **ersetzt** |
| DELTA-006 | Asset-Ablage | ARC-33/34 (zentral/flach) | TOOL-014: Tool-Ordner, generierter `pubspec`-Block | **abweichend** (Q-06) |
| DELTA-007 | Varianten | ARC-5/D3 (eine ID) | BUILD-001/002 + ADR-0022 (drei IDs, native Ressourcen) | **erweitert** (Q-03) |
| DELTA-008 | Tabs | D16/ST-96–120 | STATE-012–016 + NAV-008–011 | **übernommen** |
| DELTA-009 | Links | D10 | NAV-003–007 | **übernommen** |
| DELTA-010 | i18n-Mechanik | R4/ARC-68 (`app_en.arb`, gen-l10n) | ADR-0032: Katalog je Locale, aktuell + Englisch | **ersetzt** |
| DELTA-011 | Testumfang | TST-Katalog | TEST-002/009: ein generischer Smoke-Test, volle Matrix nur in CI | **präzisiert** |
| DELTA-012 | Fehlerbericht | ERR-10 (Reporter no-op) | ERR-016: `ReportSink`, App-Implementierung Opt-in, Default no-op | **präzisiert** |
| DELTA-013 | Fensterklassen | UI-Spec `WindowClass` | UI-002 (600/1100 dp) | **übernommen** |
| DELTA-014 | Prototyp-Vorrang | D18 | Q-01: Optik → Prototyp, Unterbau → Spec | **präzisiert** |
| DELTA-018 | Unterseiten | TL-67 (`ToolSubRoute`, `/tool/<id>/…`) | NAV-002/019, TOOL-027: View/Route am Elterntool | **übernommen/ergänzt** |
| DELTA-019 | Job-Modell | ERR-77–88 (`JobSink`, `ToolJobController`, inline, Linear, idle, latest wins, 30 s) | ADR-0034: Logik = `Stream<JobEvent>`, Abbruch = `cancel()`; UI-Verhalten **aus der UI-Spec übernommen** (JOB-012…015) | **übernommen, Mechanik ersetzt** (seit R6 durch DELTA-038/ADR-0044 überholt) |
| DELTA-020 | Symboltabellen-Ausgabe | Bilder in der UI | Server: nicht exponiert (ADR-0030), UI-only | **präzisiert** |
| DELTA-021 | Mehrsprachigkeit | D1/R4/Crowdin, 17 Locales | ADR-0032: aktuelle Locale + Englisch, Rest deferred; manuelle Sprachwahl | **präzisiert** |
| DELTA-022 | Body-Modell | nur `FormBody`/`CustomBody` | ADR-0033: sechs Daten-Bodies + `CustomBody` ≤ 15 | **erweitert** |
| DELTA-023 | UI/UX-Integration | UI-Spec als eigene Quelle | Teil B (`spec/ui/`) bindet die Regeln; UI-Quelle bleibt Detailkatalog | **zusammengeführt** |
| DELTA-024 | UI-Kapitel 03/06/07/08/09/09a/10a (widerspruchsfreie Reste) | Framework, Zustand, Fehler, Web, Tools, Ausnahmen, Testrezepte | `spec/01–03`, `spec/06`, `spec/09`, `spec/08`, `spec/ui/*`; Konflikte stehen in DELTA-025–030 | **übernommen** |
| DELTA-025 | Reaktivität | FW-11: `ToolField extends ValueNotifier` | Kern ohne reaktiven Zustand (`FieldSpec` + `validateValues`); App hält Werte in `ToolForm` (`ChangeNotifier`), ADR-0042 | **ersetzt** |
| DELTA-026 | Werte an anderes Tool übergeben | TL-68 (`ToolLink`, `ToolHost.extra`) | UIX-APP-021: typisierter `ToolHandoff(toolId, fields)`, kein `extra`-Sack | **präzisiert** |
| DELTA-027 | Arbeitsregeln für AI-Agents | `ui/doc/spec-ai-*` | [`spec/16-ai.md`](16-ai.md) (kanonische Namen, Verbote, Kapitelvorlage) | **übernommen** |
| DELTA-028 | Web-Ziel | ARC-2: Wasm primär, JS Rückfall | BUILD-016/CI-009: JS primär (Code-Splitting), Wasm optional | **ersetzt** (S-3) |
| DELTA-029 | Namen der Fachwidgets | `GcwMapView`, `GcwPainterView` | `GcwMap`, `GcwPainter` im `ui_kit`; Tool-Ordner nutzen nur die Daten-Bodies | **ersetzt** (TOOL-032) |
| DELTA-030 | Fehlerzustand der Tool-Seite | `ToolErrorState` | `AppException` + `GcwErrorView`; kein eigener Zustandstyp | **ersetzt** |
| DELTA-031 | Familienmitglieder | ui:TL-39/40: eigenes Mitglied = eigener Eintrag mit ID | `memberId` ohne Registry-Eintrag; Deeplink/Persistenz `<familie>/<member>`; alte IDs als Aliase | **abweichend** (weniger Einträge, gleiche Adressierbarkeit) |
| DELTA-032 | Feldarten | FW-9: `text, integer, decimal, flag, choice, pick, dateTime, stringList, keyValues` | `TextFieldKind`, `IntegerFieldKind`, `DecimalFieldKind`, `FlagFieldKind`, `ChoiceFieldKind` (deckt `choice` und `pick`), `MultiFieldKind`, `CoordinateFieldKind`, `UnitFieldKind`, `AlphabetFieldKind`; `dateTime`, `stringList`, `keyValues` folgen mit dem ersten Tool, das sie braucht (A-24) | **abweichend** (gleiche Widgets, sealed statt Enum, zwei Arten mehr) |
| DELTA-033 | Ziele im Rahmen | APP-1: Start, Tools, Favoriten, Tabs | Prototyp: dieselben vier Ziele plus „Menü“ als fünftes (NAV-033); Suche liegt auf der Startseite, Kategorie- und Gruppenseiten sind auf der Tools-Seite Abschnitte | **reduziert** (nur Prototyp) |
| DELTA-034 | Ungültige Werte aus Links | ui:FW-12: ungültiger Wert fällt still auf den Standard zurück | Der Wert bleibt sichtbar im Feld, der Kern meldet den Feldfehler (TOOL-041, ERR-004) | **abweichend** (kein stiller Default, Q1) |
| DELTA-035 | Ort der Fachwidgets | ui:Katalog 48: `lib/tools/_shared/` | Karte, Tabelle, Painter als Bausteine im `ui_kit` (COMP-*, ADR-0013–0015); tool-spezifische Fachwidgets in `tools/_shared/` | **präzisiert** |
| DELTA-036 | Vertrauliche Felder | ui:Einstellung „Vertrauliche Felder im Verlauf“ (ui:06-zustand) | entfällt: es gibt keine vertraulichen Eingabefelder (Maintainer 2026-12-02); STATE-004/025, NAV-006 ENTFALLEN | **entfällt** |
| DELTA-037 | Start und Tab-Wiederherstellung | ui:ST-113 (`restore_tabs`), ui:APP-167 („Beim Start“) | STATE-036 | **übernommen** |
| DELTA-038 | Job-Modell [R6-S3] | ui:ERR-77–88 (`JobSink`, `ToolJobController`, inline, Linear) | ADR-0044: ein Lauf-Vertrag für jedes Tool, `GcwRunArea`, Tab-Wechsel bricht nicht ab (RUN-001–030); ersetzt die Mechanik aus DELTA-019, das UI-Verhalten (inline, Linear, „latest wins“) bleibt | **ersetzt/präzisiert** |
| DELTA-039 | Tabs-Ziel [R6-S3] | ui:APP-5 (Tabs als Seite, laut Prototyp-Kommentar `destination_pages.dart`) | NAV-020–022: Bottom-Sheet über der aktuellen Ansicht, feste Kopfzeile, „Neuer Tab“ öffnet „Alle Tools“ | **abweichend (Maintainer R6)** |
| DELTA-040 | „In Tool öffnen“ [R6-S3] | ui:`GcwOpenInTarget(toolId, label)` (42-katalog-ausgabe) legt die Aktion fest, **nicht** das Ziel (Tab oder Stapel; unverifiziert) | NAV-023–030: Unter-Navigation im selben Tab (Stapel), „in neuem Tab öffnen“ kopiert nur das Kind | **ergänzt** |
| DELTA-041 | Ergebnis kopieren [R6-S3] | ui:`GcwResult` (Kopieren/Teilen des Ergebnisses; Rundung nicht geregelt, unverifiziert) | OUT-001–003: Kopierwert exakt, Anzeigewert getrennt | **ergänzt** |

## 2. Regeln

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| DELTA-015 | Bei Konflikt zwischen einer UI-Regel und einer hier genannten Arc-Regel MUSS die Arc-Regel gelten; der Konflikt MUSS hier stehen. | Q-01 | Review |
| DELTA-016 | Eine neue Abweichung MUSS als Zeile in der ersten Tabelle ergänzt werden, bevor sie im Code erscheint. | Q-01 | Review |
| DELTA-017 | Sichtbares Verhalten, das hier nicht genannt ist, MUSS der UI-Spezifikation folgen; technische Aussagen gelten nur, soweit diese Spezifikation nichts anderes regelt. | Q-01 | Review |
