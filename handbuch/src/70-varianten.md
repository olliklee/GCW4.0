# 70 · Build-Varianten: Normal, Gold, Nightly
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: P1, Q4
Verbindlich: [`spec/09-build-server.md`](../../spec/09-build-server.md) (BUILD-001 bis BUILD-005, BUILD-020, BUILD-021), [`spec/14-build-pipeline.md`](../../spec/14-build-pipeline.md) (CI-011, CI-012), [ADR-0010](../../adr/ADR-0010-varianten-server.md), [ADR-0022](../../adr/ADR-0022-native-varianten.md)

GC Wizard erscheint in drei Ausführungen: **Normal**, **Gold** und **Nightly**. Sie sollen nebeneinander auf demselben
Gerät installierbar sein, jede mit eigenem Namen, eigenem Logo und eigener App-ID, und das alles **ohne** dass jemand
Quellcode oder Bilder austauscht. Dieses Kapitel erklärt, wie das mit Flavors gelöst wird, was der Prototyp davon
zeigt und was erst im Zielbild kommt. Du lernst, wie die Android-Flavors in `build.gradle.kts` stehen, warum im Web ein
Speicher-Präfix nötig ist (`storagePrefix`), welche Befehle die drei Varianten bauen (Szenario 10) und wo der
Prototyp von der Spezifikation abweicht. Die Persistenz dahinter steht in [Kapitel 30](30-zustand.md), die Pipeline in
[Kapitel 90](90-build-pipeline.md).

## 1. Was eine Variante ausmacht
Im Bestand gibt es keine Varianten im Build. `android/app/build.gradle.kts` kennt keine `productFlavors`, hat eine feste
`applicationId` (`de.sman42.gc_wizard`), und Gold und Nightly unterscheiden sich über Name und Logo, die zur Laufzeit
aus dem Paketnamen abgeleitet werden ([`bestand.md`](../../bestand.md), P1). Das heißt: Wer einen Gold-Build will, muss
Dateien austauschen.

Der Neubau trennt zwei Dinge:

| Was | Wo es entschieden wird | Beispiel |
|---|---|---|
| Was **das Betriebssystem** sieht | native Konfiguration je Variante | App-ID, App-Name, Launcher-Logo |
| Was **der Dart-Code** sieht | ein Wert, der beim Build gesetzt wird | der Kanal `normal`, `gold` oder `nightly` |

Die Regel dazu lautet: Ein Variantenwechsel darf keine Quelltext- oder Bildänderung erfordern
([BUILD-004](../../spec/09-build-server.md)). Name, Logo und App-ID kommen aus nativen Flavor-Ressourcen
([BUILD-003](../../spec/09-build-server.md)).

```mermaid
%% caption: Eine Variante bestimmt zwei Dinge unabhängig voneinander. Das Betriebssystem liest die native Konfiguration, der Dart-Code liest den Kanal.
flowchart TB
  B["Build-Befehl mit Variante"] --> N["Native Konfiguration: App-ID, Name, Logo"]
  B --> D["Kanal für den Dart-Code"]
  N --> O["Betriebssystem: eigene App, eigener Datenbereich"]
  D --> P["Speicher-Präfix im Web"]
  O --> X["Installierbar neben den anderen Varianten"]
  P --> X
```

## 2. Android: Flavors in Gradle
Ein **Flavor** (englisch für „Geschmacksrichtung“) ist eine benannte Variante der Android-App, die Gradle
(das Android-Build-System) getrennt baut. Die drei Flavors liegen in einer **Dimension** namens `channel`. Der
Prototyp definiert sie in `packages/gcw_app/android/app/build.gradle.kts`:

```kotlin
// packages/gcw_app/android/app/build.gradle.kts
buildFeatures {
    resValues = true
}
flavorDimensions += "channel"
productFlavors {
    create("normal") {
        dimension = "channel"
        applicationId = "de.sman42.gc_wizard"
        resValue("string", "app_name", "GC Wizard")
    }
    create("gold") {
        dimension = "channel"
        applicationId = "de.sman42.gc_wizard_gold"
        resValue("string", "app_name", "GC Wizard Gold")
    }
    create("nightly") {
        dimension = "channel"
        applicationId = "de.sman42.gc_wizard_nightly"
        resValue("string", "app_name", "GC Wizard Nightly")
    }
}
```

