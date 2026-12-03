@tool
class_name LevelSpawn extends Marker2D

## Point d'apparition du joueur dans un niveau.
##
## Placez-en un sur chaque point d'arrivee et donnez-lui un identifiant
## (`spawn_id`). Un `LevelTransition` de destination cible cet identifiant
## via `target_spawn`.

const _COLOR: Color = Color(0.25, 1.0, 0.45, 0.9)

@export var spawn_id: StringName = &"start":
	set(value):
		spawn_id = value
		queue_redraw()

## Spawn utilise quand aucun identifiant n'est demande.
@export var is_default: bool = false


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group(&"level_spawn")
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 7.0, Color(_COLOR, 0.35))
	draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 24, _COLOR, 2.0)
	draw_line(Vector2(0, -18), Vector2(0, 18), _COLOR, 1.5)
	draw_line(Vector2(-18, 0), Vector2(18, 0), _COLOR, 1.5)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(16, -8),
		String(spawn_id),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		14,
		Color.WHITE
	)
