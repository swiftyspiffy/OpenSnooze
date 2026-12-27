# Hilfe zu OpenSnooze

<p align="center">
  <a href="../../SUPPORT.md">English</a>&nbsp; <a href="../bg/SUPPORT.md">Български</a>&nbsp; <strong>Deutsch</strong>&nbsp; <a href="../es/SUPPORT.md">Español</a>&nbsp; <a href="../fr/SUPPORT.md">Français</a>&nbsp; <a href="../it/SUPPORT.md">Italiano</a>&nbsp; <a href="../ja/SUPPORT.md">日本語</a><br>
  <a href="../ko/SUPPORT.md">한국어</a>&nbsp; <a href="../pt/SUPPORT.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/SUPPORT.md">Русский</a>&nbsp; <a href="../fi/SUPPORT.md">Suomi</a>&nbsp; <a href="../uk/SUPPORT.md">Українська</a>&nbsp; <a href="../zh-Hans/SUPPORT.md">简体中文</a>
</p>

[OpenSnooze](../README.de.md) · [Kompatibilität](COMPATIBILITY.md) · [Anleitungen](Guides/README.md) · [Datenschutz](PRIVACY.md)

Für eine schrittweise Anleitung in der App, öffnen Sie **Einstellungen → Anleitungen**. Wenn Sie sich noch auf dem Begrüßungsbildschirm befinden, tippen Sie auf **Hilfe & Feedback**.

## Eine fehlende Nacht finden

1. Öffnen Sie **Einstellungen → Geräte → Nächte anzeigen von** und wählen Sie **Alle Geräte**.
2. Überprüfen Sie das Datum, an dem Sie ins Bett gegangen sind, sowie das Datum, an dem Sie aufgewacht sind. Eine Sitzung, die über Mittag hinausging, kann unter dem früheren Datum als eine Nacht angezeigt werden.
3. Für AirSense 11: Warten Sie, bis die Therapie beendet ist. Öffnen Sie **Einstellungen → Geräte → AirSense 11**, tippen Sie **Letzte 14 Tage auslesen** und überprüfen Sie die Daten. Tippen Sie dann **Nächte speichern**.