Was passiert hier? Jeder Flavor hat eine eigene **`applicationId`**. Das ist die Kennung, unter der Android die
App führt. Zwei Apps mit verschiedenen IDs sind für das System zwei getrennte Apps: Sie lassen sich nebeneinander
installieren und haben jeweils einen **eigenen Datenbereich** (Sandbox). Die Tabs, der Verlauf und die Favoriten von Gold
vermischen sich also nicht mit denen von Normal ([BUILD-005](../../spec/09-build-server.md)). `resValue("string",
"app_name", …)` erzeugt beim Build eine Textressource `app_name`, die das Manifest einbindet:

```xml
<!-- packages/gcw_app/android/app/src/main/AndroidManifest.xml -->
<application
    android:label="@string/app_name"
    android:icon="@mipmap/ic_launcher">
```

So steht unter dem Icon je nach Flavor „GC Wizard“, „GC Wizard Gold“ oder „GC Wizard Nightly“. Der Quelltext ist für alle
drei derselbe.

Wichtig für Einsteiger: Sobald es Flavors gibt, **muss** jeder Flutter-Befehl für Android einen Flavor nennen
(`--flavor normal`). Ohne die Angabe weiß Gradle nicht, welche Variante gemeint ist. Das ist der Grund, warum im README
des Prototyps steht „Flavor ist Pflicht“.

### Das Logo
Das Launcher-Icon liegt im Prototyp einmal unter `android/app/src/main/res/mipmap-*`; **alle drei Flavors zeigen
denselben Icon**. Der Ordner `src` enthält nur `debug`, `main` und `profile`, keine Flavor-Ordner. Das
Zielbild nach [ADR-0022](../../adr/ADR-0022-native-varianten.md) legt das Icon je Flavor in
`android/app/src/<flavor>/res/mipmap-*`. Android bevorzugt beim Bauen die Ressource des Flavors vor der in `main`. So
legt man eine Variante an, ohne Code anzufassen: nur Dateien in einen Ordner stellen. Dieser Teil ist **nicht im
Prototyp umgesetzt** (siehe Abschnitt 8).

### iOS
Der Prototyp enthält keinen Ordner `ios/` und wurde nicht auf iOS geprüft ([`prototype/README.md`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/README.md)).
Nach ADR-0022 entsprechen den Android-Flavors drei Build-Konfigurationen mit eigenen Schemes, Bundle-IDs, Anzeigenamen und
`AppIcon`-Sets. Da es keinen macOS-Runner gibt, wird iOS manuell gebaut; der Verzicht ist zu dokumentieren
([CI-012](../../spec/14-build-pipeline.md)).

## 3. Der Kanal im Dart-Code
Warum braucht der Dart-Code überhaupt den Kanal, wenn Name und Logo nativ sind? Wegen des **Speichers im Web**.
Auf Android trennt die App-ID die Datenbereiche automatisch. Im Browser dagegen laufen Normal, Gold und Nightly unter
**derselben Adresse** (Origin) und teilen sich den `localStorage` des Browsers. Ohne Gegenmaßnahme würde Gold die
Tabs von Normal überschreiben. Die Gegenmaßnahme ist ein **Präfix** vor jedem Speicherschlüssel
([BUILD-020](../../spec/09-build-server.md)).

```dart
// packages/gcw_app/lib/src/flavor.dart
import 'package:flutter/services.dart' as services show appFlavor;

/// Kanal: `normal`, `gold` oder `nightly`.
String get appChannel =>
    services.appFlavor ??
    const String.fromEnvironment('APP_FLAVOR', defaultValue: 'normal');

/// Präfix für den Schlüsselraum; `normal` bleibt ohne Präfix.
String get storagePrefix => appChannel == 'normal' ? '' : '$appChannel/';
```

