# Geräte und Einstellungen

[Alle Anleitungen](README.md) · [Nähere Synchronisierung](#sync-iphone--ipad) · [iPhone Duo](#iphone-duo) · [Apple Watch und Widgets](#apple-watch-widgets-and-shortcuts) · [Erscheinungsbild](#appearance) · [Sprachen](#languages)

<a name="sync-iphone--ipad"></a>

## Synchronisierung iPhone und iPad

<img src="Images/sync.png" width="384" alt="Aktivieren Sie auf sowohl Ihrem iPhone als auch Ihrem iPad die Funktion &quot;Synchronisierung in der Nähe befindlicher Geräte&quot;.">

1. Verwenden Sie dasselbe Apple-Konto auf beiden Geräten. Aktivieren Sie "Passwörter & Schlüsselbund" in iCloud und schalten Sie Wi-Fi ein.
2. Auf dem iPhone: Öffnen Sie **Einstellungen → Synchronisierung iPhone und iPad** und aktivieren Sie **Berichte in der Nähe synchronisieren**. Erlauben Sie den Zugriff auf das lokale Netzwerk.
3. Öffnen Sie OpenSnooze auf dem iPad und wählen Sie **Synchronisierung iPhone und iPad** vom Startbildschirm oder aus den Einstellungen. Aktivieren Sie den entsprechenden Schalter. Lassen Sie beide Apps geöffnet und das Gerät in der Nähe, bis beide **verbunden** anzeigen. Die erste Verbindung kann einige Minuten dauern.
4. Nach der ersten erfolgreichen Synchronisierung können Sie **Versuchen Sie im Hintergrund** auf beiden Geräten aktivieren. Stellen Sie sicher, dass Wi-Fi, Bluetooth und die Hintergrundaktualisierung für Apps aktiviert sind. OpenSnooze kann dann versuchen, die Daten zu synchronisieren, während Sie andere Apps verwenden, auch wenn die App-Sperre aktiviert ist. Standardmäßig müssen die Geräte ebenfalls entsperrt sein.
5. Um OpenSnooze auf dem iPad zu öffnen und das iPhone gesperrt zu lassen, aktivieren Sie **Synchronisieren, während dieses iPhone gesperrt ist** auf dem Telefon. Dies ist optional und wird für jedes Gerät separat eingestellt. Nach dem Neustart entsperren Sie das jeweilige Gerät einmal, bevor Sie versuchen, die Hintergrundsynchronisierung zu aktivieren.
6. Für ein sofortiges Update öffnen Sie beide Apps in der Nähe voneinander. **Jetzt synchronisieren** startet die Geräteerkennung neu. Wenn die Verbindung fehlschlägt, überprüfen Sie die Berechtigung für das lokale Netzwerk und versuchen Sie, beide Geräte mit demselben Wi-Fi-Netzwerk zu verbinden. Jedes Gerät funktioniert weiterhin offline.

Das Öffnen einer der beiden Apps zeigt kurz einen rotierenden Bluetooth-Identifikator an, wenn die Hintergrundsynchronisation aktiviert ist. Das andere Gerät kann diesen mithilfe einer gefilterten Suche erkennen. Bluetooth überträgt niemals Daten. Jedes Gerät fordert außerdem kurze [Möglichkeiten zur Hintergrundaktualisierung](https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app)-Daten an und kann einen laufenden Datenaustausch abschließen oder ihn nach einer lokalen Speicherung erneut versuchen. iOS steuert die Geräteerkennung und die Zeitplanung. Wenn beide Apps im Hintergrund laufen, müssen ihre Ausführungszeiträume überlappen, damit die Synchronisation nicht verzögert wird. Nach einem erzwungenen Beenden der App, öffnen Sie diese erneut. **Letzte Synchronisierung** speichert den zuletzt bestätigten Datenaustausch auf diesem Gerät.

Nur das iPhone generiert den zufälligen Pairing-Schlüssel. [iCloud Keychain](https://developer.apple.com/documentation/security/ksecattrsynchronizable) teilt diesen Schlüssel zwischen den Geräten. OpenSnooze speichert keine Berichte in iCloud, was mit [App-Bewertungsrichtlinie 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/#health-and-health-research) übereinstimmt. Die Kopplung muss auf jedem Gerät explizit aktiviert werden. Das Deaktivieren unterbricht die lokale Verbindung und lässt den gemeinsamen Schlüsseldatensatz unverändert. Eine Änderung des gekoppelten Schlüssels pausiert die Synchronisierung, bis Sie das Apple-Konto verifizieren und den Schalter einmal deaktivieren und dann wieder aktivieren.

Die Funktion "gesperrter Synchronisierungsmodus" speichert eine Geräte-spezifische Kopie des Pairing-Schlüssels, die nach der ersten Entsperrung weiterhin verfügbar ist. Sie überprüft diesen Schlüssel anhand des ursprünglichen Pairing-Vorgangs für diese Installation. Während der Nutzung prüft OpenSnooze immer den Eintrag im iCloud-Schlüsselbund. Wenn die App einen geänderten oder fehlenden Schlüssel erkennt, deaktiviert sie den "gesperrten Synchronisierungsmodus". Das Deaktivieren des "gesperrten Synchronisierungsmodus", der Hintergrundsynchronisation oder der Synchronisation in der Nähe löscht die lokale Kopie und stellt die normalen Schutzmechanismen für die Berichte wieder her.

Die Geräte erkennen sich gegenseitig mithilfe von Bonjour und übertragen gespeicherte Maschinendaten direkt über eine gegenseitig authentifizierte TLS-Verbindung. Dazu gehören Maschinennamen, Nächte, aufgezeichnete Ereignisse, Messwerte, Diagramme, Geräteinformationen und Erfolge. Beispiele, Bluetooth-Zugangsdaten, Apple Health-Daten, Geräteinstellungen, Alarmregeln und Smart-Home-Verbindungen bleiben lokal gespeichert. Sie können das AirSense mit Ihrem iPhone verbunden lassen. Eine replizierte Nacht kann keine Smart-Home-Routine oder eine Sitzungsbenachrichtigung wiedergeben.

OpenSnooze vergleicht wöchentliche Datenblöcke, validiert jeden geänderten Block und speichert die zusammengeführte Bibliothek atomar. Änderungen während der Übertragung führen zu einem Neustart des Vorgangs ab der neuesten lokalen Kopie. Abgeschlossene Aufzeichnungen haben Vorrang vor vorläufigen Werten. Unklare Geräte bleiben getrennt. Verifizierte Blöcke können wiederverwendet werden, auch wenn die Verbindung unterbrochen wird, solange die Apps aktiv sind, bis zu 32 MB im Speicher. Der Datenaustausch unterstützt bis zu 256 MB an codierten Aufnahmedaten pro Bibliothek und 128 MB pro wöchentlichem Datenblock. Größere Datenmengen können separat über Berichte und Dateien übertragen werden.

Das Löschen eines Geräts lässt die Kopie des anderen Geräts unverändert und verhindert, dass die gelöschte Historie wieder synchronisiert wird, solange diese Bibliothek existiert. Das Löschen des letzten Berichts deaktiviert die lokale Synchronisierung und löscht die Ausschlussliste. Das erneute Aktivieren der Synchronisierung kann Daten vom anderen Gerät wiederherstellen.

## iPhone Duo

Auf iOS 27.1 und neueren Versionen nutzen die Bereiche "Willkommen", "Nacht", "Verlauf" und der Kalender die von SwiftUI gemeldeten Falt- und Kamerabereiche. Öffnen Sie das Gerät, um zwei Seiten gleichzeitig sichtbar zu machen. Ein vertikales Falten platziert die Seiten nebeneinander, während ein horizontales Falten sie übereinanderstapelt. Jede Seite lässt sich unabhängig voneinander scrollen. Auf der Titelseite wird derselbe Inhalt in einer einzigen Lesereihenfolge angezeigt.

Tippen Sie auf ein Signal oder die Zeitachse, um Messwerte zum ausgewählten Zeitpunkt zu vergleichen. Der Vergleich zeigt Lücken, wenn ein Kanal keine Messwerte in der Nähe hat. Tippen Sie auf "Löschen", um zur Zusammenfassung zurückzukehren. Im Bereich "Verlauf" können Sie eine Leiste auswählen, um eine Nacht vorab anzuzeigen und den vollständigen Bericht zu öffnen. Der Zeitbereich, die ausgewählte Nacht und das ausgewählte Signal bleiben außerhalb des sich ändernden Seitenlayouts.

<a name="apple-watch-widgets-and-shortcuts"></a>

## Apple Watch, Widgets und Verknüpfungen

**Einstellungen → Auf einen Blick → Widget-Galerie** Zeigt alle acht Widgets mit Ihren gespeicherten Ergebnissen an. Wählen Sie ein helles oder dunkles Hintergrundbild und eine Größe für den Startbildschirm oder den Sperrbildschirm. Das Öffnen der Galerie ändert nichts an den Sharing-Einstellungen.

**Einstellungen → Auf einen Blick** weist für jede der folgenden Funktionen separate Berechtigungen auf.

- **Apple Watch** verwendet WatchConnectivity, um die neuesten 14 Kalendertage der ausgewählten Ansicht an Ihre gekoppelte Apple Watch zu senden. Sehen Sie sich die nächtlichen Details und den durchschnittlichen Wert der letzten sieben Tage an, ohne eine zweite CPAP-Verbindung herzustellen. Wenn Sie die Datenübertragung deaktivieren, überprüfen Sie die angezeigte Meldung zur Entfernung, bis die Apple Watch die Entfernung bestätigt hat. Sie können **Macht die Uhr frei → Klar und pausieren** auch direkt auf der Apple Watch verwenden. Diese Funktion bleibt pausiert, bis Sie sie erneut aktivieren.
- **Nachtpunktzahl** behält seine bestehenden drei Felder bei. **Detaillierte Widgets** ermöglicht eine Übersicht über Therapiezeit, AHI (Apnoe-Hypopnoe-Index), Leckage, Maske (Ein/Aus), "Meine Woche", "Zwei Wochen" und "Nacht im Überblick". Die detaillierten Widgets und die Uhrfunktion zeigen Datum, Dauer, Wert, AHI, Art und Wert der Leckage, den aktuellen Status und die Anzahl der Masken. Gerätenamen, Anmeldedaten, Ereignisprotokolle und HealthKit-Daten werden nicht angezeigt. Die Unterstützung für den Sperrbildschirm hängt von der Größe des Widgets ab.
- **Verknüpfungen** Ermöglicht die Anzeige einer zusammengefassten Übersicht oder einer einzelnen Messung von der letzten Nacht. Die Verbindungstaste öffnet den Statusbildschirm. Fehlende Werte werden niemals mit Nullen ersetzt.
- **Live-Aktivität** Zeigt die verstrichene Zeit seit Beginn einer AirSense-Sitzung an. Die App muss aktiv sein, um die Sitzung zu starten. Das Ende der Sitzung und ein Verbindungsverlust beenden die Sitzung. Das System kann die Sitzung auch früher beenden.

<a name="appearance"></a>

## Erscheinungsbild

Öffnen Sie **Einstellungen → Darstellung & App-Sperre**, um zwischen den Modi "System", "Hell" und "Dunkel" zu wechseln. OpenSnooze passt sich standardmäßig an Ihr Gerät an.

**Einstellungen → Darstellung & App-Sperre → Angenehme Messwerte** Erhöht die minimale Textgröße, gibt den Bedienelementen mehr Platz und vereinfacht die Beschriftungen der Diagramme. Größere Systemtextgrößen gelten weiterhin. Auf derselben Seite befinden sich separate Schalter für **Hoher Kontrast**, **Guten-Morgen-Nachricht**, **Meilenstein-Animationen** und **Meilenstein-Haptik**.

<a name="languages"></a>

## Sprachen

OpenSnooze verwendet die Spracheinstellungen Ihres Geräts. Um eine andere Sprache auf Ihrem iPhone oder iPad zu verwenden, öffnen Sie **Einstellungen → Darstellung & App-Sperre → Sprache** in OpenSnooze. Wählen Sie Ihre gewünschte Sprache auf der iOS-Einstellungsseite aus, die sich öffnet. Wenn die Option fehlt, fügen Sie zuerst eine zweite Sprache in **Einstellungen → Allgemein → Sprache & Region** hinzu.

Die Benutzeroberfläche unterstützt die Sprachen Englisch, Bulgarisch, Finnisch, Französisch, Deutsch, Italienisch, Japanisch, Koreanisch, Portugiesisch (Brasilien), Russisch, Vereinfachtes Chinesisch, Spanisch und Ukrainisch. Englisch ist die Standardsprache. Das Ändern der Sprache lässt Ihre Notizen, benutzerdefinierten Benachrichtigungen und gespeicherten Messwerte unverändert. Importformate und Namen für Smart-Home-Ereignisse bleiben gleich.

[Alle Anleitungen](README.md)

---

<p align="center">
  <a href="../../../Guides/Devices.md">English</a>&nbsp; <a href="../../bg/Guides/Devices.md">Български</a>&nbsp; <strong>Deutsch</strong>&nbsp; <a href="../../es/Guides/Devices.md">Español</a>&nbsp; <a href="../../fr/Guides/Devices.md">Français</a>&nbsp; <a href="../../it/Guides/Devices.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Devices.md">日本語</a><br>
  <a href="../../ko/Guides/Devices.md">한국어</a>&nbsp; <a href="../../pt/Guides/Devices.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Devices.md">Русский</a>&nbsp; <a href="../../fi/Guides/Devices.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Devices.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Devices.md">简体中文</a>
</p>
