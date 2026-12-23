# Laitteet ja asetukset

[Kaikki oppaat](README.md) · [Lähiympäristö synkronointi](#sync-iphone--ipad) · [iPhone Duo](#iphone-duo) · [Apple Watch ja widgetit](#apple-watch-widgets-and-shortcuts) · [Ulkoasu](#appearance) · [Kielet](#languages)

<a name="sync-iphone--ipad"></a>

## Synkronoi iPhone & iPad

<img src="Images/sync.png" width="384" alt="Sekä iPhone- että iPad-laitteessasi, ota käyttöön &quot;Synkronoi lähellä olevat raportit&quot; -asetus.">

1. Käytä samaa Apple-tiliä molemmissa laitteissa. Ota iCloudissa käyttöön "Salasanat ja avaimet" -toiminto ja varmista, että Wi-Fi on päällä.
2. iPhonessa, avaa **Asetukset → Synkronoi iPhone & iPad** ja kytke **Synkronoi lähellä olevat raportit** päälle. Salli paikallisen verkon käyttö.
3. Avaa OpenSnooze iPad-laitteella ja valitse **Synkronoi iPhone & iPad** tervetuloiskuscreeniltä tai asetuksista. Ota sama kytkin käyttöön. Pidä molemmat sovellukset auki ja lähelläsi, kunnes molemmissa näkyy **yhdistetty**. Ensimmäinen paritus voi kestää muutaman minuutin.
4. Ensimmäisen onnistuneen synkronoinnin jälkeen voit ottaa **Kokeile taustalla** -toiminnon käyttöön molemmissa laitteissa. Pidä Wi-Fi, Bluetooth ja taustasovellusten päivitys päällä. OpenSnooze voi yrittää synkronoida tietoja, vaikka käytät muita sovelluksia, vaikka sovelluksen lukitus olisi päällä. Oletusarvoisesti laitteiden on myös oltava lukitsemattomia.
5. Avaaksesi OpenSnooze-sovelluksen iPadilla ja pitääksesi iPhonen lukittuna, aktivoi **Synkronoi, vaikka tämä iPhone on lukittu** puhelimessa. Tämä on valinnainen ja erillinen asetus jokaisessa laitteessa. Käynnistyksen jälkeen avaa kyseinen laite kerran ennen kuin yrität taustasynkronointia.
6. Pikaista päivitystä varten, avaa molemmat sovellukset lähellä toisiaan. **Synkronoi nyt** käynnistää etsinnän uudelleen. Jos yhteys ei muodostu, tarkista "Paikallinen verkko" -oikeus ja yritä käyttää samaa Wi-Fi-verkkoa molemmissa laitteissa. Jokainen laite toimii edelleen offline-tilassa.

Molemmat sovellukset näyttävät hetkellisesti pyörivän Bluetooth-tunnisteen, kun taustasynkronointi on käytössä. Toinen laite voi tunnistaa sen suodatetun haun avulla. Bluetooth ei koskaan välitä raportteja. Jokainen laite myös pyytää lyhyen yhteyden [Taustatoiminnon päivitysmahdollisuudet](https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app) ja voi joko lopettaa käynnissä olevan siirron tai yrittää sen jälkeen, kun tiedot on tallennettu paikallisesti. iOS hallitsee laitteiden löytämistä ja aikataulutusta. Kun molemmat sovellukset ovat taustalla, niiden toiminnan aikavälien on oltava päällekkäin, jotta synkronointi ei viivästy. Jos sovellus suljetaan pakotetusti, avaa se uudelleen. **Viimeinen synkronointi** tallentaa viimeisimmän onnistuneen siirron tällä laitteella.

Vain iPhone luo satunnaisen paritusavaimen. [iCloud Keychain](https://developer.apple.com/documentation/security/ksecattrsynchronizable) jakaa tämän avaimen laitteiden välillä. OpenSnooze ei tallenna raportteja iCloudiin, mikä on yhdenmukaisuutta [Sovelluksen arviointiohje 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/#health-and-health-research):n kanssa. Paritus on valinnainen jokaisessa laitteessa. Sen poistaminen katkaisee paikallisen yhteyden ja jättää jaetun avainketjun tiedon paikalleen. Jos paritusavain muuttuu, synkronointi keskeytyy, kunnes vahvistat Apple-tilin, sammutat ja uudelleen käynnistät kytkimen.

Lukittu synkronointi säilyttää laitteelle luodun kopion paritusavaimesta, joka on käytettävissä ensimmäisen avauksen jälkeen. Se tarkistaa tämän avaimen verrattuna alkuperäiseen paritukseen tällä asennuksella. Kun sovellus on avattu, OpenSnooze tarkistaa aina iCloud Keychain -kohteen. Jos sovellus havaitsee muutetun tai puuttuvan avaimen, se poistaa lukitun synkronoinnin käytöstä. Lukitun synkronoinnin, taustasynkronoinnin tai lähellä olevien laitteiden synkronoinnin poistaminen poistaa paikallisen kopion ja palauttaa normaalit tietosuojatoiminnot.

Laitteet löytävät toisensa Bonjour-protokollan avulla ja siirtävät tallennettuja laitteen historia-tietoja suoraan TLS-yhteyden kautta, jossa molemmat osapuolet ovat todennetyt. Tämä sisältää laitteen nimet, yötiedot, tallennetut tapahtumat, mittaustulokset, kaaviot, laitteistotiedot ja saavutukset. Esimerkit, Bluetooth-tunnistetiedot, Apple Health -tiedot, laitteen asetukset, hälytyssäännöt ja älykotiyhteydet pysyvät paikallisesti. Voit jättää AirSense-laitteen yhdistettynä iPhoneesi. Kopioitu yö ei voi toistaa älykotirutiinia tai istuntohälytystä.

OpenSnooze vertailee viikoittaisia kokonaisuuksia, tarkistaa jokaisen muutoksen sisältävän kokonaisuuden ja tallentaa yhdistetyn tietokirjaston atomisesti. Muutokset tiedonsiirron aikana käynnistävät yrityksen uudelleen viimeisimmästä paikallisesta kopiosta. Valmiit yöseurannat ovat etusijalla alustaviin lukemiin verrattuna. Epäselvät laitteet pidetään erillään. Tarkistetut kokonaisuudet voidaan käyttää uudelleen yhteyden katkeamisten aikana, kun sovellukset ovat aktiivisia, jopa 32 MB:n muistimäärällä. Tiedonsiirto tukee enintään 256 MB:n määrää koodattua yödataa per tietokirjasto ja 128 MB:n määrää per viikoittainen kokonaisuus. Suuremmat historiat voidaan siirtää erikseen käyttämällä raportteja ja tiedostoja.

Laitteen poistaminen jättää toisen laitteen kopion koskemattomaksi ja estää poistetun historian synkronoitumisen takaisin, kunhan tämä kirjasto on olemassa. Viimeisimmän raportin tyhjentäminen kytkee lähellä olevan synkronoinnin pois päältä ja tyhjentää poissulkuluettelon. Synkronoinnin uudelleen käynnistäminen voi palauttaa tietoja toisesta laitteesta.

## iPhone Duo

iOS-versioissa 27.1 ja uudemmissa "Tervetuloa", "Yö", "Historia" ja kalenteri käyttävät SwiftUI:n raportoimia taitos- ja kameratoimintoja. Avaa puhelin, jotta kaksi sivua näkyy. Pystysuora taitos asettaa sivut vierekkäin, kun taas vaakasuora taitos pinoaa ne päällekkäin. Jokainen sivu vierittää itsenäisesti. Etusivulla näytettävä sisältö on samaa ja noudattaa yhtä lukujärjestystä.

Kosketa signaalia tai aikajanaa nähdäksesi lukemat valitulla hetkellä. Vertailu jättää aukkoja sinne, missä kanavalla ei ole lähellä olevia mittauspisteitä. Napauta "Tyhjennä" palataksesi yhteenvetoon. Valikossa "Historia" voit valita palkin nähdäksesi esikatselun yöstä ja avataksesi täydellisen raportin. Aikaraja, valittu yö ja valittu signaali pysyvät muuttumattomina sivun asettelun muuttuessa.

<a name="apple-watch-widgets-and-shortcuts"></a>

## Apple Watch, widgetit ja pikakomennot

**Asetukset → Yleiskatsaus. → Widget-galleria** Esikatselee kaikki kahdeksan widgetiä käyttäen tallennettuja tuloksiasi. Valitse vaalea tai tumma taustakuva sekä aloitusnäytön tai lukitusnäytön koko. Galleriaan siirtyminen ei muuta jakamista.

**Asetukset → Yleiskatsaus.** Jokaiselle seuraavista toiminnoista on erilliset käyttöoikeudet.

- **Apple Watch** käyttää WatchConnectivityä lähettääkseen valitun näkymän uusimmat 14 päivän tiedot paritetulle Apple Watch -kellollesi. Tarkastele yöllisiä yksityiskohtia ja seitsemän päivän keskiarvoa avaamatta erillistä CPAP-yhteyttä. Kun poistat jakamisen käytöstä, tarkista odottava poistoilmoitus, kunnes Apple Watch vahvistaa poiston. Voit myös käyttää **Puhdista tämä kello → Puhdasta ja pysähtyä**-sovellusta suoraan Apple Watch -kellossa. Se pysyy keskeytettynä, kunnes jatkat sen käyttöä.
- **Yön pisteet** Säilyttää nykyiset kolme kenttää. **Yksityiskohtaiset widgetit** Mahdollistaa terapian keston, AHI-arvon, vuodon, maskin päälle/pois -tilan, "Viikkoni", "Kaksi viikkoa" ja "Yksi yö yhdellä silmäyksellä" -näkymät. Yksityiskohtaisissa widgeteissä ja kellossa näkyy päivämäärä, kesto, tulos, AHI-arvo, vuodon tyyppi ja arvo, osittainen tila sekä maskien määrä. Laiteiden nimet, tunnistetiedot, tapahtumalinjastot ja HealthKit-tiedot eivät ole käytettävissä. Lukitusnäytön tuki riippuu widgetin koosta.
- **Pikakomennot** Mahdollistaa autentikoidun yhteenvedon tai yhden mittaustuloksen edelliseltä yöltä. Yhteyspikanäppäin avaa tilanäytön. Puuttuvat arvot eivät koskaan ole nollia.
- **Reaaliaikainen toiminta** näyttää kuluneen ajan siitä, kun AirSense-istunto on havaittu. Sovelluksen on oltava aktiivinen, jotta istunto voidaan aloittaa. Istunnon päättyminen ja yhteyden katkeaminen lopettavat istunnon. Järjestelmä voi lopettaa istunnon aiemmin.

<a name="appearance"></a>

## Ulkoasu

Avaa **Asetukset → Ulkoasu ja lukitus** vaihtaa järjestelmän, valon ja tumman tilan välillä. OpenSnooze seuraa oletusarvoisesti laitteesi asetuksia.

**Asetukset → Ulkoasu ja lukitus → Mukava mittaustulos** Lisää vähimmäistekstin kokoa, antaa ohjaimille enemmän tilaa ja yksinkertaistaa kaavioiden otsikoita. Suuremmat järjestelmän tekstikoot ovat edelleen voimassa. Samalla sivulla on erilliset kytkimet kohdille **Korkea kontrasti**, **Aamutervehdys**, **Virstanpylväs animaatiot** ja **Virstanpylväs haptiikka**.

<a name="languages"></a>

## Kielet

OpenSnooze -sovellus käyttää laitteesi kieltä. Jos haluat käyttää eri kieltä iPhone- tai iPad-laitteellasi, avaa **Asetukset → Ulkoasu ja lukitus → Kieli** OpenSnooze-sovelluksessa. Valitse haluamasi kieli avautuvalla iOS-asetussivulla. Jos vaihtoehto puuttuu, lisää ensin toinen kieli kohdasta **Asetukset → Yleistä → Kieli ja alue**.

Käyttöliittymä tukee seuraavia kieliä: englanti, bulgaria, suomi, ranska, saksa, italia, japani, korea, portugali (Brasilia), venäjä, yksinkertaistettu kiina, espanja ja ukraina. Englanti on oletuskieli. Kielen vaihtaminen ei poista muistiinpanojasi, mukautettuja ilmoituksiasi tai tallennettuja mittaustuloksiasi. Tuontiformaatit ja älykotitapahtumien nimet säilyvät ennallaan.

[Kaikki oppaat](README.md)

---

<p align="center">
  <a href="../../../Guides/Devices.md">English</a>&nbsp; <a href="../../bg/Guides/Devices.md">Български</a>&nbsp; <a href="../../de/Guides/Devices.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Devices.md">Español</a>&nbsp; <a href="../../fr/Guides/Devices.md">Français</a>&nbsp; <a href="../../it/Guides/Devices.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Devices.md">日本語</a><br>
  <a href="../../ko/Guides/Devices.md">한국어</a>&nbsp; <a href="../../pt/Guides/Devices.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Devices.md">Русский</a>&nbsp; <strong>Suomi</strong>&nbsp; <a href="../../uk/Guides/Devices.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Devices.md">简体中文</a>
</p>
