# ADR-0037: API-Tokens (öffentlicher Client-Token)

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Ersetzt durch ADR-0043 (Vorschlag)   Klasse: B   Datum: 2026-12-01 (gekürzt 2026-12-02)
Betrifft: Q1, Q4, U4, P4, P5

## Entscheidung

Ersetzt durch [ADR-0043](ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md) (Maintainer-Review
2026-12-02). Alles, was Nutzer eingeben, ist öffentlich; ein `SecretStore`, ein Keystore-Adapter und
die Klassifizierung „geheimer Wert“ entfallen. Übrig bleibt eine Regel zum Mapbox-Token:

- Der Mapbox-Token ist ein **öffentlicher Client-Token** (`pk.…`), per Build-Konfiguration
  (`--dart-define`) einkompiliert, nicht exportiert, nicht in den Einstellungen gespeichert.
- Es darf nur ein öffentlicher Token (`pk.`) einkompiliert werden, ein geheimer (`sk.`) nie.
- Der Token sollte beim Anbieter auf URL/Bundle eingeschränkt sein; Rotation geschieht im Anbieter,
  ohne App-Änderung am Code (neue Build-Konfiguration).

## Kontext

Der Bestand hat einen Mapbox-Token im Build und einen API-Key als Pref (`EAN_DEFAULT_OPENGTIN_APIKEY`).
Der frühere Entwurf führte dafür einen `SecretStore` ein; die Maintainer verwerfen das (ADR-0043).

## Konsequenzen

- Keine Abhängigkeit `flutter_secure_storage`, kein Wrapper `SecureSecretStore`.
- Regeln: STATE-027 (neu gefasst), STATE-024/026/028 ENTFALLEN (siehe ADR-0043), BUILD-023.

## Umkehrbarkeit

Siehe ADR-0043 („Spätere Idee: Nutzer-API-Schlüssel“).
