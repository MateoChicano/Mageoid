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


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	if not Engine.is_editor_hint():
		add_to_group(&"level_transition")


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


func _try_trigger(node: Node) -> void:
	if _triggered or node == null:
		return
	if not _is_player(node):
		return
	if target_scene.is_empty():
		push_warning("LevelTransition : aucune scene cible configuree.")
		return

	if one_shot:
		_triggered = true
	LevelManager.change_level(target_scene, target_spawn)


func _is_player(node: Node) -> bool:
	if node is Player:
		return true
	if node.is_in_group(&"player"):
		return true

	var owner_node := node.owner
	if owner_node == null:
		return false
	return owner_node is Player or owner_node.is_in_group(&"player")
