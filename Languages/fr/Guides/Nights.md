# Votre rapport de la nuit

[Tous les guides](README.md) · [Lisez une nuit](#reading-a-night) · [Score](#opensnooze-estimate) · [Journal et équipement](#journal-and-equipment) · [Mode nuit](#bedside-mode) · [Notifications](#notifications)

<a name="reading-a-night"></a>

## Lecture d'une nuit

Faites glisser votre doigt sur le tableau de résultats ou utilisez les flèches de date pour passer d'une nuit enregistrée à l'autre. Appuyez sur la date pour afficher le calendrier. Les cercles indiquent les scores sur 100. Si le rapport ne contient pas de scores, les tuiles affichent la durée du traitement. Appuyez sur le score pour voir sa répartition. Le ciel affiche l'heure locale de votre appareil.

Appuyez sur le score pour obtenir une analyse animée lorsque les quatre composants sont disponibles. De petits graphiques à côté des quatre mesures couvrent sept dates de rapport, laissant des espaces pour les relevés manquants. Les tuiles du calendrier utilisent un contour pointillé pour les nuits partielles, des dates ternes et non marquées pour les rapports manquants, et un avion pour indiquer l'utilisation d'un appareil de voyage. Un avion indique que la source était un AirMini ou un Transcend Micro, même si vous étiez à la maison.

Appuyez sur **Qu'est-ce qui a changé?** pour une nuit terminée afin de la comparer avec jusqu'à 30 nuits précédentes. Chaque mesure nécessite au moins cinq nuits antérieures avec cette valeur. La plage ombragée dans l'historique représente la moitié centrale de vos propres mesures. Une ligne continue apparaît lorsque ces valeurs correspondent. Cette plage décrit votre historique et ne définit pas d'objectif de traitement.

Faites glisser **Chronologie de la nuit** ou appuyez **Événement suivant** pour voir ce qui s'est passé à ce moment-là. Les données enregistrées et les phases de sommeil disponibles suivent le même repère temporel. Ouvrez **Comparer les mesures de la nuit** ou **Phases de sommeil** et faites glisser votre doigt sur un graphique pour aligner les mesures. Les comparaisons de phases nécessitent l'accès à Apple Health. Les données nécessitent des échantillons horodatés provenant d'une importation ou d'un appareil AirSense avec les options **Mesures en direct** et **Enregistrer les graphiques de la nuit** activées. Les moyennes quotidiennes seules ne suffisent pas pour créer une chronologie. Les dates proviennent du rapport d’origine. Les heures sont affichées dans le fuseau horaire de votre appareil.

**Détails de la nuit** affiche jusqu'à trois informations importantes. Pour AirSense 11, il s'agit généralement de la fréquence respiratoire moyenne, des fuites du masque et de la pression du masque, lorsque ces données sont disponibles. Le score d'étanchéité du masque utilise toujours le 95e percentile des fuites. Appuyez sur la carte pour afficher les minutes de traitement par heure, disponibles en direct ou à partir de données importées, ainsi que la liste complète des mesures. Seules les sessions dont les heures de début et de fin sont connues contribuent au graphique horaire.

Ouvrez **Nuit → … → Comparer les nuits** et appuyez sur la date souhaitée pour la modifier. **Personnaliser la nuit** vous permet de faire glisser les cartes pour les organiser, ou d'appuyer sur une carte pour l'épingler ou la masquer. La mise en page est conservée sur cet appareil. **Jalons** affiche les récompenses obtenues grâce aux nuits complètes enregistrées dans l'historique de l'appareil sélectionné, ainsi que les jalons importés. OpenSnooze conserve les dates, crée ses propres titres et descriptions, et utilise un message général pour les jalons qu'elle ne reconnaît pas. Cela s'applique également aux historiques enregistrés et aux nouvelles exportations. Une "nuit de voyage" désigne une nuit enregistrée sur un appareil Transcend Micro ou AirMini. Vous pouvez consulter les 16 récompenses de l’application pour un seul appareil ou pour tous, sans modifier la sélection de l’écran « Nuit ».

Sur l'iPad, une large fenêtre affiche le calendrier à côté du rapport. Utilisez les touches Cmd + Flèche Gauche et Cmd + Flèche Droite pour naviguer entre les nuits. L'historique offre plus d'espace pour les graphiques, et les sections Paramètres et Équipement utilisent deux colonnes lorsqu'elles le permettent. Les fenêtres étroites reprennent un affichage en une seule colonne. Pour synchroniser l'historique entre les deux appareils, activez la synchronisation locale ou transférez une sauvegarde OpenSnooze au format JSON. Chaque appareil conserve sa propre copie.

**Réglages → Personnaliser la nuit → Chiffres uniquement**

Affiche l’utilisation, les événements et les fuites. Vos étapes restent dans l’historique. **Rétablir ma disposition**

Touchez **Événements / h** pour voir le nombre d’événements par type ou **Fuite** pour examiner la courbe autour du maximum. La rubrique **Détails de la nuit** indique la moyenne et les valeurs extrêmes des mesures de pression disponibles.

**Explorer les graphiques → Partager le graphique** · **Historique → Partager le graphique**

Seule cette image sera partagée. Les dates, noms d’appareils et notes sont exclus.

<a name="opensnooze-estimate"></a>

## Estimation OpenSnooze

Le **Estimation OpenSnooze** est notre propre score, calculé sur une échelle de 100. OpenSnooze calcule ce score sur votre appareil, pour les rapports AirSense 11 Bluetooth nouveaux ou précédemment enregistrés. Appuyez sur le score affiché sur l'écran "Nuit" pour voir comment les quatre mesures contribuent à ce score. Les scores fournis par d'autres applications peuvent différer et conservent leurs étiquettes de source d'origine.

| Mesure | points |
| --- | --- |
| Utilisation | Moins de 60 minutes donnent 0 point. Sinon, divisez le nombre de minutes par 6 et arrondissez à l’entier le plus proche (0,5 vers le haut). Maximum de 70 points. |
| 95e percentile de fuite | En dessous de 17 L/min, vous obtenez 20 points. Retirez 1 point à 17 L/min, puis 1 point par tranche de 2 L/min supplémentaires, jusqu’à 0 à 55 L/min. |
| Événements / h | Partez de 5 points et retirez 1 point à chaque seuil atteint (7, 10, 13, 16 et 19). |
| Nombre de mises en place et de retraits du masque | 1–2 → 5 · 3 → 4 · 4 → 3 · 5 → 1 · 6+ → 0 |

Une journée vide qui est toujours en cours est ignorée si une nuit précédente est disponible. Une journée de non-utilisation complète donne un score de 0. Une nuit avec utilisation nécessite les quatre mesures. OpenSnooze conserve les scores fournis et laisse les rapports incompatibles, y compris les données de fuite totale et les sessions combinées, sans score. L'estimation suit vos préférences existantes pour les widgets, les notifications, la fonctionnalité "Watch" et le partage avec la maison intelligente. Le chargement des nuits antérieures ne les renvoie pas.

Sur l'écran "Nuit" et dans l'historique, le cercle se remplit proportionnellement au score. La lune passe d'un croissant violet à bleu à 80, à vert menthe à 90 et à pêche à 97. OpenSnooze affiche une lune dorée complète pour un score de 100. L'animation respecte le paramètre "Réduire les animations". Les nuits incomplètes utilisent une formulation provisoire. Un indice AHI supérieur à 5 ou une fuite de masque au 95e percentile d'au moins 24 L/min invite à examiner de plus près la valeur correspondante. La règle de fuite exclut la fuite totale. Le score décrit la thérapie enregistrée et ne peut pas mesurer la qualité du sommeil.

<a name="journal-and-equipment"></a>

## Journal et équipement

- **Nuit → … → Journal de sommeil** Permet de sauvegarder les étiquettes et une note pour la date choisie, et ce, sur différents appareils. Dans **Historique → Journal & comparaisons**, sélectionnez une étiquette pour comparer les nuits de traitement terminées avec d'autres entrées du journal. Les dates non enregistrées sont exclues.
- **Équipement → Log & pièces de rechange de l'équipement** Enregistre la première utilisation et les remplacements effectués par l'appareil. Entrez la date indiquée sur le premier rapport concernant cette pièce. L'utilisation compte toutes les minutes enregistrées par cet appareil depuis le dernier remplacement, y compris les nuits incomplètes. Développez la section et appuyez sur une date pour comparer jusqu'à 14 nuits de traitement complètes avant et après cette date. La date de changement est comptabilisée comme étant "après". Vous pouvez également comparer n'importe quelle date figurant dans l'historique.
- Développez une section et appuyez sur **Épargne et objectif d'utilisation** pour compter les pièces de rechange dont vous disposez. Choisissez **Notifier en cas de faiblesse** pour définir un rappel à votre niveau préféré. Lorsque vous enregistrez un remplacement, laissez **Prends une de mes pièces de rechange** activé si vous en avez utilisé un. Entrer la même date deux fois ne consomme qu'une seule pièce de rechange.
- Le journal de bord et le registre des équipements sont stockés sur cet appareil dans un fichier protégé, et ne sont pas inclus dans les sauvegardes, les exportations de rapports, les commentaires ni la synchronisation locale. La suppression de tous les rapports efface les deux. La suppression d'un appareil supprime ses composants, mais conserve les entrées du journal partagées.

- **Journal de sommeil → Nom du masque** · **Équipement → Comparer les masques** Indiquez le masque utilisé dans chaque entrée du journal. Seules les nuits complètes et sans conflit de cet historique comptent. Les écarts ne prouvent pas de lien causal.
- **Historique → Journal & comparaisons → Repos et traitement** Comparez les moyennes des 90 derniers jours du rapport selon votre évaluation du matin. Seules les nuits complètes et évaluées comptent. Les écarts ne prouvent pas de lien causal. **Inclure le sommeil d’Apple Santé**

<a name="bedside-mode"></a>

## Mode nuit

<img src="Images/bedside.png" width="384" alt="Une horloge faiblement éclairée affiche 10h30, et la fonction &quot;Maintenir l&#x27;écran allumé&quot; est activée.">

1. [Connectez votre appareil AirSense 11](Machines.md#airsense-11-pairing) et allumez **Rester connecté**.
2. Ouvrez **Nuit → … → Mode nuit** ou **Réglages → Connexion et activité → Mode nuit**. Appuyez sur le nom affiché à l'écran et choisissez **Une horloge silencieuse** pour un fond noir.
3. Appuyez sur le symbole du soleil pour modifier la luminosité. Activez **Garder l’écran allumé** et laissez le mode "Chevet" activé. OpenSnooze se souvient de la configuration de cet appareil et maintient l'écran allumé pendant que le traitement est en cours.

**Sur iPhone Duo** Placez le téléphone dans une tente, avec l'écran externe orienté vers vous. Autorisez la rotation en mode paysage. L'horloge, la durée de la session et l'état de la connexion apparaissent sur un fond noir. Cette disposition actualise l'horloge une fois par minute. Appuyez sur l'écran pour afficher les commandes. Pour utiliser votre disposition habituelle, appuyez sur le nom de l'écran et désactivez **Mode de tente dans le paysage**. Cette option s'applique également au mode paysage compact sur d'autres iPhones.

Ouvrez **Réglages → Personnaliser l'appareil de chevet** ou appuyez sur **Personnaliser** en mode "Chevet". Commencez avec "Moonrise", "Horloge silencieuse", "Lecture en direct" ou "Orbit". Les flèches permettent de changer de design. Appuyez sur le nom du design pour l'ajouter, le dupliquer, le renommer, le restaurer ou le supprimer. Sous **Disposition**, faites glisser les éléments pour les réorganiser, ou appuyez sur un élément pour le déplacer vers le haut ou le bas et modifier sa taille, son alignement ou sa couleur. Appuyez sur l'aperçu pour voir des données d'exemple en pleine taille. **Enregistrer** conserve vos designs et vos sélections sur cet appareil. **Les lectures** modifie ce qui est affiché. Les données en direct nécessitent toujours l'activation de **Réglages → Connexion et activité → Mesures en direct**.

Pendant la thérapie, les commandes affichées à côté du lit disparaissent après huit secondes. Appuyez sur l'écran pour les faire réapparaître. VoiceOver et Switch Control maintiennent les commandes visibles. L'affichage du ciel utilise l'heure locale pour simuler le crépuscule et affiche une douce lumière matinale. Le fond reste noir. Les deux options sont réglables individuellement pour chaque écran, comme indiqué dans **Personnaliser l'appareil de chevet**.

Lors d'une interruption de la connexion Bluetooth, le mode "Couché" affiche le message indiquant qu'il vérifie le traitement pendant une durée maximale de deux minutes. Si l'appareil confirme la poursuite du traitement pendant cette période, l'horloge conserve l'heure de début initiale. Un intervalle plus long déclenche une nouvelle minuterie lorsque le traitement est détecté à nouveau. La sortie du mode "Couché" ou l'arrêt du traitement libère l'écran. Les fonctions "Écran de verrouillage" et "Mode veille" utilisent un paramètre distinct appelé "Activité en direct".

## Rapports et alertes

**Nuit** affiche la durée du traitement, les scores disponibles et les points des différents paramètres, le nombre d'événements, les intervalles de temps, les mesures et une liste des événements. Les estimations locales, les scores CpapDash et les scores importés de myAir ont des étiquettes distinctes. Les mesures manquantes restent vides. Sélectionnez un signal, puis touchez le graphique pour examiner son échantillon le plus proche. Les graphiques utilisent les données fournies par la source sélectionnée. Par exemple, un fichier récapitulatif ne peut pas fournir une forme d'onde respiratoire. Appuyez sur le score pour afficher la répartition des points, ou sur une métrique pour obtenir une explication, la dernière lecture et un graphique sur 14 jours. Les modifications sont comparées à la nuit précédente, en tenant compte de l'utilisation enregistrée, en ignorant les jours sans données et les mesures incompatibles. La lune et les étoiles bougent pendant que l'application est active, sauf si la fonction "Réduire le mouvement" est activée.

**Phases de sommeil** affiche un aperçu lorsque Apple Health fournit des données de sommeil. Appuyez pour vous connecter, modifier la source ou comparer avec les séances de thérapie enregistrées. Cette vue en lecture seule commence à midi local dans la zone horaire de rapport, sélectionne une seule source à la fois et compte les périodes de sommeil qui se chevauchent une seule fois. Elle exclut les entrées relatives au temps passé au lit et ne comprend pas les données de Health dans les exportations.

**Historique** comprend un calendrier, une liste, des comparaisons sur 7, 30, 90 ou 365 jours, et un fichier PDF pour la période sélectionnée. Les moyennes incluent uniquement les nuits pour lesquelles cette mesure a été enregistrée. Les tendances des données sont calculées en faisant la moyenne des échantillons pour chaque nuit, puis en effectuant une moyenne sur toutes les nuits. Aucune interpolation n'est utilisée pour combler les nuits manquantes. Les séries et les réalisations apparaissent lorsque les données correspondantes sont disponibles.

Les lignes discontinues fournissent un contexte. [Guide de référence pour l'étude du sommeil chez l'adulte](https://pmc.ncbi.nlm.nih.gov/articles/PMC10359192/) représente 5 événements par heure. [Références concernant les fuites involontaires sur les appareils CPAP ResMed](https://pmc.ncbi.nlm.nih.gov/articles/PMC5447296/) s'applique au 95e percentile nocturne pour les masques nasaux et les masques à pleine couverture faciale. Le débit total de fuite inclut le débit de la valve et utilise la moyenne propre de l'utilisateur. Les lignes indiquant l'utilisation et l'activation/désactivation du masque expliquent les règles de notation estimées, le cas échéant. Ces comparaisons ne définissent pas les objectifs de traitement individuels.

### Notifications

Ouvrez **Réglages → Notifications** ou **Aide et commentaires → Notifications** sur l'écran d'accueil. Chaque alerte est facultative. Choisissez-en une, modifiez le titre, le message et le son, puis appuyez sur **Activer**. **Envoyer cet aperçu comme test** envoie un test unique sans activer la planification. Toute personne pouvant voir les aperçus de l'écran de verrouillage peut voir le message et les chiffres. Les nouvelles alertes conservent les résultats privés. Activez **Afficher mes données** pour choisir les données à afficher, ou désactivez-la pour omettre les dates et les chiffres. Les sélections existantes sont conservées. Vérifiez également votre texte personnalisé.

- **Ajouter un résumé** et **Ajouter un résumé** vous permettent de configurer jusqu'à quatre programmes supplémentaires, chacun avec des jours, des horaires, des messages, des paramètres de lecture et des sons distincts. Ouvrez un programme supplémentaire pour le modifier ou le supprimer.
- **Rapport manquant** Vérifiez la date de rapport d'hier dans la vue sélectionnée. Choisissez une heure après votre heure de réveil habituelle. Appuyez sur le rappel concernant le statut de la connexion, puis sur **Connecter ou récupérer les nuits** pour consulter l'historique de votre appareil AirSense. Les rappels sont programmés une semaine à l'avance et sont mis à jour chaque fois que vous ouvrez l'application et enregistrez les rapports.
- **Résumé du sommeil** peut être programmée pour une heure locale chaque jour ou les jours sélectionnés. Par exemple, choisissez le mardi et le vendredi à 8h00. Le résumé suivant utilise la nuit la plus récente dont la date est égale ou postérieure au jour programmé précédent. En l'absence d'un rapport valide, cette livraison est annulée.
- **Après avoir enregistré un rapport** Démarre un minuteur pour une importation confirmée ou une sauvegarde automatique de l'appareil AirSense. Choisissez les heures et les minutes, ou mettez à zéro pour une livraison immédiate. Une sauvegarde plus récente remplace le résumé en attente. Les jours de la semaine sélectionnés s'appliquent à la livraison, y compris les retards qui se prolongent au-delà de minuit.
- **Après la fin d'une séance de thérapie** utilise une alerte détectée par AirSense 11 ou HMS-CPAP. Un redémarrage annule la période d'attente. Avec **Rester connecté** activé et les lectures sélectionnées, OpenSnooze demande à l'appareil AirSense un rapport correspondant. Si la sauvegarde automatique est désactivée, la lecture ne remplit que la notification. Elle ne sauvegarde ni n'envoie de rapport. Pour HMS-CPAP, enregistrez un nouveau rapport pendant la période d'attente. Si le rapport est en retard, le message peut inclure la durée de la session que OpenSnooze a observée lorsque **Durée** est sélectionné. Un rapport correspondant peut mettre à jour ce message discrètement pendant deux heures s'il est toujours présent dans le Centre de notifications. La fermeture de la connexion avant une alerte empêche la détection.
- **Bilan sur 7 jours** Les valeurs moyennes sont calculées à partir des données disponibles pour chaque mesure, en considérant les sept jours précédant la date choisie. Les jours manquants sont ignorés. Un récapitulatif nécessite au moins une nuit enregistrée. La durée correspond au temps d'utilisation de l'appareil. L'indice d'apnée-hypopnée (IAH), les fuites, le score et le nombre de fois où le masque est allumé/éteint ne s'affichent que si les données sont disponibles et sélectionnées. Les nuits incomplètes sont indiquées.
- Dans **L'heure du coucher**, activez **Ignorer si le traitement a commencé** pour ignorer le prochain rappel lorsque OpenSnooze détecte une utilisation de l'appareil AirSense 11 ou une thérapie HMS-CPAP dans les six heures précédentes. La surveillance doit être activée. OpenSnooze planifie le même jour de la semaine pour la semaine suivante et rétablit son programme récurrent lors d'une session ultérieure ou d'une prochaine utilisation de l'application.
- **L'heure du coucher** et **S'occuper des équipements** se répètent les jours de semaine sélectionnés jusqu'à ce que la fonction soit désactivée. **Dates de remplacement** utilise les mêmes rappels à 9h00 que l'appareil. Vous pouvez également personnaliser les alertes pour un rapport enregistré, ainsi que pour le début et la fin d'une session.

OpenSnooze programme les notifications localement. Les résumés programmés utilisent les rapports enregistrés. Ils ne synchronisent pas automatiquement un appareil ni ne récupèrent de nouvelles données au moment de la livraison. Modifier le rapport sélectionné actualise les résumés du calendrier. Supprimer un appareil efface les rappels concernant l'équipement. Supprimer tout l'historique désactive également les résumés et les rappels programmés.

Le système de surveillance AirSense s'abonne aux changements d'état et effectue des vérifications toutes les minutes lorsqu'il est en premier plan. La surveillance en arrière-plan est optionnelle et repose sur les mises à jour Bluetooth. Une perte de connexion ne compte jamais comme un arrêt. Si le traitement s'est arrêté pendant une interruption, une reconnexion peut restaurer la nuit correspondante sans relancer une automatisation en direct. Les tests d'ajustement du masque et les essais sont exclus. **HMS-CPAP → Visualiser cette session** vérifie le point de terminaison en temps réel toutes les 15 secondes tant que cet écran est ouvert et actif. La première observation et les reconnexions établissent une base de référence. Le système HMS vérifie les pauses lorsque le téléphone est verrouillé.

[Tous les guides](README.md)

---

<p align="center">
  <a href="../../../Guides/Nights.md">English</a>&nbsp; <a href="../../bg/Guides/Nights.md">Български</a>&nbsp; <a href="../../de/Guides/Nights.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Nights.md">Español</a>&nbsp; <strong>Français</strong>&nbsp; <a href="../../it/Guides/Nights.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Nights.md">日本語</a><br>
  <a href="../../ko/Guides/Nights.md">한국어</a>&nbsp; <a href="../../pt/Guides/Nights.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Nights.md">Русский</a>&nbsp; <a href="../../fi/Guides/Nights.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Nights.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Nights.md">简体中文</a>
</p>
