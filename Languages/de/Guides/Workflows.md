# Weitere Dienste verbinden

[Alle Anleitungen](README.md) · [Node-RED](#bedtime-lamp) · [n8n](#nightly-log) · [MQTT](#mqtt-dashboard)

Jedes Ziel verfügt über eigene Schalter in **Einstellungen → Smart Home**. Beginnen Sie mit deaktivierter automatischer Freigabe. Wählen Sie nur die Messwerte aus, die Sie freigeben möchten. Halten Sie Adressen privat und verwenden Sie einen Empfänger, dem Sie vertrauen. Ein **Verbindungstest** testet die Verbindung, ohne Ihren Bericht zu senden. Andere Testläufe verwenden simulierte Messwerte und können dennoch echte Aktionen ausführen.

<a name="bedtime-lamp"></a>

## Nachtlicht

Verwenden Sie dies, wenn Sie bereits eine dimmbare Lampe über Node-RED steuern. Sie benötigen eine aktive Datenquelle, wie z.B. ein [AirSense 11 mit Keep connected](Machines.md#airsense-11-pairing). Keine nächtlichen Messungen sind erforderlich.

<img src="Images/lamp.png" width="384" alt="Wenn eine Sitzung beginnt, werden Testveranstaltungen übersprungen, und die Lampe wird für tatsächliche Ereignisse auf 15 Prozent gedimmt.">

1. Importieren Sie die [Node-RED-Ablauf](../../../Examples/Node-RED.json). In **Choose a private path** ersetzen Sie den Platzhalter durch einen langen, zufälligen Wert. Beschränken Sie den Zugriff auf Ihr Netzwerk und führen Sie die Installation durch.
2. In OpenSnooze, wählen Sie **Einstellungen → Smart Home → Weitere Webhook**. Fügen Sie die vollständige HTTPS-Adresse dieses Pfads ein, nennen Sie sie "Nachttischlampe" und tippen Sie auf **Verbindung speichern**.
3. Öffnen Sie **Nachtlicht → Testereignisse → Verbindungstest → Versenden Sie Testveranstaltung**. Suchen Sie `test` in der Debug-Leiste von Node-RED.
4. Im Ablauf: Verbinden Sie den **zweite**-Ausgang von **Night / Start / End / Test / Connection / Live** mit einem temporären Debug-Knoten, der nur `msg.payload.event_type` anzeigt. Stellen Sie den Ablauf bereit und senden Sie **Testereignisse → Therapie gestartet**. Erwarten Sie `session_started`.
5. Ersetzen Sie diesen temporären Knoten durch einen [Umschaltknoten](https://nodered.org/docs/user-guide/nodes#switch), der nur Nachrichten weiterleitet, bei denen `msg.payload.simulated` und **is null** zutreffen. Echte Ereignisse lassen dieses Feld aus. Test-Ereignisse setzen es auf `true`. Nach dem Umschalten ersetzen Sie die eingehende Nutzdaten durch den Befehl, den Ihr vorhandener Lampenstrom erwartet, z. B. eine feste Helligkeit von 15 %. Ein fester Wert ist sicher, auch wenn eine Nachricht zweimal empfangen wird.
6. Führen Sie die simulierte Inbetriebnahme durch und wiederholen Sie sie. Die Lampe sollte sich nicht ändern. In OpenSnooze aktivieren Sie **Therapie gestartet** unter **Live-Ereignisse** für dieses Ziel. Überprüfen Sie die Lampe bei Ihrer nächsten echten Sitzung.

Wenn Sie Ihr Gerät auch für Nickerchen verwenden, fügen Sie eine Abendzeitbedingung in Ihren Lampenablauf ein.

<a name="nightly-log"></a>

## Tägliche Aufzeichnung

Verwenden Sie n8n, um sicherzustellen, dass pro Berichtsdatum eine Zeile vorhanden ist. Dieses Beispiel geht von einer einzigen Maschine aus. Berichte von verschiedenen Maschinen mit demselben Datum können sich gegenseitig überschreiben. Wählen Sie eine private Gruppe [n8n-Projekt](https://docs.n8n.io/data/data-tables/), deren Mitglieder Ihre Daten einsehen können.

<img src="Images/nightlyLog.png" width="384" alt="Ein einzelner Eintrag vom 21. Dezember zeigt eine Schlafzeit von 6 Stunden 30 Minuten, die in der App n8n als 6,5 Stunden angezeigt wird.">

1. [Richten Sie den mitgelieferten n8n-Workflow ein](SmartHome.md#n8n) und überprüfen Sie die Verbindung. Erstellen Sie in diesem Projekt eine Datentabelle mit einer Textspalte mit dem Namen `night` und einer Zahlen-Spalte mit dem Namen `hours`.
2. Verbinden Sie [Filter](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.filter/) mit [regelmäßige Ausgabe](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.respondtowebhook/) von **Night saved**. Verwenden Sie eine boolesche Bedingung und stellen Sie sicher, dass der folgende Ausdruck wahr ist. Dies schließt Tests und fehlende Nutzung aus, während ein gemeldeter Wert von Null beibehalten wird.

   ```js
   {{ $json.body.simulated !== true && !!$json.body.date && typeof $json.body.usage_minutes === 'number' }}
   ```

3. Verbinden Sie den Filter mit einem [Daten-Tabelle-Knoten](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.datatable/rows/). Wählen Sie **Row → Upsert** und die Tabelle, die Sie erstellt haben. Ordnen Sie `night` mit `{{ $json.body.date }}` ab. Ordnen Sie `night` demselben Wert zu und `hours` mit `{{ $json.body.usage_minutes / 60 }}`. Veröffentlichen Sie den Workflow.
4. Im gespeicherten OpenSnooze-Ziel, senden Sie **Testereignisse → Vollendete Nacht**. Die Tabelle sollte leer bleiben. Wählen Sie dann unter **Nachtliche Ergebnisse** nur **Nutzungszeit** aus. Tippen Sie auf **Letzte Nacht überprüfen & senden**, überprüfen Sie das Datum und das Ziel und senden Sie einen vollständigen Bericht, wenn Sie bereit sind.
5. Überprüfen Sie die Tabelle, um das Datum und die Uhrzeit zu sehen. Das erneute Senden des gleichen Berichts sollte die gleiche Zeile aktualisieren. Wenn Sie möchten, dass dies automatisch geschieht, aktivieren Sie **Nach jedem Speichern senden**.

Eine teilweise Nacht kann sich bei der nächsten Speicherung ändern. Um nur vollständige Berichte zu erfassen, fügen Sie `&& $json.body.partial === false` zum Filterausdruck hinzu. Überprüfen Sie die Tabelle selbst, da der Arbeitsablauf reagiert, bevor die Zeile geschrieben wird.

## MQTT-Dashboard

Verwenden Sie diese Funktion, wenn Ihr Dashboard JSON-Daten von einem MQTT-Broker lesen kann.

<img src="Images/mqtt.png" width="384" alt="Wählen Sie die Nutzungsdauer, überprüfen Sie die Daten der letzten Nacht und senden Sie diese, und prüfen Sie anschließend die gleiche Dauer im Dashboard.">

1. In **Einstellungen → Smart Home → MQTT** geben Sie bitte Ihre Broker-Adresse und ein entsprechendes Konto ein und tippen Sie dann auf **Verbindung speichern**. Verwenden Sie den TLS-Port Ihres Brokers mit `mqtts://`.
2. Öffnen Sie das gespeicherte Ziel und erweitern Sie **MQTT Einzelheiten**. Kopieren Sie den Eintrag, der mit `/#` endet. Erteilen Sie der App die Berechtigung, in diesem Kanal zu veröffentlichen, und Ihrem Dashboard die Berechtigung, diesen Kanal auszulesen.
3. Starten Sie zuerst den Dashboard-Abonnenten. Senden Sie **Testereignisse → Verbindungstest** und suchen Sie nach `test` im Thema, das mit `/test` endet. Der Broker speichert diese Nachrichten nicht für spätere Abonnenten.
4. Für Ihr Dashboard ersetzen Sie das letzte "`/#`" durch "`/night`". Zeigen Sie die Flags "`date`", "`usage_minutes`" und "`partial`" des Berichts an. Ignorieren Sie Meldungen, bei denen "`simulated`" wahr ist. Zeigen Sie einen Bindestrich an, wenn ein Messwert fehlt.
5. In OpenSnooze, wählen Sie **Nutzungszeit**, löschen Sie alle unerwünschten Felder und tippen Sie auf **Letzte Nacht überprüfen & senden**. Überprüfen Sie Datum und Wert auf dem Dashboard, bevor Sie **Nach jedem Speichern senden** aktivieren.

Für eine regelmäßige Anwendung, abonnieren Sie stattdessen `/session` und aktivieren Sie die beiden Sitzungsumschaltungen. Überprüfen Sie [Textfelder](SmartHome.md#message-format) und [MQTT-Erkennung](SmartHome.md#mqtt-and-home-assistant-discovery) für weitere Optionen.

[Alle Anleitungen](README.md)

---

<p align="center">
  <a href="../../../Guides/Workflows.md">English</a>&nbsp; <a href="../../bg/Guides/Workflows.md">Български</a>&nbsp; <strong>Deutsch</strong>&nbsp; <a href="../../es/Guides/Workflows.md">Español</a>&nbsp; <a href="../../fr/Guides/Workflows.md">Français</a>&nbsp; <a href="../../it/Guides/Workflows.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Workflows.md">日本語</a><br>
  <a href="../../ko/Guides/Workflows.md">한국어</a>&nbsp; <a href="../../pt/Guides/Workflows.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Workflows.md">Русский</a>&nbsp; <a href="../../fi/Guides/Workflows.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Workflows.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Workflows.md">简体中文</a>
</p>
