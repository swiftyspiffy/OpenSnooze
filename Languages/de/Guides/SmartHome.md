# Schnittstellen zu Smart-Home-Systemen

[Alle Anleitungen](README.md) · [Home Assistant](#local-home-assistant-integration) · [MQTT](#mqtt-and-home-assistant-discovery) · [Webhooks](#other-webhooks) · [Testereignisse](#test-events) · [Nachrichtenformat](#message-format)

<a name="set-up-a-destination"></a>

## Ein Ziel festlegen

> [!IMPORTANT]
> **Verwenden Sie Tailscale mit Home Assistant?** Die Home Assistant-App kann auch dann funktionieren, wenn Updates für OpenSnooze blockiert sind. Öffnen Sie **Einstellungen → Geräte und Dienstleistungen → OpenSnooze → Zahnrad neben Ihrem Gerät → Erlaube den Zugriff für Tailscale-Geräte**. Wählen Sie **Verbinden und Verbindung prüfen**, um Ihr iPhone oder iPad zu autorisieren, ohne dessen IP-Adresse abzurufen. [Befolgen Sie die folgenden Schritte](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing).

**Neuinstallation?** Eine Neuinstallation unterbricht die automatische Übertragung und die AirSense-Überwachung, selbst wenn die Geräteverbindungen oder Ziele in der Schlüsselbund-App gespeichert bleiben. Überprüfen Sie jedes Ziel und aktivieren Sie die Ereignisse, die Sie wünschen. Ein normales Update behält Ihre Einstellungen bei.

**Möchten Sie von einer lokalen HTTP-Verbindung zu einer anderen Verbindung wechseln?** [Aktualisieren Sie das Ziel](HomeAssistant.md#secure-address) Bevor Sie sich auf Ihre morgendlichen oder abendlichen Routinen verlassen. Jeder Webhook benötigt jetzt HTTPS, und Broker erfordern MQTTS.

Wählen Sie **Einstellungen → Smart Home** oder **Hilfe & Feedback → Smart Home** auf dem Begrüßungsbildschirm. Fügen Sie so viele Ziele hinzu, wie benötigt. Wählen Sie jedes einzelne Ziel aus, um dessen spezifische Ereignisse und Messwerte auszuwählen. Verwenden Sie **Name oder Adresse bearbeiten**, um es umzubenennen oder den Empfänger zu ersetzen. Das Umbenennen bewahrt ausstehende Updates. Das Ändern der Adresse oder der Anmeldedaten löscht ausstehende Updates und behält Ihre Freigabeeinstellungen. Das Ändern eines MQTT-Brokers erfordert die erneute Eingabe der Anmeldedaten. Starten Sie mit **Home Assistant** für eine Routine, **MQTT** für die Dashboard-Sensoren oder **Weitere Webhook** für einen JSON-Empfänger. Es ist keine neue Bluetooth-Verbindung oder benutzerdefinierte Integration erforderlich.

1. Speichern Sie das Ziel. Die automatische Übertragung ist standardmäßig deaktiviert. **Testereignisse → Verbindungstest** sendet einen einfachen Test ohne Messwerte. Überprüfen Sie zuerst die Empfangseinstellungen.
2. Wählen Sie die anzuzeigenden Daten aus: Nutzung, AHI-Wert, Leckage, Bewertung oder Anzahl der Masken. **Letzte Nacht überprüfen & senden** zeigt das Ziel und die Werte an, bevor die Daten gesendet werden. Die Beispielbibliothek bleibt auf dem Gerät gespeichert.
3. Optional: Aktivieren Sie **Nach jedem Speichern senden**. Sie können einzelne manuelle Übertragungen im Import-Review überspringen. AirSense speichert Übertragungen automatisch, ohne eine Bestätigung anzufordern. Dies veröffentlicht das aktuellste Datum der Messung zusammen mit den Daten im gespeicherten Bericht, auch bei einer manuellen Übertragung älterer Daten. Ein leerer, vorläufiger Tag wird übersprungen, und es wird nichts übertragen, wenn alle ausgewählten Messwerte fehlen. Das zuletzt erfasste, identische automatische Ergebnis wird unterdrückt. Ein geändertes Ergebnis kann erneut übertragen werden.
4. **Therapie gestartet** und **Therapie beendet** funktionieren unabhängig von den Benachrichtigungseinstellungen. Sie erfordern eine Live-Überwachung in AirSense 11 oder HMS-CPAP. Die erste Beobachtung, eine Trennung und eine Wiederverbindung, lösen keine Ereignisse aus. Ein iPhone, das offline ist oder in den Ruhezustand versetzt wurde, kann Änderungen möglicherweise nicht erfassen. Automatische Wiederholungsversuche erfolgen für bis zu 24 Stunden, Sitzungselemente für 90 Sekunden. Neue Sitzungsänderungen überschreiben ältere. Die Ausführung hängt davon ab, ob iOS die Ausführungszeit gewährt. Verwenden Sie diese Ereignisse nur für Komfortfunktionen.

## Geräte, Weckfilter und Bestellhistorie

- [Wählen Sie nur Ihr Heimgerät aus](HomeAssistant.md#keep-home-routines-off-when-traveling) unter **Smart Home → Bestimmungsort → Geräte**. Sie können Start- und Stopp-Ereignisse separat aktivieren. Aktivieren Sie jedes Ereignis im Ziel, und wählen Sie dann aus, welche Geräte es senden dürfen. Wenn die Filterung aktiviert ist, kann eine kombinierte Ansicht nicht manuell gesendet werden. Speichern Sie einen ersten Bericht, um ein importiertes Gerät auswählbar zu machen. HMS-Live-Sitzungen haben eine einzelne, separate Quelle.
- Vorhandene Ziele zeigen keine Geräte-IDs an, bis Sie dies explizit aktivieren. Ausgewählte Quellen senden eine zufällige, zielspezifische `machine_id` und eine `machine_type`. Der [Integration mit Home Assistant](https://github.com/swiftyspiffy/hass-opensnooze) kann separate Geräte aus realen Ereignissen erstellen. Die MQTT-Themen bleiben unverändert. Empfänger können basierend auf diesen Feldern unterschiedliche Verhaltensweisen zeigen. Das Bearbeiten einer Adresse ändert die Geräte-IDs. Das Ändern der Freigabeeinstellungen löscht ausstehende Übertragungen für dieses Ziel.
- **Aufwachfilter** Optional: Beschränkt **Therapie beendet** auf einen lokalen Zeitrahmen und eine beobachtete Sitzungslänge. Verwenden Sie einen dedizierten Empfänger für Morgenroutinen, falls ein anderer Empfänger jeden Atemstillstand benötigt. Das Filtern eines Atemstillstandes kann dazu führen, dass ein zugehöriger Start-/Stopp-Sensor aktiv bleibt. Sie können einen ähnlichen Filter unabhängig davon auf eine Sitzungsende-Benachrichtigung oder eine verzögerte Zusammenfassung anwenden.
- **Pause von zulassen** Gilt für jeden Alarm und jedes Ziel. Das rechtzeitige Fortsetzen unterbricht den geplanten Stopp. Ein bestätigter Stopp verwendet die ursprüngliche Stoppzeit für den Weckzeitraum. Eine Verzögerung erfordert eine erneute Messung und kann während der Unterbrechung übersehen werden. Lassen Sie diesen Wert bei **Keine Verzögerung** für sofortige Ereignisse.
- **Smart Home → Automatisierungssimulator** Zeigt eine Vorschau dessen, was OpenSnooze für eine gespeicherte Nacht mit Ihren aktuellen Einstellungen senden würde. Es wird kein Ereignis gesendet. Es wird eine ununterbrochene Überwachung und eine Speicherung nach der Therapie angenommen. Home Assistant und andere Empfänger wenden ihre eigenen Regeln separat an.
- **Smart Home → Automatisierungsverlauf** zeigt aktuelle Änderungen der Sitzungen, übersprungene Sendeversuche, fehlgeschlagene Versuche, Wiederholungen und Ergebnisse. Filtern Sie nach Ziel, um Fehler zu beheben. Ein Empfangsbeleg bestätigt die Zustellung. Überprüfen Sie den Verlauf des Empfängers, um die tatsächliche Aktion zu sehen.

<a name="test-events"></a>

## Testereignisse

Öffnen Sie ein gespeichertes Ziel, tippen Sie auf **Testereignisse**, wählen Sie dann ein Beispiel und überprüfen Sie dessen Zielwerte und Messwerte. Tippen Sie auf **Versenden Sie Testveranstaltung**, um es einmal zu senden. Führen Sie einen Verbindungstest durch, verbinden oder trennen Sie die Verbindung, starten oder beenden Sie eine Sitzung, senden Sie einen Live-Schnappschuss oder eine Teilleistung, eine vollständige Nacht oder eine Nacht mit vollständigem Leck. Bei den Nachtbeispielen wird das Datum von gestern verwendet. Die Beispiele verwenden fiktive Messwerte, auch wenn die Freigabe deaktiviert ist. Sie lesen niemals Ihre Berichte, speichern keine Nacht, ändern Ihre Einstellungen oder fügen eine Aufgabe zur Offline-Warteschlange hinzu.

**Tests können tatsächliche Aktionen auslösen und Messwerte von Sensoren überschreiben.** Verwenden Sie ein separates Testziel, wenn Sie die bestehende Historie schützen möchten. Die Meldung verwendet den regulären Ereignisnamen und das MQTT-Thema, zusammen mit `simulated: true` und einer neuen Ereignis-ID. Webhook-Automatisierungen können anhand dieses Flags gefiltert werden. Die aktuelle Home Assistant-Integration behandelt Beispiele wie echte Ereignisse. Testen Sie zuerst eine verkürzte Nacht, bevor Sie die komplette Nacht ausprobieren, da Home Assistant ältere Nächte überspringt und partielle Aktualisierungen für einen abgeschlossenen Tag ignoriert. Überprüfen Sie die Sensoren oder den Automatisierungsverlauf des Empfängers, um zu bestätigen, was ausgeführt wurde.

## Home Assistant Webhooks

Erstellen Sie eine Automatisierung mit [Webhook trigger](https://www.home-assistant.io/triggers/webhook/), lassen Sie die POST-Funktion und den lokalen Zugriff aktiviert, und fügen Sie dann die vollständige HTTPS-URL in OpenSnooze ein. Jede Webhook-ID gehört zu einer einzigen Automatisierung. Verwenden Sie `trigger.json.event_type`, um Aktionen auszuwählen. Überprüfen Sie den Automatisierungsverlauf nach dem Test. Direkte Automatisierungen können einen HTTP-Statuscode 200 zurückgeben, auch wenn sie ausgeführt werden, genau wie Home Assistant für einen blockierten oder unbekannten Webhook. OpenSnooze zeigt **Lieferung nicht bestätigt** an und versucht diese Antwort nicht automatisch erneut.

Für einen vorgefertigten Empfänger, verwenden Sie [HomeAssistant.yaml](../../../Examples/HomeAssistant.yaml) in **Bearbeiten Sie die Datei im YAML-Format** in einer neuen Automatisierung. Ersetzen Sie den Platzhalter durch eine private, zufällig generierte ID, bevor Sie speichern. Ein Test erzeugt eine Benachrichtigung in Home Assistant. Andere Nachrichten lösen das lokale Ereignis `opensnooze_data` aus. In einer zweiten Automatisierung, verwenden Sie einen Ereignisauslöser für `opensnooze_data` mit Ereignisdaten `{"type":"session_started"}`, beispielsweise um eine Lampe zu dimmen. Die Ergebnisse für die Nacht sind unter `trigger.event.data.result` verfügbar.

<a name="local-home-assistant-integration"></a>

## Lokale Integration mit Home Assistant

[OpenSnooze Integration](https://github.com/swiftyspiffy/hass-opensnooze) erstellt lokale Webhooks, Geräte- und Ereignis-Entitäten, binäre Sensoren für die Therapie und Konnektivität, sowie Live-Messwerte und nächtliche Sensordaten. Eine zweite Bluetooth-Verbindung ist nicht erforderlich.

**Eine Nacht verpasst?** Ab Version 0.4.0 oder später, wählen Sie **Vorherige Nacht wiedergeben** an Ihrem gespeicherten Zielort. [Speichern Sie aufgezeichnete Sitzungen im Kalender oder führen Sie jetzt absichtlich Live-Routinen aus](HomeAssistant.md#recover-a-missed-night). Die Wiedergabe von Live-Übertragungen ist standardmäßig deaktiviert. Wenn Sie diese Funktion aktivieren, müssen Sie die Wiedergabe bestätigen.

Die Integration bestätigt erfolgreiche Updates mit dem HTTP-Statuscode 204. Wenn Sie **Lieferung nicht bestätigt** oder [Überprüfen Sie die Verbindung sowie die Optionen "Tailscale" und "Home Assistant Link"](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing) sehen, bevor Sie erneut eine Anfrage senden.

Wenn Sie die Verbindung zum ersten Mal herstellen, konfigurieren Sie [Installieren Sie die Integration](https://github.com/swiftyspiffy/hass-opensnooze#install) zuerst in Home Assistant.

1. In Home Assistant, öffnen Sie **Einstellungen → Geräte und Dienstleistungen → OpenSnooze**. Wählen Sie das Zahnradsymbol neben Ihrem iPhone oder iPad und dann **Anzeigen des Pairing-Codes**. Der Code wird auch während der ersten Einrichtung angezeigt. Die Integration 0.3.0 fügt in diesem Menü optionale **Erlaube den Zugriff für Tailscale-Geräte**- und **Home Assistant Cloud (Link)**-Optionen hinzu.
2. In OpenSnooze, öffnen Sie **Einstellungen → Smart Home → Home Assistant → Scan-Code QR**. Richten Sie die Kamera auf den Code, der auf einem anderen Bildschirm angezeigt wird. Wenn Sie die Einrichtung auf einem Gerät durchführen, kopieren Sie die Adresse und fügen Sie sie stattdessen ein. Das Scannen erfolgt auf dem Gerät. Es werden nur die privaten Adressen ausgefüllt.
3. Überprüfen Sie das Ziel, und tippen Sie dann auf **Verbindung speichern**. Schließen Sie die Einrichtung in Home Assistant ab, bevor Sie einen Testversand durchführen. Aktivieren Sie beide Sitzungsumschaltungen für den Therapie-Modus. Verbindungsänderungen und Live-Messwerte haben jeweils eigene Schalter.

Die Offline-Warteschlange speichert bis zu 64 automatische Updates pro Ziel in einer gesicherten Datei, die nach der ersten Entsperrung verfügbar ist. Jeder erneute Versuch behält seine Ereignis-ID. Die Freigabe der Verbindung sendet den zuletzt bekannten Link, wenn sie aktiviert ist, und aktualisiert ihn bei neuen Beobachtungen im Vordergrund oder nach vier Stunden kontinuierlicher Verbindung. Verbindungswiederholungen erfolgen für bis zu 90 Sekunden, unabhängig von Sitzungsänderungen. Nur der aktuellste Verbindungsstatus wird wiederholt. Ein neuer Prozess wartet auf eine neue Bluetooth-Beobachtung. Manuelle Sendeversuche, Live-Schnappschüsse, Tests und die Sensoreinstellungen sind einmalige Vorgänge. Das Ändern der Freigabeeinstellungen eines Ziels oder das Löschen des Ziels leert seine Warteschlange. Ein Empfänger kann eine Anfrage verarbeiten, auch wenn die Antwort verloren geht; daher sollten doppelte Einträge anhand der Ereignis-ID entfernt werden, bevor Aktionen ausgelöst werden.

<a name="mqtt-and-home-assistant-discovery"></a>

## MQTT- und Home Assistant-Integration

Verbinden Sie sich mit einem verschlüsselten Vermittler (Broker) wie `mqtts://broker.example.com:8883`. Bestätigen Sie den TLS-Port beim Betreiber des Vermittlers. Verwenden Sie ein dediziertes Konto. **MQTT Einzelheiten** zeigt das zufällig zugewiesene Thema für diese Verbindung. Gewähren Sie dem Konto nur Zugriff zum Schreiben (Publish) für diese Themen und, falls erforderlich, für sein Discovery-Thema.

Für Home Assistant: Verbinden Sie [MQTT-Integration](https://www.home-assistant.io/integrations/mqtt/) mit demselben Broker, wobei die automatische Geräteerkennung mit dem Standardpräfix aktiviert ist. Wählen Sie **Sensoren hinzufügen oder aktualisieren** einmal, warten Sie, bis das OpenSnooze-Gerät angezeigt wird, und senden Sie dann einen Nachtbericht. Acht Sensoren liefern Informationen zu Datum, Teilstatus, Nutzung, AHI (Apnoe-Hypopnoe-Index), Leckage, Gesamtleckage, Bewertung und Maskenzahl. Aktualisieren Sie die Geräteerkennung, nachdem Sie Einstellungen geändert oder die Verbindung freigegeben haben, um die entsprechenden Sensoren hinzuzufügen. Ein separater [Ereignisentität](https://www.home-assistant.io/integrations/event.mqtt/) zeigt Sitzungsänderungen an. Fehlende Messwerte werden als "unbekannt" angezeigt. Die Sensoren werden nach 48 Stunden ohne Aktualisierung deaktiviert.

- Die Ergebnisse verwenden `opensnooze/<channel>/night`, Änderungen der Sitzungen verwenden `opensnooze/<channel>/session`, Live-Schnappschüsse verwenden das Suffix "live", Änderungen der Verbindung verwenden das Suffix "connection" und Verbindungsprüfungen verwenden `opensnooze/<channel>/test`. Nachrichten werden mit QoS 1 ohne Speicherung gesendet. Abonnenten müssen online sein. Automatisierungen sollten doppelte Übermittlungen tolerieren.
- Nur die Gerätebeschreibung unter `homeassistant/device/opensnooze_<channel>/config` wird beibehalten. Wählen Sie **Sensoren entfernen**, bevor Sie es löschen, wenn Sie diese Einstellung entfernen möchten. Dies löscht nicht den Verlauf, der von Abonnenten gespeichert wurde.

<a name="other-webhooks"></a>

## Andere Webhooks

Verwenden Sie einen privaten HTTPS-JSON-POST-Endpunkt, der mit einem HTTP-Statuscode im Bereich 2xx antwortet. Für [Node-RED](https://cookbook.nodered.org/http/post-json-data-to-a-flow), importieren Sie [Node-RED.json](../../../Examples/Node-RED.json), ersetzen Sie den Platzhalterpfad durch einen langen, zufälligen Wert, beschränken Sie den Netzwerkzugriff und führen Sie dann die Bereitstellung durch. Die Ausgänge des Schalters sind in der Reihenfolge: Nacht, Start, Ende, Test, Verbindung und Live. Nur der Testausgang verfügt über einen Debug-Knoten, der nur den Ereignisnamen anzeigt.

### n8n

1. Importieren Sie [n8n.json](../../../Examples/n8n.json). Öffnen Sie **Erhalten Sie OpenSnooze**, ersetzen Sie den Platzhalter im Pfad durch einen langen, zufälligen Wert und beschränken Sie den Zugriff auf vertrauenswürdige Clients. Jeder, der eine erreichbare Webhook-URL kennt, kann diese aktivieren.
2. Veröffentlichen Sie den Workflow. Kopieren Sie die HTTPS-Adresse [Produktions-URL](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook/) und fügen Sie sie in das Feld **Einstellungen → Smart Home → Weitere Webhook** ein. Speichern Sie die Einstellungen und wählen Sie **Testereignisse → Verbindungstest**.
3. Verbinden Sie Ihre Aktionen nach **Night saved**, **Therapie gestartet**, **Therapie beendet**, **Verbindung geändert** oder **Live-Messwerte**. Lassen Sie **Empfangene Testdaten** separat. Lesen Sie Werte wie `$json.body.usage_minutes` aus der Eingabe und überprüfen Sie, ob jedes optionale Feld vorhanden ist. Eine erfolgreiche Antwort bestätigt lediglich die Weiterleitung.

Der Workflow akzeptiert die sechs Ereignistypen der Version 1 und gibt einen HTTP-Fehler 400 für unbekannte Ereignisse oder Versionen zurück. Er deaktiviert das Speichern der Ausführungsverlauf, aber n8n kann Anfragetexte weiterhin vorübergehend speichern, bevor [Löschen von Ausführungsdaten](https://docs.n8n.io/hosting/scaling/execution-data/). Überprüfen Sie die Aufbewahrungsrichtlinien, Backups und Zugriffsberechtigungen, bevor Sie Gesundheitsdaten senden.

<a name="message-format"></a>

## Nachrichtenformat

Beide Übertragungen verwenden die gleiche, versionierte JSON-Datei. Die folgenden Werte sind synthetisch generiert.

```json
{
  "version": 1, "event_type": "night_saved", "time": "2026-10-19T14:15:00Z",
  "date": "2026-10-18", "partial": false,
  "usage_minutes": 411, "ahi": 1.4, "leak_l_min": 8.5, "score": 93, "mask_count": 3
}
```

`time` ist die Ereigniszeit in UTC, `date` der Berichtstag der Quelle. Die Nutzung entspricht der Therapiedauer, der AHI den Ereignissen pro Stunde. Bei der Gesamtleckage wird `total_leak_l_min` statt `leak_l_min` verwendet. Fehlende oder nicht ausgewählte Werte entfallen. Sitzungswechsel und Verbindungstests enthalten keine Nachtwerte. Automatische Sendungen und Testereignisse enthalten eine eindeutige `event_id`, die auch im HTTP-Header `Idempotency-Key` steht. Verbindungsaktualisierungen enthalten `connected`. Live-Nachrichten können bis zu zweimal pro Minute folgende Werte enthalten – `pressure_cm_h2o`, `live_leak_l_min`, `respiratory_rate`, `tidal_volume_ml`, `minute_ventilation_l_min`.

Adressen und Zugangsdaten werden in der Schlüsselbund-Funktion dieses Geräts gespeichert. HTTPS oder MQTTS ist erforderlich, auch in lokalen Netzwerken. Vorhandene, nicht verschlüsselte Ziele bleiben editierbar. Die automatische Übertragung, Wiederholungsversuche und Tests werden angehalten, bis ein sicherer Endpunkt bereitgestellt wird. Webhooks folgen keinen Weiterleitungen. OpenSnooze sendet direkt an das ausgewählte Ziel und schließt Kontodaten, Hardware-IDs, Rohdaten und HealthKit-Daten aus. Das Ziel kann Daten protokollieren oder speichern. Die Freigabeeinstellungen bleiben bei Änderungen der Berichte erhalten. **Verbindung vergessen** stoppt zukünftige Übertragungen und entfernt die gespeicherten Zugangsdaten.

[Alle Anleitungen](README.md)

---

<p align="center">
  <a href="../../../Guides/SmartHome.md">English</a>&nbsp; <a href="../../bg/Guides/SmartHome.md">Български</a>&nbsp; <strong>Deutsch</strong>&nbsp; <a href="../../es/Guides/SmartHome.md">Español</a>&nbsp; <a href="../../fr/Guides/SmartHome.md">Français</a>&nbsp; <a href="../../it/Guides/SmartHome.md">Italiano</a>&nbsp; <a href="../../ja/Guides/SmartHome.md">日本語</a><br>
  <a href="../../ko/Guides/SmartHome.md">한국어</a>&nbsp; <a href="../../pt/Guides/SmartHome.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/SmartHome.md">Русский</a>&nbsp; <a href="../../fi/Guides/SmartHome.md">Suomi</a>&nbsp; <a href="../../uk/Guides/SmartHome.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/SmartHome.md">简体中文</a>
</p>
