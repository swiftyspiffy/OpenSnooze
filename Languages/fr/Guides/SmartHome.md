# Connexions avec la maison intelligente

[Tous les guides](README.md) · [Home Assistant](#local-home-assistant-integration) · [MQTT](#mqtt-and-home-assistant-discovery) · [Webhooks](#other-webhooks) · [Événements de test](#test-events) · [Format du message](#message-format)

<a name="set-up-a-destination"></a>

## Configurer une destination

> [!IMPORTANT]
> **Utilisation de Tailscale avec Home Assistant ?** L'application Home Assistant peut fonctionner même lorsque les mises à jour d'OpenSnooze sont bloquées. Ouvrez **Réglages → Appareils et services → OpenSnooze → roue dentée à côté de votre appareil → Autoriser les appareils Tailscale**. Sélectionnez **Associer et vérifier la connexion** pour approuver votre iPhone ou iPad sans avoir à rechercher son adresse IP. [Suivez les étapes](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing).

**Réinstallation ?** Une nouvelle installation interrompt l'envoi automatique des données et la surveillance AirSense, même si l'appairage ou les destinations restent enregistrés dans l'application. Vérifiez chaque destination et activez les événements que vous souhaitez. Une mise à jour normale conserve vos préférences.

**Vous passez d'une connexion HTTP locale ?** [Mettre à jour la destination](HomeAssistant.md#secure-address) Avant de vous fier à vos routines matinales ou nocturnes. Chaque webhook nécessite désormais HTTPS, et les serveurs (brokers) exigent MQTTS.

Choisissez **Réglages → Maison connectée** ou **Aide et commentaires → Maison connectée** sur l'écran de bienvenue. Ajoutez autant de destinations que nécessaire. Sélectionnez chacune d'elles pour choisir ses propres événements et relevés. Utilisez **Modifier le nom ou l'adresse** pour la renommer ou remplacer le récepteur. Le renommage conserve les mises à jour en attente. Modifier l'adresse ou les identifiants efface les mises à jour en attente et conserve vos préférences de partage. Modifier un broker MQTT nécessite de saisir à nouveau ses identifiants. Commencez par **Home Assistant** pour une routine, **MQTT** pour les capteurs du tableau de bord, ou **Autres connexions Web** pour un récepteur JSON. Aucun appairage Bluetooth ni intégration personnalisée n'est requis.

1. Enregistrez la destination. L'envoi automatique est désactivé par défaut. **Événements de test → Test de connexion** envoie un test simple sans données. Vérifiez d'abord les actions de réception.
2. Sélectionnez l'utilisation, l'AHI (indice de gravité de l'apnée du sommeil), les fuites, le score ou le nombre de masques. **Revoir et envoyer la dernière nuit** affiche la destination et les valeurs avant l'envoi. La bibliothèque de modèles reste stockée sur l'appareil.
3. Facultativement, activez **Envoyer après chaque enregistrement**. Vous pouvez ignorer les envois manuels individuels lors de la revue de l'importation. AirSense enregistre automatiquement les envois sans demande de confirmation. Cela publie la date de rapport la plus récente avec les données dans le rapport enregistré, y compris lors de l'enregistrement d'une importation manuelle de données antérieures. Il ignore les jours provisoires vides et n'envoie rien si toutes les mesures sélectionnées sont manquantes. Le dernier résultat automatique identique est supprimé. Un résultat modifié peut être renvoyé.
4. **Séance commencée** et **Séance terminée** fonctionnent indépendamment des paramètres de notification. Ils nécessitent une surveillance en temps réel dans AirSense 11 ou HMS-CPAP. La première observation : une déconnexion et une reconnexion ne déclenchent pas d'événements. Un iPhone qui est hors ligne ou suspendu peut ne pas enregistrer un changement. Les résultats sont automatiquement retentés pendant un maximum de 24 heures, et les événements de session pendant 90 secondes. Les nouveaux changements de session remplacent les anciens. La transmission dépend de l'autorisation accordée par iOS pour l'exécution. Utilisez ces événements uniquement pour des routines simplifiées.

## Appareils, filtres de réveil et historique des livraisons

- [Sélectionnez simplement votre appareil domestique](HomeAssistant.md#keep-home-routines-off-when-traveling) sous **Maison connectée → Destination → Appareils**. Vous pouvez autoriser les démarrages et les arrêts séparément. Activez chaque événement à l'endroit souhaité, puis choisissez les appareils qui peuvent l'envoyer. Lorsque le filtrage est activé, une vue combinée ne peut pas être envoyée manuellement. Enregistrez un premier rapport pour rendre un appareil importé sélectionnable. Les sessions HMS en direct disposent d'une source unique et distincte.
- Les destinations existantes ne transmettent pas les identifiants des appareils tant que vous n'avez pas donné votre consentement. Les sources sélectionnées envoient un identifiant aléatoire spécifique à la destination `machine_id` et un `machine_type`. Le [Intégration avec Home Assistant](https://github.com/swiftyspiffy/hass-opensnooze) peut créer des appareils distincts à partir d'événements réels. Les sujets MQTT restent inchangés. Les récepteurs peuvent utiliser ces champs pour créer des branches. La modification d'une adresse fait tourner les identifiants. Le changement des options de partage efface les transmissions en attente pour cette destination.
- **Filtre de réveil** Facultativement, limite **Séance terminée** à une fenêtre de temps locale et à une durée de session observée. Utilisez un récepteur dédié pour les routines matinales si un autre récepteur a besoin de chaque arrêt. Le filtrage d'un arrêt peut laisser actif un capteur de démarrage/arrêt associé. Vous pouvez appliquer un filtre similaire de manière indépendante à une alerte de fin de session ou à un résumé différé.
- **Autoriser une pause de** s'applique à chaque alerte et destination. La reprise en temps normal annule l'arrêt en cours. Un arrêt confirmé utilise l'heure de réveil initiale. Un retard nécessite une nouvelle lecture et peut être manqué pendant la suspension. Laissez cette option sur **Sans délai** pour les événements immédiats.
- **Maison connectée → Simulateur d'automatisation** Affiche un aperçu de ce qu'OpenSnooze enverrait pour une nuit enregistrée, en utilisant vos paramètres actuels. Aucun événement n'est envoyé. Il suppose une surveillance continue et une sauvegarde après la thérapie. Home Assistant et d'autres récepteurs appliquent leurs propres règles séparément.
- **Maison connectée → Historique de l'automatisation** affiche les modifications récentes des sessions, les envois ignorés, les tentatives, les nouvelles tentatives et les résultats. Utilisez les filtres pour affiner la recherche et résoudre les problèmes. Un accusé de réception confirme la livraison. Vérifiez la trace du destinataire pour connaître l'action réelle effectuée.

<a name="test-events"></a>

## Événements de test

Ouvrez une destination enregistrée, appuyez sur **Événements de test**, puis choisissez un exemple et consultez sa destination et ses relevés. Appuyez sur **Envoyer l'événement de test** pour l'envoyer une seule fois. Vous pouvez effectuer un test de connexion, vous connecter ou vous déconnecter, démarrer ou arrêter une session, envoyer une capture instantanée en direct, ou envoyer une partie de la nuit, une nuit complète ou une nuit avec une fuite totale. Les exemples de nuit utilisent la date d'hier. Les exemples utilisent des relevés fictifs, même lorsque le partage est désactivé. Ils ne lisent jamais vos rapports, n'enregistrent jamais une nuit, ne modifient jamais vos paramètres, et n'ajoutent jamais rien à la file d'attente hors ligne.

**Les tests peuvent déclencher des actions réelles et modifier les valeurs des capteurs.** Utilisez une destination de test distincte si vous souhaitez protéger l'historique existant. Le message utilise le nom d'événement et le sujet MQTT standard, avec `simulated: true` et un nouvel identifiant d'événement. Les automatisations via webhook peuvent filtrer en fonction de cet indicateur. L'intégration actuelle de Home Assistant traite les exemples comme des événements réels. Essayez d'utiliser la fonction pendant une partie de la nuit avant de l'utiliser pendant toute la nuit, car Home Assistant ignore les nuits plus anciennes et ne prend pas en compte les mises à jour partielles pour une date complète. Vérifiez les capteurs ou la trace d'automatisation du récepteur pour confirmer ce qui a été exécuté.

<a name="home-assistant-webhooks"></a>

## Hooks web pour Home Assistant

Créez une automatisation avec [Webhook trigger](https://www.home-assistant.io/triggers/webhook/), laissez les options POST et accès local activées, puis collez l'URL HTTPS complète de cette automatisation dans OpenSnooze. Chaque identifiant de webhook appartient à une seule automatisation. Utilisez `trigger.json.event_type` pour choisir les actions. Vérifiez le suivi de l'automatisation après les tests. Les automatisations directes peuvent renvoyer un code HTTP 200 même lorsqu'elles sont en cours d'exécution, comme Home Assistant le fait pour un webhook bloqué ou inconnu. OpenSnooze affiche **Livraison non confirmée** et ne retentera pas automatiquement cette réponse.

Pour un récepteur préconfiguré, utilisez [HomeAssistant.yaml](../../../Examples/HomeAssistant.yaml) dans **Modifier en YAML** sur une nouvelle automatisation. Remplacez le placeholder par un identifiant privé généré aléatoirement avant de sauvegarder. Un test génère une notification Home Assistant. Les autres messages déclenchent l'événement local `opensnooze_data`. Dans une deuxième automatisation, utilisez un déclencheur d'événement pour `opensnooze_data` avec les données de l'événement `{"type":"session_started"}`, par exemple pour diminuer l'intensité d'une lumière. Les résultats de la nuit sont disponibles sous `trigger.event.data.result`.

<a name="local-home-assistant-integration"></a>

## Intégration locale avec Home Assistant

L'application [OpenSnooze intégration](https://github.com/swiftyspiffy/hass-opensnooze) crée un webhook local, ainsi que des entités "appareil", "événement", des capteurs binaires pour la thérapie et la connectivité, des lectures en direct et des capteurs nocturnes. Il n'est pas nécessaire d'établir une deuxième connexion Bluetooth.

**Vous avez manqué une nuit ?** Avec la version 0.4.0 ou ultérieure, sélectionnez **Rejouer la nuit précédente** sur votre destination enregistrée. [Enregistrez les sessions et ajoutez-les à votre calendrier, ou lancez immédiatement les routines en direct](HomeAssistant.md#recover-a-missed-night). La relecture des événements en direct est désactivée par défaut. Si vous l'activez, vous devez confirmer la relecture.

L'intégration confirme les mises à jour acceptées avec le code HTTP 204. Si vous voyez **Livraison non confirmée** ou [Vérifiez la connexion, ainsi que les options Tailscale et Home Assistant Link](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing) avant de renvoyer les données, veuillez vérifier.

Si vous connectez l'appareil pour la première fois, [Installez l'intégration](https://github.com/swiftyspiffy/hass-opensnooze#install) configurez-le d'abord dans Home Assistant.

1. Dans Home Assistant, ouvrez **Réglages → Appareils et services → OpenSnooze**. Sélectionnez l'icône en forme d'engrenage à côté de votre iPhone ou iPad, puis **Afficher le code de jumelage**. Le code est également affiché lors de la configuration initiale. La version 0.3.0 de l'intégration ajoute des options **Autoriser les appareils Tailscale** et **Home Assistant Cloud (Link)** facultatives dans ce menu.
2. Dans OpenSnooze, ouvrez **Réglages → Maison connectée → Home Assistant → Numéro d'analyse QR**. Dirigez la caméra vers le code affiché sur un autre écran. Si vous effectuez la configuration sur un seul appareil, copiez et collez l'adresse à la place. La numérisation s'effectue sur l'appareil. Seule l'adresse privée est renseignée.
3. Vérifiez la destination, puis appuyez sur **Enregistrer la connexion**. Terminez la configuration dans Home Assistant avant d'envoyer un test. Activez les deux options de bascule pour l'état du traitement. Les modifications de connexion et les lectures en direct ont des options de bascule indépendantes.

La file d'attente hors ligne stocke jusqu'à 64 mises à jour automatiques par destination dans un fichier exclu de la sauvegarde, accessible après le premier déverrouillage. Chaque tentative de reconnexion conserve son identifiant d'événement. Le partage de connexion envoie le dernier lien connu lorsqu'il est activé et le met à jour lors de nouvelles observations ou après quatre heures de connexion continue. Les tentatives de reconnexion pour les mises à jour de connexion durent jusqu'à 90 secondes, indépendamment des changements de session. Seul l'état du dernier lien est retenté. Un nouveau processus attend une nouvelle observation Bluetooth. Les envois manuels, les captures instantanées, les tests et la configuration des capteurs ne sont effectués qu'une seule fois. Modifier les options de partage d'une destination ou la supprimer efface sa file d'attente. Un récepteur peut traiter une requête même si la réponse est perdue, il est donc important de supprimer les doublons en fonction de l'identifiant d'événement avant de déclencher des actions.

<a name="mqtt-and-home-assistant-discovery"></a>

## Découverte via MQTT et Home Assistant

Connectez-vous à un serveur sécurisé tel que `mqtts://broker.example.com:8883`. Confirmez le port TLS auprès de l'administrateur du serveur. Utilisez un compte dédié. **MQTT détails** affiche le sujet (topic) aléatoire attribué à cette connexion. Accordez à ce compte uniquement les droits de publication pour ces sujets, et, si nécessaire, son sujet de découverte.

Pour Home Assistant, connectez [Intégration MQTT](https://www.home-assistant.io/integrations/mqtt/) au même broker avec la découverte activée en utilisant le préfixe par défaut. Sélectionnez **Ajouter ou actualiser les capteurs** une seule fois, attendez que l'appareil OpenSnooze apparaisse, puis envoyez une requête "night". Huit capteurs fournissent des informations sur la date, l'état partiel, l'utilisation, l'AHI (indice de risque apnéique), les fuites, la fuite totale, le score et le nombre de masques. Actualisez la découverte après avoir modifié les paramètres en direct ou le partage de connexion pour ajouter les capteurs correspondants. Un [entité d’événement](https://www.home-assistant.io/integrations/event.mqtt/) distinct expose les modifications de session. Les valeurs manquantes deviennent inconnues. Les capteurs expirent après 48 heures sans mise à jour.

- Les résultats utilisent `opensnooze/<channel>/night`, les modifications de session utilisent `opensnooze/<channel>/session`, les captures instantanées en direct utilisent le suffixe "live", les modifications de connexion utilisent le suffixe "connection", et les vérifications de connexion utilisent `opensnooze/<channel>/test`. Les messages utilisent la qualité de service (QoS) 1 sans conservation. Les abonnés doivent être connectés. Les automatisations doivent tolérer les livraisons en double.
- Seule la description de l'appareil, située à `homeassistant/device/opensnooze_<channel>/config`, est conservée. Sélectionnez **Supprimer les capteurs** avant de supprimer la configuration si vous souhaitez que celle-ci soit effacée. Cela ne supprime pas l'historique enregistré par les utilisateurs.

<a name="other-webhooks"></a>

## Autres webhooks

Utilisez un point de terminaison HTTPS JSON POST privé qui renvoie un code HTTP 2xx. Pour [Node-RED](https://cookbook.nodered.org/http/post-json-data-to-a-flow), importez [Node-RED.json](../../../Examples/Node-RED.json), remplacez le chemin d'accès par une valeur aléatoire longue, limitez l'accès au réseau, puis déployez. Les sorties du commutateur sont, dans l'ordre : nuit, démarrage, fin, test, connexion et en direct. Seule la sortie "test" possède un nœud de débogage, qui affiche uniquement le nom de l'événement.

### n8n

1. Importez [n8n.json](../../../Examples/n8n.json). Ouvrez **Recevez OpenSnooze**, remplacez la valeur par défaut dans le chemin par une chaîne aléatoire longue et limitez l'accès aux clients de confiance. Toute personne connaissant une URL de webhook accessible peut l'activer.
2. Publiez le flux de travail. Copiez l'adresse HTTPS [URL de production](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook/) et collez-la dans **Réglages → Maison connectée → Autres connexions Web**. Enregistrez et sélectionnez **Événements de test → Test de connexion**.
3. Connectez vos actions après les étapes **Night saved**, **Séance commencée**, **Séance terminée**, **Connexion modifiée** ou **Mesures en direct**. Laissez **Test reçu** séparé. Lisez les valeurs telles que `$json.body.usage_minutes` à partir de l'entrée et vérifiez que chaque champ optionnel existe. Une réponse réussie confirme uniquement l'acheminement.

Ce flux de travail accepte les six types d'événements de la version 1 et renvoie un code HTTP 400 pour les événements ou versions inconnus. Il désactive la sauvegarde de l'historique d'exécution, mais n8n peut toujours stocker temporairement les corps des requêtes avant [suppression des données d'exécution](https://docs.n8n.io/hosting/scaling/execution-data/). Vérifiez les paramètres de conservation, les sauvegardes et les accès avant d'envoyer des données de santé.

<a name="message-format"></a>

## Format du message

Les deux systèmes de transport utilisent la même version du format JSON. Les données suivantes sont des exemples.

```json
{
  "version": 1, "event_type": "night_saved", "time": "2026-10-19T14:15:00Z",
  "date": "2026-10-18", "partial": false,
  "usage_minutes": 411, "ahi": 1.4, "leak_l_min": 8.5, "score": 93, "mask_count": 3
}
```

`time` indique l’heure de l’événement en UTC et `date` la date du rapport d’origine. L’utilisation correspond à la durée du traitement et l’IAH au nombre d’événements par heure. Pour la fuite totale, `total_leak_l_min` remplace `leak_l_min`. Les valeurs manquantes ou non sélectionnées sont omises. Les changements de séance et les tests de connexion ne transmettent aucune mesure de la nuit. Les envois automatiques et les événements de test incluent un `event_id` unique, également transmis dans l’en-tête HTTP `Idempotency-Key`. Les mises à jour de connexion incluent `connected`. Les messages en direct peuvent inclure `pressure_cm_h2o`, `live_leak_l_min`, `respiratory_rate`, `tidal_volume_ml`, `minute_ventilation_l_min` jusqu’à deux fois par minute.

Les adresses et les identifiants sont stockés dans le trousseau de cet appareil. HTTPS ou MQTTS sont requis, y compris sur les réseaux locaux. Les destinations non chiffrées existantes restent modifiables. La transmission automatique, les tentatives de reconnexion et les tests sont suspendus jusqu'à ce qu'un point de terminaison sécurisé soit fourni. Les webhooks ne suivent pas les redirections. OpenSnooze envoie directement à la destination choisie et exclut les détails du compte, les identifiants matériels, les données brutes et les données HealthKit. La destination peut enregistrer ou conserver les données. Les paramètres de partage persistent lors des modifications des rapports. **Oublier la connexion** arrête les envois futurs et supprime les identifiants enregistrés.

[Tous les guides](README.md)

---

<p align="center">
  <a href="../../../Guides/SmartHome.md">English</a>&nbsp; <a href="../../bg/Guides/SmartHome.md">Български</a>&nbsp; <a href="../../de/Guides/SmartHome.md">Deutsch</a>&nbsp; <a href="../../es/Guides/SmartHome.md">Español</a>&nbsp; <strong>Français</strong>&nbsp; <a href="../../it/Guides/SmartHome.md">Italiano</a>&nbsp; <a href="../../ja/Guides/SmartHome.md">日本語</a><br>
  <a href="../../ko/Guides/SmartHome.md">한국어</a>&nbsp; <a href="../../pt/Guides/SmartHome.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/SmartHome.md">Русский</a>&nbsp; <a href="../../fi/Guides/SmartHome.md">Suomi</a>&nbsp; <a href="../../uk/Guides/SmartHome.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/SmartHome.md">简体中文</a>
</p>
