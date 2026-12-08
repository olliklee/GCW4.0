# 75 · Abhängigkeiten und Wrapper
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: Q4, P2
Verbindlich: [`spec/10-abhaengigkeiten.md`](../../spec/10-abhaengigkeiten.md) (DEP-001 bis DEP-018), [`spec/18-architekturqualitaet.md`](../../spec/18-architekturqualitaet.md) (ARCH-005 bis ARCH-012), [ADR-0011](../../adr/ADR-0011-abhaengigkeiten.md), [ADR-0027](../../adr/ADR-0027-reproduzierbare-abhaengigkeiten.md), [ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

Jedes Paket, das ein Projekt von außen einbindet, ist eine Wette: auf den Maintainer, der es pflegt, auf die Lizenz, auf
die Pakete, die es selbst mitbringt. Verliert die Wette, trifft es im schlimmsten Fall 800 Tools gleichzeitig. Dieses
Kapitel erklärt, wie GC Wizard 4.0 mit dieser Gefahr umgeht: mit einer knappen Auswahl-Policy und mit **Wrappern**, die
ein Paket hinter eine kleine eigene Schnittstelle verstecken. Du lernst die Regeln, siehst die Pakete des
Prototyps (`material_ui`, `shared_preferences`, `test`), verstehst, warum
`shared_preferences` hinter dem Port `KeyValueStore` liegt und nur ein Adapter es kennt, und tauschst im Szenario 14 eine Bibliothek aus, ohne dass sich außer dem Wrapper etwas ändert. Die
Schichten dahinter erklärt [Kapitel 10](10-architektur.md), die Speicher-Schnittstelle [Kapitel 30](30-zustand.md).

## 1. Warum Abhängigkeiten ein Kostenthema sind
Der Bestand hat 57 `dependencies` und 7 `dev_dependencies`, davon **vier Git-Abhängigkeiten** auf fremde Forks
(`code_text_field`, `flutter_dtmf`, `r_scan`, `unrar_file`). `material_ui` und `cupertino_ui` stehen mit `any` in der
`pubspec.yaml`, und `pubspec.lock` ist nicht versioniert, ein Build ist also nicht reproduzierbar
([`bestand.md`](../../bestand.md), Abschnitt 5 und 7). Die Anforderung [Q4](../../anforderungen.md) verlangt deshalb
vier Dinge: Vertrauenskriterien für jedes Paket, einen Wrapper für kleine Bibliotheken, die Prüfung, ob man Code
übernehmen kann statt eine Abhängigkeit einzubinden (wo die Lizenz es erlaubt), und keine Pakete in mehreren Versionen.
Außerdem: **Nur eigener Code** darf von Bibliotheken abhängen, die Bibliotheken selbst sind gekapselt.

Der Maßstab ist, was ein Paket die Maintainer **langfristig** kostet, und das sind in einem Hobbyprojekt vor allem
Aufmerksamkeit und Review-Zeit ([Kapitel 00](00-einstieg.md)).

## 2. Die Regeln im Überblick
Die Spezifikation ([`spec/10-abhaengigkeiten.md`](../../spec/10-abhaengigkeiten.md)) fasst es in drei Gruppen zusammen.

**Auswahl.** Bordmittel gehen vor: Das Dart-SDK und Pakete von dart.dev, flutter.dev oder Google haben Vorrang
([DEP-001](../../spec/10-abhaengigkeiten.md)). Jede neue Abhängigkeit durchläuft eine Checkliste mit sechs Punkten
([DEP-002](../../spec/10-abhaengigkeiten.md)):

| Punkt | Frage |
|---|---|
| Maintainer | Organisation oder mehrere aktive Personen? Eine Einzelperson ist ein erhöhtes Risiko. |
| Pflege | Wann waren die letzten Releases, wie entwickeln sich Issues und Pull Requests? |
| Lizenz | Ist sie mit der Projektlizenz GPLv3 vereinbar ([DEP-011](../../spec/10-abhaengigkeiten.md))? Bei erlaubender Lizenz: Code übernehmen statt einbinden? |
| Transitive Last | Wie viele Folgepakete kommen mit, und tauchen manche in zwei Versionen auf? |
| Plattformen | Android, iOS, Web **und** Server? |
| Ersetzbarkeit | Wie aufwendig ist der Wrapper? |

**Versionen und Reproduzierbarkeit.** Reguläre Abhängigkeiten nutzen Caret-Constraints (`^2.5.0`, erlaubt Updates
bis zur nächsten Hauptversion). Exakt gepinnt werden nur `material_ui` (es erscheint wöchentlich neu) und
Git-Abhängigkeiten, `any` ist verboten ([DEP-003](../../spec/10-abhaengigkeiten.md)). Der Prototyp geht weiter und pinnt `material_ui` (1.12.0) und `test` (1.32.0) exakt; `shared_preferences` steht mit Caret (`^2.5.6`) und der Lockdatei (DEP-003). Für Tests kommt `shared_preferences_platform_interface` 2.4.2 dazu (schon transitiv vorhanden). `pubspec.lock`, die Datei, die
genau festhält, welche Versionen aufgelöst wurden, wird eingecheckt ([DEP-004](../../spec/10-abhaengigkeiten.md)).
Git-Abhängigkeiten sind auf einen Commit gepinnt oder liegen im Repository ([DEP-005](../../spec/10-abhaengigkeiten.md)).
Ein Paket erscheint nur in **einer** Version ([DEP-006](../../spec/10-abhaengigkeiten.md)). Lokal und in der CI löst man
mit `dart pub get --enforce-lockfile` auf ([DEP-016](../../spec/10-abhaengigkeiten.md), [ADR-0027](../../adr/ADR-0027-reproduzierbare-abhaengigkeiten.md)).

**Kapselung.** Hier steckt der Kern der Regeln, und er braucht eine Erklärung.

## 3. Klasse a, Klasse b und der Wrapper
Die Spezifikation teilt Pakete in zwei Klassen ([DEP-007, DEP-008](../../spec/10-abhaengigkeiten.md)):

| Klasse | Was | Wo es stehen darf |
|---|---|---|
| **a** | Plugin oder Plattformzugriff (Speicher, Karte, Audio). Es hängt von Android, iOS oder dem Browser ab. | nur in Plattform- und UI-Code (`platform/`, `ui_kit/`), **hinter einem Wrapper** |
| **b** | reines Dart ohne Plattform- und UI-Abhängigkeit (z. B. ein Parser) | darf auch im Kern stehen, wenn es keine Plattform-/UI-Abhängigkeit hat |

Ein Tool darf kein Paket der Klasse a direkt importieren ([DEP-009](../../spec/10-abhaengigkeiten.md)). Ein **Wrapper** ist
eine kleine eigene Schnittstelle plus eine Klasse, die diese Schnittstelle mit dem Paket umsetzt. In der Sprache der
Clean Architecture heißen die beiden **Port** (die Schnittstelle, im Kern) und **Adapter** (die Umsetzung, außen).
Der Rest des Programms spricht nur mit dem Port. Das hat drei Effekte:

1. **Austauschbarkeit.** Ändert ein Paket seine Schnittstelle oder wird es aufgegeben, ändert sich nur der Adapter.
2. **Testbarkeit.** Im Test steht statt des Plugins eine einfache Fälschung (Fake) im Speicher. Du brauchst kein Gerät.
3. **Flutterfreier Kern.** Der Kern kennt nur den Port und bleibt ohne Flutter und ohne Plugin lauffähig, wie es der
   Server verlangt ([Kapitel 65](65-server.md)).

```mermaid
%% caption: Port und Adapter am Beispiel des Speichers. Die Pfeile zeigen nach innen, zum Port im Kern. Das Paket steht nur im Adapter.
flowchart TB
  S["Stores und Widgets: Verlauf, Tabs, Favoriten"] --> P["Port KeyValueStore im Kern gcw_core"]
  A["Adapter PrefsKeyValueStore in gcw_app"] --> P
  F["Fake InMemoryKeyValueStore im Kern"] --> P
  A --> L["Paket shared_preferences"]
  R["Composition Root AppServices.standard"] --> A
  T["Tests: inMemoryServices"] --> F
```

## 4. Die Pakete des Prototyps
Der Prototyp ist ein Dart-Workspace mit drei Paketen. Er braucht erstaunlich wenig von außen. Die folgende Tabelle
zeigt **alle** externen Abhängigkeiten (Stand der `pubspec.yaml`-Dateien und der aufgelösten Versionen in
`pubspec.lock`):

| Paket | Wo | Constraint | Aufgelöst | Klasse | Wrapper / Importpunkt |
|---|---|---|---|---|---|
| `material_ui` | `gcw_app` | `1.12.0` (exakt) | 1.12.0 | a (UI) | nur in `gcw_app`; 16 Importzeilen in `lib/` nennen `package:material_ui/material_ui.dart` |
| `shared_preferences` | `gcw_app` | `2.5.6` (exakt) | 2.5.6 | a (Plugin) | **eine** Datei: `lib/src/prefs_key_value_store.dart` |
| `test` | `gcw_core`, `gcw_server` (dev) | `1.32.0` (exakt) | 1.32.0 | b (nur Tests) | direkter Import in Tests |
| `flutter_test` | `gcw_app` (dev) | Flutter-SDK | 0.0.0 | SDK | Tests |
| `flutter` | `gcw_app` | Flutter-SDK | – | SDK | App |

`gcw_core` hat **keine** reguläre Abhängigkeit, und `gcw_server` hängt nur von `gcw_core` ab. Das lässt sich in den
`pubspec.yaml` lesen:

```yaml
# packages/gcw_core/pubspec.yaml  (keine dependencies, nur dev)
dev_dependencies:
  test: 1.32.0
```

```yaml
# packages/gcw_app/pubspec.yaml
dependencies:
  flutter:
    sdk: flutter
  shared_preferences: ^2.5.6 # Caret + Lockdatei (DEP-003); exakt nur material_ui
  gcw_core:
    path: ../gcw_core
  material_ui: 1.12.0
dev_dependencies:
  flutter_test:
    sdk: flutter
```

Die Begründung nach der Checkliste (Q4, DEP-002), soweit sie die Dokumente belegen:

| Paket | Maintainer und Pflege | Lizenz | Transitive Last | Plattformen | Ersetzbarkeit |
|---|---|---|---|---|---|
| `material_ui` | Publisher flutter.dev; laut [ADR-0011](../../adr/ADR-0011-abhaengigkeiten.md) 160 von 160 Punkten, Release 2026-11-30 | BSD-3 | zieht `cupertino_ui` mit | Android, iOS, Web | die UI-Spezifikation nennt `material_ui` als Nachfolger von `package:flutter/material.dart` ([DEP-018](../../spec/10-abhaengigkeiten.md)); ein Wechsel berührt jede UI-Datei, darum **ein** Importpunkt im Zielbild |
| `shared_preferences` | Publisher flutter.dev | unverifiziert (hier nicht erneut geprüft) | Plattformpakete je Zielplattform | Android, iOS, Web | gut: ein Adapter hinter `KeyValueStore` |
| `test` | dart.dev | unverifiziert | nur Entwicklung | Dart | nicht nötig, Dev-Abhängigkeit |

Die Spalten „unverifiziert“ sind kein Mangel des Konzepts, sondern ehrliche Lücken: ADR-0011 wertet `material_ui` aus,
für `shared_preferences` und `test` steht dort keine Zeile, und der Prototyp hat die Lizenzen nicht erneut
nachgeschlagen. Die Spezifikation verlangt zusätzlich eine aus `pubspec.lock` erzeugte **Lizenzliste**
([DEP-017](../../spec/10-abhaengigkeiten.md)); der Prototyp enthält sie nicht.

### 4.1 `material_ui` und die Ablösung von `flutter/material.dart`
`material_ui` ist das Paket der Flutter-Maintainer, in dem die Material-Widgets wohnen, die früher in
`package:flutter/material.dart` steckten. Die Spezifikation verlangt, dass die App ausschließlich
`package:material_ui/material_ui.dart` importiert und die Warnung `deprecated_member_use` **nicht** global
unterdrückt ([DEP-018](../../spec/10-abhaengigkeiten.md)). Das ist im Prototyp umgesetzt: 0 Dateien in `gcw_app/lib` und
`gcw_app/test` importieren `package:flutter/material`, und `analysis_options.yaml` unterdrückt nichts. Die Prüfung
läuft über `flutter analyze` mit 0 Hinweisen ([`prototype/README.md`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/README.md)).

Ein Hinweis zu Einsteiger-Fragen: Sprachfeatures wie `final`, `sealed` oder `const` brauchen keine Pakete, sie sind
Teil von Dart ([Kapitel 96](96-dart-flutter-referenz.md)).

### 4.2 `shared_preferences` als Beispiel für einen Wrapper
Der Speicher-Port steht im Kern und hat sechs Methoden. Er ist bewusst klein ([ARCH-011](../../spec/18-architekturqualitaet.md)):

```dart
// packages/gcw_core/lib/src/key_value_store.dart
abstract interface class KeyValueStore {
  Future<String?> readString(String key);
  Future<void> writeString(String key, String value);
  Future<List<String>?> readStringList(String key);
  Future<void> writeStringList(String key, List<String> value);
  Future<void> remove(String key);
  /// Alle Schlüssel (für Pruning/Migration).
  Future<Set<String>> keys();
}
```

`abstract interface class` ist eine Dart-3-Schreibweise für eine reine Schnittstelle: Man kann sie nur
**implementieren**, nicht erweitern. Der Kern liefert gleich eine Fälschung für Tests mit (`InMemoryKeyValueStore`,
eine `Map` im Arbeitsspeicher). Der Adapter für das echte Paket liegt im App-Paket und ist die **einzige** Datei, die
`shared_preferences` importiert (geprüft: nur `prefs_key_value_store.dart` enthält den Import):

```dart
// packages/gcw_app/lib/src/prefs_key_value_store.dart
final class PrefsKeyValueStore implements KeyValueStore {
  PrefsKeyValueStore({
    this.prefix = '',
    Future<SharedPreferencesWithCache> Function()? open,
  }) : _open = open ?? _openDefault;
  final String prefix;
  final Future<SharedPreferencesWithCache> Function() _open;
  Future<SharedPreferencesWithCache>? _prefs;

  Future<SharedPreferencesWithCache> get _instance => _prefs ??= _open();
  String _key(String key) => '$prefix$key';

  @override
  Future<String?> readString(String key) async =>
      (await _instance).getString(_key(key));
  // ... die übrigen fünf Methoden nach demselben Muster
}
```

`implements KeyValueStore` verpflichtet die Klasse, alle sechs Methoden bereitzustellen; der Compiler meldet jede
fehlende. Die Instanz (`SharedPreferencesWithCache`, geöffnet über `_openDefault` oder im Test über `open`) wird beim ersten Zugriff geladen und dann wiederverwendet
(`??=` weist nur zu, wenn der Wert noch `null` ist). Dieser Adapter trägt außerdem das Präfix für die Build-Varianten
([Kapitel 70](70-varianten.md)), also Plattformwissen, das nicht in die Stores gehört.

Die Verdrahtung passiert an genau einer Stelle, der Composition Root `AppServices.standard()` in
`lib/src/services.dart`: `final storage = PrefsKeyValueStore(prefix: storagePrefix);`. Die Stores für Verlauf, Nutzung
und Favoriten bekommen danach nur noch den Port. Kein Widget erzeugt einen Speicher selbst
([ARCH-007](../../spec/18-architekturqualitaet.md)).

### 4.3 Weitere Ports im Prototyp
Dasselbe Muster gilt für Assets (Symboltabellen und große Daten). Der Port `AssetSource` hat eine
Methode (`loadString`). Seine Adapter sind `RootBundleAssetSource` in der App (liest aus dem Flutter-Bundle) und
`FileAssetSource` im Server (liest aus dem Dateisystem), dazu die Fälschung `InMemoryAssetSource` für Tests. Der Kern
braucht dafür kein Flutter und kein `dart:io`. Das ist Prinzip [ARCH-005 und ARCH-006](../../spec/18-architekturqualitaet.md):
Jede I/O-Fähigkeit ist im Kern eine schmale Schnittstelle, die Umsetzung liegt außen.

## 5. Kein Speicher für Geheimnisse (ADR-0043)
Es gibt kein Paket `flutter_secure_storage` und keinen Port `SecretStore`: Alle Nutzereingaben sind öffentlich. Spätere Idee: Nutzer-API-Schlüssel, nicht Teil des Umfangs; dann `SecretStore` hinter einer Schnittstelle.

> **Änderung (Review R6):** Der bisherige Abschnitt zu `flutter_secure_storage` samt Demo-Token entfällt, weil es keine vertraulichen Nutzerdaten gibt ([ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)).

Die Abhängigkeitstabelle in [`prototype/README.md`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/README.md) ist an anderen Stellen veraltet (Tool- und Testzahlen); im Zweifel
gelten `pubspec.yaml` und dieses Kapitel.

## 6. Die Wrapper-Pflicht in der Praxis
Wie bleibt die Regel „Tool importiert kein Plugin“ nicht Papier? Die Spezifikation setzt auf Prüfungen:
`imports_test.dart` für die Klassenlisten ([DEP-007 bis DEP-009](../../spec/10-abhaengigkeiten.md)) und `pubspec_test.dart`,
der `pubspec.lock` gegen die Klassenlisten, `^`/`any`, doppelte Versionen und verbotene Pakete prüft
([DEP-012, DEP-014, DEP-015](../../spec/10-abhaengigkeiten.md)). Jede Ausnahme trägt an der Importstelle einen Kommentar
`// EXCEPTION(<pkg>): <Grund>` ([DEP-010](../../spec/10-abhaengigkeiten.md)).

Der Prototyp hat diese beiden Tests **nicht**. Er sichert die Grenzen teilweise anders: Der Architekturtest des Kerns
verbietet `package:flutter`, `package:material_ui`, `dart:ui` und `dart:io` im Kern, und der Test des Servers verbietet
Flutter und App ([Kapitel 60](60-tests.md)). Dass nur eine Datei `shared_preferences` importiert, ist bisher eine
Konvention, belegt durch eine Suche, aber nicht durch einen Test. Wer die Regeln durchsetzen will, ergänzt den
`imports_test.dart` nach dem Muster der vorhandenen Architekturtests (sie lesen Quelltexte und prüfen die Zeilen
`import '…'`).

Bekannte Risikopakete im Bestand und die geplante Maßnahme stehen in der Tabelle von
[DEP-Risiken](../../spec/10-abhaengigkeiten.md) (Abschnitt 4 der Spezifikation): `r_scan` (letztes Release 2021) und
`unrar_file` (2021) bekommen einen Wrapper und werden gepinnt, vendort oder ersetzt, `material_ui` ist exakt
gepinnt (im Prototyp alle Abhängigkeiten).

## 7. Anleitung: eine Bibliothek austauschen (Szenario 14)
Szenario 14 der Abnahme lautet: „Externe Lib austauschen (nur der Wrapper ändert sich)“. Wir üben es am Beispiel
`shared_preferences`, das durch eine andere Speicherlösung ersetzt werden soll. Der Ablauf gilt für jedes Paket
der Klasse a.

**Schritt 1: Prüfe das neue Paket nach der Checkliste.** Gehe die sechs Punkte aus Abschnitt 2 durch und
halte das Ergebnis fest (ADR-0011 führt die Bewertungen; neue Pakete kommen in die Paketliste
[`packages/DEPENDENCIES.md`](../../spec/10-abhaengigkeiten.md), [DEP-013](../../spec/10-abhaengigkeiten.md)). Prüfe
besonders: Läuft es auf Android, iOS und Web? Ist die Lizenz mit der GPLv3 vereinbar?

**Schritt 2: Schreibe den neuen Adapter.** Lege in `packages/gcw_app/lib/src/` eine neue Datei an, zum Beispiel
`meine_store.dart`, mit einer Klasse, die `KeyValueStore` implementiert. Alle sechs Methoden müssen sich **genauso
verhalten** wie bei `PrefsKeyValueStore`: dieselben Rückgaben (`null` für einen fehlenden Schlüssel), dieselbe
Behandlung des Präfixes (`keys()` liefert Schlüssel **ohne** Präfix). Das ist das Prinzip der Austauschbarkeit
(Liskov, [ARCH-010](../../spec/18-architekturqualitaet.md)): Wer den Port nutzt, merkt den Wechsel nicht.

```dart
// packages/gcw_app/lib/src/meine_store.dart (Vorlage, Name und Paket sind Beispiele)
import 'package:gcw_core/gcw_core.dart';
import 'package:neues_paket/neues_paket.dart';

final class MeineKeyValueStore implements KeyValueStore {
  MeineKeyValueStore({this.prefix = ''});
  final String prefix;

  @override
  Future<String?> readString(String key) async { /* neues Paket aufrufen */ }
  // ... die übrigen fünf Methoden
}
```

**Schritt 3: Ändere die eine Verdrahtungszeile.** In `AppServices.standard()` ersetzt du
`PrefsKeyValueStore(prefix: storagePrefix)` durch `MeineKeyValueStore(prefix: storagePrefix)`. Mehr Quelltext
ändert sich nicht: Verlauf, Tabs, Favoriten, Einstellungen und alle Tests sprechen nur den Port.

**Schritt 4: Tausche die Abhängigkeit.** Entferne `shared_preferences` aus `packages/gcw_app/pubspec.yaml`, trage das neue
Paket ein und löse neu auf:

```powershell
cd refactoring/arc/prototype
flutter pub get
```

**Schritt 5: Beweise, dass die Lib weg ist.** Suche, ob noch jemand das alte Paket importiert (die Suche muss leer
bleiben):

```powershell
Select-String -Path packages/gcw_app/lib/*.dart, packages/gcw_app/lib/src/*.dart, packages/gcw_app/lib/src/fields/*.dart -Pattern "package:shared_preferences"
```

Der alte Adapter `prefs_key_value_store.dart` kann gelöscht werden, wenn er nicht mehr gebraucht wird.

**Schritt 6: Teste.** Die App-Tests laufen mit `InMemoryKeyValueStore` und bleiben deshalb **unverändert grün**, sie
benutzen weder das alte noch das neue Paket. Das zeigt, dass der Port seine Aufgabe erfüllt. Für den neuen Adapter
selbst brauchst du einen eigenen Test, der die Vertragsregeln prüft (schreiben, lesen, `remove`, `keys` mit Präfix).
Der Prototyp hat für `PrefsKeyValueStore` **keinen** solchen Test; es ist die Lücke, die du beim Tausch schließt.
Danach `flutter analyze` und `flutter test packages/gcw_app` ([Kapitel 60](60-tests.md)).

**Angefasste Dateien:** der neue Adapter, die Verdrahtungszeile in `services.dart`, `pubspec.yaml` (Paketwechsel) und
Test(s). Außerhalb davon ändert sich nichts, kein Tool-Ordner, kein Store, kein Widget. Dass `pubspec.yaml` und eine
Verdrahtungszeile dazukommen, ist der Preis jeder Abhängigkeit und kein Verstoß gegen die Regel.

```mermaid
%% caption: Szenario 14. Beim Austausch einer Bibliothek ändert sich nur der Adapter und die Verdrahtung, nicht die Nutzer des Ports.
flowchart TB
  U["Stores, Widgets, Tests"] --> P["Port KeyValueStore"]
  P --> O["Alter Adapter mit shared_preferences"]
  P --> N["Neuer Adapter mit neuem Paket"]
  W["AppServices.standard: eine Zeile"] -.-> N
  O -.-> X["entfällt"]
```

## 8. Abweichungen zwischen Spezifikation und Prototyp
| Punkt | Spezifikation und ADR | Prototyp |
|---|---|---|
| Exakter Pin für `material_ui` ([DEP-003](../../spec/10-abhaengigkeiten.md), [ADR-0027](../../adr/ADR-0027-reproduzierbare-abhaengigkeiten.md)) | `material_ui` exakt gepinnt, übrige mit Caret | erfüllt: `material_ui` 1.12.0 exakt, übrige mit Caret (`^2.5.6`, `^9.2.4`, `^1.32.0`) |
| `pubspec.lock` eingecheckt ([DEP-004](../../spec/10-abhaengigkeiten.md)) | ja | erfüllt: `.gitignore` schließt die Datei nicht mehr aus |
| `--enforce-lockfile` ([DEP-016](../../spec/10-abhaengigkeiten.md)) | CI und lokal | erfüllt: `tool/setup.sh`, `tool/setup.ps1` und `.woodpecker.yml` rufen `flutter pub get --enforce-lockfile` |
| Exakte Versionen ([ADR-0011](../../adr/ADR-0011-abhaengigkeiten.md), Policy 2) | ADR: „kein `^`“ | ADR-0027 und DEP-003 ersetzen das durch Caret mit Ausnahme `material_ui`; ADR-0011 ist hier überholt |
| `imports_test.dart`, `pubspec_test.dart`, Lizenzliste ([DEP-012, DEP-017](../../spec/10-abhaengigkeiten.md)) | verlangt | nicht vorhanden |
| Ablage der Wrapper ([DEP-008](../../spec/10-abhaengigkeiten.md)) | `platform/` und `ui_kit/` | `lib/src/` im App-Paket |
| `packages/DEPENDENCIES.md` ([DEP-013](../../spec/10-abhaengigkeiten.md)) | Paketliste | Tabelle in [`prototype/README.md`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/README.md) (teils veraltet, Abschnitt 5) |

## 9. Häufige Fehler
| Fehler | Richtig |
|---|---|
| Ein Tool importiert `package:shared_preferences` direkt. | Das Tool bekommt Werte über den Kern, Speicher läuft über `KeyValueStore`. |
| Der Port bekommt immer mehr Methoden, weil ein Adapter sie bietet. | Der Port bleibt schmal (ARCH-011); neue Methoden nur, wenn mehrere Nutzer sie brauchen. |
| Ein Paket wird „auf Vorrat“ eingebunden. | Erst bei einem echten Nutzer (wie früher `flutter_secure_storage` mit dem Demo-Token; es entfiel mit ADR-0043). |
| Die Checkliste wird mit „sieht gepflegt aus“ ausgefüllt. | Mit Zahlen und Datum, Unverifiziertes als unverifiziert kennzeichnen. |
| Ein Adapter verhält sich anders als der Fake. | Beide müssen denselben Vertrag erfüllen, sonst sind App-Tests mit dem Fake wertlos (ARCH-010). |

## 10. Verweise
Schichten und Abhängigkeitsregel: [Kapitel 10](10-architektur.md). Zustand und Speicher: [Kapitel 30](30-zustand.md).
Varianten und Präfix: [Kapitel 70](70-varianten.md). Tests: [Kapitel 60](60-tests.md). Anforderung: [Q4](../../anforderungen.md).
