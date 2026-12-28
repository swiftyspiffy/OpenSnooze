# Il resoconto della notte

[Tutte le guide](README.md) · [Leggi una notte](#reading-a-night) · [Punteggio](#opensnooze-estimate) · [Diario e attrezzature](#journal-and-equipment) · [Modalità notte](#bedside-mode) · [Notifiche](#notifications)

<a name="reading-a-night"></a>

## Lettura di una notte

Scorri la schermata dei risultati o utilizza le frecce di data per navigare tra le notti registrate. Tocca la data per visualizzare il calendario. Gli anelli indicano i punteggi su una scala di 100. Se il rapporto non contiene punteggi, le caselle mostrano la durata della terapia. Tocca il punteggio per visualizzare la sua ripartizione. Lo sfondo mostra l'ora locale del dispositivo.

Toccate il punteggio per visualizzare un'analisi animata quando tutti e quattro i componenti sono disponibili. Piccoli grafici accanto alle quattro misurazioni mostrano sette date di rilevamento, lasciando degli spazi per le misurazioni mancanti. Le icone del calendario utilizzano un contorno tratteggiato per le notti incomplete, date opache per i report mancanti e un'icona di aereo per indicare l'utilizzo di un dispositivo da viaggio. L'icona dell'aereo indica che la fonte dei dati era un AirMini o un Transcend Micro, anche se vi trovavate a casa.

Toccate **Cosa è cambiato?** su una notte completata per confrontarla con un massimo di 30 notti precedenti. Ogni misurazione richiede almeno cinque notti precedenti con quel valore. L'intervallo colorato nella sezione "Storico" mostra la metà centrale delle vostre misurazioni. Una linea continua appare quando quei valori coincidono. L'intervallo descrive la vostra storia e non definisce un obiettivo di trattamento.

Scorrete verso destra **Cronologia della notte** o toccate **Evento successivo** per visualizzare cosa è successo in quel momento. I dati salvati e le fasi del sonno disponibili seguono lo stesso indicatore temporale. Per aprire **Confronta i segnali notturni** o **Fasi del sonno**, trascinate il cursore su un grafico per allineare le misurazioni. Per confrontare le fasi, è necessario accedere a Apple Health. I dati richiedono campioni temporizzati provenienti da un'importazione o da un dispositivo AirSense con le funzioni **Valori in tempo reale** e **Salva i grafici notturni** attivate. Le medie giornaliere da sole non possono generare una cronologia. Le date corrispondono al report originale. Gli orari seguono il fuso orario del dispositivo.

**Dettagli della notte** mostra fino a tre informazioni principali. Per AirSense 11, queste sono la frequenza respiratoria tipica (media), le perdite della maschera e la pressione della maschera, quando disponibili. Il punteggio di tenuta della maschera continua a utilizzare il 95° percentile delle perdite. Toccare la scheda per visualizzare i minuti di terapia per ora, disponibili in tempo reale o importati, e l'elenco completo delle misurazioni. Solo le sessioni con orari di inizio e fine noti contribuiscono al grafico orario.

Aprire **Notte → … → Confronta notti** e toccare una delle date per modificarla. **Personalizza la notte** permette di trascinare le schede per riordinarle o di toccarne una per fissarla o nasconderla. La disposizione rimane memorizzata su questo dispositivo. **Pietre miliari** mostra i riconoscimenti ottenuti dalle notti completate nella cronologia della macchina selezionata, insieme alle milestone importate. OpenSnooze conserva le date, crea i propri titoli e descrizioni e utilizza un messaggio generico per le milestone che non riconosce. Questo vale anche per le cronologie salvate e le nuove esportazioni. Una "notte di viaggio" si riferisce a una notte registrata con un dispositivo Transcend Micro o AirMini. È possibile consultare i 16 traguardi dell’app per un singolo dispositivo o per tutti, senza modificare la selezione nella schermata «Notte».

Su iPad, una finestra ampia mantiene il calendario accanto al rapporto. Utilizzate i tasti Comando + Freccia Sinistra e Comando + Freccia Destra per navigare tra le notti. La sezione "Cronologia" offre più spazio ai grafici, mentre le sezioni "Impostazioni" e "Dispositivi" utilizzano due colonne quando possibile. Le finestre più piccole ritornano a una visualizzazione sequenziale. Per avere la stessa cronologia su entrambi i dispositivi, attivate la sincronizzazione locale o trasferite un backup JSON di OpenSnooze. Ogni dispositivo conserva una copia separata.

**Impostazioni → Personalizza la notte → Solo numeri**

Mostra uso, eventi e perdite. I traguardi restano nella cronologia. **Ripristina il mio layout**

Tocca **Eventi / ora** per il conteggio per tipo o **Perdita d’aria** per il grafico intorno al valore massimo. In **Dettagli della notte** trovi la media e gli estremi dei campioni di pressione disponibili.

**Esplora grafici → Condividi grafico** · **Cronologia → Condividi grafico**

Verrà condivisa solo questa immagine. Date, nomi dei dispositivi e note sono esclusi.

<a name="opensnooze-estimate"></a>

## Stima di OpenSnooze

Il **Stima di OpenSnooze** è il nostro punteggio, espresso su una scala da 0 a 100. OpenSnooze calcola questo punteggio direttamente sul vostro dispositivo, utilizzando i nuovi report Bluetooth AirSense 11 o quelli precedentemente salvati. Toccare il punteggio nella schermata "Notte" per visualizzare come i quattro valori vengono combinati. I punteggi forniti da altre applicazioni potrebbero differire e mantengono le etichette della loro fonte originale.

| Misurazione | punti |
| --- | --- |
| Utilizzo | Meno di 60 minuti valgono 0 punti. Altrimenti dividi i minuti per 6 e arrotonda all’intero più vicino (0,5 per eccesso). Massimo 70 punti. |
| 95° percentile di perdita d'aria | Sotto i 17 L/min si ottengono 20 punti. Sottrai 1 punto a 17 L/min e un altro ogni 2 L/min in più, fino a 0 a 55 L/min. |
| Eventi / ora | Parti da 5 punti e sottrai 1 punto ogni volta che raggiungi una soglia (7, 10, 13, 16 e 19). |
| Numero di volte in cui metti e togli la maschera | 1–2 → 5 · 3 → 4 · 4 → 3 · 5 → 1 · 6+ → 0 |

Un giorno incompleto viene saltato se è disponibile un dato della notte precedente. Un giorno con zero utilizzo viene valutato con 0. Una notte con utilizzo richiede tutte e quattro le misurazioni. OpenSnooze conserva i punteggi forniti e lascia che i report incompatibili, inclusi i totali delle perdite e le sessioni combinate, rimangano non valutati. La stima segue le impostazioni esistenti per il widget, la funzione "Watch", le notifiche e la condivisione con la casa intelligente. Il caricamento di notti precedenti non le invia nuovamente.

Nella schermata "Notte" e nella sezione "Storico", l'anello si riempie in proporzione al punteggio. La luna cambia colore da un arco violetto a blu al raggiungimento dell'80%, a verde menta al 90% e a pesca al 97%. OpenSnooze assegna una luna piena dorata quando si raggiunge il 100%. L'animazione rispetta l'impostazione "Riduci movimento". Per le notti incomplete, vengono utilizzate formulazioni provvisorie. Un AHI superiore a 5 o una perdita di pressione della maschera al 95° percentile pari o superiore a 24 L/min indicano la necessità di un'analisi più approfondita dei dati rilevanti. La regola relativa alla perdita esclude le perdite totali. Il punteggio descrive la terapia registrata e non può misurare la qualità del sonno.

<a name="journal-and-equipment"></a>

## Diario e attrezzature

- **Notte → … → Diario del sonno** Salva i tag e una nota per la data selezionata, consentendo di visualizzarli su diversi dispositivi. In **Cronologia → Giornali e confronti**, selezionare un tag per confrontare le notti di terapia completate con altre voci del diario. Le date non registrate vengono escluse.
- **Attrezzatura → Registrazione e ricambi di attrezzature** Registra la prima volta che viene utilizzata una macchina e le relative sostituzioni. Inserire la data indicata nel primo rapporto relativo a quella specifica macchina. "Utilizzo" conta tutti i minuti registrati da quella macchina a partire dall'ultima sostituzione, includendo anche le notti parziali. Espandere la sezione relativa alla macchina e toccare una data per confrontare fino a 14 notti di terapia completate prima e dopo quella data. La data di cambio viene considerata come "dopo". È inoltre possibile confrontare qualsiasi data presente nella sezione "Cronologia".
- Per visualizzare una sezione in dettaglio, espandila e tocca **Risparmi e obiettivo di utilizzo** per contare i pezzi di ricambio disponibili. Seleziona **Avvisare quando è basso** per impostare un promemoria al livello desiderato. Quando registri una sostituzione, lascia **Prendi una delle mie riserve** selezionato se hai utilizzato un pezzo di ricambio. Inserire la stessa data due volte utilizza solo un pezzo di ricambio.
- Il registro delle terapie e l'elenco delle apparecchiature rimangono memorizzati in questo dispositivo in un file protetto, escluso dai backup, dalle esportazioni dei report, dai feedback e dalla sincronizzazione con altri dispositivi. Eliminare tutti i report cancella anche il registro delle terapie. Eliminare una singola macchina rimuove i relativi componenti, ma mantiene le voci del registro delle terapie condivise.

- **Diario del sonno → Nome maschera** · **Attrezzatura → Confronta maschere** Indica nel diario la maschera usata ogni notte. Contano solo le notti complete e senza conflitti in questa cronologia. Le differenze non dimostrano un nesso causale.
- **Cronologia → Giornali e confronti → Riposo e terapia** Confronta le medie degli ultimi 90 giorni del report per valutazione mattutina. Contano solo le notti complete con valutazione. Le differenze non dimostrano un nesso causale. **Includi sonno da Salute di Apple**

<a name="bedside-mode"></a>

## Modalità notte

<img src="Images/bedside.png" width="384" alt="Un orologio con display poco luminoso che mostra le 10:30, con l&#x27;opzione &quot;Mantieni lo schermo acceso&quot; attivata.">

1. [Connetti il tuo dispositivo AirSense 11](Machines.md#airsense-11-pairing) e accendere **Mantieni la connessione**.
2. Aprire **Notte → … → Modalità notte** o **Impostazioni → Connessione e attività → Modalità notte**. Toccare il nome visualizzato sullo schermo e selezionare **Orologio silenzioso** per impostare uno sfondo nero.
3. Toccate l'icona del sole per modificare la luminosità. Attivate **Mantieni lo schermo acceso** e lasciate attiva la modalità "Al fianco del letto". OpenSnooze ricorda l'impostazione di questo dispositivo e mantiene lo schermo acceso durante la terapia.

**Su iPhone Duo** Posizionare il telefono all'interno della struttura, con lo schermo esterno rivolto verso di voi. Permettere la rotazione orizzontale. L'orologio, il tempo della sessione e lo stato della connessione vengono visualizzati su sfondo nero. Questo layout aggiorna l'orologio ogni minuto. Toccare lo schermo per visualizzare i controlli. Per utilizzare il layout abituale, toccare il nome dello schermo e disattivare **Modalità tenda nel paesaggio**. Questa opzione si applica anche alla modalità orizzontale compatta su altri iPhone.

Aprire **Impostazioni → Personalizza la schermata** oppure toccare **Personalizza** in modalità "Al fianco del letto". Iniziare con "Moonrise", "Orologio silenzioso", "Letture in tempo reale" o "Orbit". Le frecce permettono di cambiare i design. Toccare il nome del design per aggiungere, duplicare, rinominare, ripristinare o rimuovere un design. Sotto **Disposizione**, trascinare gli elementi per riorganizzarli oppure toccarne uno per spostarlo verso l'alto o verso il basso e modificarne le dimensioni, l'allineamento o il colore. Toccare l'anteprima per visualizzare i dati di esempio a grandezza naturale. **Salva** salva i tuoi design e le tue selezioni su questo dispositivo. **Le letture** modifica ciò che viene visualizzato. I dati in tempo reale richiedono comunque l'attivazione di **Impostazioni → Connessione e attività → Valori in tempo reale**.

Durante la terapia, i controlli visualizzati sullo schermo si disattivano dopo otto secondi. Toccare lo schermo per riattivarli. Le funzioni VoiceOver e Switch Control mantengono i controlli visibili. L'interfaccia utilizza l'ora locale per simulare il crepuscolo e una delicata illuminazione mattutina. Lo sfondo rimane nero. Entrambe le opzioni sono regolabili per ogni schermata, come indicato in **Personalizza la schermata**.

Durante un'interruzione della connessione Bluetooth, la modalità "Al fianco del letto" indica che il dispositivo sta verificando la terapia per un massimo di due minuti. Se lo stesso dispositivo conferma che la terapia è in corso durante questo intervallo, l'orologio mantiene l'ora di inizio originale. Un'interruzione più lunga avvia un nuovo timer quando la terapia viene rilevata nuovamente. Uscire dalla modalità "Al fianco del letto" o interrompere la terapia libera lo schermo. Le funzioni "Blocco schermo" e "Standby" utilizzano un'impostazione separata per l'attività in tempo reale.

## Rapporti e avvisi

**Notte** mostra la durata della terapia, i punteggi disponibili e i relativi valori, il numero di eventi, gli intervalli temporali, le misurazioni e un elenco degli eventi. Le stime locali, i punteggi CpapDash e quelli importati da myAir hanno etichette separate. Le misurazioni mancanti rimangono vuote. Selezionare un segnale, quindi toccare il grafico per visualizzare il campione più vicino. I grafici utilizzano i dati forniti dalla sorgente selezionata. Ad esempio, un file di riepilogo non può fornire una forma d'onda della respirazione. Toccare il punteggio per visualizzare la ripartizione dei valori o una metrica per una spiegazione, l'ultima lettura e un grafico a 14 giorni. Le modifiche vengono confrontate con la notte precedente, tenendo conto dell'utilizzo registrato, saltando i giorni mancanti e le misurazioni incompatibili. La luna e le stelle si muovono mentre l'app è attiva, a meno che non sia abilitata l'opzione "Riduci movimento".

**Fasi del sonno** mostra un'anteprima quando Apple Health fornisce dati sul sonno. Toccare per connettersi, modificare la sorgente o confrontare con le sessioni di terapia registrate. Questa visualizzazione, di sola lettura, inizia a mezzogiorno locale nel fuso orario di riferimento, seleziona una sola sorgente alla volta e conta i periodi di sonno sovrapposti una sola volta. Esclude le voci relative al tempo trascorso a letto e mantiene i dati di Health al di fuori delle esportazioni.

**Cronologia** include un calendario, una lista, confronti su periodi di 7, 30, 90 o 365 giorni e un file PDF per il periodo selezionato. Le medie includono solo le notti in cui è stata registrata quella misurazione. Le tendenze dei dati mediano i campioni per ogni notte, prima di calcolare la media tra le notti. Non vengono utilizzate interpolazioni per riempire le notti mancanti. Le serie consecutive e i risultati vengono visualizzati quando disponibili.

Le linee tratteggiate forniscono un contesto. Il valore [Riferimento per lo studio del sonno negli adulti](https://pmc.ncbi.nlm.nih.gov/articles/PMC10359192/) indica 5 eventi all'ora. I valori [Riferimenti relativi a perdite involontarie nei dispositivi ResMed](https://pmc.ncbi.nlm.nih.gov/articles/PMC5447296/) si applicano al 95° percentile notturno per le maschere nasali e a maschera facciale completa. La perdita totale include il flusso di ventilazione e utilizza la media personale dell'utente. Le linee relative all'utilizzo e all'accensione/spegnimento della maschera spiegano le regole di valutazione stimate, quando applicabili. Questi confronti non definiscono obiettivi di trattamento individuali.

<a name="notifications"></a>

### Notifiche

Aprire **Impostazioni → Notifiche** o **Aiuto e feedback → Notifiche** nella schermata di benvenuto. Ogni notifica è facoltativa. Scegliere una notifica, modificare il titolo, il messaggio e il suono, quindi toccare **Attiva**. **Invia questa anteprima come prova** invia un test una tantum senza attivare la programmazione. Chiunque possa visualizzare le anteprime della schermata di blocco potrebbe vedere il messaggio e i numeri. Le nuove notifiche mantengono i risultati privati. Attivare **Mostra i miei valori** per scegliere i parametri da visualizzare, oppure disattivare per omettere le date e i numeri. Le impostazioni esistenti vengono conservate. Controllare anche il testo personalizzato.

- **Aggiungi riepilogo** e **Aggiungi riepilogo** consentono di impostare fino a quattro programmi aggiuntivi, ciascuno con giorni, orari, messaggi, letture e suoni separati. Aprire un programma aggiuntivo per modificarlo o eliminarlo.
- **Rapporto mancante** Controlla la data di reportistica di ieri nella visualizzazione selezionata. Scegli un orario successivo al tuo solito orario di risveglio. Tocca il promemoria per lo stato di connessione, quindi **Connetti o recupera i dati** per visualizzare la cronologia di AirSense. I promemoria vengono programmati con una settimana di anticipo e vengono aggiornati ogni volta che apri l'app e salvi i report.
- **Riepilogo del sonno** può essere inviato ogni giorno o in giorni selezionati. Ad esempio, è possibile scegliere martedì e venerdì alle 8:00. Il riepilogo successivo utilizza la notte più recente disponibile a partire dalla data del giorno programmato precedente. Se non è disponibile alcun rapporto valido, l'invio viene saltato.
- **Dopo aver salvato un rapporto** Avvia un timer per un'importazione confermata o per un salvataggio automatico di AirSense. Scegliere le ore e i minuti, oppure impostare a zero per una consegna immediata. Un salvataggio più recente sostituisce il riepilogo in attesa. I giorni feriali selezionati si applicano alla consegna, inclusi eventuali ritardi che superano la mezzanotte.
- **Dopo la fine della sessione di terapia** utilizza una segnalazione di interruzione rilevata da AirSense 11 o HMS-CPAP. Un riavvio annulla la segnalazione. Con **Mantieni la connessione** attivo e le letture selezionate, OpenSnooze richiede ad AirSense un rapporto corrispondente. Se il salvataggio automatico è disattivato, la lettura riempie solo la notifica. Non salva né inoltra un rapporto. Per HMS-CPAP, salvare un nuovo rapporto durante la segnalazione. Se la segnalazione è in ritardo, il messaggio può includere l'ora della sessione rilevata da OpenSnooze quando **Durata** è selezionato. Un rapporto corrispondente può aggiornare silenziosamente quel messaggio per due ore, se è ancora presente nel Centro Notifiche. Chiudere la connessione prima di un'interruzione impedisce il rilevamento.
- **Riepilogo di 7 giorni** Calcola la media delle misurazioni disponibili per ciascuna voce, considerando i sette giorni precedenti alla data selezionata. I giorni mancanti vengono ignorati. Per visualizzare un riepilogo, è necessario avere almeno una notte registrata. La durata indica il tempo di utilizzo del dispositivo. L'AHI (Indice di Apnea-Ipotnia), le perdite, il punteggio e il numero di attivazioni/disattivazioni della maschera vengono visualizzati solo se disponibili e selezionati. Le notti incomplete sono contrassegnate.
- In **Ora di andare a letto**, attivate **Salta se la terapia è iniziata** per saltare il prossimo promemoria quando OpenSnooze rileva l'utilizzo di AirSense 11 o della terapia HMS-CPAP nelle sei ore precedenti. La funzione di monitoraggio deve essere attiva. OpenSnooze programma lo stesso giorno della settimana per la settimana successiva e ripristina la sua programmazione ricorrente in una sessione successiva o durante una visita all'app.
- **Ora di andare a letto** e **Assistenza delle apparecchiature** si ripetono nei giorni feriali selezionati fino a quando non vengono disattivate. **Date di sostituzione** utilizza gli stessi promemoria delle 9:00 di "Equipment". È inoltre possibile personalizzare gli avvisi per un report salvato e per l'inizio e la fine di una sessione.

OpenSnooze programma le notifiche localmente. I riepiloghi con orario fisso utilizzano i report salvati. Non sincronizzano automaticamente un dispositivo né scaricano nuovi dati al momento della consegna. Modificare il report selezionato aggiorna i riepiloghi del calendario. Rimuovere un dispositivo cancella i promemoria relativi all'attrezzatura. Eliminare tutta la cronologia disattiva anche i riepiloghi e i promemoria programmati.

La funzione di monitoraggio AirSense si basa sull'analisi dei cambiamenti di stato e verifica ogni minuto quando è in primo piano. La modalità di funzionamento in background è attivabile e si basa sugli aggiornamenti Bluetooth. Una perdita di connessione non viene mai considerata come un'interruzione. Se la terapia si interrompe durante un'interruzione di connessione, la riconnessione può recuperare la sessione notturna senza dover riprodurre un'automazione in tempo reale. I test di adattamento della maschera e le prove di funzionamento non sono inclusi. **HMS-CPAP → Guarda questa sessione** verifica il punto di accesso in tempo reale ogni 15 secondi mentre la schermata è aperta e attiva. La prima osservazione e le successive riconnessioni stabiliscono un valore di riferimento. HMS verifica le pause quando il telefono è bloccato.

[Tutte le guide](README.md)

---

<p align="center">
  <a href="../../../Guides/Nights.md">English</a>&nbsp; <a href="../../bg/Guides/Nights.md">Български</a>&nbsp; <a href="../../de/Guides/Nights.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Nights.md">Español</a>&nbsp; <a href="../../fr/Guides/Nights.md">Français</a>&nbsp; <strong>Italiano</strong>&nbsp; <a href="../../ja/Guides/Nights.md">日本語</a><br>
  <a href="../../ko/Guides/Nights.md">한국어</a>&nbsp; <a href="../../pt/Guides/Nights.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Nights.md">Русский</a>&nbsp; <a href="../../fi/Guides/Nights.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Nights.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Nights.md">简体中文</a>
</p>
