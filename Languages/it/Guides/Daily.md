# Guide per l’uso quotidiano

[Tutte le guide](README.md)

<a name="morning-notification"></a>

## Notifica del mattino

OpenSnooze può utilizzare la fine della terapia come segnale di risveglio. Non è in grado di determinare se siete svegli o semplicemente fate una pausa. Ecco come ricevere un messaggio di notifica dieci minuti dopo che il vostro dispositivo AirSense 11 si è fermato.

<img src="Images/morning.png" width="384" alt="Al termine di una sessione, viene selezionata l&#x27;opzione &quot;Attendi&quot;. L&#x27;attesa dura dieci minuti. Vengono controllati la durata e il punteggio.">

1. [Connetti il tuo dispositivo AirSense 11](Machines.md#airsense-11-pairing). Sotto **Impostazioni → Dispositivi → AirSense 11**, attivate **Mantieni la connessione**. Attivate anche **Salva le notti automaticamente** se desiderate conservare il rapporto nella sezione "Cronologia".
2. Aprire **Impostazioni → Notifiche → Riepilogo del sonno**. Selezionare **Dopo la fine della sessione di terapia**, impostare **Attendi** su **0 ore, 10 minuti** e scegliere i giorni desiderati.
3. Accendere **Mostra i miei valori** e selezionare **Durata**, **Punteggio**, **AHI** o **Perdita d’aria** per visualizzare i risultati. Mantenere il titolo predefinito per un saluto mattutino oppure aggiungere le proprie parole. Toccare **Nascondi tutto** per nascondere i numeri dalla schermata di blocco.
4. Toccate **Invia questa anteprima come prova**. Se richiesto, consentite l'invio di notifiche. Verificate il testo e, quindi, toccate **Attiva**. L'esecuzione di un test da sola non modifica la programmazione.

Se si riprende la terapia durante l'attesa, OpenSnooze annulla il riepilogo in sospeso. Se sono state selezionate delle misurazioni, OpenSnooze richiede alla macchina di inviarle. Se la macchina sta ancora generando il rapporto, è possibile visualizzare la quantità di terapia che OpenSnooze ha monitorato, se è stata selezionata l'opzione **Durata**. Lasciare la notifica nel Centro Notifiche per consentire alle misurazioni successive di sostituirla silenziosamente.

**Preferisce un messaggio immediato?** Selezionare **Impostazioni → Notifiche → Sessione terminata** e scrivere un breve messaggio senza numeri. Omettere questa sezione se si desidera solo il riepilogo ritardato.

**Importazione dei report?** Selezionare **Dopo aver salvato un rapporto** in **Riepilogo del sonno**. Il timer si avvia quando si salva, anche se si importa il file nel pomeriggio. È possibile scegliere un tempo di attesa di zero minuti.

<a name="scheduled-reports"></a>

## Reportistica programmata

<img src="Images/schedule.png" width="384" alt="L&#x27;orario di inizio è impostato su una data specifica, ad esempio le 8:00 del martedì e del venerdì.">

- **Martedì e venerdì mattina.** Aprire **Impostazioni → Notifiche → Riepilogo del sonno → In un tempo determinato**. Impostare **8:00** e toccare i pulsanti corrispondenti ai giorni della settimana finché non sono selezionati solo martedì e venerdì. Attivare **Mostra i miei valori** se desiderato, scegliere le misurazioni da visualizzare, quindi toccare **Attiva** o **Salva le modifiche.**.
- **Un riepilogo settimanale.** Aprire **Impostazioni → Notifiche → Riepilogo di 7 giorni**. Selezionare solo il lunedì, scegliere un orario e attivare la funzione. Il riepilogo mostra le medie delle letture disponibili degli ultimi sette giorni.

Utilizzare **Aggiungi riepilogo** o **Aggiungi riepilogo** per mantenere distinti i programmi per i giorni feriali e i fine settimana, ognuno con le proprie impostazioni. Toccare un programma per modificarlo o eliminarlo. Una consegna senza un rapporto valido viene saltata.

<a name="equipment-reminders"></a>

## Promemoria relativi alle apparecchiature

<img src="Images/supplies.png" width="384" alt="Un promemoria per la domenica alle 9:00 del mattino per controllare la maschera, i tubi e i materiali di consumo.">

1. Aprire **Impostazioni → Notifiche → Assistenza delle apparecchiature**.
2. Scegli un giorno e un'ora, ad esempio la domenica mattina. Inserisci un promemoria come "Controllare la maschera, il tubo e i materiali di consumo."
3. Provate **Invia questa anteprima come prova**, quindi toccate **Attiva**.

Se il rapporto importato mostra date di sostituzione future, aprire **Attrezzatura → Date di sostituzione** e toccare **Ricordare la data di scadenza** per il componente desiderato. Toccare **Ricordi di cancellazione** per interrompere l'operazione.

<a name="ask-siri"></a>

## Chiedi a Siri

<img src="Images/siri.png" width="384" alt="Con le scorciatoie attivate, dite &quot;Siri, leggimi l&#x27;ultima notte registrata in OpenSnooze&quot;.">

1. Salva una relazione vera e apri **Impostazioni → In un colpo d'occhio**. Accendi **Scorciatoie**.
2. In un luogo privato, dite "Siri, leggi la mia ultima notte registrata in OpenSnooze". Sbloccate il vostro dispositivo se richiesto.
3. Ascoltare prima la data. La scorciatoia legge l'ultima notte salvata dalla vista della macchina selezionata. Non avvia una nuova sincronizzazione.

Per inserire un solo numero, utilizzare **Ottenere le ultime misure notturne** in Apple Shortcuts e selezionare un'unità di misura come **Tempo di terapia in minuti**.

<a name="sleep-stages"></a>

## Fasi del sonno

<img src="Images/stages.png" width="384" alt="In questo esempio, un&#x27;interruzione nella terapia coincide con il periodo di veglia tra due fasi del sonno profondo (Core sleep).">

1. Aprire **Notte** e selezionare una data che contenga dati del sonno in Apple Health.
2. Toccate **Fasi del sonno** e, se richiesto, concedete l'accesso in lettura ai dati del sonno. Se avete nascosto la scheda, aprite **Notte → … → Personalizza la notte** e mostratela di nuovo.
3. Se appare **Origine**, selezionare l'app o il dispositivo che si desidera confrontare. Cercare la riga **Terapia** accanto alle fasi del sonno.

La sezione relativa alla terapia deve registrare gli orari di inizio e fine. Un totale giornaliero da solo non può indicare quando la maschera era in uso. Se non vengono visualizzati alcun dato, verificare la data e l'accesso ai dati del sonno nelle impostazioni di Salute su questo dispositivo. [Sincronizzazione vicina](Devices.md#sync-iphone--ipad) lascia copie dei dati di Apple Health sul dispositivo originale.

## Obiettivo settimanale

**Cronologia → Obiettivo settimanale** Scegli la durata e il numero di notti per i sette giorni che terminano nella data selezionata. Le notti mancanti, parziali, stimate o sovrapposte restano indeterminate. Punteggio e obiettivo del PDF restano invariati.

<a name="missing-night"></a>

## Notte mancante

In **Impostazioni → Notifiche → Rapporto mancante**, selezionare un'ora successiva al normale orario di risveglio. Toccare il promemoria per verificare la connessione. La verifica utilizza la data di ieri e aggiorna i promemoria per la settimana successiva ogni volta che si apre l'app.

Se manca un rapporto, confronta **Ultimo controllo** e **Ultima notte salvata** per il dispositivo previsto. Tocca **Verifica di nuovo** per riprovare.

<img src="Images/missing.png" width="384" alt="L&#x27;ultimo contatto è avvenuto oggi, ma la sincronizzazione più recente risale a ieri. Consultare la sezione &quot;Leggi gli ultimi 14 giorni&quot; sullo schermo di AirSense.">

1. Se si utilizzano più di una macchina, selezionare **Impostazioni → Dispositivi → Mostra le notti di → Tutti i dispositivi**. Verificare le date intorno a quella prevista. Un rapporto notturno può indicare la data in cui ci si è coricati.
2. Per AirSense 11, aprire **Impostazioni → Connessione e attività**. Confrontare **Ultimo contatto** con **Ultima sincronizzazione**. Il semplice contatto recente non significa che un nuovo rapporto sia stato salvato. Cercare **AirSense notti salvate** in **Attività recenti**.
3. Con l'apparecchio spento e nelle vicinanze, aprire **Impostazioni → Dispositivi → AirSense 11**. Riconnettere se necessario, toccare **Leggi gli ultimi 14 giorni**, visualizzare le date e toccare **Salva le notti**.
4. Se la funzione "notte" è attiva sull'iPhone ma non è disponibile sull'iPad, aprite entrambe le applicazioni nelle vicinanze e toccate **Sincronizza ora** in **Impostazioni → Sincronizzazione iPhone & iPad**. Lasciate la macchina collegata all'iPhone.

Per altri dispositivi, consultare [Verificare il metodo di importazione](Machines.md#getting-data-in). Se la notte di utilizzo non è ancora stata registrata, [Invia feedback](Privacy.md#help-and-feedback) con le impostazioni che hai provato. Evita di includere dettagli personali e risultati del sonno. Controlla attentamente tutti i log prima di inviarli. Per ricevere una risposta via email, attiva **Vorrei una risposta via e-mail** e invia un messaggio di testo senza allegati.

<a name="appointment-report"></a>

## Rapporto sull'appuntamento

<img src="Images/appointment.png" width="384" alt="Selezionare &quot;30 giorni&quot; e impostare la data di fine. Toccare &quot;Report&quot;, quindi &quot;Condividi PDF&quot;.">

1. Se si dispone di più dispositivi, aprire **Impostazioni → Dispositivi**. Selezionare un dispositivo oppure **Tutti i dispositivi** per visualizzare una cronologia combinata.
2. Aprire **Cronologia**, selezionare **30d** e toccare **Termina** per scegliere l'ultima data.
3. Accanto a **Notti registrate**, toccare **Rapporto**. Verificare **Da**, **Attraverso** e il numero di notti registrate. Un intervallo di 30 giorni può includere periodi mancanti.
4. Toccate **Condividi PDF** e scegliete **Salvare nei file** oppure un destinatario affidabile.

La prima pagina mostra medie, grafici sull'utilizzo e grafici degli eventi. Le pagine successive mostrano i dati per ogni giorno specifico, con un asterisco accanto alle notti in cui l'utilizzo non è stato completo. Il documento PDF contiene informazioni personali. Si tratta di un riepilogo indipendente. Se è necessario un rapporto di conformità ufficiale, verificate quali formati sono accettati dal destinatario.

**Cronologia → Report → Unisci tutti i dispositivi nel PDF** Include nomi di tutti i dispositivi, uso e date mancanti. Se gli orari mancano o si sovrappongono, si usa la registrazione più lunga. Un dato mancante è diverso da uno zero registrato.

<a name="backup-and-restore"></a>

## Backup e ripristino

<img src="Images/backup.png" width="384" alt="Esegui il backup del report selezionato: salva in formato JSON nei file. Ripristina importando dal file. Mantieni il file privato.">

1. Se si dispone di più dispositivi, selezionarne uno da **Impostazioni → Dispositivi**. Eseguire il backup di ciascun dispositivo separatamente, in modo da conservare i dati originali per le date sovrapposte.
2. Aprire **Impostazioni → Rapporti e file → Esporta e condividi → Rapporto selezionato · JSON**. Selezionare **Salvare nei file** e una posizione privata che è sotto il suo controllo. Ripetere l'operazione per ogni dispositivo, utilizzando nomi di file diversi.
3. Sul nuovo dispositivo, selezionare **Importa da File**. Verificare le date e la macchina di destinazione. Se si visualizza **Invia questa notte alla mia smart home**, disattivare questa opzione per mantenere privata la procedura di ripristino. Toccare **Salva le notti** per ogni file.
4. Confrontare le date più antiche e più recenti con il vecchio dispositivo prima di eliminare qualsiasi dato. Configurare le connessioni, i promemoria e la condivisione separatamente sul nuovo dispositivo.

Conservare questi file in privato. I file esportati non sono crittografati. Un file CSV contiene i totali giornalieri e un file PDF è destinato alla lettura. Utilizzare il formato JSON per ripristinare report dettagliati.

---

<p align="center">
  <a href="../../../Guides/Daily.md">English</a>&nbsp; <a href="../../bg/Guides/Daily.md">Български</a>&nbsp; <a href="../../de/Guides/Daily.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Daily.md">Español</a>&nbsp; <a href="../../fr/Guides/Daily.md">Français</a>&nbsp; <strong>Italiano</strong>&nbsp; <a href="../../ja/Guides/Daily.md">日本語</a><br>
  <a href="../../ko/Guides/Daily.md">한국어</a>&nbsp; <a href="../../pt/Guides/Daily.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Daily.md">Русский</a>&nbsp; <a href="../../fi/Guides/Daily.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Daily.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Daily.md">简体中文</a>
</p>
