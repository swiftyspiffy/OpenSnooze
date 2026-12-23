# Dispositivi e preferenze

[Tutte le guide](README.md) · [Sincronizzazione vicina](#sync-iphone--ipad) · [iPhone Duo](#iphone-duo) · [Apple Watch e widget](#apple-watch-widgets-and-shortcuts) · [Aspetto](#appearance) · [Lingue](#languages)

<a name="sync-iphone--ipad"></a>

## Sincronizzazione iPhone & iPad

<img src="Images/sync.png" width="384" alt="Sia sull&#x27;iPhone che sull&#x27;iPad, attivate la funzione &quot;Sincronizzazione report nelle vicinanze&quot;.">

1. Utilizzare lo stesso account Apple su entrambi i dispositivi. Abilitare "Password e Chiave" in iCloud e attivare la connessione Wi-Fi.
2. Su iPhone, aprire **Impostazioni → Sincronizzazione iPhone & iPad** e attivare **Sincronizza i resoconti nelle vicinanze**. Consentire l'accesso alla rete locale.
3. Aprire OpenSnooze su iPad e selezionare **Sincronizzazione iPhone & iPad** dalla schermata di benvenuto o dalle Impostazioni. Attivare l'interruttore corrispondente. Mantenere entrambe le applicazioni aperte e il dispositivo CPAP nelle vicinanze finché entrambe non mostrano **connesso**. La prima connessione potrebbe richiedere alcuni minuti.
4. Dopo la prima sincronizzazione riuscita, è possibile attivare **Prova sullo sfondo** su entrambi i dispositivi. Mantenere attive le funzioni Wi-Fi, Bluetooth e l'aggiornamento in background delle app. OpenSnooze può quindi tentare la sincronizzazione mentre si utilizzano altre app, anche con la funzione di blocco delle app attiva. Per impostazione predefinita, i dispositivi devono anche essere sbloccati.
5. Per aprire OpenSnooze sull'iPad e mantenere lo smartphone iPhone bloccato, abilitare **Sincronizza mentre questo iPhone è bloccato** sul telefono. Questa opzione è facoltativa e indipendente per ogni dispositivo. Dopo il riavvio, sbloccare quel dispositivo una volta prima di provare la sincronizzazione in background.
6. Per un aggiornamento immediato, apra entrambe le app nelle vicinanze. **Sincronizza ora** riavvia la ricerca. Se la connessione fallisce, verifichi il permesso di accesso alla rete locale e provi a utilizzare la stessa rete Wi-Fi su entrambi i dispositivi. Ogni dispositivo continua a funzionare offline.

L'apertura di una qualsiasi delle due app mostra brevemente un identificativo Bluetooth che ruota quando la sincronizzazione in background è abilitata. L'altro dispositivo può riconoscerlo tramite una scansione filtrata. Bluetooth non trasmette mai dati. Ogni dispositivo effettua anche delle richieste brevi [opportunità di aggiornamento in background](https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app) e può terminare una trasmissione in corso o riprovarla dopo aver salvato i dati localmente. iOS gestisce la scoperta e la pianificazione. Quando entrambe le app sono in background, i loro intervalli di esecuzione devono sovrapporsi, altrimenti la sincronizzazione potrebbe essere ritardata. Dopo aver chiuso forzatamente l'app, riapritela. **Ultima sincronizzazione** registra l'ultima trasmissione confermata su questo dispositivo.

Solo l'iPhone genera la chiave di accoppiamento casuale. [iCloud Keychain](https://developer.apple.com/documentation/security/ksecattrsynchronizable) condivide tale chiave tra i dispositivi. OpenSnooze non memorizza alcun report su iCloud, in linea con [Guida per la revisione delle app, sezione 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/#health-and-health-research). L'accoppiamento è attivabile su ciascun dispositivo. Disattivarlo interrompe la connessione locale e lascia l'elemento Keychain condiviso invariato. Qualsiasi modifica alla chiave di accoppiamento interrompe la sincronizzazione fino a quando non si verifica l'account Apple e si disattiva e si riattiva l'interruttore.

La sincronizzazione bloccata mantiene una copia della chiave di associazione, accessibile solo dal dispositivo, anche dopo il primo sblocco. Verifica che questa chiave corrisponda all'associazione originale presente su questo dispositivo. Quando l'app è sbloccata, OpenSnooze controlla sempre l'elemento "Keychain" di iCloud. Se l'app rileva una chiave modificata o mancante, disabilita la sincronizzazione bloccata. Disattivare la sincronizzazione bloccata, la sincronizzazione in background o la sincronizzazione nelle vicinanze elimina la copia locale e ripristina le normali protezioni dei dati.

I dispositivi si rilevano a vicenda utilizzando Bonjour e trasferiscono direttamente le informazioni salvate sulla macchina tramite una connessione TLS autenticata. Questo include nomi delle macchine, notti, eventi registrati, misurazioni, grafici, attrezzature e risultati. I dati di esempio, le credenziali Bluetooth, i dati di Apple Health, le impostazioni del dispositivo, le regole di avviso e le destinazioni per la casa intelligente rimangono memorizzati localmente. È possibile lasciare l'AirSense connesso al vostro iPhone. Una notte replicata non può riprodurre una routine per la casa intelligente né un avviso di sessione.

OpenSnooze confronta i blocchi settimanali, valida ogni blocco modificato e salva la libreria unificata in modo atomico. Le modifiche durante il trasferimento causano un nuovo tentativo a partire dalla copia locale più recente. Le notti completate hanno la priorità rispetto alle misurazioni provvisorie. I dispositivi ambigui rimangono separati. I blocchi verificati possono essere riutilizzati anche in caso di interruzioni della connessione, a condizione che le app rimangano attive, fino a 32 MB di dati in memoria. Lo scambio supporta fino a 256 MB di dati di notte codificati per libreria e 128 MB per blocco settimanale. Le cronologie più ampie possono essere trasferite separatamente utilizzando le sezioni "Report" e "File".

Eliminare un dispositivo lascia intatta la copia dell'altro dispositivo e impedisce che la cronologia eliminata venga sincronizzata nuovamente finché questa libreria esiste. Cancellare l'ultimo rapporto disattiva la sincronizzazione locale e cancella l'elenco delle esclusioni. Riattivare la sincronizzazione può ripristinare i dati dall'altro dispositivo.

## iPhone Duo

Su iOS 27.1 e versioni successive, le sezioni "Benvenuto", "Notte", "Cronologia" e il calendario utilizzano le aree di piegatura e della fotocamera segnalate da SwiftUI. Aprire il telefono per visualizzare due pagine. Una piegatura verticale posiziona le pagine una accanto all'altra, mentre una piegatura orizzontale le sovrappone. Ogni pagina scorre indipendentemente. Sulla schermata principale, lo stesso contenuto viene visualizzato in un unico ordine di lettura.

Toccate un segnale o la linea temporale per confrontare i valori nel momento selezionato. Il confronto mostrerà degli spazi vuoti dove un canale non ha campioni nelle vicinanze. Toccate "Cancella" per tornare alla schermata riassuntiva. Nella sezione "Cronologia", selezionate una barra per visualizzare in anteprima una notte e aprire il rapporto completo. L'intervallo di tempo, la notte selezionata e il segnale selezionato rimangono visibili al di fuori del layout della pagina, che può variare.

<a name="apple-watch-widgets-and-shortcuts"></a>

## Apple Watch, widget e scorciatoie

**Impostazioni → In un colpo d'occhio → Galleria widget** Visualizza in anteprima tutti e otto i widget con i risultati salvati. Scegli uno sfondo chiaro o scuro e la dimensione per la schermata principale o la schermata di blocco. Aprire la galleria non modifica le opzioni di condivisione.

**Impostazioni → In un colpo d'occhio** Richiede autorizzazioni separate per ciascuna delle seguenti funzionalità.

- **Apple Watch** utilizza WatchConnectivity per inviare le informazioni degli ultimi 14 giorni del calendario visualizzato al vostro smartwatch. Potete visualizzare i dettagli notturni e la media degli ultimi sette giorni senza dover aprire una seconda connessione CPAP. Quando disattivate la condivisione, verificate il messaggio di rimozione in sospeso fino a quando il Watch conferma la rimozione. Potete anche utilizzare **Spogliate questa guardia → Chiara e pausa** direttamente sul Watch. L'applicazione rimane in pausa fino a quando non la riattivate.
- **Punteggio notturno** Mantiene le sue tre sezioni esistenti. **Widget dettagliati** Permette di visualizzare rapidamente: durata della terapia, AHI, perdite, stato della maschera (accesa/spenta), "La mia settimana", "Due settimane" e "Una notte in sintesi". I widget dettagliati e la sezione "Watch" mostrano data, durata, punteggio, AHI, tipo e valore delle perdite, stato parziale e numero di maschere utilizzate. I nomi dei dispositivi, le credenziali, le sequenze di eventi e i dati di HealthKit non sono inclusi. Il supporto per la schermata di blocco dipende dalle dimensioni del widget.
- **Scorciatoie** consente di visualizzare un riepilogo autenticato o una singola misurazione relativa all'ultima notte. La scorciatoia per la connessione apre la schermata di stato. I valori mancanti non vengono mai sostituiti con zeri.
- **Attività in diretta** mostra il tempo trascorso dall'inizio di una sessione AirSense. L'app deve essere attiva per avviare la misurazione. La misurazione si interrompe alla fine della sessione o in caso di perdita di connessione. Il sistema potrebbe interromperla in anticipo.

<a name="appearance"></a>

## Aspetto

Aprire **Impostazioni → Aspetto e blocco app** per passare tra le modalità "Sistema", "Luce" e "Scuro". OpenSnooze, per impostazione predefinita, si adatta al dispositivo utilizzato.

**Impostazioni → Aspetto e blocco app → Lettura chiara** Aumenta la dimensione minima del testo, offre più spazio ai controlli e semplifica le etichette dei grafici. Le dimensioni del testo di sistema più grandi rimangono comunque applicabili. Nella stessa pagina, sono presenti interruttori separati per le opzioni **Alto contrasto**, **Saluto mattutino**, **Animazioni dei traguardi** e **Feedback tattili dei traguardi**.

<a name="languages"></a>

## Lingue

OpenSnooze si adatta alla lingua del dispositivo. Per utilizzare una lingua diversa sul tuo iPhone o iPad, apri **Impostazioni → Aspetto e blocco app → Lingua** in OpenSnooze. Seleziona la lingua desiderata nella pagina delle impostazioni di iOS che si apre. Se l'opzione non è presente, aggiungi prima una seconda lingua in **Impostazioni → Generale → Lingua e Regione**.

L'interfaccia supporta le lingue inglese, bulgaro, finlandese, francese, tedesco, italiano, giapponese, coreano, portoghese (Brasile), russo, cinese semplificato, spagnolo e ucraino. L'inglese è la lingua predefinita. La modifica della lingua non influisce sulle note, sulle notifiche personalizzate e sui dati salvati. I formati di importazione e i nomi degli eventi per la casa intelligente rimangono invariati.

[Tutte le guide](README.md)

---

<p align="center">
  <a href="../../../Guides/Devices.md">English</a>&nbsp; <a href="../../bg/Guides/Devices.md">Български</a>&nbsp; <a href="../../de/Guides/Devices.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Devices.md">Español</a>&nbsp; <a href="../../fr/Guides/Devices.md">Français</a>&nbsp; <strong>Italiano</strong>&nbsp; <a href="../../ja/Guides/Devices.md">日本語</a><br>
  <a href="../../ko/Guides/Devices.md">한국어</a>&nbsp; <a href="../../pt/Guides/Devices.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Devices.md">Русский</a>&nbsp; <a href="../../fi/Guides/Devices.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Devices.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Devices.md">简体中文</a>
</p>
