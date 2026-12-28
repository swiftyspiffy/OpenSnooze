# Kompatibilität mit OpenSnooze

<p align="center">
  <a href="../../COMPATIBILITY.md">English</a>&nbsp; <a href="../bg/COMPATIBILITY.md">Български</a>&nbsp; <strong>Deutsch</strong>&nbsp; <a href="../es/COMPATIBILITY.md">Español</a>&nbsp; <a href="../fr/COMPATIBILITY.md">Français</a>&nbsp; <a href="../it/COMPATIBILITY.md">Italiano</a>&nbsp; <a href="../ja/COMPATIBILITY.md">日本語</a><br>
  <a href="../ko/COMPATIBILITY.md">한국어</a>&nbsp; <a href="../pt/COMPATIBILITY.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/COMPATIBILITY.md">Русский</a>&nbsp; <a href="../fi/COMPATIBILITY.md">Suomi</a>&nbsp; <a href="../uk/COMPATIBILITY.md">Українська</a>&nbsp; <a href="../zh-Hans/COMPATIBILITY.md">简体中文</a>
</p>

[OpenSnooze](../README.de.md) · [Anleitungen](Guides/README.md) · [Hilfe](SUPPORT.md) · [Datenschutz](PRIVACY.md)

Sie benötigen ein iPhone oder iPad mit iOS oder iPadOS 18 oder einer neueren Version. Die optionale Apple Watch-App benötigt ein gekoppeltes iPhone und watchOS 11 oder eine neuere Version. Um die App ohne ein Gerät zu testen, wählen Sie **Beispieldaten ansehen** auf dem Willkommensbildschirm.

## Welche Geräte kann ich verwenden?

### ResMed AirSense 11

