@tool
extends StaticBody2D

## Porte provisoire de blockout : bloque le passage tant que le joueur n'a pas
## toutes les capacites de `required` (ou tant que le boss de la salle est en vie).
## A remplacer plus tard par le vrai obstacle (mur a bombes, bloc de glace...).

## Capacites exigees (toutes).
@export var required: Array[PlayerAbilities.Ability] = []
## Si vrai, s'ouvre quand il ne reste plus de noeud du groupe `boss`.
@export var needs_boss_defeated := false
@export var size := Vector2(32, 96):
	set(value):
		size = value
		_refresh_size()
@export var color := Color.WHITE

## Salles dont le boss a deja ete vaincu pendant cette session.
static var _defeated := {}

var _open := false


func _ready() -> void:
	_refresh_size()
	$MeshInstance2D.modulate = color
	if Engine.is_editor_hint():
		return
	UpgradeManager.abilities_changed.connect(_refresh)
	if needs_boss_defeated and _defeated.has(owner.scene_file_path):
		for boss in _bosses():
			boss.queue_free()
	_refresh()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _open or not needs_boss_defeated:
		return
	if _bosses().is_empty():
		_defeated[owner.scene_file_path] = true
		_refresh()


func is_open() -> bool:
	return _open


func _bosses() -> Array[Node]:
	return get_tree().get_nodes_in_group(&"boss").filter(
		func(node: Node) -> bool: return not node.is_queued_for_deletion())


func _refresh() -> void:
	_open = not needs_boss_defeated or _defeated.has(owner.scene_file_path)
	for ability in required:
		_open = _open and UpgradeManager.has_ability(ability)
	$CollisionShape2D.set_deferred("disabled", _open)
	$MeshInstance2D.modulate = Color(color, 0.12 if _open else 0.9)


func _refresh_size() -> void:
	if not has_node("CollisionShape2D"):
		return
	var shape := RectangleShape2D.new()
	shape.size = size
	$CollisionShape2D.shape = shape
	$MeshInstance2D.scale = size
