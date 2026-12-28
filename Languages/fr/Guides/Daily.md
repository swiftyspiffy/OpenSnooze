# Guides pratiques

[Tous les guides](README.md)

<a name="morning-notification"></a>

## Notification du matin

OpenSnooze peut utiliser la fin de la thérapie comme signal de réveil. L'application ne peut pas déterminer si vous êtes éveillé ou si vous faites simplement une pause. Voici comment configurer un message amical qui s'affiche dix minutes après l'arrêt de votre appareil AirSense 11.

<img src="Images/morning.png" width="384" alt="Une fois une session terminée, le système attend pendant dix minutes. La durée et le score sont vérifiés.">

1. [Connectez votre appareil AirSense 11](Machines.md#airsense-11-pairing). Sous **Réglages → Appareils → AirSense 11**, activez **Rester connecté**. Activez également **Enregistrer les nuits automatiquement** si vous souhaitez conserver le rapport dans l'historique.
2. Ouvrez **Réglages → Notifications → Résumé du sommeil**. Choisissez **Après la fin d'une séance de thérapie**, réglez **Attendre** sur **0 heure, 10 minutes** et sélectionnez les jours souhaités.
3. Activez **Afficher mes données** et sélectionnez **Durée**, **Score**, **AHI** ou **Fuite** pour consulter vos résultats. Conservez le titre par défaut pour un message de bienvenue matinal, ou ajoutez vos propres mots. Appuyez sur **Masquer tout** pour masquer les chiffres de votre écran de verrouillage.
4. Appuyez sur **Envoyer cet aperçu comme test**. Autorisez les notifications si on vous le demande. Vérifiez le texte, puis appuyez sur **Activer**. Effectuer un test seul ne modifie pas le programme.

Si vous reprenez le traitement pendant la période d'attente, OpenSnooze annule le résumé en cours de génération. Si vous avez sélectionné des relevés, OpenSnooze demande à l'appareil de les fournir. Si l'appareil est toujours en train de générer le rapport, vous pouvez voir la quantité de traitement que OpenSnooze a enregistré si vous avez sélectionné **Durée**. Laissez la notification dans le Centre de notifications pour permettre aux relevés ultérieurs de la remplacer discrètement.

**Préférez-vous un message instantané ?** Choisissez **Réglages → Notifications → Séance terminée** et rédigez un court message sans utiliser de chiffres. Ne cochez pas cette option si vous souhaitez uniquement recevoir le résumé différé.

**Importer des rapports ?** Sélectionnez **Après avoir enregistré un rapport** dans **Résumé du sommeil**. Le minuteur démarre lorsque vous enregistrez, même si vous importez les données l'après-midi. Vous pouvez choisir un délai de zéro minute.

<a name="scheduled-reports"></a>

## Rapports programmés

<img src="Images/schedule.png" width="384" alt="Un horaire spécifique est sélectionné, avec 8h00 le mardi et le vendredi.">

- **Les mardis et les vendredis matin.** Ouvrez **Réglages → Notifications → Résumé du sommeil → À une heure déterminée**. Définissez **8h00** et appuyez sur les boutons correspondant aux jours jusqu'à ce que seuls mardi et vendredi soient sélectionnés. Activez **Afficher mes données** si vous le souhaitez, choisissez vos paramètres, puis appuyez sur **Activer** ou **Enregistrer les modifications.**.
- **Un résumé hebdomadaire.** Ouvrez **Réglages → Notifications → Bilan sur 7 jours**. Sélectionnez uniquement le lundi, choisissez une heure et activez la fonction. Le récapitulatif affiche les moyennes des relevés effectués au cours des sept derniers jours.

Utilisez **Ajouter un résumé** ou **Ajouter un résumé** pour créer des calendriers distincts pour les jours de semaine et les week-ends, chacun avec ses propres paramètres. Appuyez sur un calendrier pour le modifier ou le supprimer. Une séance sans rapport valide est ignorée.

<a name="equipment-reminders"></a>

## Rappels concernant l'équipement

<img src="Images/supplies.png" width="384" alt="Un rappel programmé pour le dimanche à 9h00 pour vérifier votre masque, votre tuyau et vos consommables.">

1. Ouvrez **Réglages → Notifications → S'occuper des équipements**.
2. Choisissez un jour et une heure, par exemple le dimanche matin. Rédigez un rappel comme : "Vérifier le masque, le tuyau et les accessoires."
3. Essayez **Envoyer cet aperçu comme test**, puis appuyez sur **Activer**.

Si votre rapport importé indique des dates de remplacement futures, ouvrez **Équipement → Dates de remplacement** et appuyez sur **Rappel de date d'échéance** pour la pièce que vous souhaitez. Appuyez sur **Rappel d' annulation** pour arrêter le processus.

<a name="ask-siri"></a>

## Demander à Siri

<img src="Images/siri.png" width="384" alt="Avec les raccourcis activés, dites simplement &quot;Siri, lis ma dernière nuit dans OpenSnooze&quot;.">

1. Enregistrez un rapport réel et ouvrez **Réglages → En un coup d'œil**. Activez **Raccourcis**.
2. Dans un endroit privé, dites "Siri, lis mon dernier enregistrement de nuit dans OpenSnooze". Déverrouillez votre appareil si on vous le demande.
3. Écoutez attentivement la date. Le raccourci affiche les données de la dernière nuit enregistrée à partir de la vue de l'appareil sélectionné. Il ne démarre pas une nouvelle synchronisation.

Pour spécifier un seul nombre, utilisez **Obtenez les dernières mesures nocturnes** dans les raccourcis Apple et choisissez une unité de mesure, par exemple **Temps de traitement en minutes**.

<a name="sleep-stages"></a>

## Phases de sommeil

<img src="Images/stages.png" width="384" alt="Dans cet exemple, une interruption dans le traitement correspond à une période d&#x27;éveil entre deux phases de sommeil profond (Core sleep).">

1. Ouvrez **Nuit** et sélectionnez une date pour laquelle des données de sommeil sont disponibles dans l'application Apple Health.
2. Appuyez sur **Phases de sommeil** et autorisez l'accès en lecture aux données de sommeil si on vous le demande. Si vous avez masqué la carte, ouvrez **Nuit → … → Personnaliser la nuit** et affichez-la à nouveau.
3. Si **Source** apparaît, sélectionnez l'application ou l'appareil que vous souhaitez comparer. Recherchez la ligne **Traitement** à côté des phases de sommeil.

La ligne de traitement doit enregistrer les heures de début et de fin. Un total journalier seul ne permet pas de savoir quand le masque a été utilisé. Si aucun stade n'apparaît, vérifiez la date et les paramètres d'accès au sommeil dans l'application Santé de cet appareil. [Synchronisation proche](Devices.md#sync-iphone--ipad) conserve les données de l'application Santé sur l'appareil d'origine.

## Objectif hebdomadaire

**Historique → Objectif hebdomadaire** Choisissez la durée et le nombre de nuits pour la période de sept jours qui se termine à la date sélectionnée. Les nuits manquantes, partielles, estimées ou superposées restent indéterminées. Votre score et l’objectif du PDF ne changent pas.

<a name="missing-night"></a>

## Nuit manquée

Dans **Réglages → Notifications → Rapport manquant**, choisissez une heure qui se situe après votre heure de réveil habituelle. Appuyez sur le rappel pour vérifier la connexion. La vérification utilise la date d'hier et actualise les rappels de la semaine suivante lorsque vous ouvrez l'application.

Si un rapport manque, comparez **Dernière vérification** et **Dernière nuit enregistrée** pour l’appareil attendu. Touchez **Vérifier à nouveau** pour réessayer.

<img src="Images/missing.png" width="384" alt="Le dernier contact a eu lieu aujourd&#x27;hui, mais la dernière synchronisation date d&#x27;hier. Consultez l&#x27;écran AirSense et recherchez l&#x27;option &quot;Afficher les 14 derniers jours&quot;.">

1. Si vous utilisez plusieurs appareils, sélectionnez **Réglages → Appareils → Afficher les nuits de → Tous les appareils**. Vérifiez les dates autour de celle que vous attendiez. Un rapport de nuit peut indiquer la date à laquelle vous vous êtes couché.
2. Pour AirSense 11, ouvrez **Réglages → Connexion et activité**. Comparez **Dernière connexion** avec **Dernière synchronisation**. Le simple fait d'avoir eu un contact récent ne signifie pas qu'un nouveau rapport a été enregistré. Recherchez **AirSense nuits sauvées** dans **Activité récente**.
3. Avec l'appareil en état de marche et à proximité, ouvrez **Réglages → Appareils → AirSense 11**. Reconnectez-vous si nécessaire, appuyez sur **Lire les 14 derniers jours**, vérifiez les dates et appuyez sur **Enregistrer les nuits**.
4. Si la fonction "nuit" est activée sur votre iPhone mais ne l'est pas sur votre iPad, ouvrez les deux applications à proximité et appuyez sur **Synchroniser maintenant** dans **Réglages → Synchronisation iPhone et iPad**. Laissez l'appareil connecté à l'iPhone.

Pour d'autres appareils, consultez [Vérifiez la méthode d'importation](Machines.md#getting-data-in). Si la nuit n'est toujours pas enregistrée, essayez [Envoyer un retour](Privacy.md#help-and-feedback) en indiquant ce que vous avez déjà essayé. Ne mentionnez pas les informations personnelles ni les résultats de votre sommeil. Vérifiez tous les journaux avant de les envoyer. Pour recevoir une réponse par e-mail, activez **J'aimerais une réponse par courriel** et envoyez un message contenant uniquement du texte.

<a name="appointment-report"></a>

## Rapport de rendez-vous

<img src="Images/appointment.png" width="384" alt="Sélectionnez &quot;30 jours&quot; et définissez la date de fin. Appuyez sur &quot;Rapport&quot;, puis sur &quot;Partager le PDF&quot;.">

1. Si vous avez plusieurs appareils, ouvrez **Réglages → Appareils**. Sélectionnez un appareil ou **Tous les appareils** pour consulter l'historique combiné.
2. Ouvrez **Historique**, sélectionnez **30d** et appuyez sur **Fin** pour choisir la dernière date.
3. À côté de **Nuits enregistrées**, appuyez sur **rapport**. Vérifiez **De**, **À travers** et le nombre de nuits enregistrées. Une plage de 30 jours peut inclure des interruptions.
4. Appuyez sur **Partager le PDF** et choisissez **Enregistrer dans les fichiers** ou un destinataire de confiance.

La première page affiche les moyennes, les données d'utilisation et des graphiques des événements. Les pages suivantes présentent les données pour chaque jour, avec un astérisque indiquant les nuits incomplètes. Ce document PDF contient des informations personnelles. Il s'agit d'un résumé indépendant. Si vous avez besoin d'un rapport de conformité officiel, vérifiez ce que le destinataire accepte.

**Historique → Rapport → Regrouper tous les appareils dans le PDF** Inclut tous les noms des appareils, l’utilisation et les dates manquantes. En cas de chevauchement ou d’horaires manquants, la durée la plus longue est retenue. Une donnée manquante est différente d’un zéro enregistré.

<a name="backup-and-restore"></a>

## Sauvegarde et restauration

<img src="Images/backup.png" width="384" alt="Sauvegarder le rapport sélectionné : format JSON, enregistrement dans les fichiers. Restaurer en important depuis les fichiers. Conserver le fichier en privé.">

1. Si vous avez plusieurs appareils, sélectionnez-en un dans la section **Réglages → Appareils**. Effectuez une sauvegarde de chaque appareil séparément afin de conserver les données originales pour les dates qui se chevauchent.
2. Ouvrez **Réglages → Rapports et fichiers → Exporter et partager → Rapport sélectionné · JSON**. Choisissez **Enregistrer dans les fichiers** et un emplacement privé que vous contrôlez. Répétez l'opération pour chaque appareil, en utilisant des noms de fichiers différents.
3. Sur le nouvel appareil, sélectionnez **Importer depuis Fichiers**. Vérifiez les dates et la machine de destination. Si vous voyez **Envoyer cette nuit vers ma maison connectée**, désactivez-la pour maintenir la confidentialité de la restauration. Appuyez sur **Enregistrer les nuits** pour chaque fichier.
4. Comparez les dates les plus anciennes et les plus récentes avec l'ancien appareil avant de supprimer quoi que ce soit. Configurez les connexions, les rappels et le partage séparément sur le nouvel appareil.

Conservez ces fichiers en privé. Les exportations ne sont pas chiffrées. Un fichier CSV contient les totaux quotidiens, et un fichier PDF est destiné à la lecture. Utilisez le format JSON pour restaurer des rapports détaillés.

---

<p align="center">
  <a href="../../../Guides/Daily.md">English</a>&nbsp; <a href="../../bg/Guides/Daily.md">Български</a>&nbsp; <a href="../../de/Guides/Daily.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Daily.md">Español</a>&nbsp; <strong>Français</strong>&nbsp; <a href="../../it/Guides/Daily.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Daily.md">日本語</a><br>
  <a href="../../ko/Guides/Daily.md">한국어</a>&nbsp; <a href="../../pt/Guides/Daily.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Daily.md">Русский</a>&nbsp; <a href="../../fi/Guides/Daily.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Daily.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Daily.md">简体中文</a>
</p>
