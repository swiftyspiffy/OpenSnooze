# Connecter d’autres outils

[Tous les guides](README.md) · [Node-RED](#bedtime-lamp) · [n8n](#nightly-log) · [MQTT](#mqtt-dashboard)

Chaque destination possède ses propres paramètres dans **Réglages → Maison connectée**. Commencez par désactiver le partage automatique. Sélectionnez uniquement les données que vous souhaitez partager. Gardez les adresses privées et utilisez un récepteur de confiance. Un **Test de connexion** teste le trajet sans envoyer votre rapport. Les autres événements de test utilisent des données fictives, mais peuvent tout de même exécuter des actions réelles.

<a name="bedtime-lamp"></a>

## Lampe de chevet

Utilisez cette option si vous contrôlez déjà une lampe à intensité variable via Node-RED. Vous aurez besoin d'une source de données en temps réel, comme un [AirSense 11 avec Keep connected](Machines.md#airsense-11-pairing). Aucune mesure nocturne n'est nécessaire.

<img src="Images/lamp.png" width="384" alt="Lorsque la session commence, ignorez les événements de test et réglez la luminosité de la lampe à 15 % pour les événements réels.">

1. Importez le fichier [Flux Node-RED](../../../Examples/Node-RED.json). Dans **Choose a private path**, remplacez la valeur par défaut par une valeur aléatoire longue. Restreignez l'accès à votre réseau et déployez l'application.
2. Dans OpenSnooze, sélectionnez **Réglages → Maison connectée → Autres connexions Web**. Collez l'adresse HTTPS complète de ce chemin, nommez-la "Lampe de chevet" et appuyez sur **Enregistrer la connexion**.
3. Ouvrez **Lampe de chevet → Événements de test → Test de connexion → Envoyer l'événement de test**. Recherchez `test` dans la barre latérale de débogage de Node-RED.
4. Dans le flux, connectez la sortie **second** de **Night / Start / End / Test / Connection / Live** à un nœud de débogage temporaire qui affiche uniquement `msg.payload.event_type`. Déployez et envoyez **Événements de test → Séance commencée**. Attendez `session_started`.
5. Remplacez ce nœud temporaire par un [Basculer le nœud](https://nodered.org/docs/user-guide/nodes#switch) qui ne transmet que les messages où `msg.payload.simulated` **is null**. Les événements réels omettent ce champ. Les événements de test le définissent sur `true`. Après le changement, remplacez la charge utile entrante par la commande que votre système de contrôle de l'éclairage attend, par exemple, une luminosité fixe de 15 %. Un niveau fixe est sûr à répéter si un message arrive deux fois.
6. Déployez et répétez le démarrage simulé. La lampe doit rester inchangée. Dans OpenSnooze, activez **Séance commencée** sous **Événements en direct** pour cette destination. Vérifiez la lampe lors de votre prochaine session réelle.

Si vous utilisez également votre appareil pour les siestes, ajoutez une condition de temps "soir" dans le réglage du débit de votre lampe.

<a name="nightly-log"></a>

## Journal de sommeil quotidien

Utilisez n8n pour maintenir une seule ligne par date de rapport. Cet exemple suppose un seul appareil. Les rapports provenant de différents appareils avec la même date peuvent se remplacer les uns les autres. Choisissez un groupe privé [n8n project](https://docs.n8n.io/data/data-tables/) dont les membres peuvent consulter vos données.

<img src="Images/nightlyLog.png" width="384" alt="Une seule entrée, datée du 21 décembre, affiche une durée de 6 heures 30 minutes, qui est convertie en 6,5 heures dans n8n.">

1. [Configure le flux de travail n8n inclus](SmartHome.md#n8n) et vérifiez la connexion. Dans ce projet, créez un tableau de données avec une colonne de texte nommée `night` et une colonne numérique nommée `hours`.
2. Connectez le [Filter](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.filter/) au [production régulière](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.respondtowebhook/) de **Night saved**. Utilisez une condition booléenne et assurez-vous que l'expression suivante est vraie. Cela exclut les tests et les données manquantes, tout en conservant une valeur de zéro signalée.

   ```js
   {{ $json.body.simulated !== true && !!$json.body.date && typeof $json.body.usage_minutes === 'number' }}
   ```

3. Connectez le filtre à un [Nœud "Tableau de données"](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.datatable/rows/). Sélectionnez **Row → Upsert** et le tableau que vous avez créé. Faites correspondre `night` avec `{{ $json.body.date }}`. Associez `night` à cette même valeur et `hours` à `{{ $json.body.usage_minutes / 60 }}`. Publiez le flux de travail.
4. Dans la destination OpenSnooze enregistrée, envoyez **Événements de test → La nuit est terminée**. Le tableau doit rester vide. Ensuite, sous **Résultats quotidiens**, sélectionnez uniquement **Utilisation**. Appuyez sur **Revoir et envoyer la dernière nuit**, vérifiez la date et la destination, et envoyez un rapport réel lorsque vous êtes prêt.
5. Vérifiez le tableau pour connaître la date et les heures. L'envoi du même rapport à nouveau devrait mettre à jour la même ligne. Si vous souhaitez que cela se produise automatiquement, activez **Envoyer après chaque enregistrement**.

Une partie de la nuit peut être modifiée lors de la sauvegarde suivante. Pour enregistrer uniquement les rapports complets, ajoutez `&& $json.body.partial === false` à l'expression de filtre. Vérifiez le tableau lui-même, car le processus réagit avant d'écrire la ligne.

<a name="mqtt-dashboard"></a>

## Tableau de bord MQTT

Utilisez cette option si votre tableau de bord peut lire des données JSON provenant d'un serveur MQTT.

<img src="Images/mqtt.png" width="384" alt="Sélectionnez la durée d&#x27;utilisation, consultez et envoyez les données de la dernière nuit, puis vérifiez la même durée sur le tableau de bord.">

1. Dans **Réglages → Maison connectée → MQTT**, saisissez l'adresse de votre courtier et un compte dédié, puis appuyez sur **Enregistrer la connexion**. Utilisez le port TLS du courtier avec `mqtts://`.
2. Ouvrez le dossier enregistré et développez **MQTT détails**. Copiez le sujet qui se termine par `/#`. Accordez à l'application la permission de publier sur ce canal, et accordez à votre tableau de bord la permission de le lire.
3. Démarrez d'abord le client du tableau de bord. Envoyez **Événements de test → Test de connexion** et recherchez `test` sur le sujet qui se termine par `/test`. Le serveur de messages ne conserve pas ces messages pour les clients suivants.
4. Pour votre tableau de bord, remplacez le `/#` final par `/night`. Affichez les indicateurs `date`, `usage_minutes` et `partial` du rapport. Ignorez les messages où `simulated` est vrai. Affichez un tiret si une valeur est manquante.
5. Dans OpenSnooze, sélectionnez **Utilisation**, effacez les champs non désirés et appuyez sur **Revoir et envoyer la dernière nuit**. Vérifiez la date et la valeur sur le tableau de bord avant d'activer **Envoyer après chaque enregistrement**.

Pour une routine personnalisée, abonnez-vous plutôt à `/session` et activez les deux options de bascule de session. Consultez [champs de message](SmartHome.md#message-format) et [Découverte MQTT](SmartHome.md#mqtt-and-home-assistant-discovery) pour plus d'options.

[Tous les guides](README.md)

---

<p align="center">
  <a href="../../../Guides/Workflows.md">English</a>&nbsp; <a href="../../bg/Guides/Workflows.md">Български</a>&nbsp; <a href="../../de/Guides/Workflows.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Workflows.md">Español</a>&nbsp; <strong>Français</strong>&nbsp; <a href="../../it/Guides/Workflows.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Workflows.md">日本語</a><br>
  <a href="../../ko/Guides/Workflows.md">한국어</a>&nbsp; <a href="../../pt/Guides/Workflows.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Workflows.md">Русский</a>&nbsp; <a href="../../fi/Guides/Workflows.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Workflows.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Workflows.md">简体中文</a>
</p>
