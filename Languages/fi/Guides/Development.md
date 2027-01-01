# Kehitys

[Kaikki oppaat](README.md) · [Rakenna ja testaa](#build-and-test) · [Käännökset](#translating-the-app) · [AirMini](#checking-airmini-bluetooth-compatibility) · [Asiakasrajapinta](#client-api) · [Tarkistuslista](Review.md)

<a name="build-and-test"></a>

## Rakenna ja testaa

Avaa OpenSnooze.xcodeproj Xcode-ohjelmassa. Sovellus käyttää HealthKit-palvelua. iOS-sovellus ja widget-laajennus käyttävät group.com.swiftyspiffy.OpenSnooze-kirjastoa. Sisäänrakennetussa Apple Watch -sovelluksessa on tunnus com.swiftyspiffy.OpenSnooze.watchkitapp, ja sen jakeluun tarvitaan oma allekirjoitusprofiili. XcodeGen luo projektin uudelleen tiedostoluettelon tai build-asetusten muuttuessa käyttäen tiedostoa project.yml. Vain synteettiset tiedot kuuluvat tähän repositorioon.

Englanninkieliset kuvat käyttävät sovelluksen SwiftUI-näkymiä. Kun olet muuttanut esimerkkiä, suorita tiedoston [RenderExamples.swift](../../../Guides/RenderExamples.swift) komento Macilla ja lisää päivitetyt kuvat versiohallintaan.

```sh
swift test
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

Olemme muokanneet AirSense Bluetooth -protokollan ja yhteenvetojen tulkintatoiminnon Marcelon Oliveriran de Araujon MIT-lisenssillä julkaisemasta [hass-resmed-airsense -projekti](https://github.com/maroliar/hass-resmed-airsense/tree/01dae572e9fe0732905e11427fed826266f91354) -lähteestä. OpenSnooze Swift -toteutus käyttää BigInt 6.0.1:tä, CryptoKit:iä, CommonCryptoa ja Security-kirjastoja. Lisätietoja löytyy [kolmansien osapuolten ilmoitukset](../../../App/AirSenseNotices.txt):sta. Testauksessa käytetään synteettisiä pareja, salattuja kehyksiä, istuntojen muutoksia, palautettua valvontatilaa ja yhteenvetopalasia. Älä koskaan tallenna todellisia paritusmateriaaleja tai hoitoon liittyviä tietoja.

Kirjoitimme Transcend Micro -lukijan Swift-ohjelmointikielellä käyttäen [sjbowdenin julkiset protokollamerkinnät](https://github.com/sjbowden/transcend-mini-CPAP/blob/main/PROTOCOL.md). Kumpikaan Bluetooth-lukija ei käytä valmistajan SDK:ta.

Tietokerrosta on testattu paikallista HMS-CPAP 9.1.1 -ympäristöä käyttäen, ja testaukseen on käytetty synteettisiä käyttäjäistuntoja sekä myAir-tilien ZIP-tiedostoja, PDF- ja JSON-raportteja sekä Transcend Micro -tallenteita. Bluetooth-yhteyden toimivuus, HealthKit-integraatio, widgetin päivitykset ja ilmoitusten toimitus on testattava sertifioidulla laitteella.

<a name="translating-the-app"></a>

## Sovelluksen kääntäminen

Sovellus, älykellosovellus ja widgetit jakavat [Localizable.xcstrings](../../../Localization/Localizable.xcstrings). iOS-sovellus käyttää myös [InfoPlist.xcstrings](../../../Localization/InfoPlist.xcstrings):ta käyttöoikeuspyyntöihin ja [AppShortcuts.xcstrings](../../../Localization/AppShortcuts.xcstrings):a Siri-komentojen kanssa.

Käytä SwiftUI:n merkkijonoja tai `String(localized:)` kokonaisten lauseiden kääntämiseen. Pidä tunnisteet, vientikentät ja tapahtumanimet vakioina. Jos etiketit on johdettu tallennetuista arvoista, lisää manuaalinen käännös ja käytä `localizedTitle` tai `localizedLabel` kohdassa, jossa ne näytetään. Tarkista konteksti ennen termien, kuten "vuoto", "paine" ja "istunto", kääntämistä. Alkuperäiset käännökset on tehty konekäännöksen avulla, ja ne vaativat natiivikielentuntijan tarkistuksen.

Rakenna sovellus Xcode-ympäristössä, jotta uudet merkkijonot voidaan poimia. Suorita nämä tarkistukset projektin juurihakemistosta käyttäen Python 3.9:ää tai uudempaa versiota.

```sh
python3 tools/localization/validate_catalog.py
python3 -m unittest discover -s tools/localization
```

Jotta voit tarkistaa kääntäjän tuottamat merkkijonot ja käännökset kaikissa kolmessa valmiissa paketeissa, lisää `-derivedDataPath build` yllä olevaan debug-simulaatiorakennukseen ja suorita sitten.

```sh
python3 tools/localization/validate_catalog.py \
    --stringsdata-root build/Build/Intermediates.noindex/OpenSnooze.build \
    --app build/Build/Products/Debug-iphonesimulator/OpenSnooze.app
```

Valinnainen kehitystyökalu listaa käännöksiä vaativat käyttöliittymän tekstikentät `python3 tools/localization/translate_catalog.py`. Lisää `--language es --write` puuttuva espanjankielinen teksti käyttämällä paikallista Ollama-instanssia, joka toimii `translategemma:12b`. Tarkista luonnokset Xcode-ohjelmassa ennen kuin merkitset ne käännetyiksi. Käsittele monikkomuodot, käyttöoikeuspyynnöt ja Siri-lausekkeet erikseen. Sovellus käyttää ainoastaan sisäänrakennettuja käännöksiä.

<a name="checking-airmini-bluetooth-compatibility"></a>

## AirMinin Bluetooth-yhteensopivuuden tarkistaminen

Vain debug-versiossa: valitse **Asetukset → Laitteet → AirMini → Tarkista yhteensopivuus Bluetooth**. App Store -versiossa on saatavilla kuvakaappauksia, käyttöohjeita ja tiedostojen tuontitoiminto. Tämä valinnainen toiminto käyttää Core Bluetooth -teknologiaa. Se ei voi tuoda yökohtaisia tietoja.

1. Hoitojakson jälkeen, jätä AirMini-laite päälle. Pidä olemassa oleva Bluetooth-yhteys aktiivisena Asetuksista. Muussa tapauksessa paina AirMini-laitteen Bluetooth-painiketta ja etsi vilkkuva sininen valo.
2. Napauta **Etsi AirMini**. Valitse vain laite, jonka tunnistat. Jos laitteen nimessä on kuusi numeroa, vertaa niitä sarjanumeron loppuosaan. Muita ResMed-laitteita saattaa näkyä. Peruuta kaikki odottamattomat parituspyynnöt.
3. OpenSnooze listaa iOS-laitteelle näkyvät palvelut ja ominaisuudet, ja sulkee sitten oman yhteytensä. Se ei lähetä laitteelle komentoja, eikä lue ominaisuuksien arvoja tai tilaa päivityksiä. **Näytä tekniset yksityiskohdat** näyttää tarkalleen saman tekstin, joka on saatavilla kohdassa **Jaa tarkastus tulokset**. Jakaminen on valinnaista. Raportti sisältää löytötavan, palveluiden ja ominaisuuksien UUID-tunnisteet sekä ominaisuudet. Se jättää pois nimet, laitteen tunnisteet, mainokset ja unen tiedot.

[AirMini -käyttöohje, sivut 27–28](https://document.resmed.com/en-us/documents/products/machine/airmini/user-guide/airmini_user-guide_amer_eng.pdf#page=27) -luettelossa on tietoa BT121-radiosta ja GATT-protokollasta. [Apple tukee GATT-protokollaa sekä Classic- että LE-versioissa](https://developer.apple.com/videos/play/wwdc2019/901/). Tunnetut [AirMini -laitteen käyttötarkoitukset](https://github.com/ananthb/airsupply/blob/main/docs/protocol.md)-lait käyttävät sarjaliikenteen Bluetoothia tai iAP2-protokollaa terapian tietojen siirtoon. Toistaiseksi ei ole saatavilla luotettavaa vastaavuustaulukkoa GATT-ominaisuuksien ja terapian tietueiden välillä.

Tarkistus etsii lähellä olevia mainoksia ja järjestelmäyhteyksiä, jotka vastaavat valittuja palveluita. [FD56](https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Assigned_Numbers/out/en/index-en.html) tunnistaa ResMed-laitteen. [1A700001](https://github.com/plusmalias/rfwatch/blob/60abc7f6fcdc7b0f0e523eefb97a1b124aaf049c/core/src/main/resources/devices/uuid128.tsv#L125) on vahvistamaton käyttäjävinkki. Kumpikaan ei tunnista tiettyä mallia. Jos kirjoitus- ja ilmoitus/indikaatiopari esiintyy epätavallisessa palvelussa, se vaatii tarkempaa tutkimusta, mutta ei välttämättä viittaa yhteensopivuusongelmiin. Negatiivinen tulos on epäselvä, koska iOS voi suodattaa palveluita ja tarkistus ohittaa tunnistamattomat laitteenimet.

## AirMini Bluetooth -laitteen kehitysvaiheen versio

Tässä vakioprojektissa ei ole mukana AirMini-lisälaitteen protokollaa eikä siihen liittyviä SDK-riippuvuuksia. Paikallista laitteistotestausvaihetta varten, luo erillinen projekti käyttäen `xcodegen generate --spec project-airmini.yml` ja käytä OpenSnooze-asetusta OpenSnoozeAirMini.xcodeproj, valitsemalla samalla Debug-tila. Käytä vakioprojektia TestFlight- ja App Store -jakelussa. [Applen ulkoisten lisälaitteiden dokumentaatio](https://developer.apple.com/documentation/externalaccessory) selittää valmistajan valtuutuksen. Varmista ResMedin MFi-hyväksyntä ja tarkista salausilmoitukset ennen lisälaitetuen jakelua.

Kehitysprojekti käyttää versioita [AirMiniKit](https://github.com/psychoticbeef/AirMiniKit) 0.1.0 ja [libairmini](https://github.com/psychoticbeef/libairmini) sekä iOS:n ulkoisten lisälaitteiden ja com.resmed.rpc -rajapintaa. Katso [lisenssit](../../../AirMiniDevelopment/AirMiniNotices.txt). OpenSnooze käyttää suoraan tiedonsiirtoa ja laitekäärintää. Se tallentaa uudelleen yhdistämisen avaimet paikalliseen avainketjuun, kun vakaa lisälaitteen tunnus on käytettävissä. Se ei tallenna nelinumeroista avainta tai raakamessageja.

Istunnon jälkeen sulje AirMini-sovellus, avaa **AirMini → Lue tiedot Bluetoothin kautta**, paina laitteen Bluetooth-painiketta ja valitse se iOS-laitteen valikosta. Ensimmäisellä kytkennällä syötä neljä numeroa, jotka on painettu laitteen takana ([ResMedin iOS-käyttöohje](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=8)). Pidä näyttö auki. OpenSnooze -sovellus pyytää enintään 30 päivän tiedot maskin käytöstä, hengitystapahtumista, yhden minuutin paineesta ja vuodoista. Se katkaisee yhteyden ennen tarkastelua ja hylkää keskeytyneet tiedonsiirrot. Hoidon säätötoimintoja ei ole käytettävissä.

<a name="client-api"></a>

## Asiakasrajapinta

Vain virallisella OpenSnooze-tiimillä ja sovellustunnuksella luodut julkaisuarkistot voivat käyttää tuotantorajapintaa. Kehitysversioissa, simulaattoreissa ja omia allekirjoitusasetuksia käyttävissä haarukoissa anonyymit laskurit pysyvät poissa käytöstä ja palautetta voi vain esikatsella. Testaa lähettämistä paikallisesti `SupportTests.swift`-tiedoston testiyhteydellä.

Palvelu ylläpidetään erikseen osoitteessa opensnooze.app. Molemmat pyynnöt käyttävät JSON-muotoa HTTPS-protokollan kautta, ilman evästeitä, tunnistetietoja, pysyviä asiakas-tunnisteita tai uudelleenohjauksia. Onnistunut vastaus on oltava HTTP 204 tai 2xx-vastaus, jossa on `{"accepted":true}`. Muut vastaukset, mukaan lukien HTML, eivät ole vahvistettuja. Vastaus 413 pyytää lähettäjää lyhentämään raporttia tai poistamaan kuvan.

| POST-päätepiste | Keho |
| --- | --- |
| `https://opensnooze.app/api/metrics` | `version`, `build` ja `counts` sisältävät nollasta poikkeavia kokonaislukuja kohdissa `launches`, `samplesOpened`, `importsSaved` ja `errors`, sekä 17 näyttöluokkaa ja 11 ongelmaluokkaa, jotka on määritelty dokumentissa `AppCount`. Laskennat tallennetaan muistiin erissä, enintään minuutin ajaksi, ja tyhjennetään, kun sovellus siirtyy taustalle. Epäonnistuneet erät hylätään. |
| `https://opensnooze.app/api/feedback` | `category` (ongelma, idea, kysymys, muu) ja `message`. Tunnettu ongelma voidaan lähettää ilman tekstin kirjoittamista. Vastauksissa, lisää vain `email`. Ilman sähköpostiosoitetta, valinnaiset kentät ovat: `context` (näyttö, ongelma), `app` (versio, build, järjestelmä), `recentScreens`, `developerLogs` (enintään 2 000 tarkastettua vaihetta), `logs` (tarkastetut diagnostiikkatapahtumat, joissa on kuluneet ajat, korjatut tunnisteet, kohdetyyppi, HTTP-tila, verkkovirhekoodi ja uudelleenyrityksen viive) ja `screenshotJPEG` (Base64, enintään 1600 pikseliä pisimmällä sivulla ja 3 MB ennen koodausta). |

Palvelu käyttää verkkosoitetta muistissa nopeuden rajoittamiseen. Se säilyttää vain päivittäiset käyttötiedot 365 päivän ajan, ja tiedot on ryhmitelty version ja ohjelmistoversion mukaan neljälle alkuperäiselle laskurille sekä kaikille ohjelmistoversioille jokaiselle uudelle luokalle. Palautteet ovat erillisiä ja vanhenevat 90 päivän kuluttua. Tarkista sovelluksen tietosuojaselosteet näiden toimintojen osalta ennen julkaisua. Mukana oleva tietosuojamääritys tallentaa sovelluksen asetusten käytön. Testauksessa käytetään injektoitua siirtoa ja synteettisiä tietoaineistoja.

[Kaikki oppaat](README.md)

---

<p align="center">
  <a href="../../../Guides/Development.md">English</a>&nbsp; <a href="../../bg/Guides/Development.md">Български</a>&nbsp; <a href="../../de/Guides/Development.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Development.md">Español</a>&nbsp; <a href="../../fr/Guides/Development.md">Français</a>&nbsp; <a href="../../it/Guides/Development.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Development.md">日本語</a><br>
  <a href="../../ko/Guides/Development.md">한국어</a>&nbsp; <a href="../../pt/Guides/Development.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Development.md">Русский</a>&nbsp; <strong>Suomi</strong>&nbsp; <a href="../../uk/Guides/Development.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Development.md">简体中文</a>
</p>
