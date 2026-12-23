# Älykotiyhteydet

[Kaikki oppaat](README.md) · [Home Assistant](#local-home-assistant-integration) · [MQTT](#mqtt-and-home-assistant-discovery) · [Webhooks](#other-webhooks) · [Testitapahtumat](#test-events) · [Viestin muoto](#message-format)

<a name="set-up-a-destination"></a>

## Aseta kohde

> [!IMPORTANT]
> **Käytätkö Tailscalea Home Assistantin kanssa?** Home Assistant -sovellus voi toimia myös silloin, kun OpenSnooze -päivitykset on estetty. Avaa **Asetukset → Laitteet ja palvelut → OpenSnooze → laitteesi vieressä oleva hammasratas → Salli Tailscale-laitteiden käyttö**. Valitse **Yhdistä laite ja tarkista yhteys** hyväksyäksesi iPhone- tai iPad-laitteesi ilman, että sinun tarvitsee etsiä sen IP-osoitetta. [Noudata ohjeita](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing).

**Asennetaanko sovellus uudelleen?** Uusi asennus keskeyttää automaattisen tiedonsiirron ja AirSense-valvonnan, vaikka pariliitos ja kohteet säilyisivätkin Keychain-sovelluksessa. Tarkista jokainen kohde ja ota käyttöön haluamasi asetukset. Tavallinen päivitys säilyttää valitsemasi asetukset.

**Siirrytäänkö paikallisesta HTTP-yhteydestä?** [Päivitä kohde](HomeAssistant.md#secure-address) Ennen kuin luotat aamurutiineihisi tai nukkumaanmenorutiineihisi. Jokainen webhook-yhteys vaatii nyt HTTPS-protokollaa, ja välityspalvelimet (brokerit) vaativat MQTTS-protokollaa.

Valitse **Asetukset → Älykoti** tai **Ohje ja palaute → Älykoti** aloitusnäytöltä. Lisää niin monta kohdetta kuin tarvitset. Valitse jokainen kohde erikseen, jotta voit valita sille omat tapahtumat ja mittausarvot. Käytä **Muokkaa nimeä tai osoitetta** nimen muuttamiseen tai vastaanottimen vaihtamiseen. Nimen muuttaminen säilyttää odottavat päivitykset. Osoitteen tai tunnistetietojen muuttaminen tyhjentää odottavat päivitykset ja säilyttää jakamisasetuksesi. MQTT-välittäjän muuttaminen edellyttää tunnistetietojen syöttämistä uudelleen. Aloita **Home Assistant** -valinnalla rutiinin käynnistämiseksi, **MQTT** -valinnalla kojelautasensoreiden tarkasteluun tai **Muut verkkosähkö** -valinnalla JSON-vastaanottimen määrittämiseen. Uutta Bluetooth-pariliitosta tai mukautettua integraatiota ei tarvita.

1. Tallenna kohde. Kaikki automaattiset lähetykset ovat oletuksena poissa käytöstä. **Testitapahtumat → Yhteystesti** lähettää yksinkertaisen testin ilman mittaustietoja. Tarkista ensin vastaanottotoiminnot.
2. Valitse käytettävät tiedot, kuten AHI-arvo, vuoto, pistemäärä tai maskin käyttömäärä. **Tarkista ja lähetä viimeisin yö** -kohdassa näkyy kohde ja luettavat tiedot ennen lähettämistä. Näytemateriaali säilyy laitteessa.
3. Valinnaisesti voit ottaa **Lähetä jokaisen tallennuksen jälkeen** käyttöön. Tuontitarkastuksessa voit ohittaa yksittäiset manuaaliset lähetykset. AirSense tallentaa lähetykset automaattisesti ilman erillistä vahvistusta. Tämä julkaisee viimeisimmän raportointipäivämäärän ja siihen liittyvät tiedot tallennetussa raportissa, myös kun tallennetaan manuaalinen tuonti vanhemmasta historiasta. Tyhjä väliaikainen päivä ohitetaan, eikä mitään lähetetä, jos kaikki valitut mittaustiedot puuttuvat. Viimeisin identtinen automaattinen tulos jätetään huomiotta. Muuttunut tulos voidaan lähettää uudelleen.
4. **Hoito alkoi** ja **Hoito päättyi** toimivat riippumatta ilmoitusasetuksista. Ne vaativat reaaliaikaista seurantaa AirSense 11:ssä tai HMS-CPAP:ssa. Ensimmäinen havainto, eli yhteyskatko ja uudelleen yhdistäminen, eivät laukaise tapahtumia. iPhone, joka on offline-tilassa tai keskeytetty, voi jättää muutoksen huomaamatta. Automaattiset uudelleenyritykset kestävät enintään 24 tuntia, istuntotapahtumat 90 sekuntia. Uudet istuntomuutokset korvaavat vanhat. Toiminta riippuu siitä, myöntääkö iOS suoritusaikaa. Käytä näitä tapahtumia vain mukavuustoimintoihin.

## Laitteet, herätyssuodattimet ja toimitushistoria

- [Valitse vain kotikäyttöön tarkoitettu laite](HomeAssistant.md#keep-home-routines-off-when-traveling) kohdassa **Älykoti → Kohta → Laitteet**. Voit määrittää käynnistyksen ja pysäytyksen erikseen. Ota kukin tapahtuma käyttöön kohdassa, ja valitse, mitkä laitteet voivat lähettää sen. Kun suodatus on käytössä, yhdistettyä näkymää ei voi lähettää manuaalisesti. Tallenna ensimmäinen raportti, jotta tuodut laitteet voidaan valita. HMS-live-istunnoilla on yksi erillinen lähde.
- Olemassa olevat kohteet eivät näytä laitteiden tunnisteita, ennen kuin valitset sen asetuksen. Valitut lähteet lähettävät satunnaisen, kohdekohtaisen tunnisteen `machine_id` ja tunnisteen `machine_type`. [Yhteensopivuus Home Assistant -järjestelmän kanssa](https://github.com/swiftyspiffy/hass-opensnooze) -toiminto voi luoda erillisiä laitteita todellisten tapahtumien perusteella. MQTT-aiheet eivät ole muuttuneet. Vastaanottimet voivat käyttää näitä kenttiä haarautumiseen. Osoitteen muokkaaminen vaihtaa tunnisteet. Jakamisasetusten muuttaminen tyhjentää odottavat toimitukset kyseiselle kohteelle.
- **Herätyssuodatin** Valinnaisesti rajoittaa **Hoito päättyi**:n paikalliseen aikavälille ja havaittuun sessiolenkkään. Käytä erillistä vastaanotinta aamurutiineihin, jos toinen vastaanotin tarvitsee jokaisen pysähdyksen. Pysähdyksen suodattaminen voi jättää paritetun käynnistys-/pysähdysanturin aktiiviseksi. Voit soveltaa samanlaista suodatusta itsenäisesti joko sessiolopetushälytykseen tai viivästettyyn yhteenvetoon.
- **Salli tauko** koskee kaikkia hälytyksiä ja kohteita. Ajoissa tapahtuva jatkaminen peruuttaa suunnitellun pysähdyksen. Vahvistettu pysähdys käyttää alkuperäistä pysähdyksen aikaa herätysajan määrittämiseen. Viive vaatii uuden lukeman ja voi jäädä huomaamatta laitteen ollessa keskeytettynä. Jätä asetus **Ei viivettä**:een välittömiä tapahtumia varten.
- **Älykoti → Automaatiosimulaattori** Esikatselee, mitä OpenSnooze lähettäisi yhden tallennetun yön ajalta käyttäen nykyisiä asetuksiasi. Yhtään tapahtumaa ei lähetetä. Se olettaa keskeytymätöntä seurantaa ja tallennuksen terapian jälkeen. Home Assistant ja muut vastaanottimet soveltavat omia sääntöjään erikseen.
- **Älykoti → Automaatiohistoria** -osiossa näkyvät viimeisimmät istuntoon liittyvät muutokset, ohitetut lähetykset, yritykset, uudelleenyritykset ja tulokset. Suodata kohde kohtaisesti vianmääritystä varten. Vastaanottokuitti vahvistaa toimituksen. Tarkista vastaanottajan loki nähdäksesi varsinaisen toimenpiteen.

<a name="test-events"></a>

## Testitapahtumat

Avaa tallennettu kohde, napauta **Testitapahtumat**, valitse esimerkki ja tarkista sen kohde sekä lukemat. Napauta **Lähetä testitapahtuma** lähettääksesi sen kerran. Voit suorittaa yhteyden tarkistuksen, muodostaa tai katkaista yhteyden, aloittaa tai lopettaa istunnon, lähettää reaaliaikaisen kuvan tai lähettää osan yöstä, koko yön tai yön, jossa on täydellinen vuoto. Yöesimerkeissä käytetään yleensä edellisen päivän päivämäärää. Esimerkeissä käytetään keksittyjä lukemia, vaikka jakaminen olisi pois päältä. Ne eivät koskaan lue raporttejasi, tallenna yötä, muuta asetuksiasi tai lisää tiedostoa offline-jonoon.

**Testit voivat käynnistää todellisia toimintoja ja korvata anturien lukemia.** Käytä erillistä testausympäristöä, jos haluat suojata olemassa olevan historian. Viesti käyttää normaalia tapahtuman nimeä ja MQTT-aihetta, sekä `simulated: true` ja uutta tapahtuma-tunnusta. Webhook-automaatiot voivat suodattaa tämän lipun perusteella. Nykyinen Home Assistant -integraatio käsittelee esimerkkejä todellisina tapahtumina. Kokeile ensin lyhyempää jaksoa ennen kokonaista jaksoa, koska Home Assistant ohittaa vanhemmat jaksot ja jättää huomiotta osittaiset päivitykset, jotka koskevat jo valmiiksi päättyneitä päiviä. Tarkista anturit tai vastaanottimen automaatioiden loki, jotta voit varmistaa, mikä toimi.

<a name="home-assistant-webhooks"></a>

## Home Assistant -verkkopalvelimen webhookit

Luo automaatio käyttäen [Webhook trigger](https://www.home-assistant.io/triggers/webhook/)-sovellusta, jätä POST-yhteydet ja paikallinen pääsy käytössä, ja liitä sen täydellinen HTTPS-osoite OpenSnoozeen. Jokainen webhook-tunnus kuuluu yhteen automaatioon. Käytä `trigger.json.event_type`-sovellusta toimintojen valintaan. Tarkista automaation loki testauksen jälkeen. Suorat automaatiot voivat palauttaa HTTP 200 -vastauksen myös silloin, kun ne ovat käynnissä, aivan kuten Home Assistant lähettää vastauksen estetylle tai tuntemattomalle webhookille. OpenSnooze näyttää **Toimitus ei vahvistettu** -ilmoituksen, eikä se yritä automaattisesti uudelleen lähettää kyseistä vastausta.

Valmiin vastaanottimen käyttämiseksi, käytä [HomeAssistant.yaml](../../../Examples/HomeAssistant.yaml) kohdassa **Muokkaa YAML-muodossa** uudessa automaatiossa. Korvaa paikkamerkki yksilöllisellä, satunnaisesti luodulla tunnisteella ennen tallentamista. Testaus luo Home Assistant -ilmoituksen. Muut viestit aktivoivat paikallisen tapahtuman `opensnooze_data`. Toisessa automaatiossa, käytä tapahtumapohjaista käynnistintä (`opensnooze_data`) ja määritä tapahtuman tiedot `{"type":"session_started"}`, esimerkiksi himmentämään valoa. Yön tulokset ovat saatavilla kohdassa `trigger.event.data.result`.

<a name="local-home-assistant-integration"></a>

## Paikallinen Home Assistant -integraatio

[OpenSnooze integrointi](https://github.com/swiftyspiffy/hass-opensnooze) luo paikallisen webhookin, laitteen, tapahtuman, terapian ja yhteydenhallinnan binääriset anturit sekä reaaliaikaiset lukemat ja yölliset anturit. Toista Bluetooth-yhteyttä ei tarvita.

**Oliko yö unohdettu?** Käyttämällä versiota 0.4.0 tai uudempaa, valitse **Toista edellinen yö** tallennetusta kohdestasi. [Tallenna nauhoitetut sessiot kalenteriin tai suorita nyt halutut ohjelmat reaaliajassa](HomeAssistant.md#recover-a-missed-night). Suoran lähetyksen toistaminen on oletuksena poissa käytöstä. Jos otat sen käyttöön, sinun on vahvistettava toisto.

Integraatio vahvistaa onnistuneet päivitykset HTTP 204 -vastauksella. Jos näet **Toimitus ei vahvistettu** tai [Tarkista yhteys, sekä Tailscale- ja Home Assistant Link -vaihtoehdot](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing) ennen uuden lähetyksen aloittamista.

Jos tämä on ensimmäinen kerta, kun yhdistät laitteen, [Asenna integraatio](https://github.com/swiftyspiffy/hass-opensnooze#install) ensin Home Assistant -sovelluksessa.

1. Home Assistantissa, avaa **Asetukset → Laitteet ja palvelut → OpenSnooze**. Valitse hammasratas-kuvake iPhonesi tai iPadisi vierestä, ja sen jälkeen **Näytä parituskoodi**. Koodi näkyy myös alustavan asennuksen aikana. Versio 0.3.0 lisää valinnaiset **Salli Tailscale-laitteiden käyttö** ja **Home Assistant Cloud (Link)** -asetukset kyseisestä valikosta.
2. OpenSnooze-sovelluksessa, avaa **Asetukset → Älykoti → Home Assistant → Skannauskoodi QR**. Kohdista kamera toisen laitteen näytöllä olevaan koodiin. Jos asennat laitteeseen, jossa olet, kopioi ja liitä osoite sen sijaan. Skannaus tapahtuu laitteessa. Se täyttää vain yksityisen osoitteen.
3. Tarkista kohde, ja napauta sitten **Tallenna yhteys**. Suorita asennus Home Assistantissa ennen testin lähettämistä. Ota käyttöön molemmat istuntojen vaihdotoiminnot terapian tilalle. Yhteyden muutokset ja reaaliaikaiset lukemat ovat erillisissä kytkimissä.

Offline-jono tallentaa enintään 64 automaattista päivitystä kohdekohtaisesti varmuuskopioinnista rajattuun tiedostoon, joka on saatavilla ensimmäisen kerran avauksen jälkeen. Jokainen uudelleenyritys säilyttää tapahtumatunnuksensa. Yhteyden jakaminen lähettää viimeisimmän tunnetun linkin, kun se on käytössä, ja päivittää sen uusien etualanalyysien perusteella tai neljän tunnin jatkuvan yhteyden jälkeen. Yhteyden päivitykset yrittävät uudelleen enintään 90 sekunnin ajan, riippumatta istunnon muutoksista. Vain viimeisin linkin tila yritetään uudelleen. Uusi prosessi odottaa uusia Bluetooth-havaintoja. Manuaaliset lähetykset, reaaliaikaiset kuvakaappaukset, testit ja anturien määritys ovat kertaluonteisia yrityksiä. Kohdekohdan jakovalintojen muuttaminen tai sen unohtaminen tyhjentää sen jonon. Vastaanotin voi käsitellä pyynnön, vaikka vastaus olisi kadonnut, joten poista päällekkäisyydet tapahtumatunnuksen perusteella ennen toimintojen käynnistämistä.

<a name="mqtt-and-home-assistant-discovery"></a>

## MQTT- ja Home Assistant -yhteensopivuus

Yhdistä salattuun välityspalvelimeen, kuten `mqtts://broker.example.com:8883`. Varmista TLS-portti välityspalvelimen ylläpitäjältä. Käytä erillistä käyttäjätiliä. **MQTT yksityiskohdat** näyttää tälle yhteydelle satunnaisesti määritetyn aiheen. Anna käyttäjätilille oikeus julkaista tietoja vain niihin aiheisiin ja, tarvittaessa, sen löytöaiheeseen.

Home Assistant -ympäristössä, yhdistä [MQTT-integraatio](https://www.home-assistant.io/integrations/mqtt/) samaan palvelimeen (broker), ja varmista, että löytö (discovery) on käytössä oletusarvoisella etuliitteellä. Valitse **Lisää tai päivitä anturit** kerran, odota, että OpenSnooze-laite ilmestyy, ja lähetä sitten yö. Kahdeksan sensori raportoi päivämäärän, osittaisen tilan, käytön, AHI-arvon, vuodon, kokonaisvuodon, pistemäärän ja maskin määrän. Päivitä löytö (discovery) sen jälkeen, kun olet muuttanut asetuksia tai jaat yhteyden, jotta vastaavat sensorit lisätään. Erillinen [tapahtumaentiteetti](https://www.home-assistant.io/integrations/event.mqtt/) näyttää istuntojen muutokset. Puuttuvat tiedot merkitään "tuntemattomiksi". Sensorit vanhenevat 48 tunnin kuluttua, jos niihin ei tule päivityksiä.

- Tulokset käyttävät viitettä `opensnooze/<channel>/night`, istuntojen muutokset käyttävät viitettä `opensnooze/<channel>/session`, reaaliaikaiset tilannekuvat käyttävät "live"-tunnistetta, yhteyksien muutokset käyttävät "connection"-tunnistetta ja yhteyksien tarkistukset käyttävät viitettä `opensnooze/<channel>/test`. Viestit käyttävät QoS 1 -asetusta ilman tallennusta. Tilaajien on oltava online-tilassa. Automatiikoiden tulisi sietää päällekkäisiä toimituksia.
- Vain laitteen kuvaus kohdassa `homeassistant/device/opensnooze_<channel>/config` säilytetään. Valitse **Poista anturit** ennen kuin poistat asetuksen, jos haluat sen poiston. Tämä ei poista käyttäjien tallentamia tietoja.

<a name="other-webhooks"></a>

## Muut webhookit

Käytä yksityistä HTTPS JSON POST -päätepistettä, joka palauttaa HTTP 2xx -vastauksen. Kohdassa [Node-RED](https://cookbook.nodered.org/http/post-json-data-to-a-flow), tuo [Node-RED.json](../../../Examples/Node-RED.json), korvaa paikkamerkkipolku pitkällä satunnaisella arvolla, rajoita verkkoyhteyksiä ja julkaise sitten. Kytkimen ulostulot ovat järjestyksessä: yö, aloitus, loppu, testi, yhteys ja live. Vain testin ulostulossa on debug-solmu, joka näyttää vain tapahtuman nimen.

### n8n

1. Tuo [n8n.json](../../../Examples/n8n.json). Avaa **Vastaanota OpenSnooze**, korvaa polun sisällä oleva paikkamerkki pitkällä, satunnaisella arvolla ja rajoita pääsy vain luotettaville asiakkaille. Kuka tahansa, joka tietää saavutettavan webhook-osoitteen, voi aktivoida sen.
2. Julkaise työnkulku. Kopioi HTTPS-osoite [Tuotantoympäristön URL-osoite](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook/) kohtaan **Asetukset → Älykoti → Muut verkkosähkö**. Tallenna ja valitse **Testitapahtumat → Yhteystesti**.
3. Yhdistä toiminnot vaiheiden **Night saved**, **Hoito alkoi**, **Hoito päättyi**, **Yhteys muuttunut** tai **Reaaliaikaiset arvot** jälkeen. Jätä **Testi vastaanotettu** erilliseksi. Lue arvot, kuten `$json.body.usage_minutes`, syötteestä ja varmista, että jokainen valinnainen kenttä on olemassa. Onnistunut vastaus vahvistaa ainoastaan reitityksen.

Tämä työnkulku hyväksyy kuusi versio 1:n tapahtumatyyppiä ja palauttaa HTTP 400 -virheen, jos tapahtumatyyppi tai versio on tuntematon. Se estää suoritushistorian tallentamisen, mutta n8n voi silti tallentaa pyyntöjen sisällön väliaikaisesti ennen [suoritusdatan poistaminen](https://docs.n8n.io/hosting/scaling/execution-data/). Tarkista säilytysajat, varmuuskopiot ja käyttöoikeudet ennen terveysdatan lähettämistä.

<a name="message-format"></a>

## Viestin muoto

Molemmat tiedonsiirrot käyttävät samaa versioitua JSON-muotoa. Seuraavat tiedot ovat simuloituja.

```json
{
  "version": 1, "event_type": "night_saved", "time": "2026-10-19T14:15:00Z",
  "date": "2026-10-18", "partial": false,
  "usage_minutes": 411, "ahi": 1.4, "leak_l_min": 8.5, "score": 93, "mask_count": 3
}
```

`time` on tapahtuman UTC-aika ja `date` lähteen raportointipäivä. Käyttö tarkoittaa hoitoaikaa ja AHI tapahtumia tunnissa. Kokonaisvuodon kenttä on `total_leak_l_min` eikä `leak_l_min`. Valitsemattomat ja puuttuvat arvot jätetään pois. Istunnon muutokset ja yhteystarkistukset eivät sisällä yökohtaisia lukemia. Automaattiset lähetykset ja testitapahtumat sisältävät yksilöllisen `event_id`-tunnisteen, joka lähetetään myös HTTP-otsakkeessa `Idempotency-Key`. Yhteyspäivitykset sisältävät kentän `connected`. Reaaliaikaiset viestit voivat sisältää kentät `pressure_cm_h2o`, `live_leak_l_min`, `respiratory_rate`, `tidal_volume_ml`, `minute_ventilation_l_min` enintään kahdesti minuutissa.

Osoitteet ja tunnistetiedot tallennetaan tämän laitteen avainnippusovellukseen. HTTPS- tai MQTTS-yhteys on pakollinen, myös paikallisissa verkoissa. Olemassa olevat, salaamattomat kohteet pysyvät muokattavina. Automaattinen tiedonsiirto, uudelleenyritykset ja testit keskeytetään, kunnes turvallinen päätepiste on määritetty. Webhookit eivät seuraa uudelleenohjauksia. OpenSnooze lähettää tiedot suoraan valittuun kohteeseen, eikä sisällytä käyttäjätietoja, laitteen tunnisteita, raakadataa tai HealthKit-dataa. Kohde voi tallentaa tai käsitellä tietoja. Jakamisasetukset säilyvät raporttien muutosten yli. **Unohda yhteys** pysäyttää tulevat lähetykset ja poistaa tallennetut tunnistetiedot.

[Kaikki oppaat](README.md)

---

<p align="center">
  <a href="../../../Guides/SmartHome.md">English</a>&nbsp; <a href="../../bg/Guides/SmartHome.md">Български</a>&nbsp; <a href="../../de/Guides/SmartHome.md">Deutsch</a>&nbsp; <a href="../../es/Guides/SmartHome.md">Español</a>&nbsp; <a href="../../fr/Guides/SmartHome.md">Français</a>&nbsp; <a href="../../it/Guides/SmartHome.md">Italiano</a>&nbsp; <a href="../../ja/Guides/SmartHome.md">日本語</a><br>
  <a href="../../ko/Guides/SmartHome.md">한국어</a>&nbsp; <a href="../../pt/Guides/SmartHome.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/SmartHome.md">Русский</a>&nbsp; <strong>Suomi</strong>&nbsp; <a href="../../uk/Guides/SmartHome.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/SmartHome.md">简体中文</a>
</p>
