# Yhdistä muita palveluita

[Kaikki oppaat](README.md) · [Node-RED](#bedtime-lamp) · [n8n](#nightly-log) · [MQTT](#mqtt-dashboard)

Jokaisella kohdalla on omat asetuksensa **Asetukset → Älykoti**. Aloita automaattinen jakaminen pois päältä. Valitse vain ne tiedot, jotka haluat jakaa. Pidä osoitteet yksityisinä ja käytä luotettavaa vastaanotinta. **Yhteystesti** -toiminto testaa yhteyden ilman, että raporttiasi lähetetään. Muut testausvaiheet käyttävät simuloituja tietoja, mutta voivat silti suorittaa oikeita toimintoja.

<a name="bedtime-lamp"></a>

## Nukkumaanmenovalaistus

Käytä tätä, jos jo ohjaat himmennettävää valaisinta Node-RED:n avulla. Tarvitset toimivan tiedonlähteen, kuten [AirSense 11 -laite, yhdistettynä Keep-palveluun](Machines.md#airsense-11-pairing). Yömittauksia ei tarvita.

<img src="Images/lamp.png" width="384" alt="Kun sessio alkaa, ohita testitapahtumat ja himmennä valo 15 prosenttiin oikeiden tapahtumien aikana.">

1. Tuo [Node-RED -ohjelmointiympäristön työnkulku](../../../Examples/Node-RED.json). Kohdassa **Choose a private path** korvaa paikkamerkin pitkällä, satunnaisella arvolla. Rajoita pääsyä verkkoosi ja suorita asennus.
2. OpenSnooze-sovelluksessa, valitse **Asetukset → Älykoti → Muut verkkosähkö**. Liitä sinne koko HTTPS-osoite, anna sille nimi "Yövalaisin" ja napauta **Tallenna yhteys**.
3. Avaa **Nukkumaanmenovalaistus → Testitapahtumat → Yhteystesti → Lähetä testitapahtuma**. Etsi `test` Node-RED:in Debug-sivupalkista.
4. Virtauskaaviossa yhdistä **Night / Start / End / Test / Connection / Live**:n **toinen**-ulostulo väliaikaiseen debug-solmuun, joka näyttää vain `msg.payload.event_type`:n. Ota käyttöön ja lähetä **Testitapahtumat → Hoito alkoi**. Odotettavissa on `session_started`.
5. Korvaa se väliaikainen solmu [Vaihda solmu](https://nodered.org/docs/user-guide/nodes#switch)-solmulla, joka välittää vain viestejä, joissa `msg.payload.simulated` ja **is null** ovat totta. Todelliset tapahtumat jättävät tämän kentän pois. Testitapahtumat asettavat sen arvoon `true`. Vaihdon jälkeen korvaa saapuva datapaketti komennolla, jota nykyinen lamppusi odottaa, esimerkiksi kiinteällä 15 %:n kirkkaudella. Kiinteä arvo on turvallinen toistaa, jos viesti saapuu kahdesti.
6. Suorita simuloitu käynnistys ja toista se. Lampun pitäisi pysyä samana. OpenSnooze-sovelluksessa, valitse tämä kohde ja aktivoi **Hoito alkoi** kohdasta **Reaaliaikaiset tapahtumat**. Tarkista lamppu seuraavalla oikealla käyttökerralla.

Jos käytät laitetta myös päiväunia varten, lisää ilta-ajan ehto lamppusi virtausasetuksiin.

<a name="nightly-log"></a>

## Yökohtainen loki

Käytä n8n-ohjelmaa, jotta jokaiselle raportointipäivälle on vain yksi rivi. Tämä esimerkki olettaa yhden laitteen. Eri laitteista tulevat raportit, joilla on sama päivämäärä, voivat korvata toisiaan. Valitse yksityinen [n8n -projekti](https://docs.n8n.io/data/data-tables/) -ryhmä, jonka jäsenet voivat nähdä tietosi.

<img src="Images/nightlyLog.png" width="384" alt="Yksi merkintä päivämäärältä 21. joulukuuta näyttää ajan 6 tuntia 30 minuuttia, mutta n8n-ohjelmassa se on tallennettu 6,5 tunniksi.">

1. [Konfiguroi mukana tuleva n8n-työnkulku](SmartHome.md#n8n) ja tarkista yhteys. Tässä projektissa luo taulukko, jossa on tekstikenttä nimeltä `night` ja numeerinen kenttä nimeltä `hours`.
2. Yhdistä [Filter](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.filter/) laitteen **Night saved** [säännöllinen tuloste](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.respondtowebhook/)-liitäntään. Käytä Boolen ehtoa ja vaadi, että seuraava lauseke on tosi. Tämä sulkee pois testit ja puuttuvat käyttökerrat, säilyttäen kuitenkin raportoidun nollan.

   ```js
   {{ $json.body.simulated !== true && !!$json.body.date && typeof $json.body.usage_minutes === 'number' }}
   ```

3. Yhdistä suodatin [Tietotaulukko-elementti](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.datatable/rows/)-kohtaan. Valitse **Row → Upsert** ja luomasi taulukko. Vastaa `night`:n arvo `{{ $json.body.date }}`:n arvoon. Määritä `night` samaksi arvoksi ja `hours` arvo `{{ $json.body.usage_minutes / 60 }}`:lle. Julkaise työnkulku.
4. Tallennetussa OpenSnooze-kohteessa, lähetä **Testitapahtumat → Täytetty yö**. Taulukon pitäisi pysyä tyhjänä. Valitse sitten kohdasta **Yökohtaiset tulokset** vain **Käyttöaika**. Napauta **Tarkista ja lähetä viimeisin yö**, tarkista päivämäärä ja kohde, ja lähetä varsinainen raportti, kun olet valmis.
5. Tarkista taulukosta päivämäärä ja kellonaika. Jos lähetät saman raportin uudelleen, sen pitäisi päivittää sama rivi. Jos haluat, että tämä tapahtuu automaattisesti, ota **Lähetä jokaisen tallennuksen jälkeen** käyttöön.

Osittainen yö voi muuttua seuraavassa tallennuskerralla. Jotta tallennetaan vain kokonaiset raportit, lisää `&& $json.body.partial === false` suodatuslausekkeeseen. Tarkista taulukko itse, koska työnkulku reagoi ennen rivin kirjoittamista.

<a name="mqtt-dashboard"></a>

## MQTT-käyttöliittymä

Käytä tätä, jos kojelautasi pystyy lukemaan JSON-dataa MQTT-välittäjältä.

<img src="Images/mqtt.png" width="384" alt="Valitse käyttöaika, tarkista ja lähetä viimeisin yödata, ja tarkista sitten sama kesto kojelaudalta.">

1. Kohdassa **Asetukset → Älykoti → MQTT** syötä välittäjän osoite ja siihen liittyvä tili, ja napauta sitten **Tallenna yhteys**. Käytä välittäjän TLS-porttia kohdassa `mqtts://`.
2. Avaa tallennettu kohde ja laajenna **MQTT yksityiskohdat**. Kopioi aihe, joka päättyy `/#`. Anna sovellukselle lupa julkaista siihen kanavaan ja anna kojelautasi lupa lukea sitä.
3. Käynnistä ensin kojelauta-sovellus. Lähetä **Testitapahtumat → Yhteystesti** ja etsi `test` aiheesta, joka päättyy `/test`. Välittäjä ei säilytä näitä viestejä myöhempiä käyttäjiä varten.
4. Käyttöliittymässäsi, korvaa viimeinen `/#` tekstillä `/night`. Näytä raportin `date`, `usage_minutes` ja `partial` -liput. Jätä viestit huomiotta, jos `simulated` on tosi. Näytä viiva, jos lukema puuttuu.
5. OpenSnooze-sovelluksessa, valitse **Käyttöaika**, poista tarpeettomat tiedot ja napauta **Tarkista ja lähetä viimeisin yö**. Tarkista päivämäärä ja arvo kojelaudalta ennen kuin otat toiminnon käyttöön **Lähetä jokaisen tallennuksen jälkeen**.

Jos haluat käyttää jatkuvaa hoito-ohjelmaa, tilaa se osoitteesta `/session` ja aktivoi kaksi istuntojen vaihtoa. Lisätietoja ja muita vaihtoehtoja löytyy kohdista [viestikentät](SmartHome.md#message-format) ja [MQTT-automaattinen konfigurointi](SmartHome.md#mqtt-and-home-assistant-discovery).

[Kaikki oppaat](README.md)

---

<p align="center">
  <a href="../../../Guides/Workflows.md">English</a>&nbsp; <a href="../../bg/Guides/Workflows.md">Български</a>&nbsp; <a href="../../de/Guides/Workflows.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Workflows.md">Español</a>&nbsp; <a href="../../fr/Guides/Workflows.md">Français</a>&nbsp; <a href="../../it/Guides/Workflows.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Workflows.md">日本語</a><br>
  <a href="../../ko/Guides/Workflows.md">한국어</a>&nbsp; <a href="../../pt/Guides/Workflows.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Workflows.md">Русский</a>&nbsp; <strong>Suomi</strong>&nbsp; <a href="../../uk/Guides/Workflows.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Workflows.md">简体中文</a>
</p>
