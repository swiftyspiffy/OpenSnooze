# Routines de Home Assistant

[Tous les guides](README.md) · [Ouvrir les stores le matin](#morning-shades) · [Vérifier les portes au coucher](#bedtime-door-check) · [Voyage](#keep-home-routines-off-when-traveling) · [Dépannage](#trace-a-missed-routine)

Ces exemples utilisent le composant **OpenSnooze intégration** dans Home Assistant. Votre téléphone communique avec votre appareil AirSense 11 et informe Home Assistant du début ou de la fin du traitement. Vous pouvez choisir de garder les résultats nocturnes et les mesures en temps réel privés. Pour une automatisation webhook existante, consultez [Hooks web pour Home Assistant](SmartHome.md#home-assistant-webhooks).

<a name="connect-once"></a>

## Connectez-vous une seule fois

Vérifiez que le lien de couplage commence par `https://`. Pour un lien HTTP plus ancien, consultez [Adresse sécurisée](#secure-address).

Si votre téléphone apparaît déjà sous **OpenSnooze** dans Home Assistant et que vous avez une destination enregistrée dans l'application, passez directement aux étapes 2 et 3.

1. Sur votre téléphone, [Associez votre appareil AirSense 11](Machines.md#airsense-11-pairing) et activez **Rester connecté**. Ouvrez **Réglages → Connexion et activité** et recherchez **Écoute des changements de session** avant de vous coucher.
2. Dans Home Assistant, [Installez l'intégration](https://github.com/swiftyspiffy/hass-opensnooze#install) si nécessaire. Ouvrez **Réglages → Appareils et services → Ajouter l'intégration → OpenSnooze**. Avez-vous déjà ajouté votre téléphone ? Sélectionnez l'icône en forme d'engrenage à côté de celui-ci, puis **Afficher le code de jumelage**.
3. Dans OpenSnooze, ouvrez **Réglages → Maison connectée → Home Assistant → Numéro d'analyse QR**. Scannez le code affiché sur un autre écran ou collez l'adresse. Gardez cette information confidentielle. Vérifiez l'adresse, appuyez sur **Enregistrer la connexion** et terminez la configuration dans Home Assistant.
4. Ouvrez votre destination enregistrée dans OpenSnooze. Sous **Événements en direct**, activez **Séance commencée** et **Séance terminée**. Laissez la fonction de session du téléphone **Notifications** désactivée si vous ne souhaitez pas recevoir d'alertes distinctes.
5. Si les routines existantes répondent aux tests, utilisez une entrée OpenSnooze distincte et une destination pour l'entraînement. Choisissez **Événements de test → Test de connexion → Envoyer l'événement de test**. Dans Home Assistant, consultez l'entrée **Mise à jour** du téléphone OpenSnooze. Vérifiez la présence d'un nouvel horodatage et du type d'événement `test`. L'indicateur **connecté** surveille le Bluetooth séparément.

**Testez d'abord avec un message.** Une session simulée peut exécuter des routines réelles. Les deux guides ci-dessous commencent par une vérification de la connexion et une notification.

<a name="secure-address"></a>

## Adresse sécurisée

Si une connexion affiche **En pause**, vos paramètres ne seront pas mis à jour tant que vous n'aurez pas enregistré une adresse sécurisée.

1. Vérifiez le code de couplage dans Home Assistant. Utilisez une adresse HTTPS pour le même serveur Home Assistant, accessible depuis votre téléphone avec un certificat de confiance. Une adresse HTTP locale peut apparaître si Home Assistant n'a pas de URL interne sécurisée configurée.
2. Demandez à la personne qui gère votre serveur son adresse sécurisée. Ne vous contentez pas de modifier les lettres dans l'ancienne URL. Conservez le chemin privé `/api/webhook/…` original, et ne partagez jamais le code avec un autre site.
3. Dans **Réglages → Maison connectée**, choisissez la destination et **Modifier le nom ou l'adresse**. Collez le lien sécurisé complet, vérifiez le nom d'hôte et enregistrez. Modifier l'adresse efface les messages en attente et modifie les identifiants de la machine. Vérifiez toutes les routines qui ciblent une seule machine.
4. Désactivez les actions réelles avant d'utiliser **Événements de test → Test de connexion**. Vérifiez la réception dans Home Assistant, puis réactivez uniquement les routines que vous souhaitez.

<a name="when-home-assistant-opens-but-updates-are-missing"></a>

## Lorsque Home Assistant s'ouvre, mais que les mises à jour sont manquantes

Si OpenSnooze affiche **Livraison non confirmée**, vérifiez si Home Assistant a répondu, mais sans indication de la réception de l'événement. Avant de réessayer, vérifiez l'heure **Mise à jour** de votre téléphone dans Home Assistant. Si vous avez créé vous-même une automatisation via un webhook, consultez son historique au lieu de cela. Il se peut qu'elle ait déjà été exécutée.

**Utilisez-vous Tailscale?** Conservez l'adresse HTTPS actuelle. Sur votre iPhone ou iPad, vous pouvez vous connecter en utilisant un code de six chiffres.

1. Dans Home Assistant, ouvrez **Réglages → Appareils et services → OpenSnooze**. Appuyez sur l'icône en forme d'engrenage à côté de votre appareil. Sélectionnez **Autoriser les appareils Tailscale → Associer et vérifier la connexion**. Laissez cette page ouverte.
2. En moins de trois minutes, ouvrez la destination enregistrée dans l'application OpenSnooze. Appuyez sur **Événements de test → Test de connexion → Envoyer l'événement de test**.
3. Entrez les six chiffres provenant de OpenSnooze dans Home Assistant, puis sélectionnez **Approuver l'appareil**. Envoyez une deuxième vérification et recherchez **Mise à jour** avec le type d'événement `test`.

Si votre application ne affiche pas de code, [Choisissez l'appareil par son nom ou saisissez son adresse](https://github.com/swiftyspiffy/hass-opensnooze#using-tailscale). Home Assistant doit pouvoir voir l'adresse propre de l'appareil. **Vérifier ou supprimer les appareils approuvés** vous permet de désactiver l'accès Tailscale pour un appareil perdu ou remplacé.

**Utilisez-vous Home Assistant Link ?** Si vous avez un abonnement, vous pouvez envoyer des données via Nabu Casa. Dans le menu des paramètres, choisissez **Home Assistant Cloud (Link)**, activez-le et enregistrez. Ouvrez à nouveau le menu des paramètres et choisissez **Afficher le code de jumelage avec le cloud**. Scannez ce code privé dans OpenSnooze et enregistrez. Effectuez un test de connexion. Pour désactiver l'accès au cloud, utilisez le même menu. L'option du réseau domestique reste disponible.

Ces options nécessitent la version 0.3.0 ou ultérieure de l'intégration OpenSnooze.

<a name="recover-a-missed-night"></a>

## Reprendre une nuit manquée

Utilisez une destination compatible avec la version [OpenSnooze intégration](https://github.com/swiftyspiffy/hass-opensnooze) 0.4.0 ou ultérieure. Un webhook d'automatisation direct peut exécuter des actions sur n'importe quel message.

1. Ouvrez **Réglages → Maison connectée**, sélectionnez votre destination Home Assistant et appuyez sur **Rejouer la nuit précédente**.
2. Vérifiez la machine, la date et les heures de début et de fin enregistrées. Appuyez sur **Nuit enregistrée** pour sélectionner une autre date. Seuls les rapports enregistrés avec des intervalles complets sont disponibles.
3. Éteignez **Exécuter les routines en direct maintenant**. Appuyez sur **Enregistrer dans le calendrier** et confirmez. Dans Home Assistant, ouvrez **Calendrier** et sélectionnez **Historique du traitement**. Vous verrez chaque session à sa date d'origine. Votre score, la pression et les autres relevés restent privés.

**Souhaitez-vous que les lumières ou les stores réagissent immédiatement ?** Dans Home Assistant, ouvrez **Réglages → Appareils et services → OpenSnooze**. Appuyez sur l'icône en forme d'engrenage à côté de votre appareil, activez **Autoriser la relecture en direct** et enregistrez. Dans OpenSnooze, vérifiez que les deux événements de session sont activés et que l'appareil est autorisé. Choisissez la nuit, activez **Exécuter les routines en direct maintenant**, appuyez sur **Enregistrer et exécuter les routines** et confirmez. Vérifiez votre environnement au préalable. Les appareils réels peuvent bouger.

OpenSnooze vérifie la session enregistrée par rapport à vos paramètres de partage et de réveil. Home Assistant exécute un démarrage et un arrêt, séparés d'environ une seconde, même pour une nuit avec des interruptions. Home Assistant vérifie l'heure actuelle et enregistre de nouvelles actions immédiatement. Une thérapie active ou des sessions précédemment rejouées peuvent empêcher un nouveau rejeu. Si la transmission est incertaine, vérifiez **Calendrier** et l'automatisation **Suivi** avant de réessayer. L'application ne met jamais en file d'attente un rejeu à exécuter ultérieurement.

<a name="morning-shades"></a>

## Ouvrir les stores le matin

L'indicateur est l'arrêt de la thérapie par l'appareil. Une plage horaire matinale empêche l'ouverture des stores si une pause de 3 heures avec le masque est programmée.

<img src="Images/shades.png" width="384" alt="Lorsque la session se termine entre 6h00 et 13h00, ouvrez les stores de la chambre.">

1. [Connectez-vous une seule fois](#connect-once). Dans Home Assistant, ouvrez **Réglages → Automatismes et scènes → Créer une automatisation → Créer une nouvelle automatisation**.
2. Sous **Quand**, choisissez **Ajouter un déclencheur → Par cible**. Sélectionnez l'entité **Mise à jour** du téléphone OpenSnooze, puis [Événement reçu](https://www.home-assistant.io/triggers/event.received/) et choisissez le type d'événement `test`.
3. Sous **Ensuite, effectuez les opérations suivantes**, ajoutez [Créer une notification persistante](https://www.home-assistant.io/integrations/persistent_notification/) avec le message suivant : "Les stores vont maintenant s'ouvrir." Enregistrez l'automatisation.
4. Envoyez un autre **Test de connexion** depuis OpenSnooze. Recherchez le message dans Home Assistant. Si le message est manquant, [vérifiez l'enregistrement](#trace-a-missed-routine) avant de continuer.
5. Modifiez l'automatisation. Remplacez `test` par **uniquement** `session_ended`. Sous **Et si..**, ajoutez un [Condition temporelle](https://www.home-assistant.io/conditions/time/). Essayez **après 6h00** et **avant 13h00**, ou choisissez une fenêtre qui correspond à vos matins.
6. Laissez la notification en place pendant une matinée pour vérifier le moment de déclenchement. Une fois que cela fonctionne, remplacez cette action par [Ouvrir le couvercle](https://www.home-assistant.io/actions/cover.open_cover/) et sélectionnez **uniquement les stores de la chambre**. Enregistrez.

**Vous vous levez brièvement le matin ?** Dans OpenSnooze, **Réglages → Connexion et activité → Autoriser une pause de → 5 minutes** vous offre un temps de réinitialisation de la thérapie. Ce délai affecte également d'autres routines et alertes de la session. Il nécessite une confirmation supplémentaire de l'appareil, qui peut être retardée ou manquée lorsque le téléphone est verrouillé. Utilisez **Sans délai** pour une réponse la plus rapide.

<a name="bedtime-door-check"></a>

## Vérifier les portes au coucher

Recevez une notification si une serrure ou une porte de garage nécessite une attention particulière, y compris lorsque l'appareil ne peut pas signaler son état. Cette routine vérifie simplement et envoie un message. Elle ne déverrouille jamais une porte et n'actionne jamais une serrure.

<img src="Images/doors.png" width="384" alt="Si la porte de garage est ouverte au démarrage d&#x27;une séance, envoyez un rappel.">

1. [Connectez-vous une seule fois](#connect-once). Créez une **nouvelle** automatisation. Sous **Quand**, choisissez **Ajouter un déclencheur → Par cible**. Sélectionnez l'entité **Mise à jour** du téléphone, puis **Événement reçu** et le type d'événement `test`.
2. Sous **Et si..**, ajoutez **Blocs → Pas**. À l'intérieur de **Pas**, sélectionnez **Blocs → And** une seule fois. Dans ce groupe, ajoutez un [État de la condition](https://www.home-assistant.io/conditions/state/) pour chaque appareil que vous souhaitez vérifier.
   - La porte avant [verrouiller](https://www.home-assistant.io/integrations/lock/) est **Verrouillé**.
   - Le verrou de la porte arrière se trouve à **Verrouillé**.
   - Chaque garage [porte](https://www.home-assistant.io/integrations/cover/) est **Fermé**.
   - Pour vérifier si une porte est physiquement fermée, incluez également le capteur de contact de la porte dans la configuration **Fermé**. Un verrou seul indique la position du pêne.
3. Sous **Ensuite, effectuez les opérations suivantes**, choisissez [Envoyer une notification à votre téléphone](https://companion.home-assistant.io/docs/notifications/notifications-basic/) si vous avez l'application compagnon Home Assistant, ou **Créer une notification persistante** pour un message affiché dans Home Assistant. Essayez le message suivant : "Veuillez vérifier les portes. La confirmation du verrouillage ou de la porte de garage n'a pas été possible."
4. Enregistrez et envoyez un **Test de connexion**. Si tous les états correspondent, le [traçabilité de l'automatisation](https://www.home-assistant.io/docs/automation/testing/) doit s'arrêter à la condition spécifiée. Pour tester l'alerte sans toucher une porte, modifiez temporairement une condition de **Verrouillé** à **Déverrouillé** pendant que cette serrure signale **Verrouillé**. Enregistrez, envoyez une autre vérification et confirmez que la notification arrive.
5. Restaurer **Verrouillé** et modifier le déclencheur de `test` à **uniquement** `session_started`. Enregistrer. Ajoutez une plage horaire pour le soir si vous souhaitez éviter les siestes.

**Pourquoi ces deux groupes ?** [And](https://www.home-assistant.io/conditions/and/) vérifie si chaque appareil signale l'état attendu. [Pas](https://www.home-assistant.io/conditions/not/) inverse cette réponse. Un seul appareil déverrouillé, bloqué, ouvert, inconnu ou indisponible suffit pour déclencher une notification.

Utilisez ceci comme un rappel supplémentaire. Un événement manqué, une lecture de capteur obsolète ou une notification retardée peuvent vous laisser sans information. Le silence ne garantit pas que tout est en ordre.

<a name="keep-home-routines-off-when-traveling"></a>

## Désactivez les routines domestiques lorsque vous voyagez

Choisissez l'appareil qui se trouve dans votre chambre. Cet appareil est compatible avec Home Assistant, MQTT, Node-RED et n8n. Vous pouvez toujours visualiser les deux appareils ensemble dans les sections "Nuit" et "Historique".

<img src="Images/homeOnly.png" width="384" alt="Seuls les appareils sélectionnés sont activés. Seule l&#x27;option &quot;Accueil&quot; est cochée, et l&#x27;option &quot;Voyage&quot; n&#x27;est pas cochée.">

1. Ouvrez **Réglages → Maison connectée**. Appuyez sur la connexion qui gère vos routines domestiques.
2. Appuyez sur **Appareils** et activez **Uniquement des dispositifs sélectionnés**.
3. Sous **Utilisez un seul appareil**, appuyez sur **Appareil de la maison uniquement**. Si vous n'avez pas encore nommé votre appareil, recherchez plutôt son modèle.
4. Vérifiez **Séance commencée** pour l'heure du coucher et **Séance terminée** pour l'heure du réveil. Appuyez sur **Enregistrer**. Les mêmes paramètres d'événement doivent également être activés dans la configuration de la connexion. Répétez l'opération pour chaque connexion domestique.
5. Dans **Maison connectée**, ouvrez **Simulateur d'automatisation**. Sélectionnez une nuit enregistrée depuis votre appareil de voyage. Recherchez **Machines exclues**. Cette prévisualisation n'envoie aucune donnée. **Événements de test** peut déclencher des routines réelles.

Les nouveaux appareils restent désactivés jusqu'à ce que vous les sélectionniez. Ce paramètre est lié à l'appareil, donc si vous emportez l'appareil de la chambre à coucher en voyage, désactivez-le dans cette liste avant de partir. HMS-CPAP regroupe ses sessions en direct sous une seule option. Un modèle Transcend Micro peut uniquement partager les rapports enregistrés.

<a name="trace-a-missed-routine"></a>

## Tracer une routine manquée

Vérifiez ces éléments dans l'ordre pour déterminer où le signal s'est interrompu.

<img src="Images/trace.png" width="384" alt="Recherchez l&#x27;indication &quot;Session terminée&quot;, puis &quot;Mise à jour du système domotique envoyée&quot;. Ensuite, vérifiez l&#x27;automatisation dans Home Assistant.">

1. **OpenSnooze a-t-il détecté cela ?** Dans **Réglages → Connexion et activité → Activité récente**, recherchez **Séance commencée** ou **Séance terminée** à l'heure prévue. Une déconnexion Bluetooth ne compte pas comme un arrêt. Réouvrez OpenSnooze si vous l'avez fait glisser pour le fermer.
2. **Le téléphone l'a-t-il envoyé ?** Recherchez **Mise à jour de la maison intelligente envoyée**, **En attendant d'envoyer** ou **Livraison ratée**. Vérifiez les commutateurs situés sous **Réglages → Maison intelligente →** votre appareil. Un rapport enregistré peut arriver ultérieurement sans nécessiter de relecture d'une session manquée ou d'un changement de paramètre.
3. **Home Assistant l'a-t-il reçu ?** Vérifiez l'heure et le type d'événement affichés sur le téléphone **Mise à jour**. Envoyez une **Test de connexion** si nécessaire. Cela permet de vérifier le chemin d'accès vers Home Assistant. Une routine configurée pour ne réagir qu'aux événements de session doit ignorer cette étape.
4. **Qu'est-ce qui a été exécuté ?** Ouvrez les [trace](https://www.home-assistant.io/docs/automation/testing/) de l'automatisation pour cette période. Vérifiez le téléphone sélectionné, le type d'événement, la plage horaire et chaque condition. Évitez d'exécuter manuellement les actions finales pendant le dépannage des stores motorisés.

[Tous les guides](README.md)

---

<p align="center">
  <a href="../../../Guides/HomeAssistant.md">English</a>&nbsp; <a href="../../bg/Guides/HomeAssistant.md">Български</a>&nbsp; <a href="../../de/Guides/HomeAssistant.md">Deutsch</a>&nbsp; <a href="../../es/Guides/HomeAssistant.md">Español</a>&nbsp; <strong>Français</strong>&nbsp; <a href="../../it/Guides/HomeAssistant.md">Italiano</a>&nbsp; <a href="../../ja/Guides/HomeAssistant.md">日本語</a><br>
  <a href="../../ko/Guides/HomeAssistant.md">한국어</a>&nbsp; <a href="../../pt/Guides/HomeAssistant.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/HomeAssistant.md">Русский</a>&nbsp; <a href="../../fi/Guides/HomeAssistant.md">Suomi</a>&nbsp; <a href="../../uk/Guides/HomeAssistant.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/HomeAssistant.md">简体中文</a>
</p>
