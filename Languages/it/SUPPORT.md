# Assistenza per OpenSnooze

<p align="center">
  <a href="../../SUPPORT.md">English</a>&nbsp; <a href="../bg/SUPPORT.md">Български</a>&nbsp; <a href="../de/SUPPORT.md">Deutsch</a>&nbsp; <a href="../es/SUPPORT.md">Español</a>&nbsp; <a href="../fr/SUPPORT.md">Français</a>&nbsp; <strong>Italiano</strong>&nbsp; <a href="../ja/SUPPORT.md">日本語</a><br>
  <a href="../ko/SUPPORT.md">한국어</a>&nbsp; <a href="../pt/SUPPORT.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/SUPPORT.md">Русский</a>&nbsp; <a href="../fi/SUPPORT.md">Suomi</a>&nbsp; <a href="../uk/SUPPORT.md">Українська</a>&nbsp; <a href="../zh-Hans/SUPPORT.md">简体中文</a>
</p>

[OpenSnooze](../README.it.md) · [Compatibilità](COMPATIBILITY.md) · [Guide](Guides/README.md) · [Privacy](PRIVACY.md)

Per ricevere assistenza passo dopo passo all'interno dell'app, aprire **Impostazioni → Guide**. Se si è ancora nella schermata di benvenuto, toccare **Aiuto e feedback**.

## Ritrovare una notte mancante

1. Aprire **Impostazioni → Dispositivi → Mostra le notti di** e selezionare **Tutti i dispositivi**.
2. Verificare la data in cui vi siete coricati, così come la data in cui vi siete svegliati. Una sessione che si è protratta oltre mezzogiorno potrebbe essere visualizzata come una notte con la data precedente.
3. Per AirSense 11, attendere che la terapia sia terminata. Aprire **Impostazioni → Dispositivi → AirSense 11**, toccare **Leggi gli ultimi 14 giorni**, visualizzare le date e toccare **Salva le notti**.

[Verificare l'ultimo salvataggio riuscito](Guides/Daily.md#missing-night) · [Configura il salvataggio automatico](Guides/Machines.md#airsense-11-pairing) · [Sincronizzare un iPhone e un iPad](Guides/Devices.md#sync-iphone--ipad)

## Connetti un dispositivo

- **AirSense 11.** Toccare **Trova il mio AirSense** e selezionare la propria macchina. L'associazione (pairing) può sostituire una connessione Bluetooth esistente. Se si decide di effettuare la modifica, inserire tutte e quattro le cifre visualizzate sulla macchina, inclusi eventuali zeri iniziali. [Guida all'associazione (o all'abbinamento)](Guides/Machines.md#airsense-11-pairing)
- **Transcend Micro.** Dopo la terapia, chiudete l'applicazione MySleepDash e lasciate l'apparecchio collegato. Una luce verde indica che un altro dispositivo è connesso. Se la luce è bianca, premete brevemente il pulsante Bluetooth. Quando la luce diventa blu, toccate **Trova il mio Micro**. [Verificare le opzioni di connessione](COMPATIBILITY.md#transcend-micro)
- **AirMini.** Innanzitutto, sincronizzate l'app AirMini. Selezionate una data nella schermata principale, fate uno screenshot che mostri il punteggio e tutte e quattro le righe, quindi scegliete **AirMini** in OpenSnooze. [Visualizza e salva i dati di una notte](Guides/Machines.md#airmini)
- **HMS-CPAP o CpapDash.** Utilizzare l'indirizzo diretto del server HTTPS con un certificato di cui il dispositivo si fida. I redirect e i link di ingresso di Home Assistant non funzioneranno. [Istruzioni per l'installazione](Guides/Machines.md#getting-data-in)

## Importare un rapporto myAir

<a name="myair-account-zip"></a>

### Archivio ZIP dell’account myAir

Richiedete una copia dei vostri dati di account da myAir. Salvate il file ZIP originale nella cartella "File" e lasciatelo compresso. In OpenSnooze, selezionate **Impostazioni → Rapporti e file → Importa da File**, scegliete il file ZIP e verificate le date. Se l'archivio è danneggiato o protetto da password, richiedete una nuova esportazione.

<a name="myair-sleep-therapy-pdf"></a>

### Resoconto della terapia myAir in PDF

In un browser, accedere a myAir e aprire **Libreria → Rapporto sulla terapia del sonno**. Salvare il file PDF originale in inglese nella cartella "File". Selezionare **Importa da File** in OpenSnooze. Le scansioni, gli screenshot, le copie ristampate e i file PDF protetti non funzioneranno.

**Hai selezionato il file sbagliato?** Utilizzare **Impostazioni → Rapporti e file → Annulla ultima importazione** prima di chiudere l'applicazione o di modificare i dati salvati del dispositivo. [Consultare cosa include ogni formato](COMPATIBILITY.md#which-files-can-i-open)

## Ottieni assistenza su una funzione

- [Comprendere il punteggio notturno e i grafici](Guides/Nights.md)
- [Scegliere i dati della notifica del mattino](Guides/Daily.md#morning-notification)
- [Connetti a Home Assistant](Guides/HomeAssistant.md#connect-once) oppure [risolvere problemi relativi a una routine non eseguita](Guides/HomeAssistant.md#trace-a-missed-routine)
- [Verificare l'impostazione di Tailscale quando Home Assistant si avvia, ma gli aggiornamenti non vengono visualizzati](Guides/HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)
- [Modificare la lingua dell'app o rendere il testo più facile da leggere](Guides/Devices.md#appearance)
- [Eseguire il backup o il ripristino dei miei report](Guides/Daily.md#backup-and-restore)
- [Controlla la condivisione e cancella i dati salvati](PRIVACY.md#your-reports-and-devices)

## Contattare lo sviluppatore

Dopo un errore, selezionare **Aiuto e feedback → Invia feedback** oppure toccare **Segnala problema**. Includere la versione dell'app, le azioni che sono state tentate e il risultato ottenuto. È possibile utilizzare anche il pulsante [modulo di feedback](https://opensnooze.app/feedback) oppure inviare un'email a [swiftyspiffy@gmail.com](mailto:swiftyspiffy@gmail.com).

**Mantenete le informazioni personali private.** Non includere dettagli relativi alla salute, referti, numeri di serie, password, codici di accoppiamento e indirizzi webhook. Evitare di pubblicare log o screenshot in discussioni pubbliche su GitHub.

Puoi includere dettagli tecnici, registri, schermate e video anche se richiedi una risposta via email. In tal caso il tuo indirizzo viene salvato con tutti gli elementi selezionati. Fino a 10 allegati, di cui al massimo 2 video di 15 secondi ciascuno. Controlla che immagini e audio non contengano informazioni private. [registrazioni opzionali](Guides/Privacy.md#help-and-feedback) [Come vengono gestiti i feedback](PRIVACY.md#diagnostics-and-feedback)
