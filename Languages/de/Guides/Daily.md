# Hilfe im Alltag

[Alle Anleitungen](README.md)

<a name="morning-notification"></a>

## Mitteilung am Morgen

OpenSnooze kann das Ende der Therapie als Wecksignal verwenden. Es kann nicht erkennen, ob Sie wach sind oder nur eine Pause machen. Hier erfahren Sie, wie Sie eine freundliche Nachricht erhalten, zehn Minuten nachdem Ihr AirSense 11 die Therapie beendet hat.

<img src="Images/morning.png" width="384" alt="Nachdem eine Sitzung beendet wurde, wird Folgendes ausgewählt: Eine Wartezeit von zehn Minuten. Die Dauer und der Wert werden überprüft.">

1. [Verbinden Sie Ihr AirSense 11](Machines.md#airsense-11-pairing). Unter **Einstellungen → Geräte → AirSense 11**, aktivieren Sie **Verbindung halten**. Aktivieren Sie **Nächte automatisch speichern**, wenn Sie den Bericht auch im Verlauf speichern möchten.
2. Öffnen Sie **Einstellungen → Mitteilungen → Schlafübersicht**. Wählen Sie **Nach dem Ende einer Therapie**, stellen Sie **Warten** auf **0 Stunden, 10 Minuten** und wählen Sie die Tage aus, an denen Sie die Funktion nutzen möchten.
3. Schalten Sie **Meine Werte anzeigen** ein und wählen Sie **Dauer**, **Punkte**, **AHI** oder **Leckage**, um Ihre Ergebnisse anzuzeigen. Behalten Sie den Standardtitel für eine morgendliche Begrüßung bei oder fügen Sie eigene Wörter hinzu. Tippen Sie auf **Alle ausblenden**, um die Zahlen von Ihrem Sperrbildschirm zu entfernen.
4. Tippen Sie auf **Diese Vorschau als Test senden**. Erlauben Sie Benachrichtigungen, falls Sie dazu aufgefordert werden. Überprüfen Sie den Text und tippen Sie dann auf **Aktivieren**. Ein Testlauf ändert den Zeitplan nicht.

Wenn Sie die Therapie während der Wartezeit erneut beginnen, löscht OpenSnooze den ausstehenden Zusammenfassungsbericht. Wenn Sie Messwerte ausgewählt haben, fragt OpenSnooze das Gerät danach. Wenn das Gerät noch den Bericht erstellt, können Sie möglicherweise sehen, wie viel Therapie OpenSnooze erfasst hat, wenn Sie **Dauer** ausgewählt haben. Lassen Sie die Benachrichtigung im Benachrichtigungszentrum, damit spätere Messwerte sie unauffällig ersetzen.

**Möchten Sie lieber eine direkte Nachricht senden?** Wählen Sie **Einstellungen → Mitteilungen → Therapie beendet** und schreiben Sie eine kurze Nachricht ohne Zahlen. Lassen Sie diesen Schritt aus, wenn Sie nur die Zusammenfassung mit Verzögerung erhalten möchten.

**Berichte importieren?** Wählen Sie **Nach dem Speichern eines Berichts** in **Schlafübersicht**. Der Timer startet, sobald Sie speichern, auch wenn Sie die Daten am Nachmittag importieren. Sie können eine Wartezeit von null Minuten auswählen.

<a name="scheduled-reports"></a>

## Geplante Berichte

<img src="Images/schedule.png" width="384" alt="Eine bestimmte Zeit wird festgelegt, beispielsweise 8:00 Uhr morgens an Dienstagen und Freitagen.">

- **Dienstag- und Freitagmorgen.** Öffnen Sie **Einstellungen → Mitteilungen → Schlafübersicht → Zu einem bestimmten Zeitpunkt**. Stellen Sie **8:00 Uhr** ein und tippen Sie auf die Tagesbuttons, bis nur Dienstag und Freitag ausgewählt sind. Aktivieren Sie **Meine Werte anzeigen**, falls gewünscht, wählen Sie Ihre Messwerte aus und tippen Sie dann auf **Aktivieren** oder **Änderungen speichern.**.
- **Eine wöchentliche Zusammenfassung.** Öffnen Sie **Einstellungen → Mitteilungen → 7-Tage-Rückblick**. Wählen Sie nur den Montag aus, wählen Sie eine Zeit und aktivieren Sie die Funktion. Die Zusammenfassung zeigt Durchschnittswerte basierend auf den Messwerten der letzten sieben Tage.

Verwenden Sie **Zusammenfassung hinzufügen** oder **Zusammenfassung hinzufügen**, um separate Zeitpläne für Wochentage und Wochenenden zu erstellen, wobei jeder Zeitplan eigene Einstellungen hat. Tippen Sie auf einen Zeitplan, um ihn zu bearbeiten oder zu löschen. Eine Messung ohne gültigen Bericht wird übersprungen.

<a name="equipment-reminders"></a>

## Geräte-Erinnerungen

<img src="Images/supplies.png" width="384" alt="Eine Erinnerung für Sonntagmorgen um 9:00 Uhr, um Ihre Maske, Schläuche und Verbrauchsmaterialien zu überprüfen.">

1. Öffnen Sie **Einstellungen → Mitteilungen → Pflege der Ausrüstung**.
2. Wählen Sie einen Tag und eine Uhrzeit, zum Beispiel einen Sonntagmorgen. Schreiben Sie eine Erinnerung wie "Maske, Schlauch und Zubehör überprüfen".
3. Versuchen Sie **Diese Vorschau als Test senden** und tippen Sie dann auf **Aktivieren**.

Wenn Ihr importierter Bericht zukünftige Austauschtermine anzeigt, öffnen Sie **Zubehör → Austauschtage** und tippen Sie **Erinnerung an Fälligkeitsdatum** für das jeweilige Ersatzteil. Tippen Sie **Erinnerung zu stornieren**, um den Vorgang zu beenden.

<a name="ask-siri"></a>

## Fragen Sie Siri

<img src="Images/siri.png" width="384" alt="Mit aktivierten Verknüpfungen können Sie sagen: &quot;Siri, lies mir meine letzte Nacht in OpenSnooze vor.&quot;">

1. Speichern Sie einen echten Bericht und öffnen Sie **Einstellungen → Auf einen Blick**. Aktivieren Sie **Verknüpfungen**.
2. An einem privaten Ort können Sie sagen: "Siri, lies meinen letzten Schlafbericht in OpenSnooze." Entsperren Sie Ihr Gerät, falls Sie dazu aufgefordert werden.
3. Achten Sie zuerst auf das Datum. Die Verknüpfung zeigt Ihre zuletzt gespeicherte Nachtaufnahme von der ausgewählten Maschinenansicht an. Sie startet keine neue Synchronisierung.

Für die Eingabe einer einzelnen Zahl verwenden Sie **Erhalten Sie die neueste Nachtmessung** in Apple Shortcuts und wählen Sie eine Messgröße wie **Therapiezeit in Minuten**.

<a name="sleep-stages"></a>

## Schlafphasen

<img src="Images/stages.png" width="384" alt="In diesem Beispiel fällt eine Unterbrechung in der Therapie mit der Wachzeit zwischen zwei Phasen des Tiefschlafs (&quot;Core Sleep&quot;) zusammen.">

1. Öffnen Sie **Nacht** und wählen Sie ein Datum aus, für das Schlafdaten in der Apple Health-App vorhanden sind.
2. Tippen Sie auf **Schlafphasen** und gewähren Sie bei Aufforderung den Zugriff auf die Schlafdaten. Wenn Sie die Karte ausgeblendet haben, öffnen Sie **Nacht → … → Nacht anpassen** und zeigen Sie sie erneut an.
3. Wenn **Quelle** angezeigt wird, wählen Sie die App oder das Gerät aus, mit dem Sie einen Vergleich durchführen möchten. Suchen Sie die **Therapie**-Zeile neben den Schlafphasen.

Die Therapiezeile benötigt die erfassten Start- und Endzeiten. Eine reine Angabe der Gesamttherapiedauer reicht nicht aus, um anzuzeigen, wann die Maske getragen wurde. Wenn keine Phasen angezeigt werden, überprüfen Sie das Datum und den Zugriff auf die Schlafdaten in der App "Gesundheit" auf diesem Gerät. [Nähere Synchronisierung](Devices.md#sync-iphone--ipad) hinterlässt Apple Health-Daten auf dem ursprünglichen Gerät.

## Wochenziel

**Verlauf → Wochenziel** Legen Sie die Dauer und die Anzahl der Nächte für die sieben Tage bis einschließlich des ausgewählten Datums fest. Fehlende, unvollständige, geschätzte oder überlappende Nächte bleiben ungeklärt. Punktzahl und PDF-Ziel bleiben unverändert.

<a name="missing-night"></a>

## Verpasste Nacht

In **Einstellungen → Mitteilungen → Vermisster Bericht**, wählen Sie eine Zeit, die nach Ihrer üblichen Aufwachzeit liegt. Tippen Sie auf die Erinnerung, um die Verbindung zu überprüfen. Die Überprüfung verwendet das Datum von gestern und aktualisiert die Erinnerungen für die nächste Woche, wenn Sie die App öffnen.

Vergleichen Sie beim erwarteten Gerät **Zuletzt geprüft** und **Letzte gespeicherte Nacht**. Tippen Sie für einen neuen Versuch auf **Erneut prüfen**.

<img src="Images/missing.png" width="384" alt="Der letzte Kontakt war heute, aber die letzte Synchronisierung fand gestern statt. Suchen Sie nach der Option &quot;Letzte 14 Tage&quot; auf dem Bildschirm von AirSense.">

1. Wenn Sie mehr als eine Maschine verwenden, wählen Sie **Einstellungen → Geräte → Nächte anzeigen von → Alle Geräte**. Überprüfen Sie die Daten in der Nähe des erwarteten Datums. Ein Nachtbericht kann das Datum enthalten, an dem Sie ins Bett gegangen sind.
2. Für AirSense 11: Öffnen Sie **Einstellungen → Verbindung & Aktivität**. Vergleichen Sie **Letzte Kontaktaufnahme** mit **Letzte Synchronisierung**. Nur ein neuer Kontakt bedeutet nicht unbedingt, dass ein neuer Bericht gespeichert wurde. Suchen Sie nach **AirSense Gesparte Nächte** in **Letzte Aktivitäten**.
3. Mit eingeschaltetem Gerät in der Nähe, öffnen Sie **Einstellungen → Geräte → AirSense 11**. Verbinden Sie das Gerät gegebenenfalls erneut, tippen Sie auf **Letzte 14 Tage auslesen**, überprüfen Sie die Daten und tippen Sie auf **Nächte speichern**.
4. Wenn die Nachtfunktion auf Ihrem iPhone aktiv ist, aber auf Ihrem iPad fehlt, öffnen Sie beide Apps in der Nähe und tippen Sie auf **Jetzt synchronisieren** in **Einstellungen → Synchronisierung iPhone und iPad**. Lassen Sie das Gerät weiterhin mit dem iPhone verbunden.

Für andere Geräte, siehe [Überprüfen Sie die Importmethode](Machines.md#getting-data-in). Wenn eine Nacht noch fehlt, geben Sie [Feedback senden](Privacy.md#help-and-feedback) an, welche Einstellungen Sie ausprobiert haben. Lassen Sie persönliche Daten und Schlafwerte weg. Überprüfen Sie alle Protokolle, bevor Sie sie versenden. Um eine E-Mail-Antwort zu erhalten, aktivieren Sie **Ich möchte eine E-Mail-Antwort** und senden Sie eine Textnachricht ohne Anhänge.

<a name="appointment-report"></a>

## Terminbericht

<img src="Images/appointment.png" width="384" alt="Wählen Sie &quot;30d&quot; und legen Sie das Enddatum fest. Tippen Sie auf &quot;Bericht&quot; und dann auf &quot;PDF teilen&quot;.">

1. Wenn Sie mehrere Geräte haben, öffnen Sie **Einstellungen → Geräte**. Wählen Sie ein Gerät aus oder **Alle Geräte** für eine kombinierte Historie.
2. Öffnen Sie **Verlauf**, wählen Sie **30d** und tippen Sie auf **Ende**, um das letzte Datum auszuwählen.
3. Neben **Aufgezeichnete Nächte**, tippen Sie auf **Bericht**. Überprüfen Sie **Von**, **Durch** und die Anzahl der aufgezeichneten Nächte. Ein Zeitraum von 30 Tagen kann Lücken enthalten.
4. Tippen Sie auf **PDF teilen** und wählen Sie **Speichern auf Dateien** oder einen vertrauenswürdigen Empfänger.

Die erste Seite zeigt Durchschnittswerte, Nutzungsdaten und Diagramme zu Ereignissen. Die folgenden Seiten zeigen Daten für einzelne Tage, wobei Nächte mit unvollständiger Datenerfassung mit einem Sternchen gekennzeichnet sind. Das PDF-Dokument enthält persönliche Informationen. Es handelt sich um eine unabhängige Zusammenfassung. Wenn Sie einen offiziellen Bericht zur Einhaltung von Vorgaben benötigen, erkundigen Sie sich, welche Formate der Empfänger akzeptiert.

**Verlauf → Bericht → Alle Geräte im PDF zusammenfassen** Enthält alle Gerätenamen, die Nutzung und fehlende Tage. Bei Überschneidungen oder fehlenden Zeitangaben gilt der längste Eintrag. Ein fehlender Eintrag ist kein gemeldeter Nullwert.

<a name="backup-and-restore"></a>

## Sicherung und Wiederherstellung

<img src="Images/backup.png" width="384" alt="Sichern Sie den ausgewählten Bericht: Speichern Sie ihn als JSON-Datei. Stellen Sie ihn wieder her, indem Sie ihn aus einer Datei importieren. Behalten Sie die Datei privat.">

1. Wenn Sie mehrere Geräte haben, wählen Sie eines unter **Einstellungen → Geräte** aus. Sichern Sie jedes Gerät separat, damit Sie die ursprünglichen Messwerte für sich überschneidende Daten erhalten.
2. Öffnen Sie **Einstellungen → Berichte & Dateien → Exportieren & teilen → Ausgewählter Bericht · JSON**. Wählen Sie **Speichern auf Dateien** und einen privaten Speicherort, den Sie kontrollieren. Wiederholen Sie diesen Vorgang für jedes Gerät, wobei Sie jeweils unterschiedliche Dateinamen verwenden.
3. Auf dem neuen Gerät wählen Sie **Aus Dateien importieren**. Überprüfen Sie die Daten und das Zielgerät. Wenn Sie **Diese Nacht an mein Smart Home senden** sehen, deaktivieren Sie diese Funktion, um die Wiederherstellung privat zu halten. Tippen Sie für jede Datei auf **Nächte speichern**.
4. Vergleichen Sie die frühesten und spätesten Daten mit dem alten Gerät, bevor Sie etwas löschen. Richten Sie Verbindungen, Erinnerungen und Freigabeoptionen separat auf dem neuen Gerät ein.

Bewahren Sie diese Dateien vertraulich auf. Die exportierten Daten sind nicht verschlüsselt. Eine CSV-Datei enthält tägliche Gesamtergebnisse, und eine PDF-Datei dient zum Lesen. Verwenden Sie JSON, um detaillierte Berichte wiederherzustellen.

---

<p align="center">
  <a href="../../../Guides/Daily.md">English</a>&nbsp; <a href="../../bg/Guides/Daily.md">Български</a>&nbsp; <strong>Deutsch</strong>&nbsp; <a href="../../es/Guides/Daily.md">Español</a>&nbsp; <a href="../../fr/Guides/Daily.md">Français</a>&nbsp; <a href="../../it/Guides/Daily.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Daily.md">日本語</a><br>
  <a href="../../ko/Guides/Daily.md">한국어</a>&nbsp; <a href="../../pt/Guides/Daily.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Daily.md">Русский</a>&nbsp; <a href="../../fi/Guides/Daily.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Daily.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Daily.md">简体中文</a>
</p>
