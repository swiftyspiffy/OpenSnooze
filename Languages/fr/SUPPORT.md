# Assistance OpenSnooze

<p align="center">
  <a href="../../SUPPORT.md">English</a>&nbsp; <a href="../bg/SUPPORT.md">Български</a>&nbsp; <a href="../de/SUPPORT.md">Deutsch</a>&nbsp; <a href="../es/SUPPORT.md">Español</a>&nbsp; <strong>Français</strong>&nbsp; <a href="../it/SUPPORT.md">Italiano</a>&nbsp; <a href="../ja/SUPPORT.md">日本語</a><br>
  <a href="../ko/SUPPORT.md">한국어</a>&nbsp; <a href="../pt/SUPPORT.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/SUPPORT.md">Русский</a>&nbsp; <a href="../fi/SUPPORT.md">Suomi</a>&nbsp; <a href="../uk/SUPPORT.md">Українська</a>&nbsp; <a href="../zh-Hans/SUPPORT.md">简体中文</a>
</p>

[OpenSnooze](../README.fr.md) · [Compatibilité](COMPATIBILITY.md) · [Guides](Guides/README.md) · [Confidentialité](PRIVACY.md)

Pour obtenir une assistance étape par étape dans l'application, ouvrez **Réglages → Guides**. Si vous êtes toujours sur l'écran d'accueil, appuyez sur **Aide et commentaires**.

## Retrouver une nuit manquante

1. Ouvrez **Réglages → Appareils → Afficher les nuits de** et sélectionnez **Tous les appareils**.
2. Vérifiez la date à laquelle vous vous êtes couché, ainsi que la date à laquelle vous vous êtes réveillé. Une session qui s'est prolongée au-delà de midi peut apparaître comme une nuit enregistrée avec la date la plus ancienne.
3. Pour AirSense 11, attendez que le traitement soit terminé. Ouvrez **Réglages → Appareils → AirSense 11**, appuyez sur **Lire les 14 derniers jours**, vérifiez les dates et appuyez sur **Enregistrer les nuits**.

[Vérifiez la dernière sauvegarde réussie](Guides/Daily.md#missing-night) · [Configurer les sauvegardes automatiques](Guides/Machines.md#airsense-11-pairing) · [Synchroniser un iPhone et une iPad](Guides/Devices.md#sync-iphone--ipad)

## Connecter un appareil

- **AirSense 11.** Appuyez sur **Rechercher mon AirSense** et sélectionnez votre appareil. L'appairage peut remplacer une connexion Bluetooth existante. Si vous décidez de changer, entrez les quatre chiffres affichés sur l'appareil, y compris les éventuels zéros initiaux. [Assistance pour l'appairage](Guides/Machines.md#airsense-11-pairing)
- **Transcend Micro.** Après la thérapie, fermez l'application MySleepDash et laissez l'appareil branché. Une lumière verte indique qu'un autre appareil est connecté. Si la lumière est blanche, appuyez brièvement sur le bouton Bluetooth. Lorsque la lumière devient bleue, appuyez sur **Rechercher mon Micro**. [Vérifiez les options de connexion](COMPATIBILITY.md#transcend-micro)
- **AirMini.** Synchronisez d'abord avec l'application AirMini. Sélectionnez une date sur son écran d'accueil, prenez une capture d'écran montrant le score et les quatre lignes, puis choisissez **AirMini** dans OpenSnooze. [Consulter et enregistrer une nuit de données](Guides/Machines.md#airmini)
- **HMS-CPAP ou CpapDash.** Utilisez l'adresse HTTPS directe du serveur, en vous assurant que le certificat est approuvé par votre appareil. Les redirections et les liens d'accès via Home Assistant ne fonctionneront pas. [Instructions d'importation](Guides/Machines.md#getting-data-in)

## Importer un rapport myAir

<a name="myair-account-zip"></a>

### Archive ZIP du compte myAir

Demandez une copie de vos données de compte depuis myAir. Enregistrez le fichier ZIP original dans le dossier "Fichiers" et conservez-le compressé. Dans OpenSnooze, choisissez **Réglages → Rapports et fichiers → Importer depuis Fichiers**, sélectionnez le fichier ZIP et vérifiez les dates. Si l'archive est corrompue ou protégée par un mot de passe, demandez une nouvelle exportation.

<a name="myair-sleep-therapy-pdf"></a>

### Rapport de traitement myAir au format PDF

Dans un navigateur, connectez-vous à myAir et ouvrez **Bibliothèque → Rapport sur le traitement du sommeil**. Enregistrez le fichier PDF original en une seule page dans le dossier "Fichiers". Sélectionnez **Importer depuis Fichiers** dans OpenSnooze. Les scans, les captures d'écran, les copies réimprimées et les fichiers PDF verrouillés ne fonctionneront pas.

**Fichier incorrect sélectionné ?** Utilisez **Réglages → Rapports et fichiers → Annuler la dernière importation** avant de fermer l'application ou de modifier les enregistrements de l'appareil sauvegardés. [Consultez ce que chaque format comprend](COMPATIBILITY.md#which-files-can-i-open)

## Obtenir de l'aide concernant une fonctionnalité

- [Comprendre le score nocturne et les graphiques](Guides/Nights.md)
- [Choisir les mesures de ma notification du matin](Guides/Daily.md#morning-notification)
- [Connecter à Home Assistant](Guides/HomeAssistant.md#connect-once) ou [résoudre les problèmes liés à une routine non effectuée](Guides/HomeAssistant.md#trace-a-missed-routine)
- [Vérifiez le paramètre Tailscale lorsque Home Assistant s'ouvre, mais que les mises à jour ne sont pas disponibles](Guides/HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)
- [Modifiez la langue de l'application ou rendez le texte plus facile à lire](Guides/Devices.md#appearance)
- [Sauvegarder ou restaurer mes rapports](Guides/Daily.md#backup-and-restore)
- [Partage des contrôles et suppression des données enregistrées](PRIVACY.md#your-reports-and-devices)

## Contactez le développeur

Après une erreur, choisissez **Aide et commentaires → Envoyer un retour** ou appuyez sur **Signaler ce problème**. Indiquez votre version de l'application, ce que vous avez essayé et ce qui s'est passé. Vous pouvez également utiliser le [formulaire de commentaires](https://opensnooze.app/feedback) ou envoyer un e-mail à [swiftyspiffy@gmail.com](mailto:swiftyspiffy@gmail.com).

**Protégez vos informations personnelles.** Ne divulguez pas les informations médicales, les rapports, les numéros de série, les mots de passe, les codes de couplage et les adresses webhook. Évitez de publier des journaux ou des captures d'écran dans les problèmes publics de GitHub.

Vous pouvez joindre des détails techniques, des journaux, des captures d’écran et des vidéos, même si vous demandez une réponse par e-mail. Dans ce cas, votre adresse est enregistrée avec tous les éléments sélectionnés. Jusqu’à 10 pièces jointes, dont 2 vidéos de 15 secondes chacune au maximum. Vérifiez que l’image et le son ne révèlent aucune information privée. [journaux facultatifs](Guides/Privacy.md#help-and-feedback) [Comment les commentaires sont traités](PRIVACY.md#diagnostics-and-feedback)
