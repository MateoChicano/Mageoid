@tool
class_name LevelTransition extends Area2D

## Zone qui change de niveau quand le joueur la traverse.
##
## Reglez `target_scene` sur la scene de destination et `target_spawn` sur
## l'identifiant du `LevelSpawn` d'arrivee.

## Chemin vers la scene de destination (res://...).
@export_file("*.tscn") var target_scene: String = ""

## Identifiant du `LevelSpawn` d'arrivee dans la scene cible.
@export var target_spawn: StringName = &"start"

## Direction dans laquelle le joueur sort du niveau par cette zone.
## Zero = deduite automatiquement (du spawn d'arrivee vers la zone).
## En arrivant par cette transition, le joueur avance dans le sens oppose.
@export var exit_direction: Vector2 = Vector2.ZERO

## Si vrai, la zone ne peut declencher qu'une seule fois par chargement.
@export var one_shot: bool = true

## Taille du rectangle dessine dans l'editeur (doit correspondre a la forme).
@export var visual_size: Vector2 = Vector2(48, 100):
	set(value):
		visual_size = value
		queue_redraw()

@export var visual_color: Color = Color(0.3, 0.85, 1.0, 0.28):
	set(value):
		visual_color = value
		queue_redraw()

var _triggered := false
## Corps ignore jusqu'a ce qu'il quitte la zone (joueur qui vient d'arriver).
var _ignored_body: Node = null
var _ignore_deadline_msec := 0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	area_entered.connect(_on_area_entered)
	if not Engine.is_editor_hint():
		add_to_group(&"level_transition")


func _physics_process(_delta: float) -> void:
	if _ignored_body == null:
		return
	# Securite : on ne bloque jamais indefiniment la transition.
	if not is_instance_valid(_ignored_body) or Time.get_ticks_msec() >= _ignore_deadline_msec:
		_ignored_body = null


## Ignore `body` jusqu'a ce qu'il sorte de la zone.
## Utilise a l'arrivee pour eviter de re-changer de niveau immediatement.
func ignore_body_until_exit(body: Node) -> void:
	_ignored_body = body
	_ignore_deadline_msec = Time.get_ticks_msec() + 2000


func _draw() -> void:
	var rect := Rect2(-visual_size / 2.0, visual_size)
	draw_rect(rect, visual_color)
	draw_rect(rect, Color(visual_color, minf(visual_color.a + 0.45, 1.0)), false, 2.0)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(-visual_size.x / 2.0, -visual_size.y / 2.0 - 8.0),
		"NIVEAU",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		16,
		Color(0.85, 0.95, 1.0, 0.9)
	)


func _on_body_entered(body: Node2D) -> void:
	_try_trigger(body)


func _on_area_entered(area: Area2D) -> void:
	_try_trigger(area.owner if area.owner != null else area)


func _on_body_exited(body: Node2D) -> void:
	if body == _ignored_body:
		_ignored_body = null


func _try_trigger(node: Node) -> void:
	if _triggered or node == null:
		return
	if _is_ignored(node):
		return
	if not _is_player(node):
		return
	if target_scene.is_empty():
		push_warning("LevelTransition : aucune scene cible configuree.")
		return

	if one_shot:
		_triggered = true

	var source_scene := ""
	var level := get_tree().current_scene
	if level != null:
		source_scene = level.scene_file_path
	LevelManager.change_level(target_scene, target_spawn, source_scene, exit_direction)


func _is_ignored(node: Node) -> bool:
	if _ignored_body == null:
		return false
	if node == _ignored_body:
		return true
	if node.owner == _ignored_body:
		return true
	return false


func _is_player(node: Node) -> bool:
	if node is Player:
		return true
	if node.is_in_group(&"player"):
		return true

	var owner_node := node.owner
	if owner_node == null:
		return false
	return owner_node is Player or owner_node.is_in_group(&"player")
