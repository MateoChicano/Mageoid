# Blockout des salles

Une scène jouable par salle de la [carte](MAP_LAYOUT.md), rangée par zone dans
`Mageoid/levels/<Zone>/`. Tout est en formes simples : aucun asset final.

- Aperçus : [Cristallerie](blockout/cristallerie.png) · [Marais](blockout/marais.png) ·
  [Fournaise](blockout/fournaise.png) · [Abysses](blockout/abysses.png) ·
  [Cathédrale](blockout/cathedrale.png) · [Nécropole](blockout/necropole.png) ·
  [Noyau](blockout/noyau.png) · [Nexus](blockout/nexus.png)
- Point de départ : `levels/Cristallerie/Atterrissage.tscn` (F6 dans Godot)

## Lire une salle

| Élément | Rôle |
|---|---|
| Plateforme fine et claire | se traverse par dessous |
| Trappe claire dans le sol | appuyer sur « bas » pour descendre |
| Barrière colorée `[CB+MS]` | s'ouvre quand le joueur a ces capacités |
| Barrière `[BOSS]` | s'ouvre quand le boss provisoire (gros gamboo) est vaincu |
| Eau, lave, sauvegarde | visuel seulement pour l'instant |

Les textes sont tous sous le nœud `Annotations`, à masquer d'un clic.

## Modifier

Retoucher la scène directement dans Godot, ou changer sa ligne dans
`tools/rooms_blockout.txt` (syntaxe en tête de fichier) puis :

```bash
python3 tools/generate_rooms.py --check           # vérifie sans rien écrire
python3 tools/generate_rooms.py --force c_hall    # régénère cette salle
python3 tools/generate_rooms.py --preview         # refait les aperçus
```

> **Attention :** `--force` écrase les retouches faites dans l'éditeur. Sans
> `--force`, une salle existante n'est jamais modifiée.
