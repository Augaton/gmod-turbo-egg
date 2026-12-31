# Garry's Mod Turbo

[English](README.md)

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
| `SCRIPT_UPDATE` | `1` : le script de démarrage se met à jour seul. `0` : il ne change qu'à la réinstallation |

Un serveur installé avant la version 1.0.0 doit être réinstallé une fois. Son `GLUA_TURBO` reste à `1` ou `0` : choisis `auto`.

## Mises à jour

| Quoi | Quand |
|---|---|
| Garry's Mod | À chaque démarrage |
| glua-turbo | À chaque démarrage s'il est activé, vers sa dernière [release](https://github.com/Augaton/glua-turbo/releases) |
| Rusty SRCDS | Tout seul (réglable dans `rusty.ini`), sauf si `RUSTY_VERSION` fixe une version |
| Script de démarrage | À chaque démarrage, vers la dernière [release](https://github.com/Augaton/gmod-turbo-egg/releases) de ce dépôt. S'il échoue avant de lancer le moteur, l'ancienne version revient |
| gmsv_async_stdout et MySQLOO | À la réinstallation du serveur |
| L'egg | Bouton de mise à jour dans Pelican |

La réinstallation garde ces fichiers : `server.cfg`, `autoexec.cfg`, `mount.cfg`, `network.cfg`, `game.cfg`, `listenserver.cfg`, `mapcycle.txt` et `settings/users.txt`. Les autres fichiers d'origine de Garry's Mod sont remis à neuf.

## En cas de problème

| Message | Solution |
|---|---|
| `SHA-256 not found` | GitHub limite les téléchargements : réessaie dans une heure |
| `SteamCMD could not install Garry's Mod` | Libère du disque puis réinstalle |
| `not found: reinstall the server` | Réinstalle le serveur depuis le panel |
| `these modules in garrysmod/lua/bin do not work here` | Installe leur version `_linux64.dll` |
| `could not be installed, keeping the current version` | Vérifie que cette version existe dans les [releases](https://github.com/Augaton/rusty-srcds/releases), puis redémarre |
| `extra arguments ignored` | Ferme le guillemet dans `EXTRA_ARGS` |
| `start script … failed, back to …` | Rien à faire : l'ancienne version tourne, et la version en échec est ignorée |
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

### Rusty SRCDS 1.3.13

CPU utilisé (100 % = un cœur) :

| | Rusty 1.3.2 | Rusty 1.3.13 | Rusty 1.3.13 + glua-turbo |
|---|---:|---:|---:|
| 64 joueurs | 52 % | 48 % | 53 % |
| 64 joueurs et 80 hooks d'addons | 70 % | 62 % | 73 % |
| 64 joueurs et 300 props en mouvement | 106 % | 105 % | 98 % |
| Serveur vide, 33 ticks par seconde, `gm_flatgrass` | 0,64 % | 0,16 % | – |

Binaires publiés de Rusty, mesurés en alternance le 31 décembre 2026 (3 passages, 2 pour le serveur vide). Ne pas comparer avec les tableaux du dessus : la machine n'était pas la même. Quelques points d'écart entre deux passages sont normaux. Un serveur vide se met en veille depuis la 1.3.3 ; avec `+sv_hibernate_think 1`, il utilise 0,6 %.

## Publier une version

1. Modifie les fichiers de `src/` et augmente `EGG_VERSION` dans `src/main.sh`.
2. Lance `python3 build.py`, puis pousse sur `main`.
3. Crée une release dont le tag est `v` suivi de cette version, par exemple `v1.0.1`.

`src/start.sh` et `src/install.sh` n'arrivent sur un serveur qu'à la réinstallation.

## Licence de Rusty SRCDS

Un hébergeur ne peut pas proposer Rusty SRCDS à ses clients sans l'accord écrit d'Oracle, l'auteur de Lemni SRCDS. Voir [sa licence](https://github.com/Augaton/rusty-srcds/blob/main/LICENSE.md).
