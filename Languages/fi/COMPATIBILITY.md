# OpenSnoozen yhteensopivuus

<p align="center">
  <a href="../../COMPATIBILITY.md">English</a>&nbsp; <a href="../bg/COMPATIBILITY.md">Български</a>&nbsp; <a href="../de/COMPATIBILITY.md">Deutsch</a>&nbsp; <a href="../es/COMPATIBILITY.md">Español</a>&nbsp; <a href="../fr/COMPATIBILITY.md">Français</a>&nbsp; <a href="../it/COMPATIBILITY.md">Italiano</a>&nbsp; <a href="../ja/COMPATIBILITY.md">日本語</a><br>
  <a href="../ko/COMPATIBILITY.md">한국어</a>&nbsp; <a href="../pt/COMPATIBILITY.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/COMPATIBILITY.md">Русский</a>&nbsp; <strong>Suomi</strong>&nbsp; <a href="../uk/COMPATIBILITY.md">Українська</a>&nbsp; <a href="../zh-Hans/COMPATIBILITY.md">简体中文</a>
</p>

[OpenSnooze](../README.fi.md) · [Oppaat](Guides/README.md) · [Tuki](SUPPORT.md) · [Tietosuoja](PRIVACY.md)

Tarvitset iPhone- tai iPad-laitteen, jossa on iOS- tai iPadOS-käyttöjärjestelmä, versio 18 tai uudempi. Valinnainen Apple Watch -sovellus vaatii paritetun iPhonen ja watchOS-käyttöjärjestelmän, versio 11 tai uudempi. Jos haluat kokeilla sovellusta ilman laitetta, valitse **Tutustu esimerkkiöihin** tervetuloisruudulta.

## Mitä laitteita voin käyttää?

### ResMed AirSense 11

