# Informativa sulla privacy di OpenSnooze

<p align="center">
  <a href="../../PRIVACY.md">English</a>&nbsp; <a href="../bg/PRIVACY.md">Български</a>&nbsp; <a href="../de/PRIVACY.md">Deutsch</a>&nbsp; <a href="../es/PRIVACY.md">Español</a>&nbsp; <a href="../fr/PRIVACY.md">Français</a>&nbsp; <strong>Italiano</strong>&nbsp; <a href="../ja/PRIVACY.md">日本語</a><br>
  <a href="../ko/PRIVACY.md">한국어</a>&nbsp; <a href="../pt/PRIVACY.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/PRIVACY.md">Русский</a>&nbsp; <a href="../fi/PRIVACY.md">Suomi</a>&nbsp; <a href="../uk/PRIVACY.md">Українська</a>&nbsp; <a href="../zh-Hans/PRIVACY.md">简体中文</a>
</p>

[OpenSnooze](../README.it.md) · [Compatibilità](COMPATIBILITY.md) · [Assistenza](SUPPORT.md)

> Traduzione assistita. [Informativa pubblicata in inglese](https://opensnooze.app/privacy)

Questa politica riguarda l'app OpenSnooze e **opensnooze.app**. I riferimenti a "questo sito web" e al suo piè di pagina si riferiscono a opensnooze.app.

OpenSnooze è un'applicazione gratuita e indipendente, sviluppata dalla comunità di Cole Jelinek. Non è necessario creare un account OpenSnooze. Non vendiamo i vostri dati, non mostriamo pubblicità e non tracciamo la vostra attività su altre applicazioni e siti web.

**I tuoi report rimangono memorizzati sui tuoi dispositivi a meno che tu non scelga di condividerli.** L'app può inviare, facoltativamente, dati sull'utilizzo e feedback a opensnooze.app. Nessuna delle due funzionalità è obbligatoria per utilizzare l'app.

<a name="your-reports-and-devices"></a>

## I tuoi report e i tuoi dispositivi

Il grafico PNG contiene dati della terapia senza date, nomi dei dispositivi o note. Il PDF combinato include i nomi dei dispositivi. Su richiesta, la durata del sonno di Apple Salute viene confrontata con le valutazioni mattutine per un massimo di 90 giorni solo nella memoria di lavoro.

È possibile gestire diverse macchine, confrontarne i dati storici e aggiungere note e dettagli sull'attrezzatura. Il diario del sonno e il registro delle attrezzature per ogni macchina rimangono memorizzati su questo dispositivo. Entrambi sono esclusi dal backup, dall'esportazione dei report, dai feedback e dalla sincronizzazione con dispositivi vicini. I report utilizzano la protezione dei file di Apple e la cartella dei report è esclusa dai backup. OpenSnooze non salva il numero di serie della macchina nei report. Alcuni file e gli aggiornamenti in coda rimangono accessibili all'app anche quando il dispositivo è bloccato dopo il primo sblocco, consentendo così il funzionamento di alcune funzionalità di sfondo.

Per eliminare report e promemoria salvati, aprire **Impostazioni → Rapporti e file → Rimuovi tutti i report e i promemoria**. Disattivare prima la sincronizzazione nelle vicinanze su entrambi i dispositivi e rimuovere i report su ciascuno. Una copia su un altro dispositivo può essere sincronizzata nuovamente. Entrambe le opzioni di rimozione cancellano il diario, il registro dei componenti, l'attività locale e i log dello sviluppatore, i promemoria e le trasmissioni in coda. **Rimuovi** mantiene attive le funzioni Bluetooth e la condivisione in tempo reale, come configurato. **Rimuovi e interrompi la condivisione** disattiva anche il monitoraggio e le trasmissioni automatiche. Rimuovere un dispositivo cancella il suo registro dei componenti, mantenendo le voci del diario condivise. Questo non cancella il dispositivo, i file originali, le esportazioni salvate separatamente o le copie già inviate.

**Impostazioni → Aspetto e blocco app** consente di richiedere l'utilizzo di Face ID, Touch ID o il codice di accesso del dispositivo. Questo protegge l'interfaccia dell'app. Lascia che le connessioni in background, Apple Watch, i widget, le scorciatoie, le notifiche e le attività in tempo reale rimangano sotto il loro controllo.

## Esportazione dei dati dell'account myAir e report in formato PDF

Il [Archivio ZIP dell’account myAir](SUPPORT.md#myair-account-zip) può contenere informazioni personali, identificativi del dispositivo, notifiche e altre informazioni sanitarie, oltre ai vostri dati relativi alle terapie notturne. Il [resoconto della terapia in PDF](SUPPORT.md#myair-sleep-therapy-pdf) può includere il vostro nome, data di nascita e il numero di serie della macchina. Mantenete entrambi i file privati.

Questo sito web non accetta l'upload di file. Non includere file ZIP, i singoli file contenuti al loro interno, file PDF e screenshot di questi documenti nei tuoi feedback. In caso di problemi di importazione, indica il formato utilizzato, la versione dell'app e il messaggio di errore.

Dall'archivio ZIP, OpenSnooze legge solo i dati relativi alle sessioni notturne, i risultati ottenuti e le serie di risultati registrati sul vostro dispositivo. Ignora gli altri file contenuti nell'archivio. Gli identificativi degli account e i numeri di serie dei dispositivi non vengono inclusi nella cronologia salvata.

Per i file PDF, OpenSnooze salva i riepiloghi e le stime giornaliere senza conservare il file PDF stesso, il tuo nome, la data di nascita o il numero di serie. Eliminare i report in OpenSnooze lascia i file originali nella cartella "File".

## Le connessioni che scegliete

- **Bluetooth.** OpenSnooze legge i report di AirSense 11 o Transcend Micro. L'associazione con AirSense può sostituire un'altra connessione. La chiave di AirSense rimane memorizzata nella Keychain di questo dispositivo. Selezionare **Dimentica associazione** per rimuoverla. La funzione di monitoraggio opzionale può rilevare modifiche alla sessione e salvare i report anche quando l'app è in background. Quando salvi una lettura Bluetooth, OpenSnooze ricorda questo Micro sul dispositivo. Se l’ultima notte è stata registrata da questo Micro, l’app cerca le notti concluse mentre è aperta. L’opzione «Sincronizza dopo la terapia» permette di riconnettersi in background e salvare nuove sessioni senza verifica. Un file locale protetto conserva i report fino allo sblocco del dispositivo.
- **DreamStation 2 Bluetooth** · I rapporti possono includere il numero progressivo della sessione e i conteggi degli eventi per ciascun periodo con la maschera. L’identificatore Bluetooth e le posizioni di lettura rimangono sul dispositivo. Il numero di serie e il codice di abbinamento non vengono salvati.
- **AirMini Bluetooth** · **Controlla lo stato del dispositivo** Facoltativo. Legge versione e impostazioni per mostrare lo stato attuale. Non viene salvato nulla.
- **Fotocamera e immagini.** La scansione di un [Codice di associazione per Home Assistant](Guides/HomeAssistant.md#connect-once) e la visualizzazione di un'immagine del pannello di controllo di AirMini avvengono su questo dispositivo. OpenSnooze non carica queste immagini. L'invio di uno screenshot con un feedback è una scelta separata.
- **HMS-CPAP.** L'app invia richieste di report tramite HTTPS al server che viene indicato. L'operatore del server può visualizzare tali richieste.
- **Apple Health.** Con il permesso dell'utente, l'app legge le fasi del sonno per confrontarle con i tempi di terapia su questo dispositivo. L'app non scrive dati nell'applicazione "Salute" né include dati provenienti da "Salute" nei report, negli aggiornamenti della casa intelligente, nei conteggi di utilizzo o nei log. Revocare il permesso nell'applicazione "Salute".
- **Sincronizzazione con iPhone e iPad.** Quando questa funzione è abilitata su entrambi i dispositivi, tutte le informazioni salvate sulla macchina, inclusi nomi, date, grafici e misurazioni, vengono trasferite direttamente tra di loro tramite una connessione crittografata. Solo una chiave di accoppiamento casuale utilizza iCloud Keychain. OpenSnooze non memorizza i dati sanitari su iCloud. Dopo la prima sincronizzazione, è possibile abilitare i trasferimenti in background, quindi, separatamente, consentire [sincronizzazione a schermo bloccato](Guides/Devices.md#sync-iphone--ipad) su ciascun dispositivo. Disabilitare queste opzioni in **Impostazioni → Sincronizzazione iPhone & iPad**.

## Condivisione opzionale con la casa intelligente

Aprire da **Impostazioni → Casa smart** a [Aggiungi una destinazione](Guides/SmartHome.md#set-up-a-destination). È possibile scegliere diverse macchine, eventi e letture per ogni connessione. L'app invia direttamente i dati al vostro webhook HTTPS o al broker MQTT crittografato. L'indirizzo e le credenziali sono salvati nel Keychain di questo dispositivo. Mantenete privati i link di associazione, i codici QR e i dettagli del broker.

Gli aggiornamenti giornalieri possono includere la data del report, lo stato parziale, l'ora di invio, i minuti di terapia, le perdite, il punteggio, il numero di eventi respiratori all'ora e il numero di maschere. Gli aggiornamenti possono anche identificare la fonte del punteggio e come l'app ha gestito una suddivisione dell'intervallo a mezzogiorno. Altre impostazioni possono inviare informazioni sulle modifiche della sessione e della connessione, insieme agli orari, oppure visualizzare in tempo reale la pressione, le perdite, la frequenza respiratoria, il volume corrente e la ventilazione. La selezione di macchine specifiche può includere il modello e un identificativo univoco per quella destinazione. Il [OpenSnooze integrazione](https://github.com/swiftyspiffy/hass-opensnooze) può creare un dispositivo Home Assistant per ogni macchina identificata. Con la selezione "Tutte le macchine", il dispositivo telefonico riceve gli ultimi valori accettati. L'app esclude i numeri di serie delle macchine e i dati di Apple Health.

Per impostazione predefinita, la condivisione automatica è disabilitata. I messaggi automatici in attesa sono protetti sul vostro dispositivo. Gli aggiornamenti della sessione e della connessione scadono dopo 90 secondi, mentre gli aggiornamenti notturni scadono dopo 24 ore. Le letture in tempo reale non vengono ritentate. Se abilitate l'opzione "Invia dopo ogni salvataggio", i salvataggi automatici di AirSense possono essere inviati senza richiesta, anche quando il dispositivo è bloccato. La consegna potrebbe subire ritardi o non essere completata. **Gli eventi di test utilizzano dati di esempio, ma possono comunque attivare le funzionalità reali.**

Chiunque abbia accesso al servizio di ricezione può visualizzare o conservare questi dettagli. Per interrompere la condivisione, disattivate gli interruttori o utilizzate **Dimentica connessione**. Per la scoperta MQTT, rimuovete prima i sensori. Eliminate le copie nella destinazione separatamente. Per revocare un URL di associazione con Home Assistant, eliminate la voce del telefono in "Dispositivi e servizi". Cancellare solo la voce sul telefono lascia l'URL attivo. La cronologia e i backup del registratore possono conservare le letture. [Sostituzione di un indirizzo errato e gestione dei dati memorizzati](https://github.com/swiftyspiffy/hass-opensnooze/blob/main/SECURITY.md).

## Cosa possono vedere gli altri

Sotto **Impostazioni → In un colpo d'occhio**, è possibile scegliere cosa condividere con i widget, le scorciatoie e l'Apple Watch. Il widget del punteggio può mostrare la data, l'utilizzo, il punteggio, la fonte e lo stato parziale. I widget dettagliati e l'Apple Watch possono utilizzare fino a 14 giorni di risultati. Quando si disattiva la condivisione con l'Apple Watch, verificare la conferma o utilizzare "Cancella questo Apple Watch" → "Cancella e metti in pausa". I widget possono mantenere l'ultima visualizzazione fino al refresh. Una scorciatoia di Siri può pronunciare i risultati ad alta voce dopo l'autenticazione. [Scegliere quali schermate possono visualizzare i risultati](Guides/Devices.md#apple-watch-widgets-and-shortcuts). Le attività in tempo reale possono mostrare i tempi delle sessioni. Le notifiche locali possono apparire sulla schermata di blocco e sull'Apple Watch. Controllare il messaggio e **Mostra i miei valori** nelle notifiche.

Le esportazioni in formato CSV, JSON e PDF possono contenere informazioni sanitarie non crittografate e nomi dei dispositivi. Voi decidete dove salvarle e chi le riceve. Le copie condivise sono soggette alle proprie regole di privacy e cancellazione del servizio di ricezione.

## Conteggi di utilizzo opzionali

La condivisione dei dati è disattivata per impostazione predefinita, a meno che non si scelga di attivarla. Selezionare **No, grazie** per saltare questa fase. Per disattivare la funzione in un secondo momento e cancellare i conteggi non ancora inviati, andare su **Aiuto e feedback → Privacy e condivisione**.

Se si accetta, l'app invia i totali relativi a lanci, anteprime, importazioni salvate ed errori, insieme alla versione e alla build dell'app. Le versioni più recenti includono anche il numero di visualizzazioni di schermate specifiche e i tipi di errori, come ad esempio un problema di connessione. L'app richiederà nuovamente il consenso prima di condividere ulteriori informazioni.

I conteggi escludono dati sanitari, nomi, identificativi del dispositivo, dettagli della macchina, orari degli eventi, messaggi di errore effettivi e feedback. Conserviamo i totali giornalieri per un anno. Sommiamo il numero di visualizzazioni delle schermate e i tipi di errori in tutte le versioni dell'app. Non è possibile separare il contributo di una singola persona dal totale.

<a name="diagnostics-and-feedback"></a>

## Diagnostica e feedback

L'app conserva localmente le ultime 2.000 voci di attività per risolvere problemi di connessione e trasmissione. È possibile cancellarle nella sezione **Connessione e attività**. Per maggiori dettagli, la funzione **Informazioni su OpenSnooze → Risoluzione problemi** consente di registrare per 15 minuti, un'ora o 12 ore. È possibile interrompere la registrazione in anticipo utilizzando l'indicatore di registrazione. Fino a 2.000 voci aggiuntive rimangono memorizzate sul dispositivo fino a quando non vengono eliminate o sostituite da voci più recenti. Interrompere una registrazione non comporta l'invio dei dati.

Rivedi il tuo messaggio prima di inviarlo. Richiedere una risposta via email è facoltativo ed è disattivato di default. Puoi includere dettagli tecnici, registri, schermate e video anche se richiedi una risposta via email. In tal caso il tuo indirizzo viene salvato con tutti gli elementi selezionati. Fino a 10 allegati, di cui al massimo 2 video di 15 secondi ciascuno. Controlla che immagini e audio non contengano informazioni private. Un log selezionato include tutte le voci pertinenti conservate al momento della revisione, anche se il visualizzatore è filtrato. Le versioni più recenti omettono le voci relative alla trasmissione dei feedback e mostrano il tempo trascorso dalla prima voce inclusa. Le versioni precedenti possono includere gli orari. I tempi, i tipi di connessione, i conteggi di elaborazione, i ritardi e gli errori possono rivelare la durata della sessione e l'utilizzo dell'app. I log non includono letture, password, indirizzi di rete e codici di accoppiamento. I report e i dati sanitari non vengono allegati automaticamente.

Anche senza un indirizzo email, le vostre parole o immagini potrebbero identificarvi. Evitate di includere nomi, dettagli di contatto, password e informazioni mediche. Ritagliate anche queste informazioni dagli screenshot. Un indirizzo di risposta collega il messaggio al mittente. Rapporti più vecchi potrebbero includere allegati con un indirizzo email. Il [modulo del sito web](https://opensnooze.app/feedback) accetta testo e, facoltativamente, un indirizzo email di risposta. Cole esamina le segnalazioni per fornire supporto e apportare miglioramenti. Un avviso privato rimanda a una nuova segnalazione senza il messaggio, l'email, l'immagine o i log. I feedback, gli allegati e le note interne sono programmati per essere eliminati dopo 90 giorni e potrebbero essere rimossi prima.

Per richiedere l'accesso, la correzione o la cancellazione anticipata dei dati, [contattare Cole](mailto:swiftyspiffy@gmail.com?subject=OpenSnooze%20privacy) specificando la data approssimativa e l'argomento. Non è necessario reinviare i dati relativi alla sua salute. Una richiesta senza informazioni di contatto può essere difficile da identificare. Cancellare i registri locali non consente di recuperare una richiesta già inviata.

I servizi che aiutano a gestire OpenSnooze devono proteggere i dati personali con lo stesso standard. I servizi a cui vi connettete o a cui inviate file sono entità separate. Consultate le loro politiche sulla privacy prima di condividere informazioni.

## Analisi del sito web (opzionale)

Google Analytics è disattivato a meno che non si selezioni l'opzione **Consenti l'analisi dei dati** nel piè di pagina. Se si acconsente, Google riceve il nome e l'indirizzo della pagina pubblica, le informazioni sul browser e sul dispositivo, e il vostro indirizzo IP quando vi connettete. Escludiamo le stringhe di query, le voci dei moduli, i report dell'app e le pagine di amministrazione. Google utilizza cookie di analisi di prima parte per riconoscere le visite ripetute. Le funzionalità pubblicitarie sono disabilitate.

Ricordiamo la vostra scelta per 180 giorni tramite un cookie di preferenza interno. Selezionate **Modifica → Non avvicinarsi** nel footer per disattivare l'analisi dei dati e cancellare i cookie relativi all'analisi. Questa impostazione è indipendente dalla condivisione dei dati di utilizzo all'interno dell'app.

## Questo sito web e il servizio di assistenza

Il modulo di feedback utilizza Cloudflare Turnstile per rilevare lo spam, analizzando informazioni provenienti dal browser e dalla rete. L'area amministrativa privata utilizza cookie di accesso. La demo utilizza dati simulati e viene eseguita localmente nel vostro browser. Non è prevista la possibilità di caricare report. Cloudflare e il server di hosting elaborano informazioni relative alle richieste, come il vostro indirizzo IP e la pagina richiesta. Cloudflare monitora anche il traffico e gli errori di rete per il corretto funzionamento del servizio.

Se [scriveteci via email](mailto:swiftyspiffy@gmail.com?subject=OpenSnooze%20privacy), riceviamo il vostro indirizzo email e il messaggio per poter rispondere. Si prega di non includere informazioni mediche, referti o codici di accoppiamento.
