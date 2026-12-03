# Système de changement de niveau

Le changement de niveau repose sur trois éléments :

- **`LevelManager`** (autoload, `levels/level_manager.gd`) : charge la scène,
  gère le fondu au noir et replace le joueur.
- **`LevelTransition`** (`levels/Assets/level_transition.tscn`) : zone qui
  déclenche le changement quand le joueur la traverse.
- **`LevelSpawn`** (`levels/Assets/level_spawn.tscn`) : point d'arrivée du
  joueur dans un niveau.

## Ajouter un trigger dans un niveau

1. Instancier `levels/Assets/level_transition.tscn` dans la scène du niveau.
2. Le placer sur le passage voulu (une porte, un bord de map, etc.).
3. Dans l'inspecteur :
   - `target_scene` : chemin de la scène de destination
     (ex. `res://levels/Chambre_eveil.tscn`)
   - `target_spawn` : identifiant du `LevelSpawn` d'arrivée
     (ex. `from_test`)
   - `one_shot` : ne déclencher qu'une fois par chargement (par défaut)
   - `visual_size` / `visual_color` : rendu de la zone dans l'éditeur
4. Vérifier que la zone de collision (`CollisionShape2D`) correspond à
   `visual_size`. Sa `collision_mask` doit inclure le joueur (64).

## Placer un point d'arrivée

1. Instancier `levels/Assets/level_spawn.tscn` dans la scène de destination.
2. Le positionner là où le joueur doit apparaître.
3. Dans l'inspecteur :
   - `spawn_id` : identifiant utilisé par les triggers (ex. `from_test`,
     `from_chambre`, `start`)
   - `is_default` : spawn utilisé quand aucun identifiant n'est demandé

Le joueur arrive sur le spawn dont l'identifiant correspond à `target_spawn`.
Si aucun ne correspond, le spawn `is_default` est utilisé, sinon le premier
trouvé.

> **Important :** évitez de placer le spawn d'arrivée à l'intérieur du trigger
> de retour, sinon le joueur risque de changer de niveau immédiatement.

## Depuis le code

```gdscript
# Changer de niveau
LevelManager.change_level("res://levels/Chambre_eveil.tscn", &"from_test")

# Recharger le niveau courant
LevelManager.reload_level(&"start")

# État
if LevelManager.is_transitioning():
    ...
```

Signaux disponibles :

- `level_change_started(scene_path)`
- `level_changed(scene_path)`

## Exemple déjà branché

- `levels/test_level.tscn` → `levels/Chambre_eveil.tscn` (spawn `from_test`)
- `levels/Chambre_eveil.tscn` → `levels/test_level.tscn` (spawn `from_chambre`)

Le joueur démarre au spawn `start` quand le niveau est lancé directement
(depuis le menu par exemple).
