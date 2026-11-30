# Système de capacités (Upgrades)

Le joueur possède un **kit de base** toujours actif :

- Tir normal
- Saut mural
- Accroupissement
- Toutes les mécaniques de visée (directionnelle, haut, diagonale, libre)

Tout le reste se débloque avec un noeud **`Upgrade`** placé dans un niveau.

## Ajouter une capacité dans un niveau

1. Instancier `Items/Upgrades/upgrade.tscn` dans la scène du niveau.
2. Sélectionner le noeud.
3. Dans l'inspecteur :
   - `type` : laisser sur **Ability**
   - `ability` : choisir la capacité à débloquer
4. C'est tout. Au contact du joueur, l'objet :

   - débloque la capacité via `UpgradeManager`,
   - affiche un message dans le HUD,
   - se supprime.

La couleur de l'objet est automatiquement dérivée du groupe de la capacité. On peut
la forcer avec `custom_color`.

## API rapide

`UpgradeManager` est un autoload (voir `project.godot`).

```gdscript
# Vérifier une capacité
if UpgradeManager.has_ability(PlayerAbilities.Ability.GRAPPLE_BEAM):
    ...

# Débloquer / retirer
UpgradeManager.unlock(PlayerAbilities.Ability.MORPH_BALL)
UpgradeManager.lock(PlayerAbilities.Ability.MORPH_BALL) # impossible pour une capacité de base

# Debug
UpgradeManager.unlock_all()
UpgradeManager.reset_to_defaults()
print(UpgradeManager.get_debug_summary())

# Sauvegarde manuelle
UpgradeManager.save_to_file()
UpgradeManager.load_from_file()

# Sauvegarde automatique à chaque déblocage
UpgradeManager.auto_save = true
```

Signaux disponibles :

- `ability_unlocked(ability)`
- `ability_locked(ability)`
- `abilities_changed`

## Où sont branchées les capacités actuelles

| Capacité | Utilisée par |
|---|---|
| `WALL_JUMP` | `player.gd` (saut mural) |
| `CROUCH` | `player.gd` (accroupissement) |
| `AIM*` | `player.gd` (visée) |
| `MORPH_BALL` | `player.gd` (transformation) |
| `HIGH_JUMP` | `player.gd` (force de saut) |
| `GRAPPLE_BEAM` | `player.gd` (grappin) |
| `NORMAL_SHOT` | `handgun.gd` (tir de base) |
| `CHARGE_BEAM` | `handgun.gd` (tir chargé) |
| `BOMBS` | `handgun.gd` (bombe en Morph Ball) |
| `MISSILES` / `SUPER_MISSILES` | `handgun.gd` (armes spéciales) |
| `SPAZER` | `handgun.gd` (tir triple) |

Les autres capacités (`ICE_BEAM`, `SPACE_JUMP`, `SCREW_ATTACK`, etc.) sont déjà
déclarées dans `PlayerAbilities` et peuvent être débloquées par un `Upgrade` ; il
suffit ensuite de brancher leur effet dans le script concerné.

## Test rapide

Pour tester toutes les capacités sans placer d'objets :

```gdscript
# Items/Upgrades/upgrade_manager.gd
const DEBUG_UNLOCK_ALL := true
```

Ou, à l'exécution :

```gdscript
UpgradeManager.unlock_all()
```