`services.appFlavor` ist der Wert von `--flavor` (Android, iOS). Im Web gibt es kein `--flavor`; dort ist er `null`,
und der Rückfall liest `--dart-define=APP_FLAVOR=gold` (BUILD-021, Web-Ausnahme). Ohne Angabe gilt `normal`. `storagePrefix` ist für Normal leer und sonst `gold/` oder `nightly/`. Das Präfix kommt genau an
einer Stelle zum Einsatz, in der Composition Root der App:

```dart
// packages/gcw_app/lib/src/services.dart
factory AppServices.standard() {
  final storage = PrefsKeyValueStore(prefix: storagePrefix);
  return AppServices(
    history: HistoryStore(storage),
    usage: UsageStore(storage),
    storage: storage,
    // ...
  );
}
```

Alle Stores (Verlauf, Nutzung, Favoriten, Tabs, Einstellungen) bekommen **denselben** `KeyValueStore`, und dieser hängt
das Präfix an jeden Schlüssel:

```dart
// packages/gcw_app/lib/src/prefs_key_value_store.dart
String _key(String key) => '$prefix$key';

@override
Future<String?> readString(String key) async =>
    (await _instance).getString(_key(key));

@override
Future<Set<String>> keys() async {
  final all = (await _instance).getKeys();
  if (prefix.isEmpty) return all;
  // Stores arbeiten mit unpräfixierten Schlüsseln (history., v1/...).
  return {
    for (final key in all)
      if (key.startsWith(prefix)) key.substring(prefix.length),
  };
}
```

Die Stores selbst wissen nichts vom Präfix. Sie sprechen mit dem Port `KeyValueStore` und schreiben `v1/tabs/index`;
im Browser landet daraus `gold/v1/tabs/index`. Die Methode `keys()` schneidet das Präfix wieder ab und blendet fremde
Schlüssel anderer Kanäle aus. Das ist das Prinzip einer Schnittstelle (Port): Der Rest der App bleibt unverändert,
nur der Adapter kennt die Plattform ([Kapitel 75](75-abhaengigkeiten.md)).

Im Bild: Drei Varianten, eine Origin, getrennte Schlüsselräume.

```mermaid
%% caption: Im Browser teilen sich die drei Varianten den lokalen Speicher. Das Präfix hält die Schlüsselräume auseinander.
flowchart TB
  N["Normal: APP_FLAVOR=normal"] --> N1["Schlüssel: v1/tabs/index"]
  G["Gold: APP_FLAVOR=gold"] --> G1["Schlüssel: gold/v1/tabs/index"]
  Y["Nightly: APP_FLAVOR=nightly"] --> Y1["Schlüssel: nightly/v1/tabs/index"]
  N1 --> L["localStorage derselben Origin"]
  G1 --> L
  Y1 --> L
```

Auf Android bleibt der Wert im Prototyp `normal`, **auch beim Gold-Build**, weil dort die App-ID die Trennung
übernimmt. Das steht so im Kommentar der Datei: „Android: Der Kanal steckt im Flavor (eigene App-ID/Sandbox); dort bleibt
dieser Wert `normal`“.

## 4. Befehle (Szenario 10: Gold und Nightly erzeugen)
Die Befehle laufen im Ordner `refactoring/arc/prototype/packages/gcw_app`, nachdem `./tool/setup.ps1` im Ordner
`refactoring/arc/prototype` gelaufen ist ([Kapitel 90](90-build-pipeline.md)).