[Verbinden Sie das Gerät per Bluetooth](Guides/Machines.md#airsense-11-pairing) Ermöglicht das Anzeigen von Daten für bis zu 14 Tage oder speichert automatisch neue Nachtdaten. Während der Verbindung stehen Live-Updates zur Verfügung.

**Verwenden Sie bereits myAir oder Home Assistant über Bluetooth?** Das Verbinden Ihres AirSense 11 mit OpenSnooze kann diese bestehende Verbindung ersetzen. Nur das Scannen lässt die Verbindung unverändert. Um Ihre bestehende Verbindung beizubehalten, importieren Sie eine Datei oder verwenden Sie Ihren vorhandenen HMS-CPAP-Server.

Die Zusammenfassungen für das AirSense 11-Gerät enthalten Informationen zur Nutzung, Maskenlebensdauer, Druck, Leckage und Ereignissen pro Stunde, sofern verfügbar. OpenSnooze kann [eine Punktzahl schätzen](Guides/Nights.md#opensnooze-estimate) diese Daten auswerten. Um Diagramme während zukünftiger Sitzungen zu erfassen, aktivieren Sie **Live-Messwerte** und **Nachtdiagramme speichern**.

### Philips DreamStation 2

[Experimenteller Bluetooth-Modus](Guides/Machines.md#dreamstation-2) · Auf dem iPhone, iPad oder Mac können Sie nach der Therapie abgeschlossene Sitzungen auslesen. Die Funktion ist experimentell und zeigt keine Live-Daten. Beim Koppeln kann die Verbindung zu DreamMapper oder einem anderen Gerät ersetzt werden. Sie können ohne Kopplung suchen.

Sitzungsübersichten sind erforderlich, Details sind optional. Bei einem nicht unterstützten Nutzungsdatensatz stoppt das Auslesen.

### Transcend Micro

[Lesen Sie abgeschlossene Sitzungen über Bluetooth](Guides/Machines.md#getting-data-in) nach der Therapie. Die Firmware Ihres Geräts bestimmt, welche Messwerte verfügbar sind. Live-Updates während der Sitzung sind nicht verfügbar.

### ResMed AirMini

Die minütlichen Leckagewerte über Bluetooth werden von L/s in L/min umgerechnet. Vergleiche dieselbe Nacht mit dem Originalbericht. Für JSON-Dateien ohne Einheitenangabe wird weiterhin L/min angenommen.

[Nutzungsprotokoll importieren](Guides/Machines.md#experimental-usage-log) Die Datei kann Seriennummern enthalten. Sie wird lokal gelesen. Bis zu 30 Tage werden unterstützt. Bislang nur mit Beispieldaten getestet.

[Importieren Sie einen Screenshot des englischen Dashboards](Guides/Machines.md#airmini), geben Sie die Werte selbst ein oder verwenden Sie eine "airmini-sync" JSON-Datei. Auf iPhone und iPad können Sie nach der Therapie versuchsweise Daten vom AirMini über Bluetooth auslesen, wenn iOS den Zugriff erlaubt. Es gibt keine Live-Daten.

### HMS-CPAP und CpapDash

[Verbinden Sie sich über HTTPS mit Ihrem Server](Guides/Machines.md#getting-data-in) Für bis zu 365 tägliche Zusammenfassungen und 90 detaillierte Nachtaufzeichnungen. Live-Updates funktionieren nur, während **Diese Sitzung ansehen** geöffnet ist und der Bildschirm aktiv ist.

<a name="which-files-can-i-open"></a>

## Welche Dateien kann ich öffnen?

Wählen Sie **Aus Dateien importieren** auf dem Begrüßungsbildschirm oder unter **Einstellungen → Berichte & Dateien**. Überprüfen Sie die Daten und das Zielgerät, bevor Sie speichern.

- **[ZIP-Archiv des myAir-Kontos](SUPPORT.md#myair-account-zip)** enthält tägliche Zusammenfassungen, Werte, Informationen zur Maske, erreichte Ziele und verfügbare Daten zu Leckagen und Atemereignissen. Es werden keine individuellen Zeitpunkte von Ereignissen angezeigt.
- **[Therapiebericht aus myAir als PDF](SUPPORT.md#myair-sleep-therapy-pdf)** Enthält gedruckte Zusammenfassungen. OpenSnooze schätzt bis zu 365 Nutzungstage und 30 Ereignistage pro Stunde anhand der Diagramme. Verwenden Sie das originale, einseitige PDF-Dokument in englischer Sprache.
- **[myAir JSON](Guides/Machines.md#getting-data-in)** Importiert die nächtlichen Aufzeichnungen in kompatiblen Version 1-Berichten.
- **[AirMini JSON](Guides/Machines.md#airmini)** Eine Datei von einem airmini-sync `sleep_data.json`-Gerät kann Sitzungszeiten, Atemereignisse, Druckwerte und Leckagen enthalten.
- **[JSON oder CSV aus OpenSnooze](Guides/Daily.md#backup-and-restore)** Stellt einen gespeicherten Bericht mit den verfügbaren Details aus einer JSON-Datei oder den täglichen Gesamtergebnissen aus einer CSV-Datei wieder her. Die PDF-Datei des Behandlungsprotokolls dient zum Weiterleiten.

## Was kann ich noch anschließen?

- [Apple Health](Guides/Daily.md#sleep-stages) Fügt Schlafphasen zu einer gespeicherten Nacht hinzu, wenn sich die Zeiträume überschneiden. Es kann selbstständig keinen CPAP-Bericht erstellen.
- [Nähere Synchronisierung](Guides/Devices.md#sync-iphone--ipad) Ermöglicht es, dass ein iPhone und ein iPad gespeicherte Berichte austauschen, ohne dass beide Geräte mit derselben Maschine verbunden werden müssen.
- [Home Assistant](Guides/HomeAssistant.md) und [MQTT, Node-RED und n8n](Guides/Workflows.md) können ausgewählte Messwerte oder Ereignisse empfangen. Live-Übertragungen erfordern eine aktive Datenquelle. Die Übertragung kann verzögert oder unterbrochen werden.

Für andere Modelle oder Dateitypen, tippen Sie auf **Vorschlagen** unter **Unterstützte Geräte** oder **Unterstützte Apps & Dateien** auf dem Startbildschirm. Für gerätespezifische Hilfe, siehe [Herstellerhandbücher](Guides/Hardware.md).
