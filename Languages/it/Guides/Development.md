# Sviluppo

[Tutte le guide](README.md) · [Costruzione e test](#build-and-test) · [Traduzione](#translating-the-app) · [AirMini](#checking-airmini-bluetooth-compatibility) · [API per i clienti](#client-api) · [Lista di controllo per la verifica](Review.md)

<a name="build-and-test"></a>

## Costruzione e test

Aprire OpenSnooze.xcodeproj in Xcode. L'app utilizza HealthKit. L'app iOS e l'estensione widget utilizzano group.com.swiftyspiffy.OpenSnooze. L'app Watch integrata ha l'identificativo del bundle com.swiftyspiffy.OpenSnooze.watchkitapp e necessita del proprio profilo di firma per la distribuzione. XcodeGen rigenera il progetto a partire da project.yml quando l'elenco dei file o le impostazioni di compilazione cambiano. Solo i dati sintetici devono essere inclusi in questo repository.

Le illustrazioni in inglese usano le stesse viste SwiftUI dell’app. Dopo aver modificato un esempio, esegui il comando in [RenderExamples.swift](../../../Guides/RenderExamples.swift) su un Mac e includi le immagini aggiornate nel commit.

```sh
swift test
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

Abbiamo adattato il protocollo Bluetooth e il decodificatore di riepilogo di AirSense, basati sul lavoro di Marcelo Oliveira de Araujo, rilasciato con licenza MIT [hass-resmed-airsense progetto](https://github.com/maroliar/hass-resmed-airsense/tree/01dae572e9fe0732905e11427fed826266f91354). L'implementazione OpenSnooze in Swift utilizza BigInt 6.0.1, CryptoKit, CommonCrypto e Security. Consultare [avvisi di terze parti](../../../App/AirSenseNotices.txt). I test utilizzano coppie sintetiche, frame crittografati, modifiche di sessione, ripristino dello stato di monitoraggio e frammenti di riepilogo. Non includere mai dati di accoppiamento reali o registrazioni di terapie.

Abbiamo sviluppato il lettore Transcend Micro utilizzando il linguaggio Swift, seguendo le indicazioni di [Note pubbliche di sjbowden](https://github.com/sjbowden/transcend-mini-CPAP/blob/main/PROTOCOL.md). Nessuno dei lettori Bluetooth include un SDK fornito dal produttore.

Lo strato dati è stato testato su un'istanza locale di HMS-CPAP 9.1.1, alimentata con sessioni simulate, oltre che con archivi ZIP di account myAir, report PDF e JSON e acquisizioni di Transcend Micro. Le funzionalità di lettura Bluetooth diretta, HealthKit, aggiornamento dei widget e consegna delle notifiche devono essere testate su un dispositivo autorizzato.

<a name="translating-the-app"></a>

## Traduzione dell'app

L'app, l'app per smartwatch e i widget condividono [Localizable.xcstrings](../../../Localization/Localizable.xcstrings). L'app iOS utilizza inoltre [InfoPlist.xcstrings](../../../Localization/InfoPlist.xcstrings) per le richieste di autorizzazione e [AppShortcuts.xcstrings](../../../Localization/AppShortcuts.xcstrings) per le frasi di Siri.

Utilizzare stringhe letterali SwiftUI o `String(localized:)` per frasi complete. Mantenere stabili gli identificatori, i campi di esportazione e i nomi degli eventi. Per le etichette derivate da valori memorizzati, aggiungere una voce manuale e utilizzare `localizedTitle` o `localizedLabel` nel punto in cui vengono visualizzate. Verificare il contesto prima di tradurre termini come "perdita", "pressione" e "sessione". Le traduzioni iniziali sono state realizzate con l'ausilio di software e necessitano di una revisione da parte di un madrelingua.

Per estrarre nuove stringhe, è necessario compilare il progetto in Xcode. Eseguire queste verifiche a partire dalla directory principale del progetto, utilizzando Python 3.9 o versioni successive.

```sh
python3 tools/localization/validate_catalog.py
python3 -m unittest discover -s tools/localization
```

Per verificare le stringhe estratte dal compilatore e le traduzioni in tutti e tre i pacchetti inclusi, aggiungete `-derivedDataPath build` alla configurazione di debug del simulatore sopra indicata, quindi eseguite...

```sh
python3 tools/localization/validate_catalog.py \
    --stringsdata-root build/Build/Intermediates.noindex/OpenSnooze.build \
    --app build/Build/Products/Debug-iphonesimulator/OpenSnooze.app
```

Un'opzione, uno strumento per sviluppatori, elenca le stringhe dell'interfaccia utente che non sono state tradotte, con riferimento `python3 tools/localization/translate_catalog.py`. Aggiungere `--language es --write` per inserire il testo spagnolo mancante, utilizzando un'istanza locale di Ollama in esecuzione su `translategemma:12b`. Esaminare le bozze in Xcode prima di contrassegnarle come tradotte. Gestire separatamente le forme plurali, le richieste di autorizzazione e le frasi di Siri. L'app utilizza solo le traduzioni incluse.

<a name="checking-airmini-bluetooth-compatibility"></a>

## Verifica della compatibilità Bluetooth di AirMini

Solo nelle build di debug, selezionare **Impostazioni → Dispositivi → AirMini → Verificare la compatibilità Bluetooth**. La build per l'App Store offre la possibilità di aggiungere screenshot, manuali e importare file. Questa opzione, facoltativa, utilizza Core Bluetooth. Non è possibile importare dati relativi a notti precedenti.

1. Dopo la sessione, lasciate l'AirMini acceso. Mantenete la connessione Bluetooth esistente nelle impostazioni. In caso contrario, premete il pulsante Bluetooth dell'AirMini e cercate la luce blu lampeggiante.
2. Toccate **Trova il mio AirMini**. Selezionate solo un dispositivo che riconoscete. Se il nome è composto da sei cifre, confrontatele con la parte finale del numero di serie. Potrebbero comparire altri dispositivi ResMed. Annullate qualsiasi richiesta di accoppiamento inattesa.
3. OpenSnooze elenca i servizi e le proprietà caratteristiche visibili a iOS, quindi chiude la propria connessione. Non invia comandi alla macchina e non legge i valori delle proprietà né si iscrive agli aggiornamenti. **Visualizza i dettagli tecnici** mostra il testo esatto disponibile tramite **Condividere i risultati dei controlli**. La condivisione è facoltativa. Il rapporto contiene il metodo di scoperta, gli UUID dei servizi e delle proprietà, e le proprietà stesse. Omette nomi, identificativi del dispositivo, pubblicità e dati del sonno.

[Manuale AirMini, pagine 27–28](https://document.resmed.com/en-us/documents/products/machine/airmini/user-guide/airmini_user-guide_amer_eng.pdf#page=27) elenca il radio BT121 e il GATT. [Apple supporta il protocollo GATT sia nella versione "Classic" che nella versione "LE"](https://developer.apple.com/videos/play/wwdc2019/901/). I dispositivi [Implementazioni di AirMini](https://github.com/ananthb/airsupply/blob/main/docs/protocol.md) noti utilizzano Bluetooth seriale o iAP2 per i dati della terapia. Al momento, non è disponibile una mappatura verificata tra le caratteristiche GATT e i record della terapia.

La verifica cerca pubblicità nelle vicinanze e connessioni di sistema corrispondenti ai servizi selezionati. [FD56](https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Assigned_Numbers/out/en/index-en.html) identifica ResMed. [1A700001](https://github.com/plusmalias/rfwatch/blob/60abc7f6fcdc7b0f0e523eefb97a1b124aaf049c/core/src/main/resources/devices/uuid128.tsv#L125) è un suggerimento comunitario non verificato. Nessuno dei due identifica un modello specifico. La presenza combinata di una funzione di scrittura e di una notifica/indicazione in un servizio non standard richiede un'indagine, ma non permette di stabilire la compatibilità del protocollo. Un risultato negativo è inconcludente perché iOS può filtrare i servizi e la verifica ignora i nomi di dispositivi non riconosciuti.

## Versione di sviluppo Bluetooth per AirMini

Il progetto standard esclude il protocollo dell'accessorio AirMini e le sue dipendenze SDK. Per i test hardware locali, creare un progetto separato utilizzando `xcodegen generate --spec project-airmini.yml` e utilizzare lo schema OpenSnooze in OpenSnoozeAirMini.xcodeproj, selezionando la modalità Debug. Utilizzare il progetto standard per la distribuzione su TestFlight e App Store. [Documentazione degli accessori esterni di Apple](https://developer.apple.com/documentation/externalaccessory) spiega l'autorizzazione del produttore. Verificare l'approvazione MFi di ResMed e consultare le informazioni sulla crittografia prima di distribuire il supporto per gli accessori.

Il progetto di sviluppo utilizza [AirMiniKit](https://github.com/psychoticbeef/AirMiniKit) 0.1.0 e [libairmini](https://github.com/psychoticbeef/libairmini) tramite l'Accessorio Esterno di iOS e com.resmed.rpc. Consultare [licenze](../../../AirMiniDevelopment/AirMiniNotices.txt). OpenSnooze utilizza direttamente il trasporto e il wrapper del dispositivo. Mantiene le chiavi di riconnessione nella Keychain locale quando è disponibile un identificativo dell'accessorio stabile. Non memorizza la chiave a quattro cifre né i messaggi grezzi.

Dopo una sessione, chiudere l'app AirMini, aprire **AirMini → Lettura tramite Bluetooth**, premere il pulsante Bluetooth della macchina e selezionarla nell'elenco dei dispositivi iOS. Durante la prima connessione, inserire le quattro cifre presenti sul retro della macchina ([Guida per iOS di ResMed](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=8)). Mantenere lo schermo acceso. OpenSnooze richiede fino a 30 giorni di dati relativi alla maschera, agli eventi respiratori, alla pressione e alle perdite, misurati ogni minuto. La connessione viene chiusa prima della revisione e i trasferimenti interrotti vengono eliminati. Non sono disponibili controlli della terapia.

<a name="client-api"></a>

## API per i clienti

Solo gli archivi di rilascio creati con il team e il bundle ID ufficiali di OpenSnooze possono usare l’API di produzione. Nelle build di sviluppo, nei simulatori e nei fork con impostazioni di firma proprie, i conteggi anonimi rimangono disattivati e i feedback sono disponibili solo in anteprima. Per provare gli invii in locale, usa il trasporto di prova in `SupportTests.swift`.

Il servizio viene gestito separatamente all'indirizzo opensnooze.app. Entrambe le richieste utilizzano JSON tramite HTTPS, senza cookie, credenziali, identificativi client persistenti o reindirizzamenti. Una risposta positiva deve essere un codice HTTP 204 oppure un codice 2xx con `{"accepted":true}`. Altre risposte, inclusi i file HTML, non sono considerate valide. Un codice 413 richiede al mittente di accorciare il rapporto o rimuovere l'immagine.

| Endpoint POST | Corpo |
| --- | --- |
| `https://opensnooze.app/api/metrics` | `version`, `build` e `counts` con totali diversi da zero per `launches`, `samplesOpened`, `importsSaved` e `errors`, più 17 categorie di schermate e 11 categorie di problemi definite in `AppCount`. I conteggi vengono aggregati in memoria per un massimo di un minuto e vengono eliminati quando l'applicazione passa in background. Le aggregazioni fallite vengono eliminate. |
| `https://opensnooze.app/api/feedback` | `category` (problema, idea, domanda, altro) e `message`. Un problema noto può essere inviato senza doverlo digitare. Per le risposte, aggiungere solo `email`. Senza un indirizzo email, i campi facoltativi sono: `context` (schermo, problema), `app` (versione, build, sistema), `recentScreens`, `developerLogs` (fino a 2.000 passaggi visualizzati), `logs` (eventi diagnostici visualizzati con tempi trascorsi, etichette corrette, tipo di destinazione, stato HTTP, codice di errore di rete e ritardo di riprova) e `screenshotJPEG` (Base64, fino a 1600 pixel sul lato più lungo e 3 MB prima della codifica). |

Il servizio utilizza l'indirizzo di rete memorizzato per la gestione della velocità. Conserva solo i totali di utilizzo giornalieri per 365 giorni, raggruppati per versione e build per i primi quattro contatori, e per tutte le build per ogni nuova categoria. I feedback sono separati e scadono dopo 90 giorni. Verificare le informative sulla privacy dell'app rispetto a questi processi prima del lancio. Il file di manifest della privacy incluso registra l'utilizzo delle preferenze dell'app. I test utilizzano un trasporto simulato e payload sintetici.

[Tutte le guide](README.md)

---

<p align="center">
  <a href="../../../Guides/Development.md">English</a>&nbsp; <a href="../../bg/Guides/Development.md">Български</a>&nbsp; <a href="../../de/Guides/Development.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Development.md">Español</a>&nbsp; <a href="../../fr/Guides/Development.md">Français</a>&nbsp; <strong>Italiano</strong>&nbsp; <a href="../../ja/Guides/Development.md">日本語</a><br>
  <a href="../../ko/Guides/Development.md">한국어</a>&nbsp; <a href="../../pt/Guides/Development.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Development.md">Русский</a>&nbsp; <a href="../../fi/Guides/Development.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Development.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Development.md">简体中文</a>
</p>
