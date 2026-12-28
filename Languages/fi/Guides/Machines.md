# Laitteet ja tietojen tuonti

[Kaikki oppaat](README.md) · [Tuo raportti](#getting-data-in) · [AirSense 11](#airsense-11-pairing) · [AirMini](#airmini) · [DreamStation 2](#dreamstation-2) · [Useita laitteita](#multiple-machines) · [Laitteiden käyttöohjeet](Hardware.md)

<a name="getting-data-in"></a>

## Tietojen vastaanottaminen

Tallennnetusta raportista, käytä **Asetukset → Laitteet** -painiketta laitteen yhdistämiseen tai **Asetukset → Raportit ja tiedostot → Tuo Tiedostoista** -painiketta tiedoston avaamiseen.

**Oletko valinnut väärän tiedoston?** Avaa **Asetukset → Raportit ja tiedostot → Peruuta viimeisin tuonti** palauttaaksesi aiemmat raportit tältä laitteelta. Peruutus on voimassa, kunnes sovellus suljetaan tai laitteen tallennetut tiedot muuttuvat. Se myös poistaa laitteiden tiedot, jotka on lisätty kyseisen tuonnin yhteydessä. Jo lähetettyjä tai synkronoitua tietoa ei voi peruuttaa, ja ne saattavat synkronoitua takaisin.

Jos et näe laitetta, sovellusta tai tiedostotyyppiä, napauta **Ehdota** kohdassa **Tuetut laitteet** tai **Tuetut sovellukset ja tiedostot** aloitusnäytöllä. Syötä tuotemerkin ja mallin tiedot tai ohjelmiston nimi, ja tarkista pyyntösi ennen lähettämistä.

- **AirSense 11 -sovelluksen käyttö Bluetoothin kautta**. Valitse **Tuetut laitteet → AirSense 11** aloitusnäytöltä tai **AirSense 11** kohdasta **Asetukset → Laitteet** tai Laitteet. Tämä vain luku -yhteys toimii suoraan puhelimesta tai iPadista. Lue [paritusohjeet](#airsense-11-pairing) ennen yhteyden muodostamista.
- **ResMed AirMini**. Valitse **Tuetut laitteet → AirMini** tervetuloisruudulta tai **AirMini** kohdasta **Asetukset → Laitteet** tai Laitteet. Tarkastele kojelaudan kuvakaappausta tai syötä tiedot yhdelle yölle. Valitse **Tuo Tiedostoista** exportoidaksesi airmini-sync -tiedot JSON-muodossa.
- **myAir-tilin ZIP-tiedosto**. Pyydä kopio tilisi tiedoista myAir-sovelluksesta. Tallenna alkuperäinen ZIP-tiedosto Tiedostot-kansioon. Avaa OpenSnooze-sovellus **Asetukset → Raportit ja tiedostot → Tuo Tiedostoista**, valitse ZIP-tiedosto ilman, että puraat sitä, tarkista päivämäärät ja lukumäärät, ja napauta **Tallenna yöt**. Valitse **myAir-tililtä viedyt tiedot** kohdasta **Laitteet** nähdäksesi sen tulokset erikseen. ZIP-tiedostossa on yksityiskohtaisempia päivittäisiä tietoja kuin PDF-tiedostossa.
  - OpenSnooze -sovellus lukee päivittäisen käytön, AHI-arvon (tapahtumat tunnissa), myAir-pisteet, maskin käyttömäärät, vuotoprosentit, saavutukset ja aktiiviset putket. Arkistoidut yöt, joissa on tallennettu käyttömäärä, näytetään. Poistetut tiedot ja päivät, jolloin laitetta ei ole käytetty, ohitetaan. AHI-arvo ei kerro kunkin tapahtuman ajankohtaa.
  - Vain hoitotiedot luetaan laitteellesi. Käyttäjätunnukset, laitteen tunnistetiedot ja muut terveystiedot eivät sisälly. ZIP-tiedoston historian tallentaminen ei aiheuta uutta ilmoitusta yöstä tai tiedonsiirtoa älykotijärjestelmään. Saman ZIP-tiedoston uudelleen tuominen päivittää samat päivämäärät. Jos olet myös tuonut PDF-tiedoston, tallennetut yöt ovat etusijalla kaavioiden arvioihin verrattuna.
- **myAir -raportit**. Avaa myAir-verkkosivusto, **Kirjasto**, lataa englanninkielinen **Uniterapiaan liittyvä raportti** PDF-tiedosto ja tallenna se Kansiot-kansioon. Valitse OpenSnooze-sovelluksessa joko **Asetukset → Raportit ja tiedostot → Tuo Tiedostoista** tai **Tuo Tiedostoista** tervetuloisruudulta. Tarkista päivämäärät, napauta **Tarkista PDF yhteenveto** ja sitten **Tallenna yöt**. Alkuperäinen, yhden sivun PDF-tiedosto avataan laitteellasi. Skannattuja ja lukittuja kopioita ei tueta. Yhteensopivat version 1 JSON-raportit toimivat myös.
  - Valitse kohta **Laitteet** "myAir PDF" ja avaa se **Historia → myAir PDF yhteenvetoja** nähdäksesi painetut tiedot 30, 90 ja 365 päivän ajanjaksoilta. Päivittäiset käyttöarviot perustuvat enintään 365 päivän tietoihin. Päivittäiset tapahtumat tunnissa (AHI) on piirretty vain viimeisten 30 päivän ajalta. Päivät, joilta ei ole tallennettu käyttöä, jätetään huomiotta. PDF-tiedosto ei sisällä yksittäisten tapahtumien aikoja, päivittäisiä vuototietoja tai yöllisiä pistemääriä.
  - OpenSnooze tarkistaa tiedot ja kokonaisluvut ennen tuonnin. Se tallentaa mittaustulokset ja yhteenvetot, mutta ei kopioi PDF-tiedostoasi, nimeäsi tai sarjanumeroasi. Kohdassa **Kaikki laitteet** tallennettu yöpymisdata on etusijalla PDF-arvioihin verrattuna kyseiselle päivälle. PDF-arviot eivät laukaise älykotitoimintoja.
- **[HMS-CPAP / CpapDash](https://github.com/hms-homelab/hms-cpap)**. Valitse **HMS-CPAP**, syötä suora palvelimen osoite, valitse kojelaudan käyttämä aikavyöhyke ja napauta **Hae ja tarkista**. Hae jopa 365 viimeisintä päivittäistä yhteenvetoa ja jopa 90 yksityiskohtaista yöraporttia. Ohjelma lukee istuntoja, tapahtumia, signaaleja, elintoimintoja ja valinnaisia myAir-vertailuja. Se ei muokkaa palvelinta. Reaaliaikainen tai osittainen yöraportti voi muuttua seuraavalla haulla. Vain oximetriarvoja sisältävät rivit on jätetty pois.
- **Transcend Micro**. Tuo Transcend Bluetooth -yhteensopiva tallennus tai valitse **Transcend Micro** kohdasta "Tervetuloa", **Asetukset → Laitteet** tai "Laitteet". Istunnon jälkeen sulje MySleepDash-sovellus ja noudata kuvitettuja ohjeita. Kun Micro on kytketty, tarkista valo Bluetooth-painikkeen yläpuolella. Jos valo on valkoinen, paina painiketta lyhyesti. Vihreä valo tarkoittaa, että laite on jo yhdistetty. Jos valo on sininen, napauta **Etsi Micro** ja valitse laitteesi. Katso [Pikaohje, sivut 12–14](https://cdn.shopify.com/s/files/1/0670/0272/8513/files/104149-Rev-F.pdf#page=12). Pysy näytöllä, kun se lukee lokitiedostoa. Varmista laitteesi ja ohjelmistoversion yhteensopivuus ennen Bluetoothin käyttöä. Se pyytää vain R01- ja R02-tiedostoja. Valmiit istunnot on ryhmitelty alkamisajan mukaan, paikallisen keskipäivän ja keskipäivän välillä. Kokonaisvuoto sisältää maskin venttiilin. Yön vuototilasto käyttää positiivisten viiden minuutin keskiarvojen 95. prosenttipistettä. Erillinen MySleepDash-pilvitiedosto sisältää ajanjaksojen kokonaissummat, eikä se voi palauttaa yksittäisiä yökohtaisia tapahtumia.
- **OpenSnooze -tiedostot**. Tuo kokonainen JSON-varmuuskopio tai OpenSnooze -ohjelman tuottama CSV-tiedosto yöllisten tietojen osalta. Tarkista lähde, ajanjakso ja kohdelaitte ennen tallentamista.

HMS-palvelimen on oltava suoraan tavoitettavissa. Käytä suoraa HTTPS-yhteyttä, jossa on iOS:n luotettavaksi tunnistama sertifikaatti. HTTP-yhteydet ovat estettyjä, myös paikallisissa verkoissa. Sovellus ei hyväksy tunnistetietoja URL-osoitteissa, uudelleenohjauksissa, polkuissa tai Home Assistant -ingress-tunnisteissa. Se ei asenna tai konfiguroi Home Assistant -integraatiota.

<a name="airsense-11-pairing"></a>

## AirSense 11 -laitteen yhdistäminen

**Tarkista ensin olemassa oleva yhteys.** [yhteisö, AirSense Bluetooth -integraatio](https://github.com/maroliar/hass-resmed-airsense) -raportin mukaan laite muistaa yhden pariliitoksen. OpenSnooze-sovelluksen pariliitos voi katkaista yhteyden myAir-sovellukseen, toiseen iOS-laitteeseen tai Home Assistant -järjestelmään, ja keskeyttää automaatioita. Jos luotat tähän yhteyteen, käytä tiedoston tuontia tai HMS-CPAP -sovellusta sen sijaan. Pelkkä skannaus ei muuta pariliitosta.

1. Napauta AirSense-näyttöä herättääksesi sen. [Bluetooth-symboli oikeassa yläkulmassa](https://document.resmed.com/documents/products/machine/airsense-11/user-guide/398291_airsense-11_user-guide_amer_multi.pdf#page=10)-merkintä tarkoittaa, että laite on yhdistetty. Jos haluat vaihtaa laitetta, sulje ensin yhdistetty sovellus tai keskeytä sen Bluetooth-yhteys.
2. OpenSnooze-sovelluksessa napauta **Etsi AirSense** ja valitse laitteesi. Vahvista paritus vain, jos olet valmis korvaamaan olemassa olevan yhteyden. Kun sovellus pyytää, syötä laitteen näyttämät neljä numeroa, mukaan lukien mahdolliset etunollat. Jos koodi puuttuu, kokeile **+ Lisää → myAir -sovellus** kohdasta **Yhteydet** ([ResMedin pariliitsohje](https://www.resmed.com/en-us/products/cpap/machines/airsense-11/)). Jos laite näyttää viestin maskin sovittamiseen liittyvistä videoista, napauta **OK**. Jos koodia ei vieläkään löydy, peruuta toiminto OpenSnooze-sovelluksessa ja yritä uudelleen.
3. Yhden kerran tuonnin kohdalla, valitse **Lue viimeiset 14 päivää** ja tarkista päivämäärät. Manuaaliset lukemat lisätään tämän parin historiaan. Käytä **Yhdistä uudelleen** myöhempiä lukemia varten.
4. Yön aikana käytettäessä, kytke virta päälle painamalla **Pidä yhteys**. Voit napauttaa **Valmis**, vaihtaa sovelluksia tai lukita näytön. OpenSnooze pyytää iOS:iä muodostamaan yhteyden tähän laitteeseen, kun se on jälleen kantaman sisällä. Valitse **Katkaise yhteys ja lopeta kuuntelu** lopettaaksesi seurannan, mukaan lukien automaattiset tallennukset. **Unohda paritus** poistaa paikallisen avaimen.
5. Käynnistä **Tallenna yöt automaattisesti**, jotta sovellus tarkistaa uudet tiedot terapian päätyttyä. Lähettääksesi tulokset, valitse kohde ja kentät kohdasta **Älykoti** ja aktivoi **Lähetä jokaisen tallennuksen jälkeen**. **Hoito alkoi** ja **Hoito päättyi** ovat erillisiä kytkimiä. Kumpikaan ei sisällä mittaustietoja.

<img src="Images/airSense.png" width="384" alt="Automaattisia tallennuksia varten sekä &quot;Pidä yhteys päällä&quot; että &quot;Tallenna yöt automaattisesti&quot; -asetukset ovat käytössä.">

OpenSnooze varmistaa laitteen toiminnan ennen kuin se tallentaa pariliitoksen ja paikallisen Bluetooth-tunnisteen laitteen avainketjuun. "Pysy yhdistettynä" -asetus mahdollistaa pariliitokseen pääsyn myös ensimmäisen kerran avauksen jälkeen, myös silloin kun laite on lukittu. Asetuksen poistaminen palauttaa asetuksen, joka sallii pääsyn vain avatussa tilassa. Seuranta tallentaa viimeisimmän istunnon tilan, ajoituksen ja odottavat lukuoperaatiot yhdessä pariliitoksen kanssa. Koodit, avaimet, paikalliset historiatunnisteet ja raakamaiset Bluetooth-viestit eivät sisälly vientitiedostoihin.

Pysähdyksen jälkeen laite saattaa vielä tallentaa viimeisimmän käyttökerran tietoja. OpenSnooze pyytää kolmen päivän yhteenvetoja, tarkistaa, onko löydettävissä valmis maskin käyttöjakso, ja jättää huomiotta epätäydelliset siirrot, vanhentuneet tiedot ja päällekkäiset pysähdykset. Se yrittää uudelleen kasvavilla viiveillä, kun iOS antaa sille aikaa, ja tarkistaa odottavat toiminnot myöhemmissä herätysten yhteydessä tai kun avaat sovelluksen uudelleen, enintään kahdeksan yritystä vuorokaudessa. Uuden käyttökerran aloittaminen keskeyttää odottavan tiedonsiirron. Jos tulokset eivät ole edelleen saatavilla, kokeile **Lue viimeiset 14 päivää**. Raportointipäivä voidaan edelleen merkitä osittaisesti, kunnes se on valmis.

**Kun uni jatkuu puolenpäivän yli.** AirSense-laitteet raportoivat kokonaisia minuutteja. Jos maskin käyttöjakso päättyy kello 11:59 tai keskipäivän minuutille ja seuraava raportti alkaa keskipäivän minuutille, OpenSnooze-ohjelma yhdistää ne alkuperäiselle yölle. Vain tallennetut minuutit otetaan huomioon. Tämä toimii myös aiemmin tallennettujen raporttien kanssa ilman uutta synkronointia. Vain ensimmäinen jakso siirtyy, joten myöhemmät käyttösessiot pysyvät omalla päivämäärällään. Aikajana, käyttö, maskien määrä ja arvioitu pistemäärä heijastavat muutosta. Kun toinen raportti sisältää vain jatkoa, tapahtumatiheydet painotetaan minuuttien mukaan. Jos se sisältää uuden käyttösession, laitteen päivittäiset tiedot pysyvät alkuperäisillä päivämäärillä. Vuotoprosentit ja yksityiskohtaiset tiedot käyttävät aina alkuperäistä raportointipäivää. JSON-varmuuskopiot ja laitteen synkronointi säilyttävät laitteen alkuperäiset päivämäärät.

Automaattiset tallennukset säilyttävät vanhemmat päivämäärät samasta pariliitoksesta ja aikavyöhykkeeltä. Kun laite yhdistetään uudelleen sovelluksen ollessa auki tai kun sovellus palautetaan näkyviin, laite voi myös täydentää tietoja jopa 14 päivältä, ja onnistuneiden tarkistusten välinen aikaväli on 15 minuuttia. Epätäydelliset siirrot ja avoimet aikavälit ohitetaan. Palautus ei yhdistä reaaliaikaisia siirtymiä. Muutettu viimeisin yö, joka päättyi viimeisen vuorokauden aikana, voi silti käynnistää valitut toiminnot tallennuksen jälkeen.

Avaa **Asetukset → Yhteys ja tapahtumat** nähdäksesi AirSense-yhteyden, viimeisimmän synkronoinnin, uudelleenyritysten määrän ja 2000 viimeisintä paikallista tapahtumaa. Aseta minimikesto käynnistykselle tai salli lyhyt tauko ennen pysäytyksen lähettämistä. Oletuksena hoitokerta alkaa heti ja sallittu tauko on 5 minuuttia. Jos jatkat hoitoa ennen tauon päättymistä, ajastin jatkaa samasta lukemasta eikä laske taukoa mukaan. Viivästetty siirtymä vaatii lisätietoja laitteelta. Jos vahvistus on yli 90 sekuntia myöhässä, rutiini ohitetaan. HMS:n osalta ajoitus noudattaa etualan kyselyväliä.

Ota ominaisuus **Reaaliaikaiset arvot** käyttöön, jotta sovellus mittaa maskin painetta, vuotoa, hengitystiheyttä, aaltovoimakkuutta ja minuuttiventilaatiota viiden sekunnin välein terapian aikana. Nämä arvot katoavat, kun terapia keskeytetään tai laite irrotetaan, ja ne merkitään vanhentuneiksi 20 sekunnin kuluttua. Tämä kokeellinen datavirta on riippumaton päivittäisistä yhteenvetoista. Se voi lisätä akun käyttöä. Oletusarvoisesti nämä tiedot ovat tilapäisiä.

Tulevia öitä varten, kytke päälle **Asetukset → Yhteys ja tapahtumat → Reaaliaikaiset arvot → Tallenna yön mittaustiedot**. Pysy yhteydessä terapian aikana ja synkronoi tiedot sen jälkeen. OpenSnooze tallentaa enintään 36 tunnin mittaustietoja muistiin, enintään yhden mittauspisteen minuutissa. Synkronointi tallentaa vain näytteitä niiltä sessioilta, jotka on tallennettu kyseisen laitteen pariliitoksella. Tallennut graafit sisältyvät JSON-tiedostoihin. Nauhoituksen poistaminen tyhjentää väliaikaisen puskurin. Se jättää aiemmin tallennetut graafit ennallaan. Keskeytykset voivat aiheuttaa aukkoja, ja sovelluksen pysäyttäminen ennen synkronointia voi johtaa tietojen menetykseen. Yökoostetiedot eivät pysty rekonstruoimaan aiempaa paine- tai vuotokäyrää.

OpenSnooze rekisteröityy [Core Bluetoothin tilan palautus](https://developer.apple.com/documentation/technotes/tn3115-bluetooth-state-restoration-app-relaunch-rules) käynnistyksen yhteydessä. Jos iOS-järjestelmä vapauttaa muistia, Bluetooth-tapahtuma voi käynnistää sovelluksen uudelleen. Se tarkistaa tallennetun laitteen, avaa uuden, todennetun istunnon ja tilaa tiedot uudelleen. Pakotetun sulkemisen jälkeen, avaa OpenSnooze uudelleen. Käynnistyksen jälkeen, avaa ensin laite. Irrotettu laite, keskeytetty sovellus tai käytettävissä olematon verkko voivat viivästyttää tai estää tiedonsiirron.

Yhteenvetoihin sisältyy tietoa käytöstä, maskin käyttöajoista, hengitysimpäristä, vuototasosta (litroina minuutissa), paineesta ja muista saatavilla olevista mittauksista. Päivämäärät perustuvat raportointipäivään ja aikavyöhyke tallennetaan tähän laitteeseen yhdistettäessä. OpenSnooze käyttää laitteen aikavyöhykettä, jos se on saatavilla, muuten puhelimen aikavyöhykettä ensimmäisellä lukukerralla. Jos muutat laitteen kelloa, tarkista päivämäärät laitteen omasta näytöstä. Kuluva päivä merkitään osittaisena. Laitteen yhteenveto ei sisällä myAir-pisteytystä, yksittäisten hengitystapahtumien aikoja eikä jatkuvia aaltomuotoja.

## DreamStation 2

Voit lukea päättyneet hoitojaksot iPhonella, iPadilla tai Macilla. Kokeellinen toiminto ei näytä reaaliaikaisia tietoja.

<img src="Images/dreamStation.png" width="308" alt="DreamStation 2 · PR BT · Tarkista parikoodi.">

**Yhdistäminen saattaa korvata yhteyden DreamMapperiin tai toiseen laitteeseen. Voit etsiä ilman yhdistämistä.**

1. Hoidon jälkeen sulje DreamMapper-sovellus ja pidä DreamStation 2 -laite kytkettynä. Laitteen asetuksissa varmista, että "Lentokonetila" on pois päältä. [Philips (PDF)](https://www.documents.philips.com/assets/20210407/2b047b7271df4cc39229ad0301343b57.pdf#page=2)
2. **Asetukset → Laitteet → DreamStation 2 → Etsi oma DreamStation 2 -laite**. Valitse laitteesi: DreamStation 2. Etsi laite, jonka nimi alkaa "PR BT".
3. **Muodosta pari ja lue**. Vahvista laitteen kuuden numeron koodi molemmilta näytöiltä 30 sekunnin sisällä. Käytä laitteessasi olevaa koodia.
4. Pidä tämä näyttö auki. Vanhempien hoitojaksojen lataaminen voi kestää useita minuutteja. Tarkista yöt ennen tallennusta.

Hoitojaksojen yhteenvedot ovat pakollisia. Lisätiedot ovat valinnaisia. Lukeminen keskeytyy, jos käyttötietuetta ei tueta. Vaihtoehtoisia hypopneoita ei lasketa AHI-arvoon. Annettu paine ja jakson keskipaine näkyvät erikseen. Muodosta yhteys uudelleen katkoksen jälkeen. Kumoaminen palauttaa vain paikalliset tiedot. Laitteen lukukohta on saattanut jo siirtyä.

## AirMini

**Lue Bluetoothin kautta** Sulje AirMini-appi hoidon jälkeen ja valitse laitteesi. Jos luku keskeytyy, yhdistä ja yritä uudelleen. Tallennetut yöt säilyvät.

Bluetoothin kautta saadut minuutin välein mitatut vuotoarvot muunnetaan yksiköstä L/s yksikköön L/min. Vertaa saman yön tietoja alkuperäiseen raporttiin. JSON-tiedostoille ilman yksikköä oletetaan edelleen L/min.

**Tarkista laitteen tila** Valinnainen. Versio ja asetukset luetaan nykyisen tilan näyttämiseksi. Mitään ei tallenneta.

ResMedin AirMini-sovelluksessa, anna laitteen synkronoitua, ja valitse sitten päivämäärä kohdasta [Etusivu](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=13). Ota näyttökuva, joka näyttää päivämäärän, tuloksen ja neljä tulosriviä. Avaa OpenSnooze-sovellus, valitse näyttökuva ja tarkista kaikki kentät ennen tallentamista. Apple Vision lukee englanninkieliset näyttökuvat paikallisesti. OpenSnooze säilyttää vain ne arvot, jotka hyväksyt. Voit syöttää numerot itse muille kielille. Jos päivämäärässä ei ole vuotta, OpenSnooze ehdottaa päivämäärää vain, jos sen viikonpäivä, kuukausi ja päivämäärä vastaavat jotakin yötä viimeisten 30 päivän aikana.

Tallenna-toiminto lisää tai päivittää yhden päivämäärän nykyisessä AirMini-laitteen kojelautaraportissa. Muut laitteet pysyvät **Asetukset → Laitteet**-tilassa. Maskin tiiveysarvoa ei koskaan tulkita mitattuksi vuotoprosentiksi.

Lisätietoja varten, käytä **Tuo Tiedostoista** -dokumenttia yhdessä [airmini-sync](https://github.com/adityachandak287/airmini-sync) sleep_data.json -tiedoston kanssa. OpenSnooze-sovellus ryhmittelee maskin käyttöjaksoja aloitusajan mukaan, paikallisen keskipäivän ja keskipäivän välillä. Se laskee tapahtumia tunnissa tallennettujen apnea- ja hypopnea-jaksojen päättymisten ja niiden keston perusteella. Vuototilastot perustuvat saatavilla olevien yhden minuutin otosten 95. prosenttilukuun. Paine, vuoto ja hengitystapahtumat näkyvät, kun tietoja on saatavilla. AirMini-laitteelle ei ole reaaliaikaisia istuntoilmoituksia.

<a name="experimental-usage-log"></a>

### Tuo käyttöloki

Kokeellinen. Valitse AirMinin palautteesta tallennettu tekstitiedosto. Tarkista päivämäärät ja tunnit ennen tallennusta. Aiemmin tallennetut AirMini-päivät ohitetaan. Tiedosto voi sisältää sarjanumeroita. Se luetaan paikallisesti. Enintään 30 päivää. Toimintoa on testattu vain keinotekoisilla tiedoilla.

`2026-12-12 Usage: 6h 15m`

<a name="multiple-machines"></a>

## Useita laitteita

<img src="Images/machines.png" width="384" alt="Näytä yöt -kohdassa on valittuna &quot;Kaikki laitteet&quot;, jolloin näytetään sekä kotikäyttöön että matkakäyttöön tarkoitetut laitteet.">

1. [Lisää tai tuo](#getting-data-in) Lisää ensin päälaite, ja sen jälkeen matkalaite. Tuontitarkistuksessa, jos ehdotettu vastaavuus on todellisuudessa eri laite, käytä **Tallenna eri laitteella**. Napauta **Tallenna yöt**.
2. **Asetukset → Laitteet** Valitse jokainen laite ja napsauta **Mukauta**. Kokeile "Koti"-asetusta, jossa on talon kuva, ja "Matka"-asetusta, jossa on lentokoneen kuva. Valitse jokaiselle väri. Kuva ja väri pysyvät valittuina tällä laitteella.
3. Valitse kohdasta **Näytä yöt laitteesta** vaihtoehto **Kaikki laitteet**, jotta voit tarkastella molempia tietoja yhdessä. Valitse yksittäinen laite nähdäksesi sen alkuperäiset mittaustiedot. Sama valinta on saatavilla myös kohdista "Yö" ja "Historia".

Uudet tuodut tiedot säilyttävät olemassa olevan historiallisen tiedon. Vanhemmat, yksittäiset raporttitiedostot luetaan sovelluksen käynnistyksen yhteydessä. AirSense -laitteiden paritus-ID:t säilytetään paikallisesti. Raportit, joissa on eri aikavyöhykkeet, pidetään erillään, jotta matkustaminen ei muuta tallennettua päivämäärää.

Kaikki laitteet näyttävät yhden rivin per raportointipäivä. Toisiinsa osittain päällekkäiset, mutta täydelliset hoitojaksot lasketaan yhteen, ja AHI-arvo painotetaan minuuteilla, kun molemmat lähteet tarjoavat sen. Pisteytyksiä ja vuotoprosentteja ei voida rekonstruoida, jos hoito on jaettu kahdelle vuorokaudelle. Jos hoitojaksot menevät päällekkäin tai ajoitus on tuntematon, näytetään pidempi raportti ja se on merkitty. Jos AirSense-hoitojakso ylittää keskipäivän, vastaava myAir-yhteenveto voi toistaa minuutteja, jotka on siirretty edelliselle vuorokaudelle. Kaikki laitteet laskevat nämä minuutit vain kerran, kun Bluetooth-aikajana vahvistaa jaon ja alkuperäiset päivittäiset kokonaismäärät ovat samat. Valitse yksittäinen laite tarkastettavaksi, joko alkuperäinen. Kokonaisvuoto ja vuoto ovat erillisiä trendejä, eikä niitä koskaan lasketa yhteen.

AirSense-laitteen historiatiedot voidaan yhdistää uudelleen pariliitoksen muutoksen tai varmuuskopion palautuksen jälkeen. Tämä edellyttää vähintään kahdella eri päivämäärällä olevien identtisten, aikaleimattujen lukemien löytymistä, saman laitetypen ja aikavyöhykkeen sekä ristiriidattomien lukemien olemassaoloa. Erilliset päivämäärät ja tallennetut kaaviot säilyvät. Olemassa olevat kaksoiskappaleet tarkistetaan latauksen yhteydessä käyttäen nykyistä pariliitosta. Epäselvät tiedot ja uudet tuodut tiedot, jotka on tallennettu erillisiksi laitteiksi, pysyvät erillisinä.

[Kaikki oppaat](README.md)

---

<p align="center">
  <a href="../../../Guides/Machines.md">English</a>&nbsp; <a href="../../bg/Guides/Machines.md">Български</a>&nbsp; <a href="../../de/Guides/Machines.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Machines.md">Español</a>&nbsp; <a href="../../fr/Guides/Machines.md">Français</a>&nbsp; <a href="../../it/Guides/Machines.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Machines.md">日本語</a><br>
  <a href="../../ko/Guides/Machines.md">한국어</a>&nbsp; <a href="../../pt/Guides/Machines.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Machines.md">Русский</a>&nbsp; <strong>Suomi</strong>&nbsp; <a href="../../uk/Guides/Machines.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Machines.md">简体中文</a>
</p>
