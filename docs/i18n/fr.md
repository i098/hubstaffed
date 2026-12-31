# Hubstaffed

[English](../../README.md) · [العربية](ar.md) · [中文](zh.md) · [Español](es.md) · [Français](fr.md) · [Русский](ru.md)

Hubstaffed est une application native écrite en Swift qui se loge dans la barre des menus de macOS.
Vous pouvez programmer le démarrage et l’arrêt du chronomètre Hubstaff ou demander un rappel pour le lancer vous-même.
Ce projet indépendant n’est pas approuvé par Hubstaff et ne comprend pas l’application officielle.

## Installer sans compiler

Sur un Mac avec puce Apple et macOS 13 ou ultérieur, installez [Hubstaff](https://hubstaff.com/download) et connectez-vous.
[Téléchargez le DMG](https://github.com/i098/hubstaffed/releases/latest/download/Hubstaffed-arm64.dmg), ouvrez-le, faites glisser Hubstaffed dans Applications et éjectez l’image disque.
L’application est signée localement et n’est pas notarisée par Apple.
Consultez les [instructions de vérification et de premier démarrage](../../setup.md#install-the-dmg).
Pour masquer le chronomètre gris, activez **Settings… → Hide Hubstaff’s menu bar timer**.
Hubstaff reste visible dans le Dock.

## Installation à partir du code source

### 1. Vérifier la compatibilité du Mac

Ouvrez Terminal et exécutez les commandes suivantes :

```sh
uname -m
sw_vers -productVersion
```

Il vous faut un Mac équipé d’une puce Apple (`arm64`) sous macOS 13 ou version ultérieure.
Vous n’avez besoin ni de `sudo`, ni de Homebrew, ni de la version complète de Xcode, ni de clé d’API.

### 2. Installer les outils en ligne de commande d’Apple

```sh
xcode-select --install
```

Suivez les instructions dans la fenêtre qui s’ouvre et attendez la fin de l’installation.
Si les outils sont déjà installés, passez directement à la vérification du chemin d’accès, de Git et du compilateur Swift :

```sh
xcode-select -p
git --version
xcrun swiftc --version
```

### 3. Préparer Hubstaff

[Téléchargez Hubstaff pour Mac](https://hubstaff.com/download) et installez l’application dans `/Applications/Hubstaff.app`.
Ouvrez Hubstaff, connectez-vous et choisissez un projet ou une tâche pour lesquels vous avez l’autorisation de saisir des heures.
Quittez les autres utilitaires qui pilotent le chronomètre, mais laissez Hubstaff ouvert.

Vérifiez l’état du chronomètre dans Terminal :

```sh
'/Applications/Hubstaff.app/Contents/MacOS/HubstaffCLI' status
```

Ne publiez pas le résultat de cette commande, même dans un rapport de bogue.

### 4. Installer Hubstaffed

```sh
git clone https://github.com/i098/hubstaffed.git
cd hubstaffed
bash scripts/install.sh
```

Le script compile l’application, l’installe dans `~/Applications/Hubstaffed.app` et la lance.
Activez **Start at login** pour lancer Hubstaffed à l’ouverture de session.
Enregistrez vos réglages dans **Saved configurations**.
**Restore Defaults…** ne laisse activé que le masquage du chronomètre dans la barre des menus, sans supprimer les configurations enregistrées.

Activez **Keep Hubstaff in the background on start** pour démarrer le chronomètre sans ouvrir la fenêtre de Hubstaff.
S’il est déjà en marche, un nouveau démarrage ne le remet pas à zéro.
**Tracked this week** compare les heures enregistrées à votre objectif **Weekly target**.
La mention **Unavailable** indique que Hubstaff ne dispose pas de limite hebdomadaire locale pour l’organisation ou le projet actif.

## Régler les horaires

Cliquez sur le chronomètre dans la barre des menus, puis sur **Settings…**.
L’interface est en anglais et la programmation est désactivée par défaut.

- **Start time** : choisissez **Start timer** pour lancer le chronomètre, **Remind me** pour recevoir un rappel ou **Off** pour ne rien programmer.
- **End time** : choisissez **Stop timer** pour arrêter le chronomètre ou **Off** pour le laisser en l’état.

Activez **Weekdays only** pour exclure les week-ends.
Un service peut se terminer après minuit.
Chaque décalage est nul par défaut et peut atteindre ±60 minutes, à la seconde près.
Réglez les deux marges séparément ou fixez-les à `0` pour respecter les horaires exacts.

## Display Utility (facultatif)

Cet utilitaire est désactivé par défaut.
Le démarrage en arrière-plan peut aussi nécessiter l’autorisation d’accessibilité.
Cliquez sur **Open System Settings** pour l’accorder si vous faites confiance à l’application, puis revenez dans Hubstaffed ou cliquez sur **Check Again**.
[Guide des autorisations avec capture d’écran](../../setup.md#accessibility)
Lorsque le chronomètre tourne, l’utilitaire peut déplacer le pointeur sans cliquer s’il détecte une activité récente au clavier.
Il ne conserve pas les touches saisies.

Une option distincte permet d’accepter automatiquement **Keep Idle Time** pour inclure les périodes d’inactivité dans le temps enregistré par Hubstaff.
Avant d’activer ces fonctions, obtenez les accords nécessaires et vérifiez que votre organisation en autorise l’usage.
Contrôlez le relevé d’heures pour éviter de comptabiliser des périodes non travaillées.

## Dépannage

- **Le chronomètre n’apparaît pas :** ouvrez `~/Applications/Hubstaffed.app` dans le Finder.
- **La commande `status` échoue :** vérifiez l’emplacement de Hubstaff, votre connexion au compte et le projet sélectionné dans l’application officielle.
- **Le chronomètre ne démarre pas à l’heure prévue :** vérifiez le jour, la marge de début et le réglage **Start time**.
  Avec **Remind me**, vous recevez uniquement un rappel.

## Mise à jour et désinstallation

Pour mettre Hubstaffed à jour, exécutez ces commandes dans le dossier `hubstaffed` :

```sh
git pull --ff-only
bash scripts/install.sh
```

Pour désinstaller Hubstaffed, exécutez cette commande dans le même dossier :

```sh
bash scripts/uninstall.sh
```

Le script supprime Hubstaffed et son agent, mais conserve vos préférences et n’arrête pas le chronomètre de Hubstaff.

## Organisation du dépôt et documentation

- [Sources](../../Sources/) : code Swift de Hubstaffed et de Display Utility.
- [scripts](../../scripts/) : `bash scripts/build.sh` génère `.build/Hubstaffed.app` sans l’installer.
- [Tests](../../Tests/) : lancez les tests hors ligne avec `bash scripts/test.sh`.
- [docs](../) : guides et traductions.
- [.github](../../.github/) : modèles et procédures automatisées.

En anglais : [installation détaillée](../../setup.md) · [guide d’utilisation](../usage.md) · [architecture](../architecture.md) · [guide de contribution](../../CONTRIBUTING.md) · [signalement d’une vulnérabilité](../../SECURITY.md).

La [licence MIT](../../LICENSE) autorise l’utilisation, la modification et la distribution du code à condition de conserver les mentions de droit d’auteur et de licence.
