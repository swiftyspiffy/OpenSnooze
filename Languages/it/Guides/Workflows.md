# Collegare altri strumenti

[Tutte le guide](README.md) · [Node-RED](#bedtime-lamp) · [n8n](#nightly-log) · [MQTT](#mqtt-dashboard)

Ogni destinazione ha le proprie impostazioni in **Impostazioni → Casa smart**. Iniziate disattivando la condivisione automatica. Selezionate solo i dati che desiderate condividere. Mantenete gli indirizzi privati e utilizzate un ricevitore di cui vi fidate. Una funzione **Verifica connessione** testa il percorso senza inviare il vostro rapporto. Altri eventi di test utilizzano dati fittizi, ma possono comunque eseguire azioni reali.

<a name="bedtime-lamp"></a>

## Lampada da comodino

Utilizzare questa funzione se si sta già controllando una lampada dimmerabile tramite Node-RED. È necessario disporre di una sorgente di dati in tempo reale, come ad esempio una [AirSense 11 con Keep connected](Machines.md#airsense-11-pairing). Non sono necessarie misurazioni notturne.

<img src="Images/lamp.png" width="384" alt="Quando una sessione inizia, si saltano gli eventi di test e si riduce la luminosità della lampada al 15 percento per gli eventi reali.">

1. Importare il file [Flusso Node-RED](../../../Examples/Node-RED.json). In **Choose a private path**, sostituire il segnaposto con un valore casuale di lunghezza elevata. Limitare l'accesso alla rete e procedere con l'installazione.
2. In OpenSnooze, selezionare **Impostazioni → Casa smart → Altri webhook**. Incollare l'intero indirizzo HTTPS di quel percorso, assegnargli il nome "Lampada da notte" e toccare **Salva connessione**.
3. Aprire **Lampada da comodino → Eventi di prova → Verifica connessione → Inviare l' evento di prova**. Cercare `test` nella barra laterale di debug di Node-RED.
4. Nel flusso, connettere l'uscita **second** di **Night / Start / End / Test / Connection / Live** a un nodo di debug temporaneo che mostri solo `msg.payload.event_type`. Distribuire e inviare **Eventi di prova → Sessione iniziata**. Ci si aspetta `session_started`.
5. Sostituire quel nodo temporaneo con un [Passa al nodo](https://nodered.org/docs/user-guide/nodes#switch) che trasmette solo i messaggi in cui `msg.payload.simulated` **is null**. Gli eventi reali omettono questo campo. Gli eventi di test lo impostano a `true`. Dopo la modifica, sostituire il payload in entrata con il comando che la vostra lampada esistente si aspetta, ad esempio una luminosità fissa del 15%. Un livello fisso è sicuro da ripetere se un messaggio arriva due volte.
6. Eseguire e ripetere l'avvio simulato. La spia dovrebbe rimanere invariata. In OpenSnooze, attivare **Sessione iniziata** nella sezione **Eventi in diretta** per questa destinazione. Verificare la spia durante la prossima sessione reale.

Se utilizzate anche la vostra macchina per i sonnellini, aggiungete una condizione di orario serale al vostro programma di flusso dell'aria.

<a name="nightly-log"></a>

## Registro notturno

Utilizzare n8n per mantenere una riga per ogni data di report. Questo esempio presuppone un singolo dispositivo. I report provenienti da dispositivi diversi con la stessa data potrebbero sovrascriversi a vicenda. Scegliere un gruppo privato [Progetto n8n](https://docs.n8n.io/data/data-tables/) i cui membri possono visualizzare i tuoi dati.

<img src="Images/nightlyLog.png" width="384" alt="Una singola voce del 21 dicembre mostra una durata di 6 ore e 30 minuti, che viene interpretata come 6,5 ore in n8n.">

1. [Configurare il flusso di lavoro n8n incluso](SmartHome.md#n8n) e verificate la connessione. In quel progetto, create una tabella dati con una colonna di testo denominata `night` e una colonna numerica denominata `hours`.
2. Collegare il [Filter](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.filter/) al [output regolare](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.respondtowebhook/) di **Night saved**. Utilizzare una condizione booleana e richiedere che la seguente espressione sia vera. Questo esclude i test e i periodi di non utilizzo, mantenendo comunque un valore riportato pari a zero.

   ```js
   {{ $json.body.simulated !== true && !!$json.body.date && typeof $json.body.usage_minutes === 'number' }}
   ```

3. Collega il filtro a [Nodo "Tabella dati"](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.datatable/rows/). Seleziona **Row → Upsert** e la tabella che hai creato. Abbina `night` a `{{ $json.body.date }}`. Associa `night` allo stesso valore e `hours` a `{{ $json.body.usage_minutes / 60 }}`. Pubblica il flusso di lavoro.
4. Nella destinazione OpenSnooze salvata, inviare **Eventi di prova → Notte completate**. La tabella dovrebbe rimanere vuota. Quindi, in **Risultati notturni**, selezionare solo **Utilizzo**. Toccare **Rivedi e invia l'ultima notte**, verificare la data e la destinazione, e inviare un rapporto completo quando si è pronti.
5. Controllare la tabella per la data e l'ora. L'invio dello stesso rapporto aggiornerà la stessa riga. Se si desidera che questo processo avvenga automaticamente, attivare **Invia dopo ogni salvataggio**.

Una parte della notte potrebbe cambiare nel salvataggio successivo. Per registrare solo report completi, aggiungere `&& $json.body.partial === false` all'espressione del filtro. Controllare direttamente la tabella, poiché il flusso di lavoro risponde prima di scrivere la riga.

<a name="mqtt-dashboard"></a>

## Pannello di controllo MQTT

Utilizzare questa funzione se il pannello di controllo è in grado di leggere dati JSON da un broker MQTT.

<img src="Images/mqtt.png" width="384" alt="Selezionare la durata dell&#x27;utilizzo, visualizzare e inviare i dati dell&#x27;ultima notte, quindi verificare la stessa durata nella schermata principale.">

1. In **Impostazioni → Casa smart → MQTT**, inserire l'indirizzo del proprio broker e un account dedicato, quindi toccare **Salva connessione**. Utilizzare la porta TLS del broker con `mqtts://`.
2. Aprire la cartella di destinazione salvata ed espandere **MQTT dettagli**. Copiare l'argomento che termina con `/#`. Concedere all'app il permesso di pubblicare su quel canale e concedere al pannello di controllo il permesso di leggerlo.
3. Avviare innanzitutto il componente "dashboard". Inviare **Eventi di prova → Verifica connessione** e cercare `test` nell'argomento che termina con `/test`. Il broker non conserva questi messaggi per i successivi componenti "subscriber".
4. Per la vostra schermata principale, sostituite l'ultimo `/#` con `/night`. Mostrate le icone `date`, `usage_minutes` e `partial` del rapporto. Ignorate i messaggi in cui `simulated` è vero. Mostrate un trattino se una misurazione è mancante.
5. In OpenSnooze, selezionare **Utilizzo**, cancellare eventuali campi non desiderati e toccare **Rivedi e invia l'ultima notte**. Verificare la data e il valore nella schermata principale prima di attivare **Invia dopo ogni salvataggio**.

Per una programmazione personalizzata, iscrivetevi a `/session` e attivate le due opzioni di cambio sessione. Consultate [campi di messaggio](SmartHome.md#message-format) e [Scoperta tramite MQTT](SmartHome.md#mqtt-and-home-assistant-discovery) per ulteriori opzioni.

[Tutte le guide](README.md)

---

<p align="center">
  <a href="../../../Guides/Workflows.md">English</a>&nbsp; <a href="../../bg/Guides/Workflows.md">Български</a>&nbsp; <a href="../../de/Guides/Workflows.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Workflows.md">Español</a>&nbsp; <a href="../../fr/Guides/Workflows.md">Français</a>&nbsp; <strong>Italiano</strong>&nbsp; <a href="../../ja/Guides/Workflows.md">日本語</a><br>
  <a href="../../ko/Guides/Workflows.md">한국어</a>&nbsp; <a href="../../pt/Guides/Workflows.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Workflows.md">Русский</a>&nbsp; <a href="../../fi/Guides/Workflows.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Workflows.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Workflows.md">简体中文</a>
</p>
