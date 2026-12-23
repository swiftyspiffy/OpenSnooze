# Routine di Home Assistant

[Tutte le guide](README.md) · [Alzare le tende al mattino](#morning-shades) · [Controllo delle porte prima di dormire](#bedtime-door-check) · [Viaggio](#keep-home-routines-off-when-traveling) · [Risoluzione problemi](#trace-a-missed-routine)

Questi esempi utilizzano il componente **OpenSnooze integrazione** in Home Assistant. Il vostro telefono comunica con il vostro dispositivo AirSense 11 e informa Home Assistant quando la terapia inizia o termina. Potete mantenere private le statistiche notturne e le misurazioni in tempo reale. Per un'automazione webhook esistente, consultare [Webhooks di Home Assistant](SmartHome.md#home-assistant-webhooks).

<a name="connect-once"></a>

## Connetti una sola volta

Verificare che il link di associazione inizi con `https://`. Per un link HTTP più datato, consultare [Indirizzo sicuro](#secure-address).

Se il vostro telefono è già presente nella sezione **OpenSnooze** di Home Assistant e avete una destinazione salvata nell'app, saltate i passaggi 2 e 3.

1. Sul tuo telefono, [Associare il vostro dispositivo AirSense 11](Machines.md#airsense-11-pairing) e attiva **Mantieni la connessione**. Apri **Impostazioni → Connessione e attività** e cerca **In ascolto per modifiche alla sessione** prima di andare a letto.
2. In Home Assistant, [installare l'integrazione](https://github.com/swiftyspiffy/hass-opensnooze#install) se necessario. Aprire **Impostazioni → Dispositivi e servizi → Aggiungi integrazione → OpenSnooze**. Avete già aggiunto il vostro telefono? Selezionate l'icona a forma di ingranaggio accanto ad esso, quindi **Mostra il codice di accoppiamento**.
3. In OpenSnooze, aprire **Impostazioni → Casa smart → Home Assistant → Scansione del codice QR**. Scansionare il codice visualizzato su un altro schermo oppure incollare l'indirizzo. Mantenere queste informazioni private. Verificare l'indirizzo, toccare **Salva connessione** e completare la configurazione in Home Assistant.
4. Aprire la destinazione salvata in OpenSnooze. Sotto **Eventi in diretta**, attivare **Sessione iniziata** e **Sessione terminata**. Lasciare disattivata la funzione di sessione **Notifiche** del telefono se non si desidera una notifica separata.
5. Se le routine esistenti rispondono ai test, utilizzare una voce OpenSnooze separata e una destinazione dedicata per le prove. Selezionare **Eventi di prova → Verifica connessione → Inviare l' evento di prova**. In Home Assistant, consultare la voce relativa al telefono OpenSnooze **Aggiornamento**. Verificare la presenza di un nuovo timestamp e del tipo di evento `test`. L'indicatore **connesso** monitora la connessione Bluetooth separatamente.

**Test con un messaggio di prova prima.** Una sessione simulata può eseguire routine reali. Entrambe le guide seguenti iniziano con il controllo della connessione e una notifica.

<a name="secure-address"></a>

## Indirizzo sicuro

Se una connessione indica "**Messo in pausa**", le impostazioni non riceveranno aggiornamenti finché non si salva un indirizzo sicuro.

1. Verificare il codice di associazione in Home Assistant. Utilizzare un indirizzo HTTPS per lo stesso server Home Assistant, accessibile dal telefono tramite un certificato attendibile. Un indirizzo HTTP locale potrebbe apparire se Home Assistant non ha un URL interno sicuro configurato.
2. Chiedete alla persona che gestisce il vostro server l'indirizzo sicuro. Non limitatevi a modificare le lettere nel vecchio link. Mantenete il percorso privato originale `/api/webhook/…` e non condividete mai il codice con altri siti.
3. In **Impostazioni → Casa smart**, selezionare la destinazione e **Modifica nome o indirizzo**. Incollare l'intero link sicuro, verificare l'host e salvare. Modificare l'indirizzo cancella i messaggi in coda e cambia gli identificativi della macchina. Verificare eventuali routine che sono indirizzate a una singola macchina.
4. Disabilitare le azioni reali prima di utilizzare **Eventi di prova → Verifica connessione**. Verificare la corretta ricezione in Home Assistant, quindi riattivare solo le routine desiderate.

<a name="when-home-assistant-opens-but-updates-are-missing"></a>

## Quando Home Assistant si avvia, ma mancano gli aggiornamenti

Se OpenSnooze mostra **Consegna non confermata**, Home Assistant ha risposto, ma non ha indicato se ha ricevuto l'evento. Verificare l'ora **Aggiornamento** del telefono in Home Assistant prima di riprovare. Se avete creato un'automazione webhook manualmente, controllate il suo log invece. Potrebbe essere già stata eseguita.

**Stai usando Tailscale?** Mantenere l'attuale indirizzo HTTPS. Su iPhone o iPad, è possibile effettuare l'associazione tramite un codice di sei cifre.

1. In Home Assistant, aprire **Impostazioni → Dispositivi e servizi → OpenSnooze**. Toccare l'icona a forma di ingranaggio accanto al dispositivo. Selezionare **Consenti ai dispositivi Tailscale di connettersi → Associazione con verifica della connessione**. Mantenere quella pagina aperta.
2. Entro tre minuti, aprire la destinazione salvata in OpenSnooze. Toccare **Eventi di prova → Verifica connessione → Inviare l' evento di prova**.
3. Inserire i sei numeri forniti da OpenSnooze in Home Assistant, quindi selezionare **Approvazione del dispositivo**. Inviare un secondo controllo e cercare un **Aggiornamento** con il tipo di evento `test`.

Se la tua app non mostra un codice, [Scegliere il dispositivo per nome oppure inserire l'indirizzo](https://github.com/swiftyspiffy/hass-opensnooze#using-tailscale). Home Assistant deve essere in grado di visualizzare l'indirizzo del dispositivo. **Esaminare o rimuovere i dispositivi approvati** ti permette di interrompere l'accesso di Tailscale per un dispositivo smarrito o sostituito.

**Stai utilizzando Home Assistant Link?** Se hai un abbonamento, puoi inviare dati tramite Nabu Casa. Nel menu delle impostazioni, seleziona **Home Assistant Cloud (Link)**, attivalo e salva. Apri nuovamente il menu delle impostazioni e scegli **Mostra il codice di associazione cloud**. Scansiona quel codice privato in OpenSnooze e salva. Verifica la connessione. Per disattivare l'accesso al cloud, utilizza lo stesso menu. L'opzione della rete domestica rimane disponibile.

Queste opzioni richiedono la versione 0.3.0 o successiva dell'integrazione OpenSnooze.

<a name="recover-a-missed-night"></a>

## Ripristina una notte di trattamento persa

Utilizzare una destinazione compatibile con la versione 0.4.0 o successive di [OpenSnooze integrazione](https://github.com/swiftyspiffy/hass-opensnooze). Un webhook di automazione diretta può eseguire azioni su qualsiasi messaggio.

1. Aprire **Impostazioni → Casa smart**, selezionare la destinazione Home Assistant e toccare **Riproduci la notte precedente**.
2. Verificare la macchina, la data e gli orari di inizio e fine registrati. Toccare **Notte registrata** per selezionare un'altra data. Sono disponibili solo i report salvati con intervalli completi.
3. Disattivate **Esegui le routine in tempo reale ora**. Toccare **Salva nel calendario** e confermare. In Home Assistant, aprire **Calendario** e selezionare **Cronologia della terapia**. Vedrete ogni sessione nella sua data originale. Il vostro punteggio, la pressione e altre misurazioni rimangono private.

**Desidera che le luci o le tende reagiscano immediatamente?** In Home Assistant, aprire **Impostazioni → Dispositivi e servizi → OpenSnooze**. Toccare l'icona a forma di ingranaggio accanto al dispositivo, abilitare **Consenti la riproduzione in diretta** e salvare. In OpenSnooze, verificare che entrambi gli eventi della sessione siano attivi e che la macchina sia autorizzata. Scegliere la notte, attivare **Esegui le routine in tempo reale ora**, toccare **Salva ed esegui le routine** e confermare. Controllare prima l'ambiente circostante. I dispositivi reali potrebbero muoversi.

OpenSnooze verifica la sessione salvata in base alle impostazioni di condivisione e di risveglio. Home Assistant esegue un avvio e una chiusura a intervalli di circa un secondo, anche durante una notte con interruzioni. Home Assistant controlla l'ora corrente e registra nuove azioni. La terapia attiva e le sessioni precedentemente riprodotte possono impedire una nuova riproduzione. Se la trasmissione non è sicura, verificate **Calendario** e l'automazione **Traces** prima di riprovare. L'app non mette mai in coda una riproduzione da eseguire in un momento successivo.

<a name="morning-shades"></a>

## Alzare le tende al mattino

Il segnale è l'arresto della terapia da parte dell'apparecchio. Una finestra oraria mattutina impedisce che la funzione "pausa maschera" delle 3:00 al mattino alzi le persiane.

<img src="Images/shades.png" width="384" alt="Quando una sessione termina tra le 6:00 e le 13:00, aprire le tende della camera da letto.">

1. [Connetti una sola volta](#connect-once). In Home Assistant, aprire **Impostazioni → Automazioni e scene → Crea automazioni → Crea una nuova automazione**.
2. Sotto **Quando**, selezionare **Aggiungi trigger → Per destinazione**. Scegliere l'elemento **Aggiornamento** del telefono OpenSnooze, selezionare [Evento ricevuto](https://www.home-assistant.io/triggers/event.received/) e scegliere il tipo di evento `test`.
3. Sotto **Poi, procedere con**, aggiungi [Crea una notifica persistente](https://www.home-assistant.io/integrations/persistent_notification/) con il messaggio "Le tende si apriranno ora." Salva l'automazione.
4. Invia un altro messaggio **Verifica connessione** da OpenSnooze. Controlla se il messaggio è presente in Home Assistant. Se non lo trovi, [controllare la registrazione](#trace-a-missed-routine) prima di procedere.
5. Modifica l'automazione. Sostituisci `test` con **solo** `session_ended`. Sotto **E se**, aggiungi un [Condizione temporale](https://www.home-assistant.io/conditions/time/). Prova **dopo le 6:00** e **entro le 13:00**, oppure scegli una finestra temporale adatta alle tue mattine.
6. Lasciate attiva la notifica per una mattina per verificare gli orari. Quando funziona, sostituite quell'azione con [Aprire il coperchio](https://www.home-assistant.io/actions/cover.open_cover/) e selezionate **solo le tende della camera da letto**. Salvate.

**Ti svegli brevemente al mattino?** In OpenSnooze, **Impostazioni → Connessione e attività → Consenti una pausa di → 5 minuti** offre un tempo per riavviare la terapia. Questo ritardo influisce anche su altre routine e avvisi della sessione. Richiede un'ulteriore conferma dalla macchina, che potrebbe essere ritardata o persa mentre il telefono è bloccato. Utilizzate **Senza ritardo** per una risposta più rapida.

<a name="bedtime-door-check"></a>

## Controllo delle porte prima di dormire

Ricevi un promemoria se una serratura o un cancello del garage necessitano di manutenzione, inclusi i casi in cui un dispositivo non riesce a comunicare il suo stato. Questa routine verifica semplicemente lo stato e invia un messaggio. Non apre né chiude mai un cancello né aziona una serratura.

<img src="Images/doors.png" width="384" alt="Se la porta del garage è aperta quando inizia una sessione, inviare un promemoria.">

1. [Connetti una sola volta](#connect-once). Crea un’automazione **nuova**. In **Quando**, scegli **Aggiungi trigger → Per destinazione**. Seleziona l’entità **Aggiornamento** del telefono, poi **Evento ricevuto** e il tipo di evento `test`.
2. Sotto **E se**, aggiungere **Blocchi → Non disponibile**. All'interno di **Non disponibile**, selezionare **Blocchi → And** una sola volta. All'interno di quel gruppo, aggiungere un [Condizione attuale](https://www.home-assistant.io/conditions/state/) per ogni dispositivo che si desidera controllare.
   - La porta principale [blocco](https://www.home-assistant.io/integrations/lock/) è **Bloccato**.
   - La serratura posteriore si trova in posizione **Bloccato**.
   - Ogni garage [porta](https://www.home-assistant.io/integrations/cover/) è **Chiuso**.
   - Per verificare se una porta è effettivamente chiusa, includete anche il sensore di contatto della porta come **Chiuso**. Un semplice sistema di blocco indica solo la posizione del chiavistello.
3. Sotto **Poi, procedere con**, selezionare [Invia una notifica al tuo telefono](https://companion.home-assistant.io/docs/notifications/notifications-basic/) se si dispone dell'app complementare di Home Assistant, oppure **Crea una notifica persistente** per un messaggio all'interno di Home Assistant. Provare con il seguente messaggio: "Si prega di controllare le porte. Non è stato possibile confermare lo stato di una serratura o di un cancello automatico."
4. Salva e invia un **Verifica connessione**. Se tutte le condizioni corrispondono, il [registro di automazione](https://www.home-assistant.io/docs/automation/testing/) dovrebbe fermarsi alla condizione specificata. Per testare l'avviso senza interagire con una porta, modifichi temporaneamente una condizione da **Bloccato** a **Sbloccato** mentre quella serratura segnala **Bloccato**. Salva, invia un'altra verifica e conferma che la notifica arrivi.
5. Ripristina **Bloccato** e modifica la condizione di attivazione da `test` a **solo** `session_started`. Salva. Aggiungi una finestra oraria serale se desideri evitare le pause durante il giorno.

**Perché ci sono due gruppi?** [And](https://www.home-assistant.io/conditions/and/) verifica se ogni dispositivo segnala lo stato previsto. [Non disponibile](https://www.home-assistant.io/conditions/not/) inverte questa risposta. Un singolo dispositivo sbloccato, bloccato, aperto, sconosciuto o non disponibile è sufficiente per ricevere un avviso.

Utilizzate questa funzione come promemoria aggiuntivo. Un evento non rilevato, una lettura del sensore obsoleta o una notifica ritardata potrebbero impedirvi di ricevere alcun avviso. L'assenza di segnali non conferma che la casa sia sicura.

<a name="keep-home-routines-off-when-traveling"></a>

## Disattivate le impostazioni specifiche per la casa quando viaggiate

Scegliete la macchina che si trova nella vostra camera da letto. Questo sistema è compatibile con Home Assistant, MQTT, Node-RED e n8n. Potete comunque visualizzare entrambe le macchine insieme nelle sezioni "Notte" e "Storico".

<img src="Images/homeOnly.png" width="384" alt="Solo le macchine selezionate sono attive. Solo la voce &quot;Home&quot; è selezionata, mentre &quot;Travel&quot; non è selezionata.">

1. Aprire **Impostazioni → Casa smart**. Toccare la connessione che gestisce le routine domestiche.
2. Toccate **Dispositivi** e attivate **Solo dispositivi selezionati**.
3. Sotto **Utilizzare solo un dispositivo**, toccare **Solo dispositivo di casa**. Se non avete ancora assegnato un nome alla vostra macchina, cercate invece il suo modello.
4. Verificare **Sessione iniziata** per l'orario di addormentamento e **Sessione terminata** per l'orario di risveglio. Toccare **Salva**. Le stesse impostazioni devono essere attive anche nella connessione. Ripetere per ogni connessione domestica.
5. Nella schermata principale **Casa smart**, aprire **Simulatore di automazione**. Selezionare una notte salvata dalla vostra macchina da viaggio. Cercare **Macchine escluse**. Questa anteprima non invia alcun dato. **Eventi di prova** può attivare le routine reali.

Le nuove apparecchiature rimangono disattivate finché non le selezionate. Questa impostazione viene associata all'apparecchiatura, quindi, se portate con voi l'apparecchiatura della camera da letto durante un viaggio, disattivatela in questa lista prima di partire. HMS-CPAP raggruppa le sue sessioni in diretta sotto un'unica voce. Solo un modello Transcend Micro può condividere report salvati.

<a name="trace-a-missed-routine"></a>

## Tracciare una routine mancata

Verificare questi elementi nell'ordine indicato per capire dove si è interrotto il segnale.

<img src="Images/trace.png" width="384" alt="Verificare la presenza della notifica &quot;Sessione terminata&quot;, quindi controllare se è stato inviato un aggiornamento per la casa intelligente, e infine controllare l&#x27;automazione in Home Assistant.">

1. **OpenSnooze l'ha rilevato?** In **Impostazioni → Connessione e attività → Attività recenti**, cercate **Sessione iniziata** o **Sessione terminata** all'orario previsto. Una disconnessione Bluetooth non viene considerata come un'interruzione. Riaprite OpenSnooze se l'avete chiusa scorrendo verso l'alto.
2. **Il telefono l'ha inviato?** Cercate **Smart home aggiornamento inviato**, **In attesa di ricevere** o **La consegna non è riuscita**. Verificate gli interruttori sotto **Impostazioni → Casa intelligente →** la vostra destinazione. Un rapporto salvato potrebbe arrivare in seguito, senza dover ripetere una sessione persa o modificare le impostazioni.
3. **Home Assistant l'ha ricevuto?** Verificare l'ora e il tipo di evento sul telefono **Aggiornamento**. Inviare un **Verifica connessione** se necessario. Questo verifica il percorso verso Home Assistant. Una routine completata che ascolta solo gli eventi di sessione dovrebbe ignorare questa operazione.
4. **Cosa è stato eseguito?** Aprire le [traccia](https://www.home-assistant.io/docs/automation/testing/) di automazione per quell'orario. Verificare il telefono selezionato, il tipo di evento, l'intervallo di tempo e ogni condizione. Evitare di eseguire manualmente le azioni finali durante la risoluzione dei problemi relativi alle tende motorizzate.

[Tutte le guide](README.md)

---

<p align="center">
  <a href="../../../Guides/HomeAssistant.md">English</a>&nbsp; <a href="../../bg/Guides/HomeAssistant.md">Български</a>&nbsp; <a href="../../de/Guides/HomeAssistant.md">Deutsch</a>&nbsp; <a href="../../es/Guides/HomeAssistant.md">Español</a>&nbsp; <a href="../../fr/Guides/HomeAssistant.md">Français</a>&nbsp; <strong>Italiano</strong>&nbsp; <a href="../../ja/Guides/HomeAssistant.md">日本語</a><br>
  <a href="../../ko/Guides/HomeAssistant.md">한국어</a>&nbsp; <a href="../../pt/Guides/HomeAssistant.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/HomeAssistant.md">Русский</a>&nbsp; <a href="../../fi/Guides/HomeAssistant.md">Suomi</a>&nbsp; <a href="../../uk/Guides/HomeAssistant.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/HomeAssistant.md">简体中文</a>
</p>
