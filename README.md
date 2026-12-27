# Garry's Mod Turbo

Egg [Pelican](https://pelican.dev) pour un serveur Garry's Mod optimisé.

| Moteur | Contenu |
|---|---|
| `rusty` (par défaut) | [Rusty SRCDS](https://github.com/Augaton/rusty-srcds) et [glua-turbo](https://github.com/Augaton/glua-turbo) |
| `original` | srcds de Valve en 64 bits, glua-turbo et [gmsv_async_stdout](https://github.com/Augaton/gmsv_async_stdout) |

[MySQLOO](https://github.com/FredyH/MySQLOO) 9.7.6 s'active avec la variable `MYSQLOO`.

## Prérequis

- Un processeur x86-64 et environ 10 Go de disque.
- Des modules binaires en 64 bits (`gmsv_*_linux64.dll`). Les modules 32 bits ne se chargent pas.

## Installation

Dans Pelican : Admin, Eggs, Importer, puis ce lien :

```
https://raw.githubusercontent.com/Augaton/gmod-turbo-egg/main/egg-gmod-turbo.yaml
```

## Réglages dans le panel

Le nom du serveur, le mot de passe, l'écran de chargement et le FastDL se règlent dans les variables. Un champ vide garde la valeur de `server.cfg`.

Le démarrage écrit ces réglages dans `cfg/panel.cfg` et ajoute `exec panel.cfg` à la fin de `server.cfg` si la ligne manque. Sans réglage dans le panel, `server.cfg` n'est pas touché.

## Mises à jour

| Quoi | Quand |
|---|---|
| Garry's Mod | À chaque démarrage |
| glua-turbo | À chaque démarrage, vers sa dernière [release](https://github.com/Augaton/glua-turbo/releases) |
| Rusty SRCDS | Tout seul, réglable dans `lemni.ini` |
| gmsv_async_stdout, MySQLOO et le script de démarrage | À la réinstallation du serveur |
| L'egg | Bouton de mise à jour dans Pelican |

La réinstallation garde ces fichiers : `server.cfg`, `autoexec.cfg`, `mount.cfg`, `network.cfg`, `game.cfg`, `listenserver.cfg`, `mapcycle.txt` et `settings/users.txt`. Les autres fichiers d'origine de Garry's Mod sont remis à neuf.

## En cas de problème

| Message | Solution |
|---|---|
| `somme SHA-256 introuvable` | GitHub limite les téléchargements : réessaie dans une heure |
| `SteamCMD n'a pas pu installer Garry's Mod` | Libère du disque puis réinstalle |
| `introuvable : réinstalle le serveur` | Réinstalle le serveur depuis le panel |
| Le serveur reste « en démarrage » | Il attend Steam : vérifie sa connexion et le token GSLT |

## Mesures

Médiane de 3 passages, le 27 décembre 2026. Machine virtuelle Xeon à 2,1 GHz, 2 cœurs pour le serveur, `gm_construct`, sandbox, 66 ticks par seconde. Les 64 joueurs sont simulés par le `botclient` de Rusty SRCDS.

CPU utilisé (100 % = un cœur) :

| | Original | Original + glua-turbo | Rusty 1.3.1 | Rusty 1.3.1 + glua-turbo |
|---|---:|---:|---:|---:|
| 64 joueurs | 113 % | 111 % | 60 % | 60 % |
| 64 joueurs et 80 hooks d'addons | 110 % | 112 % | 80 % | 81 % |
| 64 joueurs et 300 props en mouvement | 106 % | 105 % | 116 % | 96 % |
| 24 bots (`bot`), sans joueur | 22 % | 22 % | 34 % | 39 % |

Temps entre deux ticks, 99 % sont en dessous (15 ms est l'idéal) :

| | Original | Original + glua-turbo | Rusty 1.3.1 | Rusty 1.3.1 + glua-turbo |
|---|---:|---:|---:|---:|
| 64 joueurs | 51 ms | 57 ms | 19 ms | 19 ms |
| 64 joueurs et 80 hooks d'addons | 59 ms | 40 ms | 21 ms | 21 ms |
| 64 joueurs et 300 props en mouvement | 170 ms | 220 ms | 26 ms | 24 ms |

Durée d'un appel Lua, en nanosecondes :

| | Original | Original + glua-turbo | Rusty 1.3.1 | Rusty 1.3.1 + glua-turbo |
|---|---:|---:|---:|---:|
| `hook.Run`, 4 hooks | 183 | 30 | 102 | 39 |
| `hook.Run`, 40 hooks | 1370 | 127 | 500 | 154 |
| Champ d'une entité (`ent.champ`) | 65 | 0,3 | 0,3 | 0,3 |
| `Player:SteamID64` | 133 | 0,3 | 0,3 | 0,3 |

Mémoire à la fin : 291 Mo, 292 Mo, 351 Mo et 379 Mo.

- Rusty SRCDS apporte presque tout le gain de CPU avec des joueurs. Il utilise plus de mémoire dans ce test.
- glua-turbo accélère beaucoup les appels Lua du moteur original, mais son effet sur le CPU total ne dépasse pas le bruit de mesure ici. Il compte surtout pour les addons lourds en Lua.
- Avec Rusty 1.3.2, compilé depuis les sources car pas encore publié, 40 hooks prennent 100 ns et 24 bots 17 % de CPU, sans glua-turbo.

## Licence de Rusty SRCDS

Un hébergeur ne peut pas proposer Rusty SRCDS à ses clients sans l'accord écrit d'Oracle, l'auteur de Lemni SRCDS. Voir [sa licence](https://github.com/Augaton/rusty-srcds/blob/main/LICENSE.md).
