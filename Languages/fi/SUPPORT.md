# OpenSnoozen tuki

<p align="center">
  <a href="../../SUPPORT.md">English</a>&nbsp; <a href="../bg/SUPPORT.md">Български</a>&nbsp; <a href="../de/SUPPORT.md">Deutsch</a>&nbsp; <a href="../es/SUPPORT.md">Español</a>&nbsp; <a href="../fr/SUPPORT.md">Français</a>&nbsp; <a href="../it/SUPPORT.md">Italiano</a>&nbsp; <a href="../ja/SUPPORT.md">日本語</a><br>
  <a href="../ko/SUPPORT.md">한국어</a>&nbsp; <a href="../pt/SUPPORT.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/SUPPORT.md">Русский</a>&nbsp; <strong>Suomi</strong>&nbsp; <a href="../uk/SUPPORT.md">Українська</a>&nbsp; <a href="../zh-Hans/SUPPORT.md">简体中文</a>
</p>

[OpenSnooze](../README.fi.md) · [Yhteensopivuus](COMPATIBILITY.md) · [Oppaat](Guides/README.md) · [Tietosuoja](PRIVACY.md)

Sovelluksessa on vaiheittaisia ohjeita, jotka löydät kohdasta **Asetukset → Oppaat**. Jos olet vielä tervetuloisruudulla, napauta **Ohje ja palaute**.

## Etsi puuttuva yö

1. Avaa **Asetukset → Laitteet → Näytä yöt laitteesta** ja valitse **Kaikki laitteet**.
2. Tarkista sekä nukkumaanmenoajankohta että heräämisaika. Istunto, joka jatkuu keskipäivän jälkeen, saattaa näkyä yhtenä yönä aikaisemman päivämäärän alla.
3. AirSense 11 -laitteessa odota, kunnes hoito on päättynyt. Avaa **Asetukset → Laitteet → AirSense 11**, napauta **Lue viimeiset 14 päivää** ja tarkista päivämäärät. Napauta sitten **Tallenna yöt**.