| Ziel | Befehl | Quelle |
|---|---|---|
| Android starten (Emulator) | `flutter run --flavor normal -d emulator-5554` | `README.md` des Prototyps |
| Android Normal bauen (Debug) | `flutter build apk --debug --flavor normal` | `.woodpecker.yml` |
| Android Gold bauen (Debug) | `flutter build apk --debug --flavor gold` | `README.md`: ergibt `app-gold-debug.apk`, Paket `de.sman42.gc_wizard_gold` |
| Android Nightly bauen (Debug) | `flutter build apk --debug --flavor nightly` | nach demselben Muster abgeleitet, im Prototyp nicht gesondert belegt |
| Web Normal | `flutter build web` | `README.md`, `.woodpecker.yml` |
| Web Gold | `flutter build web --dart-define=APP_FLAVOR=gold` | Kommentar in `flavor.dart` |
| Web Nightly | `flutter build web --dart-define=APP_FLAVOR=nightly` | abgeleitet aus `flavor.dart` |

Die Ergebnisdatei einer APK liegt unter `packages/gcw_app/build/app/outputs/flutter-apk/`; für den Flavor `normal` heißt
sie `app-normal-debug.apk`, für die anderen entsprechend `app-gold-debug.apk` und `app-nightly-debug.apk`. Ein
Release-Build für Gold nennt die Spezifikation als `flutter build apk --flavor gold`
(Befehlstabelle in [`spec/09-build-server.md`](../../spec/09-build-server.md), Abschnitt 4). Im Prototyp signiert Gradle den
Release-Build mit dem Debug-Schlüssel (`signingConfig = signingConfigs.getByName("debug")`); das taugt nur zum Ausprobieren.
Echte Signierschlüssel liegen je Variante außerhalb des Repositorys ([ADR-0022](../../adr/ADR-0022-native-varianten.md),
[CI-016](../../spec/14-build-pipeline.md)).

Szenario 10 in Schritten:

1. Setup ausführen (einmal): `./tool/setup.ps1` im Ordner `prototype`.
2. In `packages/gcw_app` wechseln.
3. `flutter build apk --debug --flavor gold` aufrufen und warten. Der erste Android-Build lädt Gradle-Abhängigkeiten
   und dauert mehrere Minuten.
4. Die APK installieren. Auf demselben Gerät kann `app-normal-debug.apk` bereits installiert sein; Android führt beide.
5. Für das Web: `flutter build web --dart-define=APP_FLAVOR=gold` und das Verzeichnis `build/web` hosten.

Ohne Build prüft `gcw_app/test/flavor_config_test.dart` je Variante App-ID, App-Namen, Logo-Ressource und Web-Präfix
(`storagePrefixFor`) direkt aus `build.gradle.kts` und Manifest.

Angefasste Dateien: **keine**. Das ist der Sollwert des Auftrags für Szenario 10 und die Antwort auf
[BUILD-004](../../spec/09-build-server.md).

## 5. Eine vierte Variante anlegen
Technisch brauchst du dafür nur Konfiguration, keinen Code. Nach dem Muster des Prototyps ergänzt du
in `build.gradle.kts` einen weiteren `create("…")`-Block mit eigener `applicationId` und einem eigenen `app_name`
und baust mit `--flavor <name>`. Im Web genügt `--dart-define=APP_FLAVOR=<name>`; das Präfix entsteht automatisch aus
`storagePrefix`. Soll die Variante ein eigenes Logo haben, legst du die Bilder unter `src/<name>/res/mipmap-*` ab
(Zielbild nach ADR-0022). Aber: Die Spezifikation legt genau drei Flavors fest ([BUILD-001](../../spec/09-build-server.md));
eine vierte Variante wäre eine Änderung dieser Regel und gehört in eine Rücksprache mit den Maintainern.

## 6. Nightly und andere Kanal-Unterschiede
[ADR-0010](../../adr/ADR-0010-varianten-server.md) sieht für Nightly einen Kanal-Schalter vor (Update-Hinweise,
Beta-Kennzeichen). Im Prototyp gibt es nichts, was sich je nach Kanal anders **verhält**; er trennt nur Namen,
Kennung und Speicher. Falls später Code je nach Kanal unterschiedlich arbeiten soll, liest er den Wert `appFlavor`
(Abschnitt 3) und entscheidet in der Oberfläche oder in der Composition Root, nie im Kern. Der Kern kennt keine
Varianten.

