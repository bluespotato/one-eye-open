<p align="center"><img src="../images/icon.png" width="128" alt=""></p>
<h1 align="center">One Eye Open</h1>
<p align="center">Fermez votre MacBook. Il continue de travailler quand il le faut et dort le reste du temps.<br>
Gratuit et open source.</p>
<p align="center"><a href="../../README.md">English</a> ·
<a href="README.zh-CN.md">简体中文</a> ·
<a href="README.zh-TW.md">繁體中文</a> ·
<a href="README.ja.md">日本語</a> ·
<a href="README.ko.md">한국어</a> ·
<a href="README.es.md">Español</a> ·
<b>Français</b> ·
<a href="README.de.md">Deutsch</a> ·
<a href="README.pt-BR.md">Português (Brasil)</a> ·
<a href="README.ru.md">Русский</a></p>

One Eye Open est une petite app de barre des menus pour MacBook. Il n’y a rien à activer et aucun minuteur à régler. Elle regarde comment votre Mac est alimenté et décide seule :

| | Capot fermé |
|---|---|
| **Sur secteur** | Le Mac reste éveillé. Téléchargements, compilations et agents de code continuent, et vous pouvez toujours y accéder à distance. |
| **Sur batterie** | Le Mac ne reste éveillé que pendant que [Claude Code](https://claude.com/claude-code) ou [Codex](https://openai.com/codex/) travaille, écran éteint et mode Économie d’énergie activé. Après 10 minutes sans activité de l’agent, il se met en veille. |

Sur batterie, il se met aussi en veille si la charge passe sous 20 % ou si le Mac chauffe. Une fois en veille, il y reste jusqu’à ce que vous ouvriez le capot ou le branchiez : il ne se réveille pas dans votre sac.

<p align="center"><img src="../images/menu.png" width="606" alt="Le menu et le sous-menu On Battery, avec la limite de batterie et le délai d’inactivité"></p>

## Installation

1. Téléchargez **One-Eye-Open-1.0.0.zip** depuis la [dernière version](https://github.com/bluespotato/one-eye-open/releases/latest) et ouvrez-le.
2. Faites glisser **One Eye Open** dans le dossier **Applications**.
3. Ouvrez l’app. macOS la bloque la première fois, voir ci-dessous.
4. Cliquez sur **Install** et saisissez votre mot de passe. Cela installe le programme d’arrière-plan qui contrôle la veille.

Il faut un MacBook sous macOS 14 ou version ultérieure. L’app est testée sur macOS 15, 26 et 27, pas sur 14. Elle est en anglais.

### Première ouverture

L’app n’est pas notariée par Apple, car cela demande un compte développeur payant. macOS indique donc qu’il n’a pas pu la vérifier. Pour l’ouvrir quand même :

1. Fermez le message avec **Terminé**.
2. Allez dans **Réglages Système → Confidentialité et sécurité** et faites défiler vers le bas.
3. À côté du message concernant One Eye Open, cliquez sur **Ouvrir quand même**, puis confirmez avec votre mot de passe ou Touch ID.

Une seule fois suffit par téléchargement. Si vous préférez, compilez l’app vous-même.

### Compiler l’app vous-même

Il faut Xcode ou ses outils en ligne de commande (`xcode-select --install`).

```sh
git clone https://github.com/bluespotato/one-eye-open.git
cd one-eye-open
./build.sh
open build
```

Faites ensuite glisser l’app dans Applications. Une app que vous avez compilée n’est pas bloquée.

## Utilisation

**Cliquez** sur l’icône pour mettre en pause ou reprendre. **Faites un clic droit** pour voir l’état et les options.

| Icône | Signification |
|---|---|
| <img src="../images/state-active.png" width="64" alt="MacBook avec un éclair"> | Sur secteur. Reste éveillé capot fermé. |
| <img src="../images/state-batteryAwake.png" width="64" alt="MacBook avec des étincelles"> | Sur batterie, un agent travaille. Reste éveillé capot fermé. |
| <img src="../images/state-armed.png" width="64" alt="MacBook"> | Sur batterie, aucun agent ne travaille. Veille normale. |
| <img src="../images/state-paused.png" width="64" alt="MacBook avec une lune"> | En pause. Veille normale jusqu’au prochain clic, même après un redémarrage. |
| <img src="../images/state-stuckAwake.png" width="64" alt="MacBook avec un panneau d’avertissement"> | Le Mac ne fait pas ce qu’il devrait. Faites un clic droit pour savoir pourquoi. |
| <img src="../images/state-needsSetup.png" width="64" alt="MacBook avec un engrenage"> | Le programme d’arrière-plan n’est pas encore installé. Cliquez pour l’installer. |

Dans le menu, **On Battery** permet de modifier la limite de batterie et le délai d’inactivité, ou de ne plus rester éveillé sur batterie.

**Quit** retire seulement l’icône ; le programme d’arrière-plan continue. Pour l’arrêter, mettez-le en pause ou désinstallez-le.

### Appareils connectés

Un disque externe peut continuer à consommer pendant que le Mac est en veille. Sur le MacBook Pro où cette app a été créée, un SSD consommait environ 0,9 W en veille, soit 7 à 8 % de la batterie en six heures.

Quand un appareil connecté en USB-C consomme de l’énergie, le menu affiche donc combien. Avant de fermer le capot sur batterie, éjectez le disque puis débranchez-le. Le chiffre correspond à la consommation du moment ; elle peut être plus faible en veille. Tous les Mac ne la fournissent pas : dans ce cas, la ligne n’apparaît pas.

### Désinstallation

Faites un clic droit sur l’icône, choisissez **Uninstall…**, puis placez l’app dans la corbeille.

Si vous avez déjà supprimé l’app, le programme d’arrière-plan le remarque et laisse le Mac se mettre en veille normalement. Pour tout supprimer :

```sh
sudo launchctl bootout system/io.github.bluespotato.one-eye-open.helper
sudo rm -r "/Library/Application Support/One Eye Open" /Library/LaunchDaemons/io.github.bluespotato.one-eye-open.helper.plist /var/log/one-eye-open.log
```

## Bon à savoir

- **Chaleur.** Un MacBook fermé qui travaille chauffe. Laissez-le respirer autant que possible et ne le mettez pas dans une housse serrée pendant qu’un agent travaille. La limite de température est un filet de sécurité, pas un plan.
- **Sur secteur, aucune veille**, même capot ouvert. L’écran s’éteint comme d’habitude. Pour mettre en veille un Mac branché, mettez d’abord One Eye Open en pause.
- **Ce qui compte comme du travail.** One Eye Open regarde l’heure du dernier message dans les journaux de Claude Code et de Codex, ainsi que la sortie des tâches d’arrière-plan de Claude Code.
  - Une commande qui n’affiche rien plus longtemps que le délai d’inactivité est considérée comme terminée. Pour de longues compilations, augmentez ce délai.
  - Un serveur de développement laissé en arrière-plan par Claude Code compte comme du travail tant qu’il affiche quelque chose. Arrêtez-le avant de fermer le capot sur batterie.
  - Seuls les dossiers par défaut sont surveillés (`~/.claude`, `~/.codex`), pas ceux déplacés avec `CLAUDE_CONFIG_DIR` ou `CODEX_HOME`.
- **Les autres agents** ne sont pas encore reconnus. Sur secteur, cela ne change rien.
- **Apps similaires.** N’en utilisez qu’une à la fois. One Eye Open rétablit le réglage de veille toutes les 5 secondes, sauf en pause.
- **Un utilisateur par Mac.** Le programme d’arrière-plan surveille les journaux de la personne qui l’a installé.

## Ce qui tourne sur votre Mac

Contrôler la veille demande des droits d’administrateur ; voici donc ce que vous installez :

- **Le programme d’arrière-plan** ([helper.sh](../../helper/helper.sh)) est un seul script shell commenté, exécuté en root. Toutes les 5 secondes, il vérifie l’alimentation, le capot, la batterie, la température et, sur batterie, les journaux des agents. Il modifie deux réglages, `pmset disablesleep` et le mode Économie d’énergie, et rétablit les deux quand il s’arrête.
- **L’app** se limite à l’icône et au menu. Elle écrit vos choix dans `~/.one-eye-open`, où le programme d’arrière-plan les lit.
- **Rien ne quitte votre Mac.** Aucune des deux parties n’utilise le réseau. Dans les journaux des agents, seule l’heure du dernier message est lue.
- **Le journal**, dans `/var/log/one-eye-open.log`, indique quand et pourquoi la veille a été bloquée ou autorisée.

[Les tests](../../tests) s’exécutent sans root et ne modifient rien. De plus, chaque changement est installé, utilisé et supprimé sur des Mac vierges sous macOS 15 et 26, avec puce Apple et Intel. Ces machines n’ont ni capot ni batterie : la fermeture du capot n’a donc été testée qu’à la main, sur un MacBook Pro.

## Alternatives

Il existe beaucoup de bonnes apps pour cela. Si vous voulez des minuteurs ou une activation manuelle, essayez [Insomnia](https://github.com/krishhgg/Insomnia). Si vous utilisez d’autres agents de code, [Double Shot](https://github.com/noahelhadedy/double-shot) en connaît davantage.

## À propos de cette traduction

Cette traduction a été faite par IA ; la [version anglaise](../../README.md) fait référence. Si quelque chose sonne faux, ouvrez une issue.

## Licence

[MIT](../../LICENSE)