[Yhdistä Bluetoothin kautta](Guides/Machines.md#airsense-11-pairing) Mahdollistaa tiedon tallentamisen jopa 14 päivän ajalta tai uusien yöjen tallennuksen automaattisesti. Reaaliaikaiset päivitykset ovat saatavilla, kun laite on yhdistetty.

**Käytätkö jo myAir- tai Home Assistant -sovellusta Bluetoothin kautta?** Kun yhdistät AirSense 11 -laitteesi OpenSnooze-sovellukseen, tämä saattaa korvata olemassa olevan yhteyden. Pelkkä laitteen skannaus ei muuta tätä. Säilyttääksesi olemassa olevan yhteyden, tuo tiedosto tai käytä nykyistä HMS-CPAP-palvelintasi.

AirSense 11 -laitteen yhteenveto sisältää tietoja käytöstä, maskin käyttöajoista, paineesta, vuodoista sekä tapahtumista tunnissa, kun nämä tiedot ovat saatavilla. OpenSnooze -sovellus voi [arvioi pistemäärä](Guides/Nights.md#opensnooze-estimate) hyödyntää näitä tietoja. Jotta voit kerätä graafeja tulevista käyttösessioista, ota käyttöön **Reaaliaikaiset arvot** ja **Tallenna yön mittaustiedot**.

### Philips DreamStation 2

[Kokeilu: Bluetooth-yhteys](Guides/Machines.md#dreamstation-2) · Voit lukea päättyneet hoitojaksot iPhonella, iPadilla tai Macilla. Kokeellinen toiminto ei näytä reaaliaikaisia tietoja. Yhdistäminen saattaa korvata yhteyden DreamMapperiin tai toiseen laitteeseen. Voit etsiä ilman yhdistämistä.

Hoitojaksojen yhteenvedot ovat pakollisia. Lisätiedot ovat valinnaisia. Lukeminen keskeytyy, jos käyttötietuetta ei tueta.

### Transcend Micro

[Lue valmiit hoitojaksojen tiedot Bluetoothin kautta](Guides/Machines.md#getting-data-in) hoidon jälkeen. Laitteesi ohjelmisto (firmware) määrittää, mitkä tiedot ovat käytettävissä. Reaaliaikaisia päivityksiä istuntojen aikana ei ole saatavilla.

### ResMed AirMini

Bluetoothin kautta saadut minuutin välein mitatut vuotoarvot muunnetaan yksiköstä L/s yksikköön L/min. Vertaa saman yön tietoja alkuperäiseen raporttiin. JSON-tiedostoille ilman yksikköä oletetaan edelleen L/min.

[Tuo käyttöloki](Guides/Machines.md#experimental-usage-log) Tiedosto voi sisältää sarjanumeroita. Se luetaan paikallisesti. Enintään 30 päivää. Toimintoa on testattu vain keinotekoisilla tiedoilla.

[Tuo englanninkielisen kojelaudan kuvakaappaus](Guides/Machines.md#airmini), syötä arvot itse tai käytä airmini-sync JSON -tiedostoa. iPhonella ja iPadilla voit kokeilla AirMinin tietojen lukua Bluetoothin kautta hoidon jälkeen, jos iOS sallii sen. Reaaliaikaisia tietoja ei ole saatavilla.

### HMS-CPAP ja CpapDash

[Yhdistä palvelimeesi HTTPS-protokollan kautta](Guides/Machines.md#getting-data-in) Sovellus tallentaa jopa 365 päivittäistä yhteenvetoa ja 90 yksityiskohtaista yöraporttia. Reaaliaikaiset päivitykset toimivat vain, kun **Seuraa tätä istuntoa** on auki ja näyttö on aktiivinen.

<a name="which-files-can-i-open"></a>

## Mitä tiedostotyyppejä voin avata?

Valitse **Tuo Tiedostoista** aloitusnäytöltä tai kohdasta **Asetukset → Raportit ja tiedostot**. Tarkista päivämäärät ja kohdekone ennen tallentamista.

- **[myAir-tilin ZIP-tiedosto](SUPPORT.md#myair-account-zip)** sisältää päivittäisiä yhteenvetoja, pistemääriä, maskin käyttömäärän, saavutuksia sekä tietoa mahdollisista vuodoista ja hengitystapahtumista. Se ei sisällä yksittäisten tapahtumien tarkkoja aikoja.
- **[myAir-hoitoraportti PDF-muodossa](SUPPORT.md#myair-sleep-therapy-pdf)** Sisältää painetut yhteenvetotulosteet. OpenSnooze -sovellus arvioi jopa 365 päivän käyttöajan ja 30 päivän tapahtumamäärän tunnissa kaavioiden perusteella. Käytä alkuperäistä, yhden sivun mittaista englanninkielistä PDF-tiedostoa.
- **[myAir JSON](Guides/Machines.md#getting-data-in)** Tuo yölliset tiedot yhteensopivissa versio 1 -raporteissa.
- **[AirMini JSON](Guides/Machines.md#airmini)** airmini-sync `sleep_data.json` -tiedostoon voidaan tallentaa muun muassa tiedot hoitojaksoista, hengitystapahtumista, paineesta ja vuodoista.
- **[OpenSnoozen JSON- tai CSV-tiedosto](Guides/Daily.md#backup-and-restore)** Palauttaa tallennetun raportin, sisältäen saatavilla olevat tiedot JSON-tiedostosta tai päivittäiset yhteenvetotiedot CSV-tiedostosta. PDF-muotoinen raportti on tarkoitettu jaettavaksi.

## Mitä muuta voin yhdistää?

- [Apple Health](Guides/Daily.md#sleep-stages) Lisää unen vaiheita tallennettuun yöhön, kun ajankohdat menevät päällekkäin. Sovellus ei itsessään pysty tuottamaan CPAP-raporttia.
- [Lähiympäristö synkronointi](Guides/Devices.md#sync-iphone--ipad) Mahdollistaa iPhone- ja iPad-laitteiden välisen tiedonjaon tallennetuista raporteista ilman, että molemmat laitteet olisi yhdistetty samaan laitteeseen.
- [Home Assistant](Guides/HomeAssistant.md) ja [MQTT, Node-RED ja n8n](Guides/Workflows.md) voivat vastaanottaa valittuja mittaustuloksia tai tapahtumia. Reaaliaikaiset tapahtumat vaativat reaaliaikaisen tiedonlähteen. Tiedonsiirrossa voi esiintyä viiveitä tai se voi katkea.

Muiden mallien tai tiedostotyyppien kohdalla, napauta kohtaa **Ehdota** kohdassa **Tuetut laitteet** tai **Tuetut sovellukset ja tiedostot** aloitusnäytöllä. Jos tarvitset laitekohtaista ohjeistusta, katso [valmistajan käyttöohjeet](Guides/Hardware.md).
