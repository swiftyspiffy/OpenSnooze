# Compatibilità con OpenSnooze

<p align="center">
  <a href="../../COMPATIBILITY.md">English</a>&nbsp; <a href="../bg/COMPATIBILITY.md">Български</a>&nbsp; <a href="../de/COMPATIBILITY.md">Deutsch</a>&nbsp; <a href="../es/COMPATIBILITY.md">Español</a>&nbsp; <a href="../fr/COMPATIBILITY.md">Français</a>&nbsp; <strong>Italiano</strong>&nbsp; <a href="../ja/COMPATIBILITY.md">日本語</a><br>
  <a href="../ko/COMPATIBILITY.md">한국어</a>&nbsp; <a href="../pt/COMPATIBILITY.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/COMPATIBILITY.md">Русский</a>&nbsp; <a href="../fi/COMPATIBILITY.md">Suomi</a>&nbsp; <a href="../uk/COMPATIBILITY.md">Українська</a>&nbsp; <a href="../zh-Hans/COMPATIBILITY.md">简体中文</a>
</p>

[OpenSnooze](../README.it.md) · [Guide](Guides/README.md) · [Assistenza](SUPPORT.md) · [Privacy](PRIVACY.md)

È necessario un iPhone o un iPad con iOS o iPadOS 18 o versioni successive. L'app opzionale per Apple Watch richiede un iPhone associato e watchOS 11 o versioni successive. Per provare l'app senza un dispositivo, selezionare **Esplora notti di esempio** nella schermata di benvenuto.

## Quali dispositivi posso utilizzare?

### ResMed AirSense 11

[Connessione tramite Bluetooth](Guides/Machines.md#airsense-11-pairing) per visualizzare i dati fino a 14 giorni consecutivi o per salvare automaticamente i dati di nuove notti. Gli aggiornamenti delle sessioni in tempo reale sono disponibili quando il dispositivo è connesso.

**State già utilizzando myAir o Home Assistant tramite Bluetooth?** L'associazione del vostro dispositivo AirSense 11 con OpenSnooze potrebbe sostituire la connessione esistente. La semplice scansione non modifica la connessione. Per mantenere l'associazione, importate un file o utilizzate il vostro server HMS-CPAP esistente.

Le informazioni riassuntive di AirSense 11 includono, quando disponibili, i dati relativi all'utilizzo, agli intervalli di utilizzo della maschera, alla pressione, alle perdite e agli eventi per ora. OpenSnooze può [stimare un punteggio](Guides/Nights.md#opensnooze-estimate) utilizzare questi dati. Per raccogliere grafici durante le sessioni future, abilitare **Valori in tempo reale** e **Salva i grafici notturni**.

### Philips DreamStation 2

[Bluetooth (sperimentale)](Guides/Machines.md#dreamstation-2) · Puoi leggere le sessioni concluse su iPhone, iPad o Mac. Questa funzione sperimentale non mostra dati in tempo reale. L'associazione con il dispositivo potrebbe sostituire la connessione a DreamMapper o ad altri dispositivi. Puoi cercare anche senza associare il dispositivo.

Sono necessari i riepiloghi delle sessioni. I dettagli sono facoltativi. Un record di aderenza non supportato interrompe la lettura.

### Transcend Micro

[Visualizzare le sessioni completate tramite Bluetooth](Guides/Machines.md#getting-data-in) dopo la terapia. Il firmware del dispositivo determina quali dati sono disponibili. Gli aggiornamenti in tempo reale delle sessioni non sono disponibili.

### ResMed AirMini

I campioni di perdita al minuto ricevuti via Bluetooth vengono convertiti da L/s a L/min. Confronta la stessa notte con il rapporto originale. Per i file JSON senza unità si continua a presumere L/min.

[Importa registro d’uso](Guides/Machines.md#experimental-usage-log) Il file può contenere numeri di serie e viene letto sul dispositivo. Sono supportate fino a 30 date. I test sono stati svolti solo con dati simulati.

[Importare uno screenshot della dashboard in lingua inglese](Guides/Machines.md#airmini), inserire i valori manualmente oppure utilizzare un file JSON di airmini-sync. Su iPhone e iPad puoi provare a leggere i dati di AirMini via Bluetooth dopo la terapia se iOS consente l’accesso. Non sono disponibili dati in tempo reale.

### HMS-CPAP e CpapDash

[Connettersi al server tramite HTTPS](Guides/Machines.md#getting-data-in) Per un massimo di 365 riepiloghi giornalieri e 90 notti con dati dettagliati. Gli aggiornamenti in tempo reale funzionano solo quando **Guarda questa sessione** è aperto e lo schermo è attivo.

<a name="which-files-can-i-open"></a>

## Quali file posso aprire?

Scegliere **Importa da File** nella schermata di benvenuto oppure selezionare **Impostazioni → Rapporti e file**. Verificare le date e il dispositivo di destinazione prima di salvare.

- **[Archivio ZIP dell’account myAir](SUPPORT.md#myair-account-zip)** include riepiloghi giornalieri, punteggi, conteggi delle maschere, riconoscimenti e dati disponibili sui tassi di perdite d'aria e sugli eventi respiratori. Non include i tempi specifici di ogni singolo evento.
- **[Resoconto della terapia myAir in PDF](SUPPORT.md#myair-sleep-therapy-pdf)** include riassunti stampati. OpenSnooze stima fino a 365 giorni di utilizzo e 30 giorni di eventi per ora, basandosi sui grafici. Utilizzare il file PDF originale in inglese, di una sola pagina.
- **[myAir JSON](Guides/Machines.md#getting-data-in)** Importa i dati notturni nei report compatibili, versione 1.
- **[AirMini JSON](Guides/Machines.md#airmini)** Un file "airmini-sync" `sleep_data.json` può includere informazioni come la durata della sessione, gli eventi respiratori, la pressione e le perdite.
- **[JSON o CSV di OpenSnooze](Guides/Daily.md#backup-and-restore)** Ripristina un report salvato, visualizzando i dettagli disponibili da un file JSON o i totali giornalieri da un file CSV. Il file PDF dell'appuntamento è destinato alla condivisione.

## Cosa posso collegare ulteriormente?

- [Apple Health](Guides/Daily.md#sleep-stages) Aggiunge le fasi del sonno a una registrazione notturna quando gli orari si sovrappongono. Non è in grado di generare un rapporto CPAP autonomamente.
- [Sincronizzazione vicina](Guides/Devices.md#sync-iphone--ipad) Permette a un iPhone e a un iPad di condividere report salvati senza dover collegare entrambi i dispositivi alla stessa macchina.
- [Home Assistant](Guides/HomeAssistant.md) e [MQTT, Node-RED e n8n](Guides/Workflows.md) possono ricevere letture o eventi selezionati. Gli eventi in diretta richiedono una fonte in tempo reale. La trasmissione potrebbe subire ritardi o non essere disponibile.

Per altri modelli o tipi di file, toccare **Suggerisci** sotto **Dispositivi compatibili** o **App e file compatibili** nella schermata di benvenuto. Per assistenza specifica per il dispositivo, consultare [manuali del produttore](Guides/Hardware.md).
