extends Node

## Gestionnaire global des changements de niveau (autoload `LevelManager`).
##
## Il gere le fondu au noir, le chargement de la scene et le replacement du
## joueur sur un `LevelSpawn` de la scene de destination.
##
## Exemple depuis un trigger :
##     LevelManager.change_level("res://levels/Chambre_eveil.tscn", &"from_chambre")

signal level_change_started(scene_path: String)
signal level_changed(scene_path: String)

const PLAYER_GROUP: StringName = &"player"
const SPAWN_GROUP: StringName = &"level_spawn"

## Duree du fondu (aller et retour).
@export var fade_duration := 0.25
@export var fade_color := Color.BLACK

var _transitioning := false
var _pending_spawn_id: StringName = &""
var _pending_scene_path := ""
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
func change_level(scene_path: String, spawn_id: StringName = &"") -> void:
	if _transitioning:
		return
	if scene_path.is_empty():
		push_error("LevelManager : aucun chemin de scene fourni.")
		return

	_transitioning = true
	_pending_spawn_id = spawn_id
	_pending_scene_path = scene_path
	level_change_started.emit(scene_path)

	# Un changement de niveau ne doit jamais laisser le jeu en pause.
	get_tree().paused = false

	await _fade_to(1.0)

	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("LevelManager : impossible de charger '%s' (erreur %d)." % [scene_path, error])
		_pending_spawn_id = &""
		_transitioning = false
		await _fade_to(0.0)
		return

	# `change_scene_to_file` est differe : attendre que la nouvelle scene soit prete.
	await get_tree().process_frame
	await get_tree().process_frame

	_apply_spawn(_pending_spawn_id)
	level_changed.emit(_pending_scene_path)

	_pending_spawn_id = &""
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
	if spawn == null:
		push_warning("LevelManager : aucun spawn trouve dans '%s'." % _pending_scene_path)
		return

	player.global_position = spawn.global_position
	var body := player as CharacterBody2D
	if body != null:
		body.velocity = Vector2.ZERO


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
