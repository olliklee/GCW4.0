# 06 · Fehler

Status: Entwurf (Runde 4) · Datum: 2026-12-01 · Betrifft: Q1, P2

## 1. Typen und Rückgaben

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| ERR-001 | Die Logik MUSS an Tool-Grenzen `Result<T>` (`Ok`/`Err`) mit `AppException` (`final class` mit `code`, `ErrorKind`, `fields`) verwenden; reine Berechnungen dürfen einen Wert liefern. | Q1, ADR-0007 | `fields_test.dart`, Compiler (sealed `Result`) |
| ERR-002 | Erwartete Fehler (Eingabe, fehlende Fähigkeit, Datei/Netz, Timeout) MÜSSEN `Err` liefern; Programmierfehler werfen. | Q1 | Review, `error_test.dart` |
| ERR-003 | `AppException` MUSS `code` (stabiler i18n-Schlüssel), optionale `fields` und eine Fehlerart (`input`, `capability`, `io`, `limit`, `internal`) tragen; `limit` hat `kind` (`time`; Größenlimits gibt es nicht, ADR-0043). | Q1, ADR-0034 | `error_test.dart` |
| ERR-004 | Die Logik DARF NICHT `null`, `''` oder einen Default liefern, um einen Fehler zu verbergen. | Q1 | Review |
| ERR-005 | Ein leeres `catch` ist unzulässig; Fangen MUSS zu `Err` führen oder neu werfen. | Q1 | Lint |

```dart
// KONFORM
Result<double> divide(double a, double b) =>
    b == 0 ? Err(AppException.validation(code: 'toolDivisionByZero', fields: {'b'})) : Ok(a / b);

// NICHT KONFORM
double divide(double a, double b) => b == 0 ? 0 : a / b;
```

## 2. Darstellung

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| ERR-006 | Die UI MUSS über die Darstellung entscheiden: Feldhinweis, `GcwNotice`, Dialog oder `GcwErrorView`. | Q1 | `widget_error_test.dart` |
| ERR-007 | Jede Tool-Seite MUSS von einer `ErrorBoundary` umschlossen sein. | Q1 | `widget_frame_test.dart` |
| ERR-008 | Ein unerwarteter Widget-Fehler MUSS als Fehleransicht erscheinen, nie als grauer/roter Standardbildschirm. | Q1 | `error_boundary_test.dart` |
| ERR-009 | `FlutterError.onError`, `PlatformDispatcher.onError` und `ErrorWidget.builder` MÜSSEN im `ErrorCenter` gesetzt sein. | Q1 | `bootstrap_test.dart` |
| ERR-010 | Ein Fehlerbericht MUSS Opt-in sein, vor dem Senden angezeigt und redigiert (keine Eingabewerte). | Q1 | `report_test.dart` |
| ERR-011 | Logging MUSS über `AppLog` laufen; `print` ist unzulässig. | Q1 | Lint |

## 3. Server und Tests

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| ERR-012 | Der Server MUSS `Err` auf 400/422/404/409/429/504/500 mit `application/problem+json` abbilden. | P2, ADR-0010 | `api_error_test.dart` |
| ERR-013 | Antworten DÜRFEN NICHT interne Stacktraces oder Dateipfade enthalten. | Q1 | `api_error_test.dart` |
| ERR-014 | Jeder erwartete Fehlerpfad eines Tools MUSS mindestens einen Test haben. | Q2 | `error_test.dart` |
| ERR-015 | Fehlertexte MÜSSEN über i18n-Schlüssel kommen; fehlende Schlüssel sind Build-Fehler. | Q1, ADR-0008 | `l10n_test.dart` |
| ERR-016 | Ein Fehlerbericht MUSS über `ReportSink` laufen; der Default ist ein No-op, die App-Implementierung darf nur nach Opt-in senden. | Q1, ADR-0007 | `report_test.dart` |
| ERR-017 | ENTFALLEN (siehe JOB-008/JOB-021 und ERR-018): Abbruch ist kein Fehler; das Zeitlimit regelt JOB-021, das Fehlerformat ERR-012. | U3, P2, ADR-0034 | – |
| ERR-018 | Ein langer Lauf MUSS seinen Fehler als `JobFailed(AppException)` im Job-Stream melden; Abbruch ist `subscription.cancel()` und kein Fehler. | Q2, U3, ADR-0034 | `job_test.dart` |
| ERR-019 | ENTFALLEN (siehe TOOL-026/JOB-007): `RunContext` trägt nur `assets` und `pause()`; `sink`, `cancel` und `timeout` gibt es nicht. | P2, ADR-0034 | – |
| ERR-020 | Ein globaler, keinem Feld zuordenbarer Fehler MUSS als Snackbar „Unerwarteter Fehler“ mit „Details“ erscheinen, höchstens eine je 10 s (ui:ERR-38); „Details“ öffnet höchstens **einen** Dialog mit optionalem Bericht. Der Hinweis MUSS einen Frame anfordern (`scheduleFrame`), damit er auch bei Fehlern zwischen zwei Frames sofort erscheint. | Q1, ui:ERR-38 | `app_test.dart` (Widget-Fehler) |
| ERR-021 | Das Ersatz-Widget für einen kaputten Teilbaum (`ErrorWidget.builder`) MUSS einen übersetzten Hinweis zeigen. | Q1, U5 | `app_test.dart` |
