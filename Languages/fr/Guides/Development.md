# Développement

[Tous les guides](README.md) · [Construire et tester](#build-and-test) · [Traduction](#translating-the-app) · [AirMini](#checking-airmini-bluetooth-compatibility) · [API pour les clients](#client-api) · [Liste de contrôle de vérification](Review.md)

<a name="build-and-test"></a>

## Construire et tester

Ouvrez OpenSnooze.xcodeproj dans Xcode. L'application utilise HealthKit. L'application iOS et l'extension de widget utilisent group.com.swiftyspiffy.OpenSnooze. L'application Watch intégrée a l'identifiant de lot com.swiftyspiffy.OpenSnooze.watchkitapp et nécessite son propre profil de signature pour la distribution. XcodeGen régénère le projet à partir de project.yml lorsque la liste des fichiers ou les paramètres de construction sont modifiés. Seules les données synthétiques doivent être présentes dans ce dépôt.

Les illustrations en anglais utilisent les mêmes vues SwiftUI que l’app. Après avoir modifié un exemple, exécutez la commande de [RenderExamples.swift](../../../Guides/RenderExamples.swift) sur un Mac et incluez les images mises à jour dans le commit.

```sh
swift test
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

Nous avons adapté le protocole Bluetooth et le décodeur de résumé d'AirSense, basés sur le code de Marcelo Oliveira de Araujo, sous licence MIT [hass-resmed-airsense projet](https://github.com/maroliar/hass-resmed-airsense/tree/01dae572e9fe0732905e11427fed826266f91354). L'implémentation OpenSnooze en Swift utilise BigInt 6.0.1, CryptoKit, CommonCrypto et Security. Consultez [Avis de tiers](../../../App/AirSenseNotices.txt). Les tests utilisent des paires synthétiques, des trames chiffrées, des changements de session, la restauration de l'état de surveillance et des fragments de résumé. Ne commettez jamais de données de couplage réelles ni d'enregistrements de séances de traitement.

Nous avons développé l'application Transcend Micro en utilisant le langage Swift, en nous basant sur [Notes publiques de sjbowden concernant le protocole](https://github.com/sjbowden/transcend-mini-CPAP/blob/main/PROTOCOL.md). Aucun des lecteurs Bluetooth ne prend en charge une SDK spécifique du fabricant.

La couche de données a été testée sur une instance locale de HMS-CPAP 9.1.1, alimentée par des sessions synthétiques, ainsi que sur des archives ZIP de comptes myAir, des rapports PDF et JSON, et des captures d'écran de Transcend Micro. Les lectures Bluetooth directes, l'intégration avec HealthKit, le rafraîchissement des widgets et la diffusion des notifications nécessitent des tests sur un appareil certifié.

<a name="translating-the-app"></a>

## Traduire l'application

L'application, l'application pour montre connectée et les widgets partagent [Localizable.xcstrings](../../../Localization/Localizable.xcstrings). L'application iOS utilise également [InfoPlist.xcstrings](../../../Localization/InfoPlist.xcstrings) pour les demandes d'autorisation et [AppShortcuts.xcstrings](../../../Localization/AppShortcuts.xcstrings) pour les phrases Siri.

Utilisez les littéraux de chaîne SwiftUI ou `String(localized:)` pour les phrases complètes. Maintenez la stabilité des identifiants, des champs d'exportation et des noms d'événements. Pour les étiquettes dérivées de valeurs stockées, ajoutez une entrée manuelle et utilisez `localizedTitle` ou `localizedLabel` au moment de l'affichage. Vérifiez le contexte avant de traduire des termes tels que fuite, pression et session. Les traductions initiales ont été réalisées avec l'aide d'un logiciel et nécessitent une relecture par un locuteur natif.

Pour extraire les nouvelles chaînes de caractères, utilisez Xcode. Effectuez ces vérifications à partir de la racine du projet, en utilisant Python 3.9 ou une version ultérieure.

```sh
python3 tools/localization/validate_catalog.py
python3 -m unittest discover -s tools/localization
```

Pour vérifier les chaînes de caractères extraites par le compilateur et les traductions dans les trois ensembles de fichiers intégrés, ajoutez `-derivedDataPath build` à la configuration de compilation en mode débogage pour le simulateur, puis exécutez.

```sh
python3 tools/localization/validate_catalog.py \
    --stringsdata-root build/Build/Intermediates.noindex/OpenSnooze.build \
    --app build/Build/Products/Debug-iphonesimulator/OpenSnooze.app
```

Un outil de développement facultatif affiche les chaînes d'interface utilisateur qui n'ont pas été traduites, avec `python3 tools/localization/translate_catalog.py`. Ajoutez `--language es --write` pour rédiger les textes manquants en espagnol en utilisant une instance locale d'Ollama fonctionnant sur `translategemma:12b`. Vérifiez les brouillons dans Xcode avant de les marquer comme traduits. Gérez les formes au pluriel, les demandes d'autorisation et les expressions Siri séparément. L'application utilise uniquement les traductions intégrées.

<a name="checking-airmini-bluetooth-compatibility"></a>

## Vérification de la compatibilité Bluetooth de l'AirMini

Dans une version de développement (Debug), choisissez **Réglages → Appareils → AirMini → Vérifiez la compatibilité Bluetooth**. La version pour l'App Store offre la possibilité d'ajouter des captures d'écran, un manuel et des fichiers. Cette option facultative utilise Core Bluetooth. Elle ne permet pas d'importer les données de plusieurs nuits.

1. Après votre séance, laissez l'appareil AirMini allumé. Maintenez la connexion Bluetooth existante dans les paramètres. Sinon, appuyez sur le bouton Bluetooth de l'AirMini et recherchez le voyant bleu clignotant.
2. Appuyez sur **Trouvez mon AirMini**. Sélectionnez uniquement un appareil que vous reconnaissez. Si le nom comporte six chiffres, comparez-les avec la fin du numéro de série. D'autres appareils ResMed peuvent apparaître. Annulez toute demande de jumelage inattendue.
3. OpenSnooze affiche les services et les propriétés caractéristiques visibles par iOS, puis ferme sa propre connexion. Il n'envoie aucune commande à l'appareil et ne lit aucune valeur caractéristique, ni ne s'abonne aux mises à jour. **Voir les détails techniques** affiche le texte exact disponible via **Partager les résultats des vérifications**. Le partage est facultatif. Le rapport contient la méthode de découverte, les UUID des services et des caractéristiques, ainsi que les propriétés. Il omet les noms, les identifiants de l'appareil, les publicités et les données de sommeil.

[Manuel de l'AirMini, pages 27 à 28](https://document.resmed.com/en-us/documents/products/machine/airmini/user-guide/airmini_user-guide_amer_eng.pdf#page=27) répertorie la radio BT121 et le protocole GATT. [Apple prend en charge le protocole GATT via les technologies Classic ainsi que LE](https://developer.apple.com/videos/play/wwdc2019/901/). Les [Implémentations de l'appareil AirMini](https://github.com/ananthb/airsupply/blob/main/docs/protocol.md) utilisent généralement le Bluetooth série ou iAP2 pour la transmission des données de traitement. Il n'existe actuellement aucune correspondance vérifiée entre les caractéristiques GATT et les enregistrements de traitement.

La vérification recherche les publicités à proximité et les connexions système correspondant aux services sélectionnés. [FD56](https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Assigned_Numbers/out/en/index-en.html) identifie ResMed. [1A700001](https://github.com/plusmalias/rfwatch/blob/60abc7f6fcdc7b0f0e523eefb97a1b124aaf049c/core/src/main/resources/devices/uuid128.tsv#L125) est une suggestion communautaire non vérifiée. Ni l'un ni l'autre n'identifient un modèle spécifique. La présence combinée d'une action d'écriture et d'une notification/indication dans un service non standard justifie une investigation, mais ne permet pas de déterminer la compatibilité des protocoles. Une vérification négative est inconclusive car iOS peut filtrer les services, et la vérification ignore les noms d'appareils non reconnus.

## Version de développement Bluetooth pour l'appareil AirMini

Ce projet standard exclut le protocole de l'accessoire AirMini et ses dépendances SDK. Pour les tests matériels locaux, générez le projet séparé avec `xcodegen generate --spec project-airmini.yml` et utilisez le schéma OpenSnooze dans OpenSnoozeAirMini.xcodeproj en sélectionnant le mode Débogage. Utilisez le projet standard pour la distribution via TestFlight et l'App Store. [Documentation des accessoires externes d'Apple](https://developer.apple.com/documentation/externalaccessory) explique les autorisations du fabricant. Veuillez confirmer l'approbation MFi de ResMed et consulter les informations relatives au chiffrement avant de distribuer le support des accessoires.

Ce projet de développement utilise [AirMiniKit](https://github.com/psychoticbeef/AirMiniKit) 0.1.0 et [libairmini](https://github.com/psychoticbeef/libairmini) via les fonctionnalités d'accessoire externe iOS et com.resmed.rpc. Consultez la [licences](../../../AirMiniDevelopment/AirMiniNotices.txt). OpenSnooze utilise directement le transport et l'enveloppe du périphérique. Il conserve les clés de reconnexion dans le trousseau local lorsque l'identifiant du périphérique est stable. Il ne conserve pas la clé à quatre chiffres ni les messages bruts.

Après une séance, fermez l'application AirMini, ouvrez **AirMini → Lire via Bluetooth**, appuyez sur le bouton Bluetooth de l'appareil et sélectionnez-le dans le sélecteur iOS. Lors de la première connexion, entrez les quatre chiffres situés au dos de l'appareil ([Guide iOS de ResMed](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=8)). Laissez l'écran allumé. OpenSnooze demande jusqu'à 30 jours de données relatives au masque, aux événements respiratoires, à la pression et aux fuites, toutes enregistrées sur une minute. L'application ferme la connexion avant l'examen et annule les transferts interrompus. Aucun contrôle de la thérapie n'est accessible.

<a name="client-api"></a>

## API pour les clients

Seules les archives de distribution créées avec l’équipe et l’identifiant de paquet officiels d’OpenSnooze peuvent utiliser l’API de production. Dans les versions de développement, les simulateurs et les forks ayant leurs propres paramètres de signature, les compteurs anonymes restent désactivés et les commentaires ne sont disponibles qu’en aperçu. Pour tester les envois en local, utilisez le transport de test de `SupportTests.swift`.

Le service est maintenu séparément à l'adresse opensnooze.app. Les deux requêtes utilisent le format JSON via HTTPS, sans cookies, informations d'identification, identifiants clients persistants ou redirections. Une réponse réussie doit être un code HTTP 204 ou un code 2xx avec `{"accepted":true}`. Les autres réponses, y compris les réponses en HTML, ne sont pas considérées comme valides. Un code 413 indique à l'expéditeur de raccourcir le rapport ou de supprimer l'image.

| Point de terminaison POST | Corps |
| --- | --- |
| `https://opensnooze.app/api/metrics` | `version`, `build` et `counts` affichent des totaux non nuls pour `launches`, `samplesOpened`, `importsSaved` et `errors`, en plus de 17 catégories d'écrans et 11 catégories de problèmes définies dans `AppCount`. Les données sont regroupées en mémoire pendant une minute maximum et sont effacées lorsque l'application passe en arrière-plan. Les lots de données qui échouent sont supprimés. |
| `https://opensnooze.app/api/feedback` | `category` (problème, idée, question, autre) et `message`. Un problème connu peut être envoyé sans avoir à taper. Pour les réponses, ajoutez uniquement `email`. Sans adresse e-mail, les champs facultatifs sont `context` (écran, problème), `app` (version, build, système), `recentScreens`, `developerLogs` (jusqu'à 2 000 étapes vérifiées), `logs` (événements de diagnostic vérifiés avec les durées écoulées, étiquettes corrigées, type de destination, code de statut HTTP, code d'erreur réseau et délai de nouvelle tentative) et `screenshotJPEG` (Base64, jusqu'à 1600 pixels sur le côté le plus long et 3 Mo avant l'encodage). |

Ce service utilise l'adresse réseau stockée en mémoire pour la limitation de débit. Il conserve uniquement les totaux d'utilisation quotidienne pendant 365 jours, regroupés par version et build pour les quatre compteurs initiaux, et pour chaque nouvelle catégorie, les données sont agrégées sur tous les builds. Les commentaires sont distincts et expirent après 90 jours. Vérifiez les informations relatives à la confidentialité de l'application par rapport à ces flux avant le lancement. Le fichier de manifeste de confidentialité inclus enregistre l'utilisation des préférences de l'application. Les tests utilisent un transport injecté et des charges utiles synthétiques.

[Tous les guides](README.md)

---

<p align="center">
  <a href="../../../Guides/Development.md">English</a>&nbsp; <a href="../../bg/Guides/Development.md">Български</a>&nbsp; <a href="../../de/Guides/Development.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Development.md">Español</a>&nbsp; <strong>Français</strong>&nbsp; <a href="../../it/Guides/Development.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Development.md">日本語</a><br>
  <a href="../../ko/Guides/Development.md">한국어</a>&nbsp; <a href="../../pt/Guides/Development.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Development.md">Русский</a>&nbsp; <a href="../../fi/Guides/Development.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Development.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Development.md">简体中文</a>
</p>
