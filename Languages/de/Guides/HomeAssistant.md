# Home Assistant-Abläufe

[Alle Anleitungen](README.md) · [Morgens die Jalousien öffnen](#morning-shades) · [Abends Türen prüfen](#bedtime-door-check) · [Reise](#keep-home-routines-off-when-traveling) · [Fehlerbehebung](#trace-a-missed-routine)

Diese Beispiele verwenden **OpenSnooze Integration** in Home Assistant. Ihr Smartphone kommuniziert mit Ihrem AirSense 11 und informiert Home Assistant darüber, wann die Therapie beginnt oder endet. Sie können die nächtlichen Ergebnisse und die aktuellen Messwerte privat halten. Für eine bestehende Webhook-Automatisierung, siehe [Home Assistant Webhooks](SmartHome.md#home-assistant-webhooks).

<a name="connect-once"></a>

## Einmal verbinden

Überprüfen Sie, ob der Pairing-Link mit `https://` beginnt. Für einen älteren HTTP-Link, siehe [Sichere Adresse](#secure-address).

Wenn Ihr Telefon bereits unter **OpenSnooze** in Home Assistant angezeigt wird und Sie ein gespeichertes Ziel in der App haben, überspringen Sie die Schritte 2 und 3.

1. Auf Ihrem Telefon: [Verbinden Sie Ihr AirSense 11 Gerät](Machines.md#airsense-11-pairing) einschalten und **Verbindung halten** aktivieren. Öffnen Sie **Einstellungen → Verbindung & Aktivität** und suchen Sie nach **Auf Änderungen der Sitzung warten**, bevor Sie ins Bett gehen.
2. In Home Assistant, [Installieren Sie die Integration](https://github.com/swiftyspiffy/hass-opensnooze#install) falls erforderlich. Öffnen Sie **Einstellungen → Geräte und Dienstleistungen → Integration hinzufügen → OpenSnooze**. Haben Sie Ihr Telefon bereits hinzugefügt? Wählen Sie das Zahnradsymbol neben dem Eintrag und klicken Sie dann auf **Anzeigen des Pairing-Codes**.
3. In OpenSnooze, öffnen Sie **Einstellungen → Smart Home → Home Assistant → Scan-Code QR**. Scannen Sie den Code auf einem anderen Bildschirm oder fügen Sie die Adresse ein. Behalten Sie diese Informationen für sich. Überprüfen Sie die Adresse, tippen Sie auf **Verbindung speichern** und schließen Sie die Einrichtung in Home Assistant ab.
4. Öffnen Sie Ihr gespeichertes Ziel in OpenSnooze. Unter **Live-Ereignisse**, aktivieren Sie **Therapie gestartet** und **Therapie beendet**. Lassen Sie die Sitzung **Mitteilungen** des Telefons deaktiviert, wenn Sie keinen separaten Alarm wünschen.
5. Wenn bestehende Routinen auf Tests reagieren, verwenden Sie einen separaten OpenSnooze-Eintrag und ein separates Ziel für Übungszwecke. Wählen Sie **Testereignisse → Verbindungstest → Versenden Sie Testveranstaltung**. In Home Assistant finden Sie den Eintrag für das OpenSnooze-Telefon unter **Aktualisierung**. Überprüfen Sie, ob ein neuer Zeitstempel und der Ereignistyp `test` vorhanden sind. Der **verbunden**-Indikator überwacht Bluetooth separat.

**Testen Sie die App zunächst mit einer Testnachricht.** Eine simulierte Sitzung kann echte Abläufe durchführen. Beide Anleitungen unten beginnen mit der Verbindungskontrolle und einer Benachrichtigung.

<a name="secure-address"></a>

## Sichere Adresse

Wenn eine Verbindung als "**Angehalten**" angezeigt wird, erhalten Ihre Einstellungen keine Aktualisierungen, bis Sie eine sichere Adresse gespeichert haben.

1. Überprüfen Sie den Pairing-Code in Home Assistant. Verwenden Sie eine HTTPS-Adresse für denselben Home Assistant-Server, der von Ihrem Telefon mit einem vertrauenswürdigen Zertifikat erreichbar ist. Eine lokale HTTP-Adresse kann angezeigt werden, wenn Home Assistant keine sichere interne URL konfiguriert hat.
2. Fragen Sie die Person, die Ihren Server verwaltet, nach der sicheren Adresse. Ändern Sie nicht einfach nur die Buchstaben in der alten URL. Behalten Sie den ursprünglichen privaten Pfad `/api/webhook/…` bei und geben Sie den Code niemals an eine andere Website weiter.
3. In **Einstellungen → Smart Home**, wählen Sie das Ziel und **Name oder Adresse bearbeiten**. Fügen Sie den vollständigen, sicheren Link ein, überprüfen Sie den Host und speichern Sie die Einstellungen. Das Ändern der Adresse löscht alle in der Warteschlange befindlichen Nachrichten und ändert die Maschinenidentifikatoren. Überprüfen Sie alle Routinen, die auf eine bestimmte Maschine abzielen.
4. Deaktivieren Sie vor der Verwendung von **Testereignisse → Verbindungstest** alle tatsächlichen Aktionen. Überprüfen Sie den Empfang in Home Assistant und aktivieren Sie dann nur die Routinen, die Sie verwenden möchten.

<a name="when-home-assistant-opens-but-updates-are-missing"></a>

## Wenn Home Assistant geöffnet wird, aber Updates fehlen

Wenn OpenSnooze **Lieferung nicht bestätigt** anzeigt, hat Home Assistant geantwortet, aber nicht angegeben, ob es das Ereignis erhalten hat. Überprüfen Sie die **Aktualisierung** Uhrzeit Ihres Telefons in Home Assistant, bevor Sie es erneut versuchen. Wenn Sie eine Webhook-Automatisierung selbst erstellt haben, überprüfen Sie deren Protokoll. Es ist möglich, dass sie bereits ausgeführt wurde.

**Verwenden Sie Tailscale?** Behalten Sie die aktuelle HTTPS-Adresse. Auf Ihrem iPhone oder iPad können Sie sich mit einem sechsstelligen Code verbinden.

1. In Home Assistant, öffnen Sie **Einstellungen → Geräte und Dienstleistungen → OpenSnooze**. Tippen Sie auf das Zahnradsymbol neben Ihrem Gerät. Wählen Sie **Erlaube den Zugriff für Tailscale-Geräte → Verbinden und Verbindung prüfen**. Lassen Sie diese Seite geöffnet.
2. Innerhalb von drei Minuten öffnen Sie Ihr gespeichertes Ziel in OpenSnooze. Tippen Sie auf **Testereignisse → Verbindungstest → Versenden Sie Testveranstaltung**.
3. Geben Sie die sechs Ziffern von OpenSnooze in Home Assistant ein, wählen Sie dann **Gerät bestätigen**. Senden Sie eine zweite Überprüfung und suchen Sie nach einem **Aktualisierung** mit dem Ereignistyp `test`.

Wenn Ihre App keinen Code anzeigt, [Wählen Sie das Gerät nach Namen aus oder geben Sie die Adresse ein](https://github.com/swiftyspiffy/hass-opensnooze#using-tailscale). Home Assistant muss die eigene Adresse des Geräts erkennen. **Überprüfen oder entfernen Sie genehmigte Geräte** ermöglicht es Ihnen, den Tailscale-Zugriff für ein verloren gegangenes oder ausgetauscht Gerät zu deaktivieren.

**Verwenden Sie Home Assistant Link?** Wenn Sie ein Abonnement haben, können Sie Ereignisse über Nabu Casa senden. Wählen Sie im Einstellungsmenü **Home Assistant Cloud (Link)**, aktivieren Sie diese Funktion und speichern Sie die Einstellung. Öffnen Sie das Einstellungsmenü erneut und wählen Sie **Anzeigen des Cloud-Kopplungscodes**. Scannen Sie diesen privaten Code in OpenSnooze und speichern Sie ihn. Testen Sie die Verbindung. Deaktivieren Sie den Cloud-Zugriff im selben Menü, um die Verbindung zu beenden. Die Option für das Heimnetzwerk bleibt weiterhin verfügbar.

Diese Optionen erfordern Version 0.3.0 oder eine spätere Version der OpenSnooze-Integration.

<a name="recover-a-missed-night"></a>

## Eine verpasste Nacht wiederherstellen

Verwenden Sie ein Ziel, das mit der Version 0.4.0 oder höher von [OpenSnooze Integration](https://github.com/swiftyspiffy/hass-opensnooze) kompatibel ist. Ein direkter Automatisierungs-Webhook kann Aktionen auf jeder Nachricht ausführen.

1. Öffnen Sie **Einstellungen → Smart Home**, wählen Sie Ihr Home Assistant-Ziel aus und tippen Sie auf **Vorherige Nacht wiedergeben**.
2. Überprüfen Sie das Gerät, das Datum sowie die erfassten Start- und Endzeiten. Tippen Sie auf **Aufgezeichnete Nacht**, um ein anderes Datum auszuwählen. Nur gespeicherte Berichte mit vollständigen Zeitintervallen sind verfügbar.
3. Schalten Sie **Live-Routinen jetzt ausführen** aus. Tippen Sie **In den Kalender speichern** an und bestätigen Sie. In Home Assistant öffnen Sie **Kalender** und wählen Sie **Therapiehistorie** aus. Sie sehen jede Sitzung an ihrem ursprünglichen Datum. Ihr Score, der Druck und andere Messwerte bleiben privat.

**Möchten Sie, dass die Beleuchtung oder die Jalousien jetzt reagieren?** In Home Assistant, öffnen Sie **Einstellungen → Geräte und Dienstleistungen → OpenSnooze**. Tippen Sie auf das Zahnrad neben Ihrem Gerät, aktivieren Sie **Ermöglichen Sie die Wiedergabe in Echtzeit** und speichern Sie die Einstellungen. In OpenSnooze, stellen Sie sicher, dass beide Sitzungselemente aktiviert sind und dass das Gerät zugelassen ist. Wählen Sie die Nacht aus, aktivieren Sie **Live-Routinen jetzt ausführen**, tippen Sie auf **Speichern und Routinen ausführen** und bestätigen Sie. Überprüfen Sie zuerst Ihre Umgebung. Echte Geräte können sich bewegen.

OpenSnooze überprüft die gespeicherte Sitzung anhand Ihrer Einstellungen für das Teilen und das Aufwachen. Home Assistant führt einen Start- und einen Endvorgang, die etwa eine Sekunde auseinanderliegen, auch bei einer Nacht mit Unterbrechungen. Home Assistant überprüft die aktuelle Uhrzeit und protokolliert neue Aktionen. Eine aktive Therapie und zuvor abgespielte Sitzungen können eine erneute Wiedergabe blockieren. Wenn die Auslieferung unsicher ist, überprüfen Sie **Kalender** und die Automatisierung **Protokolle**, bevor Sie es erneut versuchen. Die App stellt niemals eine Wiedergabe in eine Warteschlange, um sie später auszuführen.

<a name="morning-shades"></a>

## Morgens die Jalousien öffnen

Der Auslöser ist das Beenden der Therapie durch das Gerät. Ein Zeitfenster am Morgen verhindert, dass eine Maskenpause um 3 Uhr morgens die Jalousien hochfährt.

<img src="Images/shades.png" width="384" alt="Wenn eine Sitzung zwischen 6:00 Uhr und 13:00 Uhr endet, öffnen Sie die Vorhänge im Schlafzimmer.">

1. [Einmal verbinden](#connect-once). Öffnen Sie in Home Assistant **Einstellungen → Automatisierungen & Szenen → Automatisierung erstellen → Neue Automatisierung erstellen**.
2. Unter **Wann**, wählen Sie **Trigger hinzufügen → Nach Ziel**. Wählen Sie die Entität **Aktualisierung** des Telefons OpenSnooze aus, wählen Sie [Ereignis empfangen](https://www.home-assistant.io/triggers/event.received/) und wählen Sie den Ereignistyp `test`.
3. Unter **Dann führen Sie Folgendes aus**, fügen Sie [Erstellen Sie eine permanente Benachrichtigung](https://www.home-assistant.io/integrations/persistent_notification/) hinzu mit der Meldung: "Die Jalousien würden jetzt geöffnet." Speichern Sie die Automatisierung.
4. Senden Sie eine weitere **Verbindungstest** von OpenSnooze. Suchen Sie die Nachricht in Home Assistant. Wenn sie fehlt, [Überprüfen Sie den Verlauf](#trace-a-missed-routine), bevor Sie fortfahren.
5. Bearbeiten Sie die Automatisierung. Ersetzen Sie `test` durch **nur** `session_ended`. Unter **Und falls** fügen Sie ein [Zeitbedingung](https://www.home-assistant.io/conditions/time/) hinzu. Probieren Sie **nach 6:00 Uhr morgens** und **vor 13:00 Uhr** aus, oder wählen Sie ein Zeitfenster, das zu Ihren Morgenabläufen passt.
6. Lassen Sie die Benachrichtigung für einen Morgen aktiviert, um die Zeit einzustellen. Wenn es funktioniert, ersetzen Sie diese Einstellung durch [Öffnen Sie die Abdeckung](https://www.home-assistant.io/actions/cover.open_cover/) und wählen Sie **nur die Jalousien im Schlafzimmer**. Speichern Sie die Änderungen.

**Möchten Sie morgens kurz aufstehen?** In OpenSnooze bietet **Einstellungen → Verbindung & Aktivität → Pause von zulassen → 5 Minuten** Ihnen Zeit, die Therapie neu zu starten. Diese Verzögerung beeinflusst auch andere Sitzungsfunktionen und Warnmeldungen. Sie erfordert eine weitere Bestätigung vom Gerät, die verzögert oder übersehen werden kann, während das Telefon gesperrt ist. Verwenden Sie **Keine Verzögerung** für die schnellste Reaktionszeit.

<a name="bedtime-door-check"></a>

## Abends Türen prüfen

Erhalten Sie eine Benachrichtigung, wenn ein Schloss oder eine Garagentür Aufmerksamkeit erfordert, einschließlich wenn ein Gerät seinen Status nicht melden kann. Diese Routine prüft lediglich den Zustand und sendet eine Nachricht. Sie öffnet oder schließt niemals eine Tür und betätigt auch keine Schlösser.

<img src="Images/doors.png" width="384" alt="Wenn die Garagentür geöffnet ist, wenn eine Sitzung beginnt, senden Sie eine Erinnerung.">

1. [Einmal verbinden](#connect-once). Erstellen Sie eine **neue** Automatisierung. Unter **Wann** wählen Sie **Trigger hinzufügen → Nach Ziel**. Wählen Sie die Entität "**Aktualisierung**" des Telefons aus, dann **Ereignis empfangen** und den Ereignistyp `test`.
2. Unter **Und falls**, fügen Sie **Blöcke → Nicht** hinzu. Innerhalb von **Nicht**, wählen Sie **Blöcke → Und** einmal aus. Innerhalb dieser Gruppe fügen Sie für jedes Gerät, das Sie überprüfen möchten, ein [Gerätezustand](https://www.home-assistant.io/conditions/state/) hinzu.
   - Die Vordertür [sperren](https://www.home-assistant.io/integrations/lock/) ist **Gesperrt**.
   - Das Hintertürschloss befindet sich an Position **Gesperrt**.
   - Jeder Garagenstellplatz [Tür](https://www.home-assistant.io/integrations/cover/) ist **Geschlossen**.
   - Um zu überprüfen, ob eine Tür tatsächlich geschlossen ist, fügen Sie den Türkontakt-Sensor ebenfalls als **Geschlossen** hinzu. Ein Schloss allein gibt lediglich die Position des Riegels an.
3. Unter **Dann führen Sie Folgendes aus**, wählen Sie [Senden Sie eine Benachrichtigung an Ihr Telefon](https://companion.home-assistant.io/docs/notifications/notifications-basic/), wenn Sie die Home Assistant-Begleit-App installiert haben, oder **Erstellen Sie eine permanente Benachrichtigung** für eine Meldung innerhalb von Home Assistant. Versuchen Sie beispielsweise: "Bitte überprüfen Sie die Türen. Das Schloss oder die Garagentür konnte nicht bestätigt werden."
4. Speichern und senden Sie einen **Verbindungstest**. Wenn alle Zustände übereinstimmen, sollte der [Automatisierungsverfolgung](https://www.home-assistant.io/docs/automation/testing/) bei dieser Bedingung stoppen. Um den Alarm zu testen, ohne eine Tür berühren zu müssen, ändern Sie vorübergehend eine Bedingung von **Gesperrt** zu **Entsperrt**, während dieses Schloss **Gesperrt** anzeigt. Speichern Sie, senden Sie eine weitere Prüfung und bestätigen Sie, dass die Benachrichtigung eintrifft.
5. Stellen Sie **Gesperrt** wieder her und ändern Sie den Auslöser von `test` in **nur** `session_started`. Speichern Sie die Änderungen. Fügen Sie ein Zeitfenster für den Abend hinzu, falls Sie Nickerchen überspringen möchten.

**Warum gibt es diese zwei Gruppen?** [Und](https://www.home-assistant.io/conditions/and/) fragt, ob jedes Gerät den erwarteten Status meldet. [Nicht](https://www.home-assistant.io/conditions/not/) kehrt diese eine Antwort um. Ein einzelnes, entsperrtes, blockiertes, geöffnetes, unbekanntes oder nicht verfügbares Gerät reicht aus, um eine Benachrichtigung zu erhalten.

Nutzen Sie dies als zusätzliche Erinnerung. Ein verpasster Ereignis, eine veraltete Sensoranzeige oder eine verzögerte Benachrichtigung können dazu führen, dass Sie keine Informationen erhalten. Stille bestätigt nicht, dass alles in Ordnung ist.

<a name="keep-home-routines-off-when-traveling"></a>

## Deaktivieren Sie die Heim-Einstellungen, wenn Sie unterwegs sind

Wählen Sie das Gerät aus, das sich in Ihrem Schlafzimmer befindet. Es funktioniert mit Home Assistant, MQTT, Node-RED und n8n. Sie können beide Geräte weiterhin zusammen in den Bereichen "Nacht" und "Verlauf" sehen.

<img src="Images/homeOnly.png" width="384" alt="Nur ausgewählte Geräte sind aktiviert. Nur &quot;Heim&quot; ist ausgewählt, und &quot;Reisen&quot; ist nicht ausgewählt.">

1. Öffnen Sie **Einstellungen → Smart Home**. Tippen Sie auf die Verbindung, die Ihre Heimroutinen steuert.
2. Tippen Sie auf **Geräte** und schalten Sie **Nur ausgewählte Geräte** ein.
3. Unter **Verwenden Sie nur ein Gerät** tippen Sie auf **Nur Heimgerät**. Wenn Sie Ihrem Gerät noch keinen Namen gegeben haben, suchen Sie stattdessen nach seinem Modell.
4. Überprüfen Sie **Therapie gestartet** für die Schlafenszeit und **Therapie beendet** für das Aufwachen. Tippen Sie auf **Sichern**. Die gleichen Einstellungen müssen auch in der Verbindung aktiviert sein. Wiederholen Sie diesen Vorgang für jede Heimverbindung.
5. Gehen Sie zurück zu **Smart Home** und öffnen Sie **Automatisierungssimulator**. Wählen Sie eine gespeicherte Nacht aus Ihrem Reisegerät aus. Suchen Sie nach **Ausgenommen Maschinen**. Diese Vorschau sendet keine Daten. **Testereignisse** kann echte Abläufe starten.

Neue Geräte bleiben ausgeschaltet, bis Sie sie auswählen. Diese Einstellung wird vom Gerät übernommen, sodass, wenn Sie beispielsweise das Schlafzimmergerät auf eine Reise mitnehmen, Sie es in dieser Liste deaktivieren, bevor Sie losfahren. HMS-CPAP fasst seine Live-Sitzungen unter einer einzigen Option zusammen. Ein Transcend Micro kann nur gespeicherte Berichte teilen.

<a name="trace-a-missed-routine"></a>

## Verfolgen Sie eine verpasste Routine

Überprüfen Sie dies in der angegebenen Reihenfolge, um festzustellen, wo das Signal unterbrochen wurde.

<img src="Images/trace.png" width="384" alt="Suchen Sie nach der Meldung &quot;Sitzung beendet&quot;, gefolgt von &quot;Smart-Home-Update gesendet&quot;. Überprüfen Sie anschließend die Automatisierung in Home Assistant.">

1. **Hat OpenSnooze das erkannt?** In **Einstellungen → Verbindung & Aktivität → Letzte Aktivitäten**, suchen Sie nach **Therapie gestartet** oder **Therapie beendet** zur erwarteten Zeit. Eine Bluetooth-Verbindung, die unterbrochen wird, wird nicht als Stopp betrachtet. Öffnen Sie OpenSnooze erneut, wenn Sie es versehentlich geschlossen haben.
2. **Hat das Telefon diese Information gesendet?** Suchen Sie nach **Smart Home Update gesendet**, **Ich warte auf eine Wiederversendung** oder **Lieferung versagt**. Überprüfen Sie die Schalter unter **Einstellungen → Smart Home →** Ihrem Zielort. Ein gespeicherter Bericht kann später eintreffen, ohne dass eine verpasste Sitzung erneut abgespielt werden muss.
3. **Hat Home Assistant das empfangen?** Überprüfen Sie die **Aktualisierung** Uhrzeit und den Ereignistyp auf dem Telefon. Senden Sie gegebenenfalls eine **Verbindungstest**. Dies dient zur Überprüfung des Pfads zu Home Assistant. Eine abgeschlossene Routine, die nur auf Sitzungselemente reagiert, sollte diese Meldung ignorieren.
4. **Was wurde ausgeführt?** Öffnen Sie die [Ablaufverfolgung](https://www.home-assistant.io/docs/automation/testing/) Einstellungen für diesen Zeitraum. Überprüfen Sie das ausgewählte Telefon, den Ereignistyp, den Zeitrahmen und jede Bedingung. Vermeiden Sie es, die abschließenden Aktionen manuell auszuführen, während Sie Probleme mit den beweglichen Jalousien beheben.

[Alle Anleitungen](README.md)

---

<p align="center">
  <a href="../../../Guides/HomeAssistant.md">English</a>&nbsp; <a href="../../bg/Guides/HomeAssistant.md">Български</a>&nbsp; <strong>Deutsch</strong>&nbsp; <a href="../../es/Guides/HomeAssistant.md">Español</a>&nbsp; <a href="../../fr/Guides/HomeAssistant.md">Français</a>&nbsp; <a href="../../it/Guides/HomeAssistant.md">Italiano</a>&nbsp; <a href="../../ja/Guides/HomeAssistant.md">日本語</a><br>
  <a href="../../ko/Guides/HomeAssistant.md">한국어</a>&nbsp; <a href="../../pt/Guides/HomeAssistant.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/HomeAssistant.md">Русский</a>&nbsp; <a href="../../fi/Guides/HomeAssistant.md">Suomi</a>&nbsp; <a href="../../uk/Guides/HomeAssistant.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/HomeAssistant.md">简体中文</a>
</p>
