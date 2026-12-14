extends Node

## Gestionnaire global des changements de niveau (autoload `LevelManager`).
##
## Il gere le fondu au noir, le chargement de la scene et le replacement du
## joueur dans la scene de destination.
##
## Comme dans un metroidvania, quand on arrive depuis une autre scene le joueur
## apparait sur la `LevelTransition` qui relie le nouveau niveau au precedent,
## puis avance dans le sens oppose a cette sortie (il "ressort" de la porte).
##
## Exemple depuis un trigger :
##     LevelManager.change_level("res://levels/Chambre_eveil.tscn", &"from_chambre")

signal level_change_started(scene_path: String)
signal level_changed(scene_path: String)

const PLAYER_GROUP: StringName = &"player"
const SPAWN_GROUP: StringName = &"level_spawn"
const TRANSITION_GROUP: StringName = &"level_transition"

## Duree du fondu (aller et retour).
@export var fade_duration := 0.2
@export var fade_color := Color.BLACK

## Distance (en pixels) a laquelle le joueur est place devant la transition
## d'arrivee, dans le sens ou il penetre dans le niveau.
@export var arrival_nudge := 5

## Vitesse (px/s) utilisee pour l'elan d'entree et de sortie des portes.
@export var entry_speed := 260.0

## Duree (s) pendant laquelle le joueur continue d'avancer en entrant.
@export var entry_duration := 0.45

## Duree (s) pendant laquelle l'ecran reste noir apres le chargement, pendant
## laquelle le joueur commence deja a sortir de la porte. Le fondu d'entree
## ne revele donc qu'une partie du deplacement.
@export var black_hold := 0.15

var _transitioning := false
var _pending_spawn_id: StringName = &""
var _pending_scene_path := ""
## Scene d'ou vient le joueur (vide si l'arrivee ne vient pas d'une transition).
var _pending_source_scene := ""
## Joueur et direction a animer une fois le fondu d'entree termine.
var _arrival_player: Node2D = null
var _arrival_direction := Vector2.ZERO
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_fade_layer()


## Indique si un changement de niveau est en cours.
func is_transitioning() -> bool:
	return _transitioning


## Change de niveau et place le joueur sur le spawn `spawn_id`.
## `spawn_id` vide utilise le spawn par defaut du niveau.
## `source_scene` est la scene d'ou vient le joueur : si elle est fournie, le
## joueur apparait sur la transition qui y ramene et avance dans le sens oppose.
## `exit_direction` est la direction de sortie souhaitee (facultative) : elle
## sert a faire continuer le joueur pendant le fondu au noir.
func change_level(scene_path: String, spawn_id: StringName = &"", source_scene: String = "", exit_direction: Vector2 = Vector2.ZERO) -> void:
	if _transitioning:
		return
	if scene_path.is_empty():
		push_error("LevelManager : aucun chemin de scene fourni.")
		return

	_transitioning = true
	_pending_spawn_id = spawn_id
	_pending_scene_path = scene_path
	_pending_source_scene = source_scene
	_arrival_player = null
	_arrival_direction = Vector2.ZERO
	level_change_started.emit(scene_path)

	# Un changement de niveau ne doit jamais laisser le jeu en pause.
	get_tree().paused = false

	# Le joueur continue d'avancer pendant le fondu, comme s'il terminait sa
	# traversee de la porte.
	_play_exit_motion(exit_direction)

	await _fade_to(1.0)

	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("LevelManager : impossible de charger '%s' (erreur %d)." % [scene_path, error])
		_pending_spawn_id = &""
		_pending_source_scene = ""
		_transitioning = false
		await _fade_to(0.0)
		return

	# `change_scene_to_file` est differe : attendre que la nouvelle scene soit prete.
	await get_tree().process_frame
	await get_tree().process_frame

	_apply_spawn(_pending_spawn_id)
	level_changed.emit(_pending_scene_path)

	_pending_spawn_id = &""
	_pending_source_scene = ""

	# On demarre l'elan tout de suite, mais l'ecran reste noir un instant :
	# le fondu ne revele ainsi que la fin de la manoeuvre.
	var has_arrival_motion := _arrival_player != null and _arrival_direction != Vector2.ZERO
	_play_arrival_motion()

	if has_arrival_motion:
		await _wait(black_hold)

	await _fade_to(0.0)
	_transitioning = false


## Recharge le niveau courant en revenant au spawn demande.
func reload_level(spawn_id: StringName = &"") -> void:
	var level := get_tree().current_scene
	if level == null:
		return

	var path := level.scene_file_path
	if path.is_empty():
		push_warning("LevelManager : la scene courante n'a pas de fichier associe.")
		return

	change_level(path, spawn_id)


func _apply_spawn(spawn_id: StringName) -> void:
	var level := get_tree().current_scene
	if level == null:
		return

	var player := _find_player(level)
	if player == null:
		push_warning("LevelManager : aucun joueur trouve dans '%s'." % _pending_scene_path)
		return

	var spawn := _find_spawn(spawn_id)
	var transition := _find_back_transition(spawn)

	# Sans transition d'arrivee connue, on garde le placement classique sur le spawn.
	if transition == null:
		if spawn == null:
			push_warning("LevelManager : aucun spawn trouve dans '%s'." % _pending_scene_path)
			return
		player.global_position = spawn.global_position
		_stop_player(player)
		return

	var entry_dir := _get_entry_direction(transition, spawn)
	if entry_dir == Vector2.ZERO:
		# Direction inconnue : on se pose simplement sur le point de liaison.
		player.global_position = transition.global_position
		_stop_player(player)
		return

	# Apparait juste devant la porte, puis s'en eloigne : on "sort" du niveau
	# precedent dans le sens oppose a la sortie de cette transition.
	player.global_position = transition.global_position + entry_dir * arrival_nudge
	_stop_player(player)
	_arrival_player = player
	_arrival_direction = entry_dir

	# Tant que le joueur chevauche la transition d'arrivee, on l'ignore pour
	# eviter un changement de niveau en boucle.
	if transition.has_method("ignore_body_until_exit"):
		transition.ignore_body_until_exit(player)


