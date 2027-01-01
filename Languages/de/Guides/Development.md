# Entwicklung

[Alle Anleitungen](README.md) · [Erstellen und testen](#build-and-test) · [Übersetzung](#translating-the-app) · [AirMini](#checking-airmini-bluetooth-compatibility) · [Client-API](#client-api) · [Überprüfliste](Review.md)

<a name="build-and-test"></a>

## Erstellen und testen

Öffnen Sie OpenSnooze.xcodeproj in Xcode. Die App verwendet HealthKit. Die iOS-App und die Widget-Erweiterung verwenden group.com.swiftyspiffy.OpenSnooze. Die integrierte Watch-App hat die Bundle-ID com.swiftyspiffy.OpenSnooze.watchkitapp und benötigt ein eigenes Signaturprofil für die Verteilung. XcodeGen generiert das Projekt aus project.yml neu, wenn sich die Dateiliste oder die Build-Einstellungen ändern. Nur synthetische Daten gehören in dieses Repository.

Die englischen Abbildungen nutzen dieselben SwiftUI-Ansichten wie die App. Nach Änderungen an einem Beispiel den Befehl aus [RenderExamples.swift](../../../Guides/RenderExamples.swift) auf einem Mac ausführen und die aktualisierten Bilder einchecken.

```sh
swift test
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

Wir haben das AirSense Bluetooth-Protokoll und den Zusammenfassungs-Decoder von Marcelo Oliveira de Araujo angepasst, der unter einer MIT-Lizenz [hass-resmed-airsense Projekt](https://github.com/maroliar/hass-resmed-airsense/tree/01dae572e9fe0732905e11427fed826266f91354) steht. Die OpenSnooze Swift-Implementierung verwendet BigInt 6.0.1, CryptoKit, CommonCrypto und Security. Weitere Informationen finden Sie unter [Hinweise von Drittanbietern](../../../App/AirSenseNotices.txt). Die Tests verwenden synthetische Paare, verschlüsselte Datenpakete, Sitzungsänderungen, wiederhergestellten Überwachungsstatus und Zusammenfassungsfragmente. Übertragen Sie niemals echte Pairing-Informationen oder Therapieaufzeichnungen.

Wir haben den Transcend Micro-Leser in Swift entwickelt, unter Verwendung von [sjbowden's öffentliche Protokollnotizen](https://github.com/sjbowden/transcend-mini-CPAP/blob/main/PROTOCOL.md). Keiner der Bluetooth-Leser verwendet ein Hersteller-SDK.

Die Datenverarbeitung wurde mit einer lokalen HMS-CPAP 9.1.1-Instanz getestet, die mit synthetischen Sitzungsdaten gefüllt wurde, sowie mit myAir-Kontoarchiven im ZIP-Format, PDF- und JSON-Berichten und Aufzeichnungen von Transcend Micro. Direkte Bluetooth-Verbindungen, die Integration mit HealthKit, die Aktualisierung von Widgets und die Benachrichtigungsübermittlung müssen auf einem registrierten Gerät getestet werden.

<a name="translating-the-app"></a>

## Übersetzen der App

Die App, die Watch-App und die Widgets teilen [Localizable.xcstrings](../../../Localization/Localizable.xcstrings). Die iOS-App verwendet außerdem [InfoPlist.xcstrings](../../../Localization/InfoPlist.xcstrings) für Berechtigungsabfragen und [AppShortcuts.xcstrings](../../../Localization/AppShortcuts.xcstrings) für Siri-Befehle.

Verwenden Sie SwiftUI-Stringliterale oder `String(localized:)` für vollständige Phrasen. Achten Sie darauf, dass Bezeichner, Exportfelder und Ereignisnamen stabil bleiben. Für Beschriftungen, die von gespeicherten Werten abgeleitet sind, fügen Sie einen manuellen Eintrag hinzu und verwenden Sie `localizedTitle` oder `localizedLabel` an der Stelle, an der sie angezeigt werden. Überprüfen Sie den Kontext, bevor Sie Begriffe wie "Leck", "Druck" und "Sitzung" übersetzen. Die anfänglichen Übersetzungen wurden maschinell unterstützt und müssen von einem Muttersprachler überprüft werden.

Integrieren Sie dies in Xcode, um neue Zeichenketten zu extrahieren. Führen Sie diese Prüfungen vom Stammverzeichnis des Projekts mit Python 3.9 oder einer neueren Version aus.

```sh
python3 tools/localization/validate_catalog.py
python3 -m unittest discover -s tools/localization
```

Um die vom Compiler extrahierten Zeichenketten und die Übersetzungen in allen drei integrierten Paketen zu überprüfen, fügen Sie `-derivedDataPath build` zur Debug-Simulator-Build-Konfiguration oben hinzu und führen Sie dann Folgendes aus:

```sh
python3 tools/localization/validate_catalog.py \
    --stringsdata-root build/Build/Intermediates.noindex/OpenSnooze.build \
    --app build/Build/Products/Debug-iphonesimulator/OpenSnooze.app
```

Ein optionales Entwickler-Tool listet nicht übersetzte UI-Texte mit `python3 tools/localization/translate_catalog.py` auf. Fügen Sie `--language es --write` hinzu, um fehlende spanische Texte mithilfe einer lokalen Ollama-Instanz zu erstellen, die `translategemma:12b` ausführt. Überprüfen Sie die Entwürfe in Xcode, bevor Sie sie als übersetzt markieren. Behandeln Sie Pluralformen, Berechtigungsabfragen und Siri-Phrasen separat. Die App verwendet ausschließlich mitgelieferte Übersetzungen.

<a name="checking-airmini-bluetooth-compatibility"></a>

## Überprüfung der Bluetooth-Kompatibilität von AirMini

Bei einer Debug-Version wählen Sie **Einstellungen → Geräte → AirMini → Überprüfung der Kompatibilität Bluetooth**. Die Version für den App Store bietet Screenshots, eine Bedienungsanleitung und die Möglichkeit, Dateien zu importieren. Diese optionale Funktion verwendet Core Bluetooth. Sie kann keine Daten von vergangenen Nächten importieren.

1. Nach Ihrer Behandlung lassen Sie das Gerät AirMini eingeschaltet. Behalten Sie eine bestehende Bluetooth-Verbindung in den Einstellungen bei. Andernfalls drücken Sie den Bluetooth-Button des AirMini und suchen Sie nach dem blinkenden blauen Licht.
2. Tippen Sie auf **Finden Sie meine AirMini**. Wählen Sie nur ein Gerät aus, das Sie erkennen. Wenn der Name aus sechs Ziffern besteht, vergleichen Sie diese mit dem Ende der Seriennummer. Andere ResMed-Geräte können ebenfalls angezeigt werden. Brechen Sie alle unerwarteten Aufforderungen zur Geräteverbindung ab.
3. OpenSnooze listet die Dienste und charakteristischen Eigenschaften auf, die für iOS sichtbar sind, und schließt dann seine eigene Verbindung. Es sendet keine Befehle an das Gerät und liest keine charakteristischen Werte oder abonniert keine Updates. **Technische Details anzeigen** zeigt den genauen Text, der über **Teilen Sie die Kontrollergebnisse** verfügbar ist. Das Teilen ist optional. Der Bericht enthält die verwendete Entdeckungsmethode, die UUIDs der Dienste und charakteristischen Eigenschaften sowie deren Eigenschaften. Er enthält keine Namen, Geräteidentifikatoren, Werbeanzeigen oder Schlafdaten.

[AirMini-Bedienungsanleitung, Seiten 27–28](https://document.resmed.com/en-us/documents/products/machine/airmini/user-guide/airmini_user-guide_amer_eng.pdf#page=27) listet das Radio- und GATT-Protokoll BT121 auf. [Apple unterstützt GATT sowohl über Classic als auch über LE](https://developer.apple.com/videos/play/wwdc2019/901/). Bekannte [AirMini-Anwendungen](https://github.com/ananthb/airsupply/blob/main/docs/protocol.md)-Geräte verwenden entweder serielle Bluetooth-Verbindungen oder iAP2 zur Übertragung von Therapiedaten. Es gibt derzeit keine verifizierte Zuordnung von GATT-Charakteristiken zu Therapierecord-Daten.

Die Prüfung sucht nach in der Nähe befindlichen Anzeigen und Systemverbindungen, die zu den ausgewählten Diensten passen. [FD56](https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Assigned_Numbers/out/en/index-en.html) identifiziert ResMed. [1A700001](https://github.com/plusmalias/rfwatch/blob/60abc7f6fcdc7b0f0e523eefb97a1b124aaf049c/core/src/main/resources/devices/uuid128.tsv#L125) ist ein nicht verifizierter Hinweis aus der Community. Keiner der beiden identifiziert ein bestimmtes Modell. Eine Kombination aus Schreib- und Benachrichtigungs-/Anzeigefunktion in einem nicht standardmäßigen Dienst erfordert eine Untersuchung, kann aber keine Protokollkompatibilität feststellen. Eine negative Prüfung ist nicht aussagekräftig, da iOS Dienste filtern kann und die Prüfung unbekannte Gerätenamen überspringt.

## AirMini Bluetooth – Entwicklungsversion

Das Standardprojekt schließt das Protokoll für das AirMini-Zubehör und dessen SDK-Abhängigkeiten aus. Für lokale Hardwaretests erstellen Sie ein separates Projekt mit `xcodegen generate --spec project-airmini.yml` und verwenden Sie das OpenSnooze-Schema in OpenSnoozeAirMini.xcodeproj mit der Option "Debug" ausgewählt. Verwenden Sie das Standardprojekt für die Verteilung über TestFlight und den App Store. [Die Dokumentation von Apple für externe Geräte](https://developer.apple.com/documentation/externalaccessory) erläutert die Herstellerautorisierung. Bestätigen Sie die MFi-Zertifizierung von ResMed und prüfen Sie die Informationen zur Verschlüsselung, bevor Sie die Unterstützung für Zubehör bereitstellen.

Das Entwicklungsprojekt verwendet [AirMiniKit](https://github.com/psychoticbeef/AirMiniKit) 0.1.0 und [libairmini](https://github.com/psychoticbeef/libairmini) über iOS External Accessory und com.resmed.rpc. Weitere Informationen finden Sie in [Lizenzen](../../../AirMiniDevelopment/AirMiniNotices.txt). OpenSnooze verwendet die Transport- und Geräte-Schnittstellen direkt. Es speichert die Wiederverbindungs-Schlüssel im lokalen Schlüsselbund, wenn eine stabile Geräte-Kennung verfügbar ist. Es speichert weder den vierstelligen Schlüssel noch die Rohdaten.

Nach einer Sitzung schließen Sie die AirMini-App, öffnen Sie **AirMini → Lesen über Bluetooth**, drücken Sie den Bluetooth-Knopf des Geräts und wählen Sie es im iOS-Auswahlmenü aus. Bei der ersten Verbindung geben Sie die vier Ziffern ein, die sich auf der Rückseite des Geräts befinden ([Die iOS-Anleitung von ResMed](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=8)). Lassen Sie den Bildschirm geöffnet. OpenSnooze fordert bis zu 30 Tage an Maskendaten, Atemdaten, Druck- und Leckdaten pro Minute an. Es trennt die Verbindung vor der Überprüfung und verwirft abgebrochene Übertragungen. Es werden keine Therapieeinstellungen angezeigt.

## Client-API

Nur Release-Archive mit dem offiziellen OpenSnooze-Team und der zugehörigen Bundle-ID können die Produktions-API verwenden. In Entwicklungsbuilds, Simulatoren und Forks mit eigenen Signiereinstellungen bleiben anonyme Zähler deaktiviert und Feedback lässt sich nur in der Vorschau anzeigen. Zum lokalen Testen des Versands dient der Testtransport in `SupportTests.swift`.

Der Dienst wird separat unter opensnooze.app verwaltet. Beide Anfragen verwenden JSON über HTTPS, ohne Cookies, Anmeldedaten, persistente Client-Identifikatoren oder Weiterleitungen. Eine erfolgreiche Antwort muss HTTP 204 oder eine 2xx-Antwort mit `{"accepted":true}` sein. Andere Antworten, einschließlich HTML, werden als nicht bestätigt betrachtet. Eine 413-Antwort fordert den Absender auf, den Bericht zu verkürzen oder das Bild zu entfernen.

| POST-Endpunkt | Körper |
| --- | --- |
| `https://opensnooze.app/api/metrics` | `version`, `build` und `counts` mit nicht-null-Summen für `launches`, `samplesOpened`, `importsSaved` und `errors`, sowie 17 Bildschirminformationen und 11 Problemkategorien, die in `AppCount` definiert sind. Die Zählwerte werden im Speicher gebündelt und für maximal eine Minute gespeichert, bevor sie im Hintergrund gelöscht werden. Fehlgeschlagene Bündel werden verworfen. |
| `https://opensnooze.app/api/feedback` | `category` (Problem, Idee, Frage, Sonstiges) und `message`. Ein bekanntes Problem kann ohne Eingabe versendet werden. Für Antworten fügen Sie bitte nur `email` hinzu. Ohne E-Mail sind die optionalen Felder `context` (Bildschirm, Problem), `app` (Version, Build, System), `recentScreens`, `developerLogs` (bis zu 2.000 überprüfte Schritte), `logs` (überprüfte Diagnoseereignisse mit verstrichener Zeit, korrigierte Bezeichnungen, Zieltyp, HTTP-Status, Netzwerkfehlercode und Wiederholungsverzögerung) und `screenshotJPEG` (Base64, bis zu 1600 Pixeln in der langen Seite und 3 MB vor der Kodierung). |

Der Dienst verwendet die Netzwerkadresse im Speicher zur Geschwindigkeitsbegrenzung. Er speichert nur tägliche Nutzungsstatistiken für 365 Tage, gruppiert nach Version und Build für die ursprünglichen vier Zähler und über alle Builds für jede neue Kategorie. Rückmeldungen werden separat gespeichert und nach 90 Tagen gelöscht. Überprüfen Sie die Datenschutzerklärungen der App im Hinblick auf diese Abläufe, bevor die App veröffentlicht wird. Das mitgelieferte Datenschuttdokument protokolliert die Verwendung von App-Einstellungen. Die Tests verwenden einen simulierten Datentransport und synthetische Daten.

[Alle Anleitungen](README.md)

---

<p align="center">
  <a href="../../../Guides/Development.md">English</a>&nbsp; <a href="../../bg/Guides/Development.md">Български</a>&nbsp; <strong>Deutsch</strong>&nbsp; <a href="../../es/Guides/Development.md">Español</a>&nbsp; <a href="../../fr/Guides/Development.md">Français</a>&nbsp; <a href="../../it/Guides/Development.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Development.md">日本語</a><br>
  <a href="../../ko/Guides/Development.md">한국어</a>&nbsp; <a href="../../pt/Guides/Development.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Development.md">Русский</a>&nbsp; <a href="../../fi/Guides/Development.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Development.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Development.md">简体中文</a>
</p>
