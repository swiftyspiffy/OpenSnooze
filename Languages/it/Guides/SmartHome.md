# Connessioni con la casa intelligente

[Tutte le guide](README.md) · [Home Assistant](#local-home-assistant-integration) · [MQTT](#mqtt-and-home-assistant-discovery) · [Webhooks](#other-webhooks) · [Eventi di prova](#test-events) · [Formato dei messaggi](#message-format)

<a name="set-up-a-destination"></a>

## Impostare una destinazione

> [!IMPORTANT]
> **Utilizzo di Tailscale con Home Assistant?** L'app Home Assistant può funzionare anche quando gli aggiornamenti di OpenSnooze sono bloccati. Aprire **Impostazioni → Dispositivi e servizi → OpenSnooze → icona a forma di ingranaggio accanto al dispositivo → Consenti ai dispositivi Tailscale di connettersi**. Selezionare **Associazione con verifica della connessione** per autorizzare il proprio iPhone o iPad senza dover cercare il suo indirizzo IP. [Seguire i passaggi](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing).

**Reinstallazione?** Una nuova installazione interrompe l'invio automatico e il monitoraggio AirSense, anche se l'accoppiamento o le destinazioni rimangono salvati in Keychain. Esaminate attentamente ogni destinazione e attivate gli eventi che desiderate. Un aggiornamento normale preserva le vostre impostazioni.

**Si sta passando da una connessione HTTP locale?** [Aggiornare la destinazione](HomeAssistant.md#secure-address) prima di fare affidamento sulle vostre routine mattutine o serali. Ora, ogni webhook richiede HTTPS, e i broker richiedono MQTTS.

Sulla schermata di benvenuto, scegli **Impostazioni → Casa smart** oppure **Aiuto e feedback → Casa smart**. Aggiungi tutte le destinazioni necessarie. Seleziona ciascuna destinazione per scegliere i relativi eventi e i dati da visualizzare. Utilizza **Modifica nome o indirizzo** per rinominarla o sostituire il ricevitore. Rinominare una destinazione preserva gli aggiornamenti in attesa. Modificare l'indirizzo o le credenziali cancella gli aggiornamenti in attesa e mantiene le tue impostazioni di condivisione. Modificare un broker MQTT richiede di inserire nuovamente le sue credenziali. Inizia con **Home Assistant** per una configurazione di base, **MQTT** per i sensori del dashboard, oppure **Altri webhook** per un ricevitore JSON. Non è necessario effettuare nuove associazioni Bluetooth né utilizzare integrazioni personalizzate.

1. Salva la destinazione. L'invio automatico è disabilitato per impostazione predefinita. **Eventi di prova → Verifica connessione** invia un semplice test senza dati. Verificare prima le azioni di ricezione.
2. Selezionare l'utilizzo, l'AHI (indice di apnee-ipopnee), le perdite, il punteggio o il numero di maschere. **Rivedi e invia l'ultima notte** mostra la destinazione e i valori prima dell'invio. La libreria di esempi rimane memorizzata sul dispositivo.
3. È possibile abilitare opzionalmente la funzione **Invia dopo ogni salvataggio**. È possibile saltare le singole trasmissioni manuali durante la revisione dell'importazione. AirSense salva automaticamente le trasmissioni senza richiedere conferma. Questo pubblica la data di reporting più recente insieme ai dati nel rapporto salvato, inclusa la data quando si salva un'importazione manuale di dati storici precedenti. Salta un giorno provvisorio vuoto e non trasmette nulla se tutte le misurazioni selezionate sono mancanti. Il risultato automatico identico più recente viene soppresso. Un risultato modificato può essere trasmesso nuovamente.
4. **Sessione iniziata** e **Sessione terminata** funzionano indipendentemente dalle impostazioni di notifica. Richiedono il monitoraggio in tempo reale tramite AirSense 11 o HMS-CPAP. La prima osservazione: una disconnessione e una riconnessione non generano eventi. Un iPhone che è offline o in stato di sospensione potrebbe non rilevare una modifica. I risultati vengono ritentati automaticamente per un massimo di 24 ore, gli eventi della sessione per 90 secondi. Le nuove modifiche alla sessione sovrascrivono quelle precedenti. La trasmissione dei dati dipende dal fatto che iOS conceda il tempo di esecuzione. Utilizzare questi eventi solo per routine semplificate.

## Dispositivi, filtri per l'aria e storico delle consegne

- [Selezionate solo la vostra macchina per uso domestico](HomeAssistant.md#keep-home-routines-off-when-traveling) sotto **Casa smart → Destinazione → Dispositivi**. È possibile consentire l'attivazione e la disattivazione separatamente. Attivate ogni evento nella destinazione, quindi scegliete quali dispositivi possono inviarlo. Con il filtro attivo, una visualizzazione combinata non può essere inviata manualmente. Salvate un primo rapporto per rendere selezionabile un dispositivo importato. Le sessioni live di HMS hanno una singola sorgente separata.
- Le destinazioni esistenti non includono gli ID dei dispositivi finché non si attiva questa funzione. Le sorgenti selezionate inviano un valore casuale specifico per la destinazione `machine_id` e un valore `machine_type`. Il valore [Integrazione con Home Assistant](https://github.com/swiftyspiffy/hass-opensnooze) può creare dispositivi separati a partire da eventi reali. Gli argomenti MQTT rimangono invariati. I ricevitori possono ramificare in base a questi campi. Modificare un indirizzo modifica gli ID. Modificare le opzioni di condivisione cancella le consegne in sospeso per quella destinazione.
- **Filtro sveglia** Facoltativamente, limita **Sessione terminata** a una finestra di tempo locale e a una durata della sessione osservata. Utilizzare un ricevitore dedicato per le routine mattutine se un altro ricevitore necessita di ogni arresto. Filtrare un arresto può lasciare attivo un sensore di inizio/arresto associato. È possibile applicare un filtro simile in modo indipendente a un avviso di fine sessione o a un riepilogo ritardato.
- **Consenti una pausa di** si applica a ogni allarme e destinazione. Riprendere in tempo annulla la sosta in corso. Una sosta confermata utilizza l'orario di sosta originale per la finestra di risveglio. Un ritardo richiede una nuova lettura e potrebbe essere perso durante la sospensione. Lasciatelo impostato su **Senza ritardo** per eventi immediati.
- **Casa smart → Simulatore di automazione** mostra in anteprima cosa OpenSnooze invierebbe per una notte salvata, utilizzando le impostazioni correnti. Nessun evento viene inviato. Si presume un monitoraggio ininterrotto e un salvataggio dopo la terapia. Home Assistant e altri ricevitori applicano le proprie regole separatamente.
- **Casa smart → Cronologia delle automazioni** mostra le modifiche apportate alle sessioni recenti, le trasmissioni saltate, i tentativi, i tentativi ripetuti e i risultati. Utilizzare i filtri per destinazione per risolvere eventuali problemi. Una ricevuta conferma la consegna. Verificare la cronologia del destinatario per visualizzare l'azione effettiva.

<a name="test-events"></a>

## Eventi di prova

Aprire una destinazione salvata, toccare **Eventi di prova**, quindi scegliere un esempio e visualizzare le relative impostazioni e i dati. Toccare **Inviare l' evento di prova** per inviarlo una volta. È possibile eseguire un controllo della connessione, connettersi o disconnettersi, avviare o terminare una sessione, inviare uno snapshot in tempo reale o inviare una parte della notte, l'intera notte o una notte con perdite totali. Gli esempi di notte utilizzano la data di ieri. Gli esempi utilizzano dati simulati anche quando la condivisione è disattivata. Non leggono mai i vostri report, non salvano una notte, non modificano le vostre impostazioni e non inseriscono nulla nella coda offline.

**I test possono innescare azioni reali e sovrascrivere i valori dei sensori.** Utilizzare una destinazione di test separata se si desidera proteggere la cronologia esistente. Il messaggio utilizza il nome dell'evento e l'argomento MQTT standard, con `simulated: true` e un nuovo ID evento. Le automazioni tramite webhook possono filtrare in base a questa flag. L'attuale integrazione con Home Assistant tratta esempi come eventi reali. Provate a utilizzare la modalità "notte parziale" prima di quella "notte completa", poiché Home Assistant salta le notti precedenti e ignora gli aggiornamenti parziali per una data completata. Controllate i sensori o la cronologia delle automazioni del ricevitore per confermare cosa è stato eseguito.

<a name="home-assistant-webhooks"></a>

## Webhooks di Home Assistant

Crea un'automazione con [Webhook trigger](https://www.home-assistant.io/triggers/webhook/), mantieni attive le opzioni POST e accesso locale, quindi incolla l'URL HTTPS completo nell'applicazione OpenSnooze. Ogni ID webhook appartiene a una singola automazione. Utilizza `trigger.json.event_type` per scegliere le azioni. Controlla la cronologia dell'automazione dopo i test. Le automazioni dirette possono restituire un codice HTTP 200 anche quando sono in esecuzione, proprio come Home Assistant per un webhook bloccato o sconosciuto. OpenSnooze mostra **Consegna non confermata** e non riproverà automaticamente quella risposta.

Per utilizzare un ricevitore preconfigurato, utilizzare [HomeAssistant.yaml](../../../Examples/HomeAssistant.yaml) in **Modifica in YAML** in una nuova automazione. Sostituire il segnaposto con un ID privato generato casualmente prima di salvare. Un test genera una notifica di Home Assistant. Altri messaggi attivano l'evento locale `opensnooze_data`. In una seconda automazione, utilizzare un trigger di evento per `opensnooze_data` con i dati dell'evento `{"type":"session_started"}`, ad esempio per attenuare una luce. I risultati notturni sono disponibili in `trigger.event.data.result`.

<a name="local-home-assistant-integration"></a>

## Integrazione locale con Home Assistant

[OpenSnooze integrazione](https://github.com/swiftyspiffy/hass-opensnooze) crea un webhook locale, entità dispositivo ed evento, sensori binari per la terapia e la connettività, letture in tempo reale e sensori notturni. Non è necessario un secondo collegamento Bluetooth.

**Hai saltato una notte?** Con l'integrazione 0.4.0 o successiva, selezionare **Riproduci la notte precedente** nella destinazione salvata. [Salva le sessioni registrate nel calendario o esegui subito le routine programmate](HomeAssistant.md#recover-a-missed-night). La riproduzione in diretta degli eventi è disabilitata per impostazione predefinita. Se si abilita questa funzione, è necessario confermare la riproduzione.

L'integrazione conferma gli aggiornamenti accettati con il codice HTTP 204. Se vedete **Consegna non confermata** o [Verificare la connessione, le opzioni Tailscale e Home Assistant Link](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing) prima di inviare nuovamente.

Se è la prima volta che effettuate la connessione, [installare l'integrazione](https://github.com/swiftyspiffy/hass-opensnooze#install) configurate prima di tutto Home Assistant.

1. In Home Assistant, aprire **Impostazioni → Dispositivi e servizi → OpenSnooze**. Selezionare l'icona a forma di ingranaggio accanto al vostro iPhone o iPad, quindi **Mostra il codice di accoppiamento**. Il codice viene visualizzato anche durante la configurazione iniziale. L'integrazione 0.3.0 aggiunge opzioni facoltative **Consenti ai dispositivi Tailscale di connettersi** e **Home Assistant Cloud (Link)** in quel menu.
2. In OpenSnooze, aprire **Impostazioni → Casa smart → Home Assistant → Scansione del codice QR**. Puntare la fotocamera sul codice visualizzato su un altro schermo. Se si sta configurando su un singolo dispositivo, copiare e incollare l'indirizzo. La scansione avviene sul dispositivo. Vengono inseriti solo l'indirizzo privato.
3. Verificare la destinazione, quindi toccare **Salva connessione**. Completare la configurazione in Home Assistant prima di inviare un test. Abilitare entrambe le opzioni di commutazione della sessione per lo stato della terapia. Le modifiche di connessione e le letture in tempo reale hanno interruttori indipendenti.

La coda offline memorizza fino a 64 aggiornamenti automatici per destinazione in un file escluso dal backup, disponibile dopo il primo sblocco. Ogni tentativo di ripetizione mantiene il suo ID evento. La condivisione della connessione invia l'ultimo collegamento noto quando è abilitata e lo aggiorna in base a nuove osservazioni o dopo quattro ore di connessione continua. Gli aggiornamenti della connessione vengono ripetuti per un massimo di 90 secondi, indipendentemente dalle modifiche alla sessione. Viene ripetuto solo lo stato dell'ultimo collegamento. Un nuovo processo attende una nuova osservazione Bluetooth. Le trasmissioni manuali, gli snapshot in tempo reale, i test e la configurazione dei sensori sono tentativi singoli. Modificare le opzioni di condivisione di una destinazione o dimenticarla cancella la sua coda. Un ricevitore può elaborare una richiesta anche se la risposta viene persa, quindi deduplicare in base all'ID evento prima di avviare le azioni.

<a name="mqtt-and-home-assistant-discovery"></a>

## Scoperta tramite MQTT e Home Assistant

Connettiti a un broker crittografato come `mqtts://broker.example.com:8883`. Conferma la porta TLS con l'operatore del broker. Utilizza un account dedicato. **MQTT dettagli** mostra l'argomento casuale assegnato a questa connessione. Concedi all'account l'accesso in scrittura solo a tali argomenti e, se necessario, al suo argomento di scoperta.

Per Home Assistant, connetti [Integrazione MQTT](https://www.home-assistant.io/integrations/mqtt/) allo stesso broker con la funzione di scoperta abilitata al prefisso predefinito. Seleziona **Aggiungi o aggiorna i sensori** una sola volta, attendi che il dispositivo OpenSnooze appaia, quindi invia un comando "notte". Otto sensori forniscono informazioni sulla data, lo stato parziale, l'utilizzo, l'AHI (Indice di Apnea-Ipotensione), le perdite, la perdita totale, il punteggio e il numero di maschere. Aggiorna la funzione di scoperta dopo aver modificato le impostazioni live o la condivisione della connessione per aggiungere i sensori corrispondenti. Un componente separato [entità evento](https://www.home-assistant.io/integrations/event.mqtt/) espone le modifiche della sessione. Le letture mancanti vengono considerate sconosciute. I sensori scadono dopo 48 ore senza un aggiornamento.

- I risultati utilizzano `opensnooze/<channel>/night`, le modifiche alle sessioni utilizzano `opensnooze/<channel>/session`, gli snapshot in tempo reale utilizzano il suffisso "live", le modifiche alla connessione utilizzano il suffisso "connection" e i controlli di connessione utilizzano `opensnooze/<channel>/test`. I messaggi utilizzano la qualità del servizio (QoS) 1 senza ritenzione. Gli abbonati devono essere online. Le automazioni devono tollerare le consegne duplicate.
- Solo la descrizione del dispositivo, presente al punto `homeassistant/device/opensnooze_<channel>/config`, viene mantenuta. Selezionate **Rimuovi sensori** prima di eliminare la configurazione, se desiderate rimuoverla. Questo non cancella la cronologia registrata dagli utenti.

<a name="other-webhooks"></a>

## Altri webhook

Utilizzare un endpoint HTTPS JSON POST privato che risponda con un codice HTTP 2xx. Per [Node-RED](https://cookbook.nodered.org/http/post-json-data-to-a-flow), importare [Node-RED.json](../../../Examples/Node-RED.json), sostituire il percorso segnaposto con un valore casuale lungo, limitare l'accesso alla rete, quindi distribuire. Le uscite del dispositivo sono, in ordine: notte, inizio, fine, test, connessione e live. Solo l'uscita "test" ha un nodo di debug, che visualizza solo il nome dell'evento.

### n8n

1. Importare [n8n.json](../../../Examples/n8n.json). Aprire **Ricevi OpenSnooze**, sostituire il segnaposto nel percorso con un valore casuale lungo e limitare l'accesso ai soli client attendibili. Chiunque conosca un URL di webhook accessibile può attivarlo.
2. Pubblica il flusso di lavoro. Copia l'indirizzo HTTPS [URL di produzione](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook/) e incollalo in **Impostazioni → Casa smart → Altri webhook**. Salva e seleziona **Eventi di prova → Verifica connessione**.
3. Collega le tue azioni dopo i punti **Night saved**, **Sessione iniziata**, **Sessione terminata**, **Connessione modificata** o **Valori in tempo reale**. Lascia **Test ricevuto** separato. Leggi i valori come `$json.body.usage_minutes` dall'input e verifica che ogni campo opzionale sia presente. Una risposta positiva conferma solo l'instradamento.

Il flusso di lavoro accetta i sei tipi di eventi della versione 1 e restituisce un codice HTTP 400 per eventi o versioni sconosciuti. Disabilita la memorizzazione della cronologia delle esecuzioni, ma n8n può comunque conservare temporaneamente i corpi delle richieste prima di [eliminazione dei dati di utilizzo](https://docs.n8n.io/hosting/scaling/execution-data/). Verificare le impostazioni di conservazione, i backup e gli accessi prima di inviare dati relativi alla salute.

<a name="message-format"></a>

## Formato dei messaggi

Entrambi i sistemi di trasporto utilizzano la stessa versione di JSON. Le seguenti informazioni sono riassuntive.

```json
{
  "version": 1, "event_type": "night_saved", "time": "2026-10-19T14:15:00Z",
  "date": "2026-10-18", "partial": false,
  "usage_minutes": 411, "ahi": 1.4, "leak_l_min": 8.5, "score": 93, "mask_count": 3
}
```

`time` indica l’ora dell’evento in UTC e `date` la data del resoconto di origine. L’utilizzo è la durata della terapia e l’AHI indica gli eventi all’ora. Per la perdita totale si usa `total_leak_l_min` al posto di `leak_l_min`. I valori non selezionati o mancanti vengono omessi. Le variazioni di sessione e le verifiche della connessione non includono valori notturni. Gli invii automatici e gli eventi di prova includono un `event_id` univoco, trasmesso anche nell’intestazione HTTP `Idempotency-Key`. Gli aggiornamenti della connessione includono `connected`. I messaggi in tempo reale possono includere `pressure_cm_h2o`, `live_leak_l_min`, `respiratory_rate`, `tidal_volume_ml`, `minute_ventilation_l_min` fino a due volte al minuto.

Gli indirizzi e le credenziali sono memorizzati nel "Keychain" di questo dispositivo. È richiesto l'utilizzo di HTTPS o MQTTS, anche sulle reti locali. Le destinazioni esistenti non crittografate rimangono modificabili. La consegna automatica, i tentativi e i test vengono sospesi fino a quando non viene fornito un endpoint sicuro. I webhook non seguono le redirezioni. OpenSnooze invia direttamente alla destinazione scelta ed esclude i dettagli dell'account, gli ID hardware, i segnali grezzi e i dati di HealthKit. La destinazione può registrare o conservare i dati. Le impostazioni di condivisione persistono durante le modifiche del report. **Dimentica connessione** interrompe le future trasmissioni e rimuove le credenziali salvate.

[Tutte le guide](README.md)

---

<p align="center">
  <a href="../../../Guides/SmartHome.md">English</a>&nbsp; <a href="../../bg/Guides/SmartHome.md">Български</a>&nbsp; <a href="../../de/Guides/SmartHome.md">Deutsch</a>&nbsp; <a href="../../es/Guides/SmartHome.md">Español</a>&nbsp; <a href="../../fr/Guides/SmartHome.md">Français</a>&nbsp; <strong>Italiano</strong>&nbsp; <a href="../../ja/Guides/SmartHome.md">日本語</a><br>
  <a href="../../ko/Guides/SmartHome.md">한국어</a>&nbsp; <a href="../../pt/Guides/SmartHome.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/SmartHome.md">Русский</a>&nbsp; <a href="../../fi/Guides/SmartHome.md">Suomi</a>&nbsp; <a href="../../uk/Guides/SmartHome.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/SmartHome.md">简体中文</a>
</p>
