# Compatibilité avec OpenSnooze

<p align="center">
  <a href="../../COMPATIBILITY.md">English</a>&nbsp; <a href="../bg/COMPATIBILITY.md">Български</a>&nbsp; <a href="../de/COMPATIBILITY.md">Deutsch</a>&nbsp; <a href="../es/COMPATIBILITY.md">Español</a>&nbsp; <strong>Français</strong>&nbsp; <a href="../it/COMPATIBILITY.md">Italiano</a>&nbsp; <a href="../ja/COMPATIBILITY.md">日本語</a><br>
  <a href="../ko/COMPATIBILITY.md">한국어</a>&nbsp; <a href="../pt/COMPATIBILITY.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/COMPATIBILITY.md">Русский</a>&nbsp; <a href="../fi/COMPATIBILITY.md">Suomi</a>&nbsp; <a href="../uk/COMPATIBILITY.md">Українська</a>&nbsp; <a href="../zh-Hans/COMPATIBILITY.md">简体中文</a>
</p>

[OpenSnooze](../README.fr.md) · [Guides](Guides/README.md) · [Assistance](SUPPORT.md) · [Confidentialité](PRIVACY.md)

Vous avez besoin d'un iPhone ou d'une iPad fonctionnant sous iOS ou iPadOS 18 ou une version ultérieure. L'application Apple Watch, qui est facultative, nécessite un iPhone associé et watchOS 11 ou une version ultérieure. Pour essayer l'application sans appareil, sélectionnez **Explorer des nuits d’exemple** sur l'écran de bienvenue.

## Quelles machines puis-je utiliser ?

### ResMed AirSense 11

[Connecter via Bluetooth](Guides/Machines.md#airsense-11-pairing) Permet de consulter les données jusqu'à 14 jours à la fois, ou de sauvegarder automatiquement les nouvelles nuits. Les mises à jour des sessions en direct sont disponibles lorsque l'appareil est connecté.

**Utilisez-vous déjà myAir ou Home Assistant via Bluetooth ?** L'association de votre appareil AirSense 11 avec l'application OpenSnooze peut remplacer la connexion existante. La simple analyse ne modifie pas cette connexion. Pour conserver votre association, importez un fichier ou utilisez votre serveur HMS-CPAP actuel.

Les résumés AirSense 11 incluent les informations sur l'utilisation, les intervalles de remplacement du masque, la pression, les fuites et le nombre d'événements par heure, lorsque ces données sont disponibles. OpenSnooze peut [estimer un score](Guides/Nights.md#opensnooze-estimate) utiliser ces données. Pour collecter des graphiques lors des sessions futures, activez **Mesures en direct** et **Enregistrer les graphiques de la nuit**.

### Philips DreamStation 2

[Bluetooth expérimental](Guides/Machines.md#dreamstation-2) · Après la séance, vous pouvez lire les données sur iPhone, iPad ou Mac. Cette fonction expérimentale ne fournit pas de données en temps réel. L'appairage peut remplacer la connexion à DreamMapper ou à un autre appareil. Vous pouvez effectuer une recherche sans appairer.

Les résumés de séance sont indispensables. Les détails sont facultatifs. Un relevé d’observance non pris en charge interrompt la lecture.

### Transcend Micro

[Consultez les séances terminées via Bluetooth](Guides/Machines.md#getting-data-in) après la thérapie. Le micrologiciel de votre appareil détermine les données disponibles. Les mises à jour en direct des séances ne sont pas disponibles.

### ResMed AirMini

Les mesures de fuite par minute reçues par Bluetooth sont converties de L/s en L/min. Comparez la même nuit au rapport d’origine. Les fichiers JSON sans unité indiquée restent interprétés en L/min.

[Importer le journal d’utilisation](Guides/Machines.md#experimental-usage-log) Le fichier peut contenir des numéros de série. La lecture se fait sur cet appareil, pour 30 dates au maximum. Seules des données fictives ont été testées.

[Importer une capture d'écran du tableau de bord en anglais](Guides/Machines.md#airmini), vous pouvez saisir les valeurs vous-même ou utiliser un fichier JSON airmini-sync. Sur iPhone et iPad, vous pouvez essayer de lire les données de l’AirMini par Bluetooth après la séance si iOS autorise l’accès. Il n’y a pas de données en direct.

### HMS-CPAP et CpapDash

[Connectez-vous à votre serveur via HTTPS](Guides/Machines.md#getting-data-in) Permet de consulter jusqu'à 365 résumés quotidiens et 90 nuits détaillées. Les mises à jour en temps réel ne fonctionnent que lorsque **Visualiser cette session** est ouvert et que l'écran est actif.

<a name="which-files-can-i-open"></a>

## Quels types de fichiers puis-je ouvrir ?

Choisissez **Importer depuis Fichiers** sur l'écran d'accueil ou sous **Réglages → Rapports et fichiers**. Vérifiez les dates et le modèle de l'appareil de destination avant de sauvegarder.

- **[Archive ZIP du compte myAir](SUPPORT.md#myair-account-zip)** comprend des résumés quotidiens, des scores, le nombre de masques utilisés, les réalisations et les taux de fuites et d'événements respiratoires disponibles. Il ne comprend pas les heures de chaque événement individuel.
- **[Rapport de traitement myAir au format PDF](SUPPORT.md#myair-sleep-therapy-pdf)** comprend des résumés imprimés. OpenSnooze estime jusqu'à 365 jours d'utilisation et 30 jours d'événements par heure à partir des graphiques. Utilisez le document PDF original en anglais, d'une seule page.
- **[myAir JSON](Guides/Machines.md#getting-data-in)** Importe les données de chaque nuit dans les rapports compatibles, version 1.
- **[AirMini JSON](Guides/Machines.md#airmini)** Un fichier "airmini-sync" `sleep_data.json` peut inclure des informations telles que la durée des séances, les événements respiratoires, la pression et les fuites.
- **[Fichier JSON ou CSV d’OpenSnooze](Guides/Daily.md#backup-and-restore)** Restaure un rapport enregistré, affichant les détails disponibles à partir de fichiers JSON ou les totaux quotidiens à partir de fichiers CSV. Le fichier PDF de la consultation est destiné au partage.

## Qu'est-ce que je peux connecter d'autre ?

- [Apple Health](Guides/Daily.md#sleep-stages) Ajoute les phases de sommeil à une nuit enregistrée lorsque les horaires se chevauchent. L'application ne peut pas générer de rapport CPAP de manière autonome.
- [Synchronisation proche](Guides/Devices.md#sync-iphone--ipad) Permet à un iPhone et une iPad de partager des rapports enregistrés sans avoir à coupler les deux appareils à la même machine.
- [Home Assistant](Guides/HomeAssistant.md) et [MQTT, Node-RED et n8n](Guides/Workflows.md) peuvent recevoir des données ou des événements sélectionnés. Les événements en direct nécessitent une source en direct. La transmission peut être retardée ou ne pas avoir lieu.

Pour d'autres modèles ou types de fichiers, appuyez sur **Proposer** sous **Appareils compatibles** ou **Apps et fichiers compatibles** sur l'écran d'accueil. Pour obtenir de l'aide spécifique à votre appareil, consultez la section [manuels du fabricant](Guides/Hardware.md).