## 7. Wie hängen Varianten mit der Server-Variante und der Pipeline zusammen?
Der Server ist keine vierte Flavor, sondern ein eigenes Programm im Paket `gcw_server`
([Kapitel 65](65-server.md)). Er hat keinen Kanal. Die Pipeline baut im Prototyp nur `--flavor normal` im
Android-Stage, weil sie damit belegt, dass die Flavor-Konfiguration auflösbar ist ([CI-011](../../spec/14-build-pipeline.md);
[Kapitel 90](90-build-pipeline.md)). Die Spezifikation verlangt, dass die drei Flavors auflösbar sind und Tags die
Artefakte erzeugen.

## 8. Abweichungen zwischen Spezifikation, ADR und Prototyp
Bei Widerspruch gilt die Spezifikation. Der Prototyp ist ein Beleg, kein fertiger Build.

| Punkt | Spezifikation und ADR | Prototyp |
|---|---|---|
| App-IDs ([BUILD-002](../../spec/09-build-server.md)) | `de.sman42.gc_wizard`, `de.sman42.gc_wizard_gold`, `de.sman42.gc_wizard_nightly` | `de.sman42.gc_wizard`, `de.sman42.gc_wizard_gold`, `de.sman42.gc_wizard_nightly` |
| Quelle des Kanals ([BUILD-003, BUILD-021](../../spec/09-build-server.md)) | Flutters `appFlavor`; `--dart-define` nur für `BASE_URL`, nie für den Kanal | Flutters `appFlavor`; nur im Web (kein `--flavor`) Rückfall auf `--dart-define=APP_FLAVOR` (BUILD-021, Web-Ausnahme) |
| Web-Präfix ([BUILD-020](../../spec/09-build-server.md)) | `normal/`, `gold/`, `nightly/` | `normal` hat **kein** Präfix, `gold/` und `nightly/` ja |
| Logo je Flavor ([ADR-0022](../../adr/ADR-0022-native-varianten.md)) | `src/<flavor>/res/mipmap-*`, iOS `AppIcon`-Sets | ein gemeinsames Icon; kein iOS |
| Web-Name und -Logo (ADR-0022) | über `--dart-define` oder `manifest.json` | `web/manifest.json` ist die unveränderte Flutter-Vorlage (`gcw_app`) |
| ADR-0010 | nennt `dart-define` für `APP_ID`, `APP_NAME`, `APP_LOGO`, `CHANNEL` | überholt durch ADR-0022, das die native Konfiguration vorsieht |
| Nightly-Kanalschalter | Update-Hinweise, Beta-Kennzeichen | nicht vorhanden |

Die Namespace-Zeile in der Gradle-Datei (`namespace = "com.example.gcw_app"`) ist die Flutter-Vorlage und nicht die
`applicationId`. Beide sind unabhängig: Der Namespace benennt den Kotlin-Quellcode, die `applicationId` die installierte App.

## 9. Häufige Fehler
| Fehler | Richtig |
|---|---|
| `flutter build apk` ohne `--flavor`. | Immer `--flavor normal`, `gold` oder `nightly` angeben. |
| Der Kanal wird im Kern abgefragt. | Der Kern kennt keine Varianten. Nur App und Composition Root lesen `appFlavor`. |
| Im Web wird das Präfix im Store jedes Features einzeln ergänzt. | Das Präfix steht an **einer** Stelle, im `PrefsKeyValueStore`. |
| Für Gold wird ein Bild im Quelltext ersetzt. | Bilder je Flavor in `src/<flavor>/res`, nie `main` überschreiben. |
| Debug-Schlüssel für ein veröffentlichtes Release. | Eigene Signierschlüssel außerhalb des Repositorys ([CI-016](../../spec/14-build-pipeline.md)). |

## 10. Verweise
Persistenz und Schlüsselschema: [Kapitel 30](30-zustand.md). Web-Auslieferung und Deeplinks: [Kapitel 35](35-navigation.md).
Pipeline und Befehle: [Kapitel 90](90-build-pipeline.md). Anforderung: [P1](../../anforderungen.md).