## Fait continuer le joueur dans sa direction de deplacement pendant le fondu
## de sortie, pour qu'il termine sa traversee de la porte au lieu de s'arreter.
func _play_exit_motion(hint: Vector2) -> void:
	if _pending_source_scene.is_empty():
		return

	var level := get_tree().current_scene
	if level == null:
		return

	var player := _find_player(level)
	if player == null:
		return

	var body := player as CharacterBody2D
	var speed := entry_speed
	var direction := Vector2.ZERO

	# Priorite 1 : l'elan reel du joueur (il continue son chemin).
	if body != null and absf(body.velocity.x) > 1.0:
		direction.x = signf(body.velocity.x)
		speed = maxf(absf(body.velocity.x), entry_speed)

	# Priorite 2 : la direction configuree sur la transition.
	if direction == Vector2.ZERO and absf(hint.x) > 0.01:
		direction.x = signf(hint.x)

	# Priorite 3 : l'orientation du personnage.
	if direction == Vector2.ZERO and player.has_method("get_facing"):
		var facing: Vector2 = player.get_facing()
		if absf(facing.x) > 0.01:
			direction.x = signf(facing.x)

	if direction == Vector2.ZERO:
		return

	direction = direction.normalized()
	if player.has_method("start_entry_motion"):
		player.start_entry_motion(direction, speed, fade_duration + 0.15, false)
	elif body != null:
		body.velocity.x = direction.x * speed


## Joue l'elan d'entree du joueur (appele quand le fondu est termine).
func _play_arrival_motion() -> void:
	if _arrival_player == null or not is_instance_valid(_arrival_player):
		_arrival_player = null
		_arrival_direction = Vector2.ZERO
		return

	if _arrival_direction != Vector2.ZERO:
		_start_entry_motion(_arrival_player, _arrival_direction)

	_arrival_player = null
	_arrival_direction = Vector2.ZERO


## Cherche, dans le niveau courant, la transition qui ramene a la scene d'ou
## vient le joueur.
func _find_back_transition(spawn: LevelSpawn) -> LevelTransition:
	if _pending_source_scene.is_empty():
		return null

	var best: LevelTransition = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group(TRANSITION_GROUP):
		var transition := node as LevelTransition
		if transition == null:
			continue
		if transition.target_scene != _pending_source_scene:
			continue

		if spawn == null:
			return transition

		var distance := transition.global_position.distance_squared_to(spawn.global_position)
		if distance < best_distance:
			best = transition
			best_distance = distance

	return best


## Direction dans laquelle le joueur doit avancer en arrivant.
## C'est l'oppose de la direction de sortie de la transition qui ramene au
## niveau precedent.
func _get_entry_direction(transition: LevelTransition, spawn: LevelSpawn) -> Vector2:
	if transition.exit_direction != Vector2.ZERO:
		return -transition.exit_direction.normalized()

	if spawn != null:
		var delta := spawn.global_position - transition.global_position
		if delta.length() > 1.0:
			return delta.normalized()

	return Vector2.ZERO


func _stop_player(player: Node2D) -> void:
	var body := player as CharacterBody2D
	if body != null:
		body.velocity = Vector2.ZERO


func _start_entry_motion(player: Node2D, direction: Vector2) -> void:
	if player.has_method("start_entry_motion"):
		player.start_entry_motion(direction, entry_speed, entry_duration)
		return

	var body := player as CharacterBody2D
	if body != null:
		body.velocity = direction * entry_speed


func _find_player(level: Node) -> Node2D:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node2D
	if player:
		return player

	var players := level.find_children("*", "Player", true, false)
	if players.is_empty():
		return null
	return players.front() as Node2D


func _find_spawn(spawn_id: StringName) -> LevelSpawn:
	var fallback: LevelSpawn = null
	var default_spawn: LevelSpawn = null

	for node in get_tree().get_nodes_in_group(SPAWN_GROUP):
		var spawn := node as LevelSpawn
		if spawn == null:
			continue
		if fallback == null:
			fallback = spawn
		if spawn.is_default:
			default_spawn = spawn
		if spawn_id != &"" and spawn.spawn_id == spawn_id:
			return spawn

	return default_spawn if default_spawn != null else fallback


func _build_fade_layer() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 128
	add_child(_fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(fade_color, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)


func _fade_to(alpha: float) -> void:
	if _fade_rect == null:
		return

	if is_equal_approx(_fade_rect.color.a, alpha):
		return

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade_rect, "color:a", alpha, fade_duration)
	await tween.finished


## Pause (meme si le jeu est en pause) sans toucher au fondu.
func _wait(seconds: float) -> void:
	if seconds <= 0.0:
		return

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_interval(seconds)
	await tween.finished
