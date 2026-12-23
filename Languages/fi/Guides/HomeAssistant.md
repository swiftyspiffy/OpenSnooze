# Home Assistant -automaatiot

[Kaikki oppaat](README.md) · [Avaa kaihtimet aamulla](#morning-shades) · [Ovien tarkistus illalla](#bedtime-door-check) · [Matka](#keep-home-routines-off-when-traveling) · [Vianmääritys](#trace-a-missed-routine)

Nämä esimerkit käyttävät **OpenSnooze integrointi**-integraatiota Home Assistant -ympäristössä. Puhelimesi kommunikoi AirSense 11 -laitteesi kanssa ja ilmoittaa Home Assistantille, milloin hoito alkaa tai päättyy. Voit pitää yölliset tulokset ja reaaliaikaiset mittaukset yksityisinä. Jos haluat luoda olemassa olevaan webhook-automaatioon yhteyden, katso [Home Assistant -verkkopalvelimen webhookit](SmartHome.md#home-assistant-webhooks).

<a name="connect-once"></a>

## Yhdistä kerran

Varmista, että pariliitäntälinkin alku on `https://`. Jos käytössä on vanhempi HTTP-linkki, katso [Turvallinen osoite](#secure-address).

Jos puhelimesi näkyy jo kohdassa **OpenSnooze** Home Assistant -sovelluksessa ja sinulla on sovelluksessa tallennettu kohde, ohita vaiheet 2 ja 3.

1. Puhelimessasi, [Yhdistä AirSense 11 -laitteesi](Machines.md#airsense-11-pairing) ja käynnistä **Pidä yhteys**. Avaa sovellus **Asetukset → Yhteys ja tapahtumat** ja etsi **Kuunnellaan terapian muutoksia** ennen nukkumaanmenoa.
2. Home Assistantissa, [Asenna integraatio](https://github.com/swiftyspiffy/hass-opensnooze#install) tarvittaessa. Avaa **Asetukset → Laitteet ja palvelut → Lisää integraatio → OpenSnooze**. Onko puhelimesi jo lisätty? Valitse sen viereen tuleva rataskuvake ja sen jälkeen **Näytä parituskoodi**.
3. OpenSnooze-sovelluksessa, avaa **Asetukset → Älykoti → Home Assistant → Skannauskoodi QR**. Skannaa koodi toiselta näytöltä tai liitä osoite. Pidä tiedot yksityisinä. Tarkista osoite, napauta **Tallenna yhteys** ja viimeistele asennus Home Assistantissa.
4. Avaa tallennettu kohde OpenSnooze-sovelluksessa. Kohdassa **Reaaliaikaiset tapahtumat**, kytke päälle **Hoito alkoi** ja **Hoito päättyi**. Jätä puhelimen istunto **Ilmoitukset** pois päältä, jos et halua erillistä ilmoitusta.
5. Jos nykyiset asetukset reagoivat testaukseen, käytä erillistä OpenSnooze-merkintää ja kohdetta harjoittelua varten. Valitse **Testitapahtumat → Yhteystesti → Lähetä testitapahtuma**. Home Assistantissa, tarkista OpenSnooze-puhelimen **Päivitys** -merkintä. Tarkista uusi aikaleima ja tapahtumatyyppi `test`. **yhdistetty**-indikaattori seuraa Bluetooth-yhteyttä erikseen.

**Testaa ensin viestillä.** Simuloitu sessio voi suorittaa todellisia toimenpiteitä. Molemmat alla olevat ohjeet alkavat yhteyden tarkistuksella ja ilmoituksella.

<a name="secure-address"></a>

## Turvallinen osoite

Jos yhteyden tila on **Keskeytetty**, laitteesi ei saa päivityksiä ennen kuin tallennat turvallisen osoitteen.

1. Tarkista parituskoodi Home Assistant -sovelluksesta. Käytä HTTPS-osoitetta samaan Home Assistant -palvelimeen, joka on saavutettavissa puhelimellasi luotetulla sertifikaatilla. Paikallinen HTTP-osoite voi näkyä, jos Home Assistantissa ei ole määritetty turvallista sisäistä URL-osoitetta.
2. Kysy henkilöltä, joka hallinnoi palvelintasi, sen turvallisen osoitteen. Älä vain muuta kirjaimia vanhassa linkissä. Säilytä alkuperäinen yksityinen polku `/api/webhook/…` ja älä koskaan jaa koodia toiselle sivustolle.
3. Valitse kohde kohdasta **Asetukset → Älykoti** ja **Muokkaa nimeä tai osoitetta**. Liitä kokonainen, suojattu linkki, tarkista palvelin ja tallenna. Osoitteen muuttaminen tyhjentää jonoon asetetut viestit ja vaihtaa laitteen tunnisteet. Tarkista kaikki toiminnot, jotka on suunnattu yhdelle laitteelle.
4. Poista käytöstä kaikki "oikeat toiminnot" ennen kuin käytät **Testitapahtumat → Yhteystesti**. Tarkista vastaanotto Home Assistantissa, ja ota sitten käyttöön vain ne rutiinit, jotka haluat.

<a name="when-home-assistant-opens-but-updates-are-missing"></a>

## Kun Home Assistant avautuu, mutta päivityksiä ei ole saatavilla

Jos OpenSnooze näyttää **Toimitus ei vahvistettu**, Home Assistant on vastannut, mutta ei ole ilmoittanut, vastaanakoiko se tapahtuman. Tarkista puhelimesi **Päivitys** -aika Home Assistantissa ennen kuin yrität uudelleen. Jos olet itse luonut webhook-automaation, tarkista sen loki sen sijaan. Se on mahdollisesti jo suoritettu.

**Käytätkö Tailscalea?** Säilytä nykyinen HTTPS-osoite. iPhone- tai iPad-laitteella voit yhdistää laitteen kuuden numeron koodilla.

1. Home Assistant -sovelluksessa, avaa **Asetukset → Laitteet ja palvelut → OpenSnooze**. Napauta laitteesi vieressä olevaa rataskuvaketta. Valitse **Salli Tailscale-laitteiden käyttö → Yhdistä laite ja tarkista yhteys**. Pidä tämä sivu auki.
2. Kolmen minuutin kuluessa avaa tallennettu määränpääsi sovelluksessa OpenSnooze. Napauta **Testitapahtumat → Yhteystesti → Lähetä testitapahtuma**.
3. Syötä kuusi numeroa OpenSnooze-sovelluksesta Home Assistant -ohjelmaan, valitse sitten **Hyväksy laite**. Lähetä toinen tarkistus ja etsi **Päivitys**, jossa on tapahtumatyyppi `test`.

Jos sovelluksessasi ei näy koodia, [Valitse laite sen nimellä tai syötä laitteen osoite](https://github.com/swiftyspiffy/hass-opensnooze#using-tailscale). Home Assistantin on nähtävä laitteen oma osoite. **Tarkista tai poista hyväksytyt laitteet** mahdollistaa Tailscale-yhteyden katkaisemisen kadonneelle tai vaihdetulle laitteelle.

**Käytätkö Home Assistant Link -sovellusta?** Jos sinulla on tilaus, voit lähettää tietoja Nabu Casa -palvelun kautta. Valitse hammasrataskuvake, valitse **Home Assistant Cloud (Link)**, ota se käyttöön ja tallenna. Avaa hammasrataskuvake uudelleen ja valitse **Näytä pilvipalveluun yhdistämiseen tarvittava koodi**. Skannaa se yksityiskoodi OpenSnooze -sovelluksessa ja tallenna. Testaa yhteys. Poista pilvipalvelun käyttö päältä samasta valikosta, jos haluat poistaa osoitteen käytöstä. Kotiverkkoyhteysvaihtoehto pysyy käytettävissä.

Nämä toiminnot vaativat OpenSnooze-integraation version 0.3.0 tai uudemman.

<a name="recover-a-missed-night"></a>

## Korjaa puuttunut yö

Käytä kohdetta, joka on yhteensopiva version [OpenSnooze integrointi](https://github.com/swiftyspiffy/hass-opensnooze) 0.4.0:n tai sitä uudemman kanssa. Suora automaatio-webhook voi suorittaa toimintoja missä tahansa viestissä.

1. Avaa **Asetukset → Älykoti**, valitse Home Assistant -kohde ja napauta **Toista edellinen yö**.
2. Tarkista laite, päivämäärä sekä tallennetut alkamis- ja päättymisajat. Napauta **Tallennettu yö** valitaksesi toisen päivämäärän. Vain tallennetut raportit, joissa on täydelliset ajanjaksot, ovat käytettävissä.
3. Poista **Suorita reaaliaikaiset toiminnot nyt** käytöstä. Napauta **Tallenna kalenteriin** ja vahvista. Home Assistant -sovelluksessa, avaa **Kalenteri** ja valitse **Hoitoon liittyvä historia**. Näet jokaisen käyttökerran sen alkuperäisenä päivämääränä. Pisteesi, paine ja muut tiedot pysyvät yksityisinä.

**Haluatko, että valot tai sälekaihtimet reagoivat nyt?** Avaa Home Assistant -sovellus. **Asetukset → Laitteet ja palvelut → OpenSnooze** Napauta laitteesi vieressä olevaa rataskuvaketta, ota **Salli reaaliaikainen toisto** käyttöön ja tallenna. OpenSnooze-sovelluksessa varmista, että molemmat istuntoon liittyvät tapahtumat ovat päällä ja että laite on sallittu. Valitse yö, kytke **Suorita reaaliaikaiset toiminnot nyt** päälle, napauta **Tallenna ja suorita toiminnot** ja vahvista. Tarkista ympäristösi ensin. Todelliset laitteet voivat liikkua.

OpenSnooze tarkistaa tallennetun istunnon asetuksiasi vasten, ottaen huomioon jakamis- ja herätysasetuksesi. Home Assistant käynnistää ja lopettaa toiminnon noin sekunnin välein, vaikka yö sisältäisi taukoja. Home Assistant tarkistaa nykyisen ajan ja tallentaa uusia toimintoja. Aktiivinen hoito ja aiemmin toistetut istunnot voivat estää toiston. Jos toimituksesta ei ole varmuutta, tarkista **Kalenteri** ja automaation asetukset **Seuranta** ennen uuden yrityksen. Sovellus ei koskaan aseta toistoa jonoon myöhempää suoritusta varten.

<a name="morning-shades"></a>

## Avaa kaihtimet aamulla

Varoitus tulee, kun laite lopettaa terapian. Aamulla asetettu aikaväli estää maskin irrotuksen klo 3:00, jolloin valot eivät nouse ylös.

<img src="Images/shades.png" width="384" alt="Kun hoitojakso päättyy klo 6:00 ja 13:00 välillä, avaa makuuhuoneen verhot.">

1. [Yhdistä kerran](#connect-once). Avaa Home Assistant -sovelluksessa **Asetukset → Automaatiot ja -asetukset → Luo automaatio → Luo uusi automaatio**.
2. Valitse kohdasta **Kun**, vaihtoehto **Lisää käynnistin → Kohteen mukaan**. Valitse OpenSnooze-puhelimen **Päivitys** -kohta, valitse [Tapahtuma vastaanotettu](https://www.home-assistant.io/triggers/event.received/) ja valitse tapahtumatyyppi `test`.
3. Lisää kohta **Sitten toimi näin** ja sen jälkeen kohta [Luo pysyvä ilmoitus](https://www.home-assistant.io/integrations/persistent_notification/) seuraavalla viestillä: "Verhot avautuvat nyt." Tallenna automaatio.
4. Lähetä toinen **Yhteystesti** OpenSnooze-sovelluksesta. Etsi viesti Home Assistant -järjestelmästä. Jos viesti puuttuu, [tarkista tiedot](#trace-a-missed-routine) ennen kuin jatkat.
5. Muokkaa automaatiota. Korvaa `test` kohdalla teksti **vain** ja `session_ended`. Lisää **Ja jos** -kohdassa [Aikarajoitus](https://www.home-assistant.io/conditions/time/). Kokeile asetuksia **kello 6 jälkeen** ja **ennen klo 13.00**, tai valitse ikkuna, joka sopii aamuillesi.
6. Jätä ilmoitus päälle aamuksi, jotta voit tarkistaa ajoituksen. Kun se toimii, korvaa tämä toiminto numerolla [Avaa kansi](https://www.home-assistant.io/actions/cover.open_cover/) ja valitse **vain makuuhuoneen sälekaihtimet**. Tallenna.

**Herätätkö itsesi lyhyesti aamulla?** OpenSnooze-sovelluksessa **Asetukset → Yhteys ja tapahtumat → Salli tauko → 5 minuuttia** antaa sinulle aikaa käynnistää hoito uudelleen. Tämä viive vaikuttaa myös muihin istuntojen toimintoihin ja hälytyksiin. Se vaatii uuden vahvistuksen laitteelta, joka voi viivästyä tai jäädä saamatta, kun puhelin on lukittu. Käytä **Ei viivettä** -toimintoa nopeimman vasteen saavuttamiseksi.

<a name="bedtime-door-check"></a>

## Ovien tarkistus illalla

Saat yhden muistutuksen, jos ovi tai autotallon ovi vaatii huomiota, mukaan lukien silloin, kun laite ei pysty ilmoittamaan tilastaan. Tämä toiminto tarkistaa vain tiedot ja lähettää viestin. Se ei koskaan avaa tai sulje ovea, eikä käytä lukkoa.

<img src="Images/doors.png" width="384" alt="Jos autotallin ovi on auki, kun hoitojakso alkaa, lähetä muistutus.">

1. [Yhdistä kerran](#connect-once). Luo **uusi** automaatio. Valitse **Kun** -kohdasta **Lisää käynnistin → Kohteen mukaan**. Valitse puhelimen **Päivitys** -ominaisuus, sitten **Tapahtuma vastaanotettu** ja tapahtumatyyppi `test`.
2. Kohdassa **Ja jos**, lisää **Estot → Ei**. Valitse **Ei**-kohdasta **Estot → Ja** kerran. Tämän ryhmän sisällä, lisää [Laitteen tila](https://www.home-assistant.io/conditions/state/) jokaiselle laitteelle, jonka haluat tarkistaa.
   - Etukansi [lukitus](https://www.home-assistant.io/integrations/lock/) on **Lukittu**.
   - Takaluukun lukitus on **Lukittu**.
   - Jokainen autotalli [ovi](https://www.home-assistant.io/integrations/cover/) on **Suljettu**.
   - Jotta voidaan varmistaa, onko ovi fyysisesti suljettu, sisällytä myös oven kontaktanturin tieto **Suljettu**. Pelkkä lukko ilmoittaa vain lukon asennon.
3. Kohdassa **Sitten toimi näin** valitse [Lähetä ilmoitus puhelimeesi](https://companion.home-assistant.io/docs/notifications/notifications-basic/), jos sinulla on Home Assistant -kumppanisovellus, tai **Luo pysyvä ilmoitus** saadaksesi viestin Home Assistant -ympäristössä. Kokeile esimerkiksi seuraavaa: "Ole hyvä ja tarkista ovet. Lukon tai autotallin oven tilaa ei voitu varmistaa."
4. Tallenna ja lähetä **Yhteystesti**. Jos kaikki ehdot täyttyvät, [automaatioloki](https://www.home-assistant.io/docs/automation/testing/) -laitteen pitäisi pysähtyä kyseiseen tilaan. Testataksesi hälytystä koskematta oveen, muuta väliaikaisesti yksi ehto asetuksesta **Lukittu** asetukseen **Avattu**, kun kyseinen lukko ilmoittaa **Lukittu**. Tallenna, lähetä toinen tarkistus ja varmista, että ilmoitus saapuu.
5. Palauta **Lukittu** ja muuta käynnistysasetus arvosta `test` arvoon **vain** `session_started`. Tallenna. Lisää iltatila, jos haluat välttää päiväunia.

**Miksi on olemassa kaksi eri ryhmää?** [Ja](https://www.home-assistant.io/conditions/and/) kysyy, raportoiko jokainen laite odotetun tilan. [Ei](https://www.home-assistant.io/conditions/not/) kääntää tämän vastauksen päinvastaiseksi. Yksi avattu, jumittunut, auki oleva, tuntematon tai saatavilla olematon laite riittää muistutuksen saamiseksi.

Käytä tätä lisämuistutuksena. Jos tapahtuma jää huomaamatta, anturin lukema on vanhentunut tai ilmoitus viivästyy, saatat jäädä ilman tietoa. Hiljaisuus ei tarkoita, että kaikki on turvassa.

<a name="keep-home-routines-off-when-traveling"></a>

## Pidä kotikäyttöön tarkoitetut asetukset pois päältä matkustaessasi

Valitse laite, joka sijaitsee makuuhuoneessasi. Tämä toimii Home Assistantin, MQTT:n, Node-RED:n ja n8n:n kanssa. Voit edelleen nähdä molemmat laitteet yhdessä Night- ja History-näkymissä.

<img src="Images/homeOnly.png" width="384" alt="Vain valitut laitteet ovat käytössä. Vain &quot;Koti&quot; -valinta on aktivoitu, ja &quot;Matka&quot; -valinta on poistettu käytöstä.">

1. Avaa **Asetukset → Älykoti**. Napauta yhteyttä, joka suorittaa kotikäyttöön tarkoitetut toiminnot.
2. Napauta **Laitteet** ja kytke laite päälle **Vain valitut laitteet**.
3. Kohdassa **Käytä vain yhtä laitetta**, napauta painiketta **Vain kotilaite**. Jos et ole antanut laitteellesi nimeä, etsi sen sijaan laitteen mallinumero.
4. Tarkista **Hoito alkoi** nukkumaanmenoaikaa varten ja **Hoito päättyi** herätysaikaa varten. Napauta **Tallenna**. Samat asetukset on myös oltava päällä yhteydenhallinnassa. Toista tämä jokaisen kotiverkkoyhteyden kohdalla.
5. Avaa sovellus **Älykoti** ja valitse **Automaatiosimulaattori**. Valitse tallennettu yö matkalla olevasta laitteesta. Etsi **Kone ei ole käytössä**. Tämä esikatselu ei lähetä mitään tietoja. **Testitapahtumat** voi käynnistää todellisia toimintoja.

Uudet laitteet pysyvät pois päältä, kunnes valitset ne. Tämä asetus on sidottu laitteeseen, joten jos otat makuuhuoneen laitteen mukaan matkalle, sammuta se tästä listasta ennen lähtöä. HMS-CPAP yhdistää suorituskykytestit yhden valinnan alle. Transcend Micro -laite voi jakaa vain tallennettuja raportteja.

<a name="trace-a-missed-routine"></a>

## Jäljitä unohdettu rutiini

Tarkista nämä kohdat selvittääksesi, missä kohdassa signaali katkesi.

<img src="Images/trace.png" width="384" alt="Etsi viesti &quot;Istunto päättyi&quot;, jonka jälkeen &quot;Älykotipäivitys lähetetty&quot;. Tarkista sen jälkeen automaatio Home Assistant -järjestelmässä.">

1. **Näikö OpenSnooze sen?** Kohdassa **Asetukset → Yhteys ja tapahtumat → Viimeaikainen toiminta**, etsi **Hoito alkoi** tai **Hoito päättyi** odotetulla hetkellä. Bluetooth-yhteyden katkeaminen ei ole pysäytys. Avaa OpenSnooze uudelleen, jos olet pyyhkäissyt sen pois.
2. **Lähettikö puhelin sen?** Etsi **Älykäs kotipäivitys lähetettiin**, **Odotan lähettämistä** tai **Toimitus epäonnistunut**. Tarkista kytkimet kohdassa **Asetukset → Älykotijärjestelmä →**, joka osoittaa määränpäähäsi. Tallennettu raportti voi saapua myöhemmin ilman, että sinun tarvitsee toistaa missattua istuntoa tai muuttaa asetuksia.
3. **Oliko Home Assistant -järjestelmä vastaanottanut tiedon?** Tarkista puhelimen **Päivitys** kellonaika ja tapahtumatyyppi. Lähetä **Yhteystesti**, jos tarpeen. Tämä varmistaa yhteyden Home Assistant -järjestelmään. Valmis rutiini, joka kuuntelee vain istuntoon liittyviä tapahtumia, ei pitäisi reagoida tähän.
4. **Mitä toiminnot suoritettiin?** Avaa automaation [jäljitys](https://www.home-assistant.io/docs/automation/testing/)-asetukset kyseiselle ajanjaksolle. Tarkista valittu puhelin, tapahtumatyyppi, aikaväli ja jokainen ehto. Vältä manuaalisten toimintojen suorittamista, kun vianmääritystä tehdään liikkuvien sälekaihtimien kanssa.

[Kaikki oppaat](README.md)

---

<p align="center">
  <a href="../../../Guides/HomeAssistant.md">English</a>&nbsp; <a href="../../bg/Guides/HomeAssistant.md">Български</a>&nbsp; <a href="../../de/Guides/HomeAssistant.md">Deutsch</a>&nbsp; <a href="../../es/Guides/HomeAssistant.md">Español</a>&nbsp; <a href="../../fr/Guides/HomeAssistant.md">Français</a>&nbsp; <a href="../../it/Guides/HomeAssistant.md">Italiano</a>&nbsp; <a href="../../ja/Guides/HomeAssistant.md">日本語</a><br>
  <a href="../../ko/Guides/HomeAssistant.md">한국어</a>&nbsp; <a href="../../pt/Guides/HomeAssistant.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/HomeAssistant.md">Русский</a>&nbsp; <strong>Suomi</strong>&nbsp; <a href="../../uk/Guides/HomeAssistant.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/HomeAssistant.md">简体中文</a>
</p>
