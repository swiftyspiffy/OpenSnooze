# Appareils et préférences

[Tous les guides](README.md) · [Synchronisation proche](#sync-iphone--ipad) · [iPhone Duo](#iphone-duo) · [Apple Watch et widgets](#apple-watch-widgets-and-shortcuts) · [Apparence](#appearance) · [Langues](#languages)

<a name="sync-iphone--ipad"></a>

## Synchronisation iPhone et iPad

<img src="Images/sync.png" width="384" alt="Sur votre iPhone et votre iPad, activez la fonction &quot;Synchronisation des rapports de proximité&quot;.">

1. Utilisez le même compte Apple sur les deux appareils. Activez les options "Mots de passe et trousseau" dans iCloud et assurez-vous que le Wi-Fi est activé.
2. Sur iPhone, ouvrez **Réglages → Synchronisation iPhone et iPad** et activez **Synchroniser les rapports à proximité**. Autorisez l'accès au réseau local.
3. Ouvrez OpenSnooze sur l'iPad et choisissez **Synchronisation iPhone et iPad** depuis l'écran d'accueil ou les paramètres. Activez le même interrupteur. Gardez les deux applications ouvertes et placez l'appareil à proximité jusqu'à ce que les deux affichent **connecté**. Le premier appairage peut prendre quelques minutes.
4. Après la première synchronisation réussie, vous pouvez activer **Essayez en arrière-plan** sur les deux appareils. Assurez-vous de laisser activés le Wi-Fi, le Bluetooth et le rafraîchissement en arrière-plan. OpenSnooze peut alors tenter de synchroniser les données pendant que vous utilisez d'autres applications, même si le verrouillage des applications est activé. Par défaut, les appareils doivent également être déverrouillés.
5. Pour ouvrir OpenSnooze sur l'iPad et laisser le téléphone iPhone verrouillé, activez **Synchroniser pendant que cet iPhone est verrouillé** sur le téléphone. Cette option est facultative et indépendante pour chaque appareil. Après le redémarrage, déverrouillez cet appareil une fois avant d'essayer la synchronisation en arrière-plan.
6. Pour une mise à jour immédiate, ouvrez les deux applications à proximité. **Synchroniser maintenant** relance la recherche. Si la connexion échoue, vérifiez les autorisations d'accès au réseau local et essayez d'utiliser le même réseau Wi-Fi sur les deux appareils. Chaque appareil continue de fonctionner en mode hors ligne.

L'ouverture de l'une ou l'autre application affiche brièvement un identifiant Bluetooth qui change, lorsque la synchronisation en arrière-plan est activée. L'autre appareil peut le reconnaître grâce à une recherche filtrée. Le Bluetooth ne transmet jamais de données. Chaque appareil effectue également de courtes tentatives [opportunités de rafraîchissement en arrière-plan](https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app) et peut terminer un échange en cours ou réessayer après une sauvegarde locale. iOS contrôle la découverte et la planification. Lorsque les deux applications sont en arrière-plan, leurs fenêtres d'exécution doivent se chevaucher, ce qui peut entraîner un retard de synchronisation. Après avoir fermé l'application de force, rouvrez-la. **Dernière synchronisation** enregistre le dernier échange confirmé sur cet appareil.

Seul l'iPhone génère la clé de couplage aléatoire. [iCloud Keychain](https://developer.apple.com/documentation/security/ksecattrsynchronizable) partage cette clé entre les appareils. OpenSnooze ne stocke aucun rapport dans iCloud, conformément à [Guide d'évaluation des applications, section 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/#health-and-health-research). Le couplage est activé ou désactivé sur chaque appareil. Le désactiver interrompt la connexion locale et conserve l'élément de trousseau partagé. Tout changement de la clé de couplage interrompt la synchronisation jusqu'à ce que vous vérifiiez le compte Apple, puis que vous désactiviez et réactiviez l'interrupteur.

La synchronisation verrouillée conserve une copie de la clé de couplage, accessible uniquement depuis l'appareil, après le premier déverrouillage. Elle vérifie cette clé par rapport au couplage initial effectué lors de l'installation. Lorsque l'application est déverrouillée, OpenSnooze vérifie toujours l'élément "iCloud Keychain". Si l'application détecte une clé modifiée ou manquante, elle désactive la synchronisation verrouillée. Désactiver la synchronisation verrouillée, la synchronisation en arrière-plan ou la synchronisation à proximité supprime la copie locale et rétablit les protections normales des rapports.

Les appareils se détectent mutuellement grâce à Bonjour et transfèrent directement les historiques de l'appareil via une connexion TLS authentifiée. Cela inclut les noms des appareils, les nuits, les événements enregistrés, les relevés, les graphiques, les équipements et les réalisations. Les échantillons, les informations d'identification Bluetooth, les données Apple Health, les paramètres de l'appareil, les règles d'alerte et les destinations de la maison intelligente restent locaux. Vous pouvez laisser l'AirSense connecté à votre iPhone. Une nuit répliquée ne peut pas relancer une routine de la maison intelligente ni une alerte de session.

OpenSnooze compare les blocs hebdomadaires, valide chaque bloc modifié et enregistre la bibliothèque fusionnée de manière atomique. Les modifications pendant le transfert déclenchent une nouvelle tentative à partir de la dernière copie locale. Les nuits complètes ont priorité sur les données provisoires. Les appareils ambigus restent séparés. Les blocs vérifiés peuvent être réutilisés en cas de perte de connexion, tant que les applications restent actives, jusqu'à 32 Mo en mémoire. L'échange prend en charge jusqu'à 256 Mo de données de nuit encodées par bibliothèque et 128 Mo par bloc hebdomadaire. Les historiques plus volumineux peuvent être transférés séparément en utilisant les rapports et les fichiers.

La suppression d'un appareil laisse intacte la copie de l'autre appareil et empêche la restauration des données supprimées tant que cette bibliothèque existe. La suppression du dernier rapport désactive la synchronisation locale et efface la liste des exclusions. La réactivation de la synchronisation peut permettre de restaurer les données de l'autre appareil.

## iPhone Duo

Sur iOS 27.1 et versions ultérieures, les sections "Bienvenue", "Nuit", "Historique" et le calendrier utilisent les zones de pli et de caméra signalées par SwiftUI. Ouvrez le téléphone pour afficher deux pages. Un pli vertical place les pages côte à côte, tandis qu'un pli horizontal les empile. Chaque page se fait défiler indépendamment. Sur l'écran de couverture, le même contenu est affiché et suit un ordre de lecture unique.

Appuyez sur un signal ou sur la chronologie pour comparer les valeurs à l'instant sélectionné. La comparaison laisse des espaces là où un canal n'a pas de mesure à proximité. Appuyez sur "Effacer" pour revenir à l'aperçu. Dans l'historique, sélectionnez une barre pour prévisualiser une nuit et ouvrir le rapport complet. La plage de temps, la nuit sélectionnée et le signal sélectionné restent visibles en dehors de la mise en page de la page.

<a name="apple-watch-widgets-and-shortcuts"></a>

## Apple Watch, widgets et raccourcis

**Réglages → En un coup d'œil → Galerie de widgets** Affiche un aperçu de tous les huit widgets avec vos résultats enregistrés. Choisissez un fond d'écran clair ou foncé, ainsi qu'une taille pour l'écran d'accueil ou l'écran de verrouillage. L'ouverture de la galerie ne modifie pas les options de partage.

**Réglages → En un coup d'œil** accorde des autorisations distinctes pour chacune des fonctionnalités suivantes.

- **Apple Watch** utilise WatchConnectivity pour envoyer les 14 derniers jours de données de la vue sélectionnée à votre montre connectée. Consultez les détails de chaque nuit et la moyenne des sept derniers jours sans avoir à ouvrir une deuxième connexion CPAP. Lorsque vous désactivez le partage, vérifiez le message de suppression en attente jusqu'à ce que la montre confirme la suppression. Vous pouvez également utiliser **Débarrassez cette garde → Découvrez et faites une pause** directement sur la montre. L'application reste en pause jusqu'à ce que vous la repreniez.
- **Score de la nuit** conserve ses trois champs existants. **Widgets détaillés** affiche les informations suivantes : durée du traitement, AHI, fuite, masque (allumé/éteint), "Ma semaine", "Deux semaines" et "Vue d'ensemble de la nuit". Les widgets détaillés et l'affichage sur la montre reçoivent les informations suivantes : date, durée, score, AHI, type et valeur de la fuite, état partiel et nombre de masques. Les noms des appareils, les identifiants, les chronologies des événements et les exemples HealthKit ne sont pas inclus. La prise en charge de l'écran de verrouillage dépend de la taille du widget.
- **Raccourcis** Permet d'afficher un résumé authentifié ou une seule mesure provenant de la dernière nuit. Le raccourci de connexion ouvre l'écran de statut. Les valeurs manquantes ne sont jamais remplacées par des zéros.
- **Activité en direct** affiche le temps écoulé depuis la détection d'une session AirSense. L'application doit être active pour que cette fonctionnalité démarre. La fin de la session et la perte de connexion la désactivent. Le système peut l'arrêter plus tôt.

<a name="appearance"></a>

## Apparence

Ouvrez **Réglages → Apparence et verrouillage** pour basculer entre les modes "Système", "Lumière" et "Sombre". Par défaut, OpenSnooze s'adapte aux paramètres de votre appareil.

**Réglages → Apparence et verrouillage → Lecture confortable** Augmente la taille minimale du texte, offre plus d'espace aux commandes et simplifie les étiquettes des graphiques. Les tailles de texte système plus importantes restent en vigueur. La même page comporte des interrupteurs distincts pour **Haut contraste**, **Bonjour**, **Animations des étapes** et **Vibrations des étapes**.

<a name="languages"></a>

## Langues

OpenSnooze utilise la langue configurée sur votre appareil. Pour utiliser une langue différente sur votre iPhone ou iPad, ouvrez **Réglages → Apparence et verrouillage → Langue** dans OpenSnooze. Sélectionnez votre langue sur la page des paramètres iOS qui s'ouvre. Si l'option n'est pas disponible, ajoutez d'abord une deuxième langue dans **Réglages → Général → Langue et région**.

L'interface prend en charge les langues suivantes : anglais, bulgare, finnois, français, allemand, italien, japonais, coréen, portugais (Brésil), russe, chinois simplifié, espagnol et ukrainien. L'anglais est la langue par défaut. Le changement de langue ne modifie pas vos notes, vos notifications personnalisées ni vos données enregistrées. Les formats d'importation et les noms des événements pour la maison connectée restent inchangés.

[Tous les guides](README.md)

---

<p align="center">
  <a href="../../../Guides/Devices.md">English</a>&nbsp; <a href="../../bg/Guides/Devices.md">Български</a>&nbsp; <a href="../../de/Guides/Devices.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Devices.md">Español</a>&nbsp; <strong>Français</strong>&nbsp; <a href="../../it/Guides/Devices.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Devices.md">日本語</a><br>
  <a href="../../ko/Guides/Devices.md">한국어</a>&nbsp; <a href="../../pt/Guides/Devices.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Devices.md">Русский</a>&nbsp; <a href="../../fi/Guides/Devices.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Devices.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Devices.md">简体中文</a>
</p>
