# Oppaat arkeen

[Kaikki oppaat](README.md)

<a name="morning-notification"></a>

## Aamuilmoitus

OpenSnooze-sovellus voi käyttää terapian päättymistä herätyssignaalina. Se ei kuitenkaan voi tietää, oletko hereillä vai vain pitämässä taukoa. Tässä ohjeet, kuinka saat ystävällisen viestin kymmenen minuuttia sen jälkeen, kun AirSense 11 -laite on lopettanut toimintansa.

<img src="Images/morning.png" width="384" alt="Istunnon päätyttyä valitaan. Odotusaika on kymmenen minuuttia. Kesto ja tulos tarkistetaan.">

1. [Yhdistä AirSense 11 -laite](Machines.md#airsense-11-pairing). Valitse **Asetukset → Laitteet → AirSense 11** ja kytke **Pidä yhteys** päälle. Kytke myös **Tallenna yöt automaattisesti** päälle, jos haluat tallentaa raportin myös historiatiedostoihin.
2. Avaa **Asetukset → Ilmoitukset → Uniyhteenveto**. Valitse **Kun hoito päättyy**, aseta **Odota** arvoon **0 tuntia, 10 minuuttia** ja valitse haluamasi päivät.
3. Käynnistä **Näytä lukuni** ja valitse **Kesto**, **Pisteet**, **AHI** tai **Ilmavuoto** nähdäksesi tulokset. Käytä oletusotsikkoa aamutervehdykseen tai lisää omia sanojasi. Napauta **Piilota kaikki** poistaaksesi numerot lukitusnäytöltä.
4. Napauta **Lähetä tämä esikatselu testinä**. Jos pyydetään, salli ilmoitukset. Tarkista teksti ja napauta sitten **Käynnistä.**. Testaus itsessään ei muuta aikataulua.

Jos aloitat terapian uudelleen odotuksen aikana, OpenSnooze peruuttaa odottavan yhteenveton. Jos olet valinnut mittaustiedot, OpenSnooze pyytää laitteelta kyseiset tiedot. Jos laite on vielä luomassa raporttia, voit mahdollisesti nähdä, kuinka paljon terapiaa OpenSnooze on seurannut, jos olet valinnut **Kesto**. Jätä ilmoitus Ilmoituskeskukseen, jotta myöhemmät mittaustiedot voivat korvata sen huomaamattomasti.

**Haluatko mieluummin ottaa yhteyttä pikaviestillä?** Valitse **Asetukset → Ilmoitukset → Hoito päättyi** ja kirjoita lyhyt viesti ilman numeroita. Jätä tämä pois, jos haluat vain myöhästynyttä yhteenvetoa.

**Raporttien tuominen?** Valitse **Raportin tallentamisen jälkeen** kohdasta **Uniyhteenveto**. Ajastin käynnistyy, kun tallennat tiedot, vaikka tuotaisiin tiedot iltapäivällä. Voit valita nollan minuutin viiveen.

<a name="scheduled-reports"></a>

## Aikataulutetut raportit

<img src="Images/schedule.png" width="384" alt="Asetettu aika on valittu tiistaille ja perjantaile, ja se on klo 8.00.">

- **Tiistaina ja perjantaina aamuisin.** Avaa **Asetukset → Ilmoitukset → Uniyhteenveto → Tähän aikaan**. Aseta **8:00** ja napauta päivämääräpainikkeita, kunnes valittuna ovat vain tiistai ja perjantai. Ota **Näytä lukuni** käyttöön, jos haluat, valitse mittausasetukset ja napauta sitten **Käynnistä.** tai **Tallenna muutokset**.
- **Yksi viikoittainen yhteenveto.** Avaa **Asetukset → Ilmoitukset → 7 päivän yhteenveto**. Valitse vain maanantai, valitse aika ja käynnistä se. Yhteenveto näyttää keskimääräiset lukemat edellisiltä seitsemältä raportointipäivältä.

Käytä **Lisää yhteenveto** tai **Lisää yhteenveto** -toimintoa, jotta voit luoda erilliset arkipäivä- ja viikonloppuaikataulut, joilla kullakin on omat asetuksensa. Napauta aikataulua muokataksesi tai poistaaksesi sen. Jos raporttia ei voida luoda, toimitus ohitetaan.

<a name="equipment-reminders"></a>

## Laitteiden muistutukset

<img src="Images/supplies.png" width="384" alt="Sunnuntaina klo 9 muistutus tarkistaa maski, letkut ja tarvikkeet.">

1. Avaa **Asetukset → Ilmoitukset → Laitteiden hoito**.
2. Valitse päivä ja kellonaika, esimerkiksi sunnuntaiaamu. Kirjoita muistutus, kuten "Tarkista maski, letkut ja tarvikkeet."
3. Kokeile **Lähetä tämä esikatselu testinä**, ja napauta sitten **Käynnistä.**.

Jos tuodussa raportissa on tulevia varaosien vaihdon päivämääriä, avaa **Varusteet → Vaihtopäivät** ja napauta **Muistutus määräpäivästä** halutun varaosan kohdalla. Napauta **Ilmoitus peruutetaan** pysäyttääksesi sen.

<a name="ask-siri"></a>

## Kysy Siriltä

<img src="Images/siri.png" width="384" alt="Kun pikakomennot ovat käytössä, sano &quot;Hei Siri, lue viimeisin yöni OpenSnooze-sovelluksesta.&quot;">

1. Tallenna todellinen raportti ja avaa **Asetukset → Yleiskatsaus.**. Käynnistä **Pikakomennot**.
2. Valitse rauhallinen ja yksityinen paikka ja sano: "Siri, lue viimeisin yöni OpenSnooze-sovelluksesta." Avaa laitteesi, jos sitä pyydetään.
3. Kuuntele ensin päivämäärää. Pikakomento näyttää valitusta laitteesta tallennetun viimeisimmän yöunen tiedot. Se ei aloita uutta synkronointia.

Yhden numeron käyttämiseksi Apple Shortcuts -sovelluksessa, valitse **Saat viimeisimmän yön mittauksen** ja valitse mittaustapa, kuten **Hoidon aika minuutissa**.

<a name="sleep-stages"></a>

## Univaiheet

<img src="Images/stages.png" width="384" alt="Tässä esimerkissä terapian keskeytys osuu ajankohtaan, jolloin käyttäjä on hereillä kahden Core-unen jakson välillä.">

1. Avaa **Yö** ja valitse päivämäärä, johon Apple Health -sovelluksessa on tallennettu unen tietoja.
2. Napauta **Univaiheet** ja anna sovellukselle pääsy unen tietoihin, jos sinulta kysytään. Jos piilotit kortin, avaa **Yö → … → Mukauta yö** ja näytä se uudelleen.
3. Jos **Lähde** -kuvake ilmestyy, valitse sovellus tai laite, jota haluat verrata. Etsi **Hoito** -rivi unen vaiheiden vierestä.

Hoidon aikataulussa on tärkeää tallentaa sekä aloitus- että lopetusajat. Pelkkä vuorokausimäärä ei kerro, milloin maski oli käytössä. Jos vaiheita ei näy, tarkista päivämäärä ja unen seuranta-asetukset Health-sovelluksessa tässä laitteessa. [Lähiympäristö synkronointi](Devices.md#sync-iphone--ipad) jättää Apple Health -tiedot alkuperäiseen laitteeseen.

## Viikkotavoite

**Historia → Viikkotavoite** Valitse kesto ja öiden määrä seitsemän päivän jaksolle, joka päättyy valittuun päivään. Puuttuvat, osittaiset, arvioidut ja päällekkäiset yöt jäävät avoimiksi. Pisteet ja PDF-tavoite eivät muutu.

<a name="missing-night"></a>

## Puuttuva yö

Valitse **Asetukset → Ilmoitukset → Puuttuva raportti**-kohdasta aika, joka on normaalia herätysaikaasi myöhempi. Napauta muistutusta tarkistaaksesi yhteyden. Tarkistus käyttää edellisen päivän päivämäärää, ja seuraavan viikon muistutukset päivittyvät, kun avaat sovelluksen.

Jos raportti puuttuu, vertaa odotetun laitteen tietoja **Tarkistettu viimeksi** ja **Viimeksi tallennettu yö**. Yritä uudelleen valitsemalla **Tarkista uudelleen**.

<img src="Images/missing.png" width="384" alt="Viimeisin yhteys oli tänään, mutta viimeisin synkronointi oli eilen. Tarkista &quot;Lue viimeiset 14 päivää&quot; -asetus AirSense-näytöltä.">

1. Jos käytät useampaa laitetta, valitse **Asetukset → Laitteet → Näytä yöt laitteesta → Kaikki laitteet**. Tarkista päivämäärät sen päivämäärän ympäriltä, jota odotit. Yön raportissa voi olla päivämäärä, jolloin menitte nukkumaan.
2. AirSense 11 -laitteessa, avaa **Asetukset → Yhteys ja tapahtumat**. Vertaile **Viimeinen yhteys** ja **Viimeinen synkronointi**. Pelkkä viimeisimmän yhteydenotto ei välttämättä tarkoita, että uusi raportti on tallennettu. Etsi **AirSense yö pelastettu** kohdasta **Viimeaikainen toiminta**.
3. Kun laite on valmiustilassa ja lähellä, avaa **Asetukset → Laitteet → AirSense 11**. Tarvittaessa yhdistä laite uudelleen, napauta **Lue viimeiset 14 päivää**, tarkista päivämäärät ja napauta **Tallenna yöt**.
4. Jos yöasetus on käytössä iPhone-laitteessa, mutta ei iPad-laitteessa, avaa molemmat sovellukset lähellä toisiaan ja napauta **Synkronoi nyt** kohdassa **Asetukset → Synkronoi iPhone & iPad**. Jätä laite yhdistettynä iPhone-laitteeseen.

Muille laitteille, katso [Tarkista tuontimenetelmä](Machines.md#getting-data-in). Jos yödata puuttuu, [Lähetä palautetta](Privacy.md#help-and-feedback) mitä olet kokeillut. Jätä pois henkilökohtaiset tiedot ja unen laadun tulokset. Tarkista kaikki lokit ennen niiden lähettämistä. Saadaksesi sähköpostivastauksen, aktivoi **Haluaisin sähköpostin vastauksen** ja lähetä pelkkä tekstiviesti.

<a name="appointment-report"></a>

## Ajanvarausraportti

<img src="Images/appointment.png" width="384" alt="Valitse &quot;30 päivää&quot; ja aseta päättymispäivä. Napauta &quot;Raportti&quot; ja sen jälkeen &quot;Jaa PDF&quot;.">

1. Jos sinulla on useita laitteita, avaa **Asetukset → Laitteet**. Valitse yksi laite tai **Kaikki laitteet** nähdäksesi yhdistetyn historian.
2. Avaa **Historia**, valitse **30d** ja napauta **Loppu** valitaksesi viimeisen päivämäärän.
3. Napauta kohdan **Tallennat yöt** vieressä olevaa painiketta **Raportti**. Tarkista **Alku**, **Läpi** ja tallennettujen öiden määrä. Kaikilta 30 päivältä ei välttämättä ole tietoja.
4. Napauta **Jaa PDF** ja valitse **Säilytetään tiedostoihin** tai luotettava vastaanottaja.

Ensimmäisellä sivulla näkyvät keskiarvot, käyttö- ja tapahtumakaaviot. Seuraavilla sivuilla on yksittäiset päivämäärät, ja osittaiset yöunet on merkitty tähdellä. PDF-tiedosto sisältää henkilökohtaisia tietoja. Se on itsenäinen yhteenveto. Jos tarvitset virallisen raportin laitteen käytöstä, tarkista, mitä vastaanottaja hyväksyy.

**Historia → Raportti → Yhdistä kaikki laitteet PDF-raporttiin** Sisältää kaikkien laitteiden nimet, käytön ja puuttuvat päivät. Päällekkäisistä tai ajattomista raporteista käytetään pisintä. Puuttuva merkintä on eri asia kuin kirjattu nolla.

<a name="backup-and-restore"></a>

## Varmuuskopiointi ja palautus

<img src="Images/backup.png" width="384" alt="Varmuuskopioi valittu raportti: Tallenna JSON-tiedostona. Palauta tiedosto tuomalla se tiedostosta. Pidä tiedosto yksityisenä.">

1. Jos sinulla on useita laitteita, valitse yksi niistä kohdasta **Asetukset → Laitteet**. Varmuuskopioi jokainen laite erikseen, jotta säilytät alkuperäiset tiedot päällekkäisiltä päivämääriltä.
2. Avaa **Asetukset → Raportit ja tiedostot → Vie ja jaa → Valitu raportti · JSON**. Valitse **Säilytetään tiedostoihin** ja yksityinen sijainti, jota hallitset. Toista tämä jokaisen laitteen kohdalla, käyttäen eri tiedostonimiä.
3. Uudessa laitteessa, valitse **Tuo Tiedostoista**. Tarkista päivämäärät ja kohdelaitteen tiedot. Jos näet **Lähetä tämä yö älykotijärjestelmään**, poista se käytöstä, jotta palautus pysyy yksityisenä. Napauta **Tallenna yöt** jokaisen tiedoston kohdalla.
4. Vertaa vanhan laitteen alkamis- ja päättymispäiviä ennen kuin poistat mitään. Määritä yhteydet, muistutukset ja jakotoiminnot erikseen uudessa laitteessa.

Pidä nämä tiedostot yksityisinä. Viedut tiedostot eivät ole salattuja. CSV-tiedosto sisältää päivittäiset yhteenvetotiedot, ja PDF-tiedosto on tarkoitettu lukemista varten. Käytä JSON-tiedostoa yksityiskohtaisten raporttien palauttamiseen.

---

<p align="center">
  <a href="../../../Guides/Daily.md">English</a>&nbsp; <a href="../../bg/Guides/Daily.md">Български</a>&nbsp; <a href="../../de/Guides/Daily.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Daily.md">Español</a>&nbsp; <a href="../../fr/Guides/Daily.md">Français</a>&nbsp; <a href="../../it/Guides/Daily.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Daily.md">日本語</a><br>
  <a href="../../ko/Guides/Daily.md">한국어</a>&nbsp; <a href="../../pt/Guides/Daily.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Daily.md">Русский</a>&nbsp; <strong>Suomi</strong>&nbsp; <a href="../../uk/Guides/Daily.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Daily.md">简体中文</a>
</p>
