# Garry's Mod Turbo

Egg [Pelican](https://pelican.dev) pour un serveur Garry's Mod optimisé.

| Moteur | Contenu |
|---|---|
| `rusty` (par défaut) | [Rusty SRCDS](https://github.com/Augaton/rusty-srcds) |
| `original` | srcds de Valve en 64 bits, [glua-turbo](https://github.com/Augaton/glua-turbo) et [gmsv_async_stdout](https://github.com/Augaton/gmsv_async_stdout) |

[MySQLOO](https://github.com/FredyH/MySQLOO) 9.7.6 s'active avec la variable `MYSQLOO`.

## Prérequis

- Un processeur x86-64 et environ 10 Go de disque.
- Des modules binaires en 64 bits (`gmsv_*_linux64.dll`). Les modules 32 bits ne se chargent pas : le démarrage les liste dans la console.

## Installation

Dans Pelican : Admin, Eggs, Importer, puis ce lien :

```
https://raw.githubusercontent.com/Augaton/gmod-turbo-egg/main/egg-gmod-turbo.yaml
```

## Réglages dans le panel

Le nom du serveur, le mot de passe, le mot de passe RCON, l'écran de chargement et le FastDL se règlent dans les variables. Un champ vide garde la valeur de `server.cfg`.

Le démarrage écrit ces réglages dans `cfg/panel.cfg` et ajoute `exec panel.cfg` à la fin de `server.cfg` si la ligne manque. Sans réglage dans le panel, `server.cfg` n'est pas touché.

| Variable | Valeurs |
|---|---|
| `GLUA_TURBO` | `auto` : activé sur `original`, coupé sur `rusty`. `1` : toujours activé. `0` : toujours coupé |
| `RUSTY_VERSION` | `latest`, ou un numéro comme `1.3.2` pour rester sur cette version |
| `EXTRA_ARGS` | Arguments ajoutés à la fin de la commande, par exemple `-allowlocalhttp +sv_hibernate_think 1` |

Un serveur installé avant l'ajout de ces options garde `GLUA_TURBO` à `1` ou `0` : choisis `auto`, puis réinstalle le serveur pour recevoir le nouveau script de démarrage.

## Mises à jour

| Quoi | Quand |
|---|---|
| Garry's Mod | À chaque démarrage |
| glua-turbo | À chaque démarrage s'il est activé, vers sa dernière [release](https://github.com/Augaton/glua-turbo/releases) |
| Rusty SRCDS | Tout seul (réglable dans `lemni.ini`), sauf si `RUSTY_VERSION` fixe une version |
| gmsv_async_stdout, MySQLOO et le script de démarrage | À la réinstallation du serveur |
| L'egg | Bouton de mise à jour dans Pelican |

La réinstallation garde ces fichiers : `server.cfg`, `autoexec.cfg`, `mount.cfg`, `network.cfg`, `game.cfg`, `listenserver.cfg`, `mapcycle.txt` et `settings/users.txt`. Les autres fichiers d'origine de Garry's Mod sont remis à neuf.

## En cas de problème

| Message | Solution |
|---|---|
| `somme SHA-256 introuvable` | GitHub limite les téléchargements : réessaie dans une heure |
| `SteamCMD n'a pas pu installer Garry's Mod` | Libère du disque puis réinstalle |
| `introuvable : réinstalle le serveur` | Réinstalle le serveur depuis le panel |
| `ces modules de garrysmod/lua/bin ne marchent pas ici` | Installe leur version `_linux64.dll` |
| `n'a pas pu être installé, la version présente est gardée` | Vérifie que cette version existe dans les [releases](https://github.com/Augaton/rusty-srcds/releases), puis redémarre |
| `arguments en plus ignorés` | Ferme le guillemet dans `EXTRA_ARGS` |
| Le serveur reste « en démarrage » | Il attend Steam : vérifie sa connexion et le token GSLT |

## Mesures

Médiane de 3 passages, le 27 décembre 2026. Machine virtuelle Xeon à 2,1 GHz, 2 cœurs pour le serveur, `gm_construct`, sandbox, 66 ticks par seconde. Les 64 joueurs sont simulés par le `botclient` de Rusty SRCDS.

CPU utilisé (100 % = un cœur) :

| | Original | Original + glua-turbo | Rusty 1.3.2 | Rusty 1.3.2 + glua-turbo |
|---|---:|---:|---:|---:|
| 64 joueurs | 113 % | 111 % | 56 % | 60 % |
| 64 joueurs et 80 hooks d'addons | 110 % | 112 % | 70 % | 80 % |
| 64 joueurs et 300 props en mouvement | 106 % | 105 % | 104 % | 99 % |
| 24 bots (`bot`), sans joueur | 22 % | 22 % | 17 % | 16 % |

Temps entre deux ticks, 99 % sont en dessous (15 ms est l'idéal) :

| | Original | Original + glua-turbo | Rusty 1.3.2 | Rusty 1.3.2 + glua-turbo |
|---|---:|---:|---:|---:|
| 64 joueurs | 51 ms | 57 ms | 20 ms | 21 ms |
| 64 joueurs et 80 hooks d'addons | 59 ms | 40 ms | 21 ms | 19 ms |
| 64 joueurs et 300 props en mouvement | 170 ms | 220 ms | 27 ms | 23 ms |

Durée d'un appel Lua, en nanosecondes :

| | Original | Original + glua-turbo | Rusty 1.3.2 | Rusty 1.3.2 + glua-turbo |
|---|---:|---:|---:|---:|
| `hook.Run`, 4 hooks | 183 | 30 | 10 | 11 |
| `hook.Run`, 40 hooks | 1370 | 127 | 100 | 107 |
| Champ d'une entité (`ent.champ`) | 65 | 0,3 | 0,3 | 0,3 |
| `Player:SteamID64` | 133 | 0,3 | 0,3 | 0,3 |

Mémoire à la fin : 291 Mo, 292 Mo, 332 Mo et 344 Mo.

- Rusty SRCDS apporte presque tout le gain de CPU avec des joueurs. Il utilise plus de mémoire dans ce test.
- glua-turbo accélère beaucoup les appels Lua du moteur original, mais son effet sur le CPU total ne dépasse pas le bruit de mesure ici. Il compte surtout pour les addons lourds en Lua.
- Sur Rusty 1.3.2, glua-turbo n'apporte pas de gain net dans ces mesures.
- Rusty 1.3.2 a été compilé depuis les sources, au commit du tag `v1.3.2`.

## Licence de Rusty SRCDS

Un hébergeur ne peut pas proposer Rusty SRCDS à ses clients sans l'accord écrit d'Oracle, l'auteur de Lemni SRCDS. Voir [sa licence](https://github.com/Augaton/rusty-srcds/blob/main/LICENSE.md).