[Überprüfen Sie den Zeitpunkt des letzten erfolgreichen Speichervorgangs](Guides/Daily.md#missing-night) · [Richten Sie automatische Speicherfunktionen ein](Guides/Machines.md#airsense-11-pairing) · [Synchronisieren Sie ein iPhone und ein iPad](Guides/Devices.md#sync-iphone--ipad)

## Verbinden Sie ein Gerät

- **AirSense 11.** Tippen Sie **AirSense suchen** an und wählen Sie Ihr Gerät aus. Die Kopplung kann eine bestehende Bluetooth-Verbindung ersetzen. Wenn Sie wechseln möchten, geben Sie alle vier Ziffern des Geräts ein, einschließlich eventueller führender Nullen. [Anleitung zur Geräteverbindung](Guides/Machines.md#airsense-11-pairing)
- **Transcend Micro.** Nach der Therapie schließen Sie MySleepDash und lassen Sie das Gerät weiterhin am Stromnetz angeschlossen. Grün bedeutet, dass ein anderes Gerät verbunden ist. Wenn die Anzeige weiß ist, drücken Sie kurz den Bluetooth-Knopf. Wenn die Anzeige blau wird, tippen Sie auf **Micro suchen**. [Überprüfen Sie die Verbindungsmöglichkeiten](COMPATIBILITY.md#transcend-micro)
- **AirMini.** Synchronisieren Sie zuerst mit der AirMini-App. Wählen Sie ein Datum im Dashboard aus, machen Sie einen Screenshot, der den Wert und alle vier Zeilen zeigt, und wählen Sie dann **AirMini** in OpenSnooze. [Überprüfen und speichern Sie eine Nachtaufnahme](Guides/Machines.md#airmini)
- **HMS-CPAP oder CpapDash.** Verwenden Sie die direkte HTTPS-Serveradresse mit einem Zertifikat, dem Ihr Gerät vertraut. Weiterleitungen und Links vom Home Assistant Ingress funktionieren nicht. [Importanzerweisungen](Guides/Machines.md#getting-data-in)

## Importieren Sie einen myAir-Bericht

<a name="myair-account-zip"></a>

### ZIP-Archiv des myAir-Kontos

Fordern Sie eine Kopie Ihrer Kontodaten von myAir an. Speichern Sie die ursprüngliche ZIP-Datei im Ordner "Dateien" und belassen Sie sie im ZIP-Format. In OpenSnooze wählen Sie **Einstellungen → Berichte & Dateien → Aus Dateien importieren**, wählen Sie die ZIP-Datei aus und überprüfen Sie die Daten. Wenn das Archiv beschädigt ist oder passwortgeschützt ist, fordern Sie einen neuen Export an.

<a name="myair-sleep-therapy-pdf"></a>

### Therapiebericht aus myAir als PDF

In einem Browser melden Sie sich bei myAir an und öffnen **Bibliothek → Schlaftherapie-Bericht**. Speichern Sie die ursprüngliche, einseitige PDF-Datei in Ihrem Ordner "Dateien". Wählen Sie **Aus Dateien importieren** in OpenSnooze. Scans, Screenshots, ausgedruckte Kopien und gesperrte PDFs funktionieren nicht.

**Falsche Datei ausgewählt?** Verwenden Sie **Einstellungen → Berichte & Dateien → Letzten Import rückgängig machen**, bevor Sie die App schließen oder gespeicherte Maschineneinstellungen ändern. [Erfahren Sie, was jede Formatoption beinhaltet](COMPATIBILITY.md#which-files-can-i-open)

## Erhalten Sie Hilfe zu einer bestimmten Funktion

- [Verstehen Sie den täglichen Wert und die Diagramme](Guides/Nights.md)
- [Messwerte für die Morgenmitteilung auswählen](Guides/Daily.md#morning-notification)
- [Verbinden Sie Home Assistant](Guides/HomeAssistant.md#connect-once) oder [Fehlerbehebung bei einer verpassten Routine](Guides/HomeAssistant.md#trace-a-missed-routine)
- [Überprüfen Sie die Tailscale-Einstellungen, wenn Home Assistant startet, aber keine Updates angezeigt werden](Guides/HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)
- [Ändern Sie die App-Sprache oder machen Sie den Text leichter lesbar](Guides/Devices.md#appearance)
- [Sichern Sie Ihre Berichte oder stellen Sie sie wieder her](Guides/Daily.md#backup-and-restore)
- [Funktionsfreigabe und Löschen gespeicherter Daten](PRIVACY.md#your-reports-and-devices)

## Kontaktieren Sie den Entwickler

Wählen Sie **Hilfe & Feedback → Feedback senden** oder tippen Sie auf **Problem melden**, nachdem ein Fehler aufgetreten ist. Geben Sie Ihre App-Version, die Schritte, die Sie unternommen haben, und das Ergebnis an. Sie können auch den [Feedback-Formular](https://opensnooze.app/feedback)-Button verwenden oder eine E-Mail an [swiftyspiffy@gmail.com](mailto:swiftyspiffy@gmail.com) senden.

**Schützen Sie Ihre persönlichen Daten.** Bitte lassen Sie Gesundheitsdaten, Berichte, Seriennummern, Passwörter, Pairing-Codes und Webhook-Adressen weg. Vermeiden Sie das Veröffentlichen von Protokolldateien oder Screenshots in öffentlichen GitHub-Issues.

Mit oder ohne E-Mail-Antwort können Sie technische Details, Protokolle, Screenshots und Videos hinzufügen. Wenn Sie eine Antwort wünschen, wird Ihre Adresse zusammen mit allen ausgewählten Inhalten gespeichert. Bis zu 10 Anhänge, davon höchstens 2 Videos von je 15 Sekunden. Prüfe Bild und Ton auf private Informationen. [optionale Protokolle](Guides/Privacy.md#help-and-feedback) [Wie Feedback verarbeitet wird](PRIVACY.md#diagnostics-and-feedback)
