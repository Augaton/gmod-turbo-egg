# Garry's Mod Turbo

Egg [Pelican](https://pelican.dev) pour un serveur Garry's Mod optimisé.

| Moteur | Contenu |
|---|---|
| `rusty` (par défaut) | [Rusty SRCDS](https://github.com/Augaton/rusty-srcds) et [glua-turbo](https://github.com/Augaton/glua-turbo) |
| `original` | srcds de Valve en 64 bits, glua-turbo et [gmsv_async_stdout](https://github.com/Augaton/gmsv_async_stdout) |

[MySQLOO](https://github.com/FredyH/MySQLOO) 9.7.6 s'active avec la variable `MYSQLOO`.

## Installation

Dans Pelican : Admin, Eggs, Importer, puis ce lien :

```
https://raw.githubusercontent.com/Augaton/gmod-turbo-egg/main/egg-gmod-turbo.yaml
```

## Mises à jour

| Quoi | Quand |
|---|---|
| Garry's Mod et glua-turbo | À chaque démarrage |
| Rusty SRCDS | Tout seul, réglable dans `lemni.ini` |
| gmsv_async_stdout, MySQLOO et le script de démarrage | À la réinstallation du serveur |
| L'egg | Bouton de mise à jour dans Pelican |

La réinstallation garde `server.cfg`.

## Licence de Rusty SRCDS

Un hébergeur ne peut pas proposer Rusty SRCDS à ses clients sans l'accord écrit d'Oracle, l'auteur de Lemni SRCDS. Voir [sa licence](https://github.com/Augaton/rusty-srcds/blob/main/LICENSE.md).