[Tarkista viimeisin onnistunut tallennus](Guides/Daily.md#missing-night) · [Määritä automaattiset tallennukset](Guides/Machines.md#airsense-11-pairing) · [Synkronoi iPhone ja iPad](Guides/Devices.md#sync-iphone--ipad)

## Yhdistä laite

- **AirSense 11.** Napauta **Etsi AirSense** ja valitse laitteesi. Yhdistäminen voi korvata olemassa olevan Bluetooth-yhteyden. Jos päätät vaihtaa, syötä kaikki neljä numeroa laitteesta, mukaan lukien mahdolliset alkunollat. [Yhdistämisohje](Guides/Machines.md#airsense-11-pairing)
- **Transcend Micro.** Hoidon jälkeen sulje MySleepDash-sovellus ja jätä laite kytkettynä. Vihreä valo tarkoittaa, että toinen laite on yhdistetty. Jos valo on valkoinen, paina lyhyesti Bluetooth-painiketta. Kun valo muuttuu siniseksi, napauta **Etsi Micro**. [Tarkista liitäntävaihtoehdot](COMPATIBILITY.md#transcend-micro)
- **AirMini.** Synkronoi ensin AirMini-sovelluksen kanssa. Valitse päivämäärä sen päävalikosta, ota näyttökuva, joka näyttää tuloksen ja kaikki neljä riviä, ja valitse sitten **AirMini** OpenSnooze-sovelluksessa. [Tarkastele ja tallenna yön tiedot](Guides/Machines.md#airmini)
- **HMS-CPAP tai CpapDash.** Käytä suoraa HTTPS-palvelimen osoitetta, jossa on sertifikaatti, johon laitteesi luottaa. Uudelleenohjaukset ja Home Assistantin sisääntuloyhteydet eivät toimi. [Tuontiohjeet](Guides/Machines.md#getting-data-in)

## Tuo myAir-raportti

<a name="myair-account-zip"></a>

### myAir-tilin ZIP-tiedosto

Pyydä kopio tilisi tiedoista myAir-sovelluksesta. Tallenna alkuperäinen ZIP-tiedosto Kansioihin-kansioon ja pidä se pakattuna. Avaa OpenSnooze-ohjelma, valitse **Asetukset → Raportit ja tiedostot → Tuo Tiedostoista**, valitse ZIP-tiedosto ja tarkista päivämäärät. Jos arkisto on vioittunut tai suojattu salasanalla, pyydä uusi vienti.

<a name="myair-sleep-therapy-pdf"></a>

### myAir-hoitoraportti PDF-muodossa

Selainohjelmassa, kirjaudu sisään myAir-palveluun ja avaa **Kirjasto → Uniterapiaan liittyvä raportti**. Tallenna alkuperäinen, yhden sivun englanninkielinen PDF-tiedosto Tiedostot-kansioon. Valitse **Tuo Tiedostoista** OpenSnooze-ohjelmassa. Skannatut kuvat, kuvakaappaukset, uudelleenpainetut kopiot ja suojatut PDF-tiedostot eivät toimi.

**Oletko valinnut väärän tiedoston?** Käytä **Asetukset → Raportit ja tiedostot → Peruuta viimeisin tuonti**-toimintoa ennen sovelluksen sulkemista tai tallennettujen laitteen tietojen muuttamista. [Katso, mitä kukin formaatti sisältää](COMPATIBILITY.md#which-files-can-i-open)

## Hanki apua tietyn toiminnon käyttöön

- [Ymmärrä yölliset tulokset ja kaaviot](Guides/Nights.md)
- [Valitse aamuilmoituksen tiedot](Guides/Daily.md#morning-notification)
- [Yhdistä Home Assistant -palveluun](Guides/HomeAssistant.md#connect-once) tai [ratkaise ongelmia, jos rutiini ei toiminut odotetulla tavalla](Guides/HomeAssistant.md#trace-a-missed-routine)
- [Tarkista Tailscale-asetus, kun Home Assistant avautuu, mutta päivityksiä ei ole saatavilla](Guides/HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)
- [Vaihda sovelluksen kieli tai tee tekstistä helpommin luettavaa](Guides/Devices.md#appearance)
- [Varmuuskopioi tai palauta raporttini](Guides/Daily.md#backup-and-restore)
- [Jaa ohjaus ja poista tallennetut tiedot](PRIVACY.md#your-reports-and-devices)

## Ota yhteyttä kehittäjään

Valitse **Ohje ja palaute → Lähetä palautetta** tai napauta **Ilmoita tästä ongelmasta** virheen jälkeen. Lisää sovelluksen versio, mitä yritit tehdä ja mitä tapahtui. Voit myös käyttää [palaute-lomake](https://opensnooze.app/feedback)-painiketta tai lähettää sähköpostia osoitteeseen [swiftyspiffy@gmail.com](mailto:swiftyspiffy@gmail.com).

**Pidä henkilökohtaiset tietosi yksityisinä.** Jätä pois henkilökohtaiset terveystiedot, raportit, sarjanumerot, salasanat, parituskoodit ja webhook-osoitteet. Vältä lokitiedostojen tai kuvakaappausten julkaisemista julkisissa GitHub-ongelmissa.

Voit liittää teknisiä tietoja, lokeja, näyttökuvia ja videoita riippumatta siitä, pyydätkö vastausta. Jos pyydät vastausta, sähköpostiosoitteesi tallennetaan kaikkien valitsemiesi tietojen kanssa. Enintään 10 liitettä, joista enintään 2 voi olla korkeintaan 15 sekunnin videoita. Tarkista, ettei kuvassa tai äänessä ole yksityisiä tietoja. [valinnaiset lokitiedot](Guides/Privacy.md#help-and-feedback) [Miten palautteeseen vastataan](PRIVACY.md#diagnostics-and-feedback)
