@tool
class_name PlayerCamera
extends PhantomCamera2D

## Camera dediee au joueur.
##
## Regroupe toute la logique de camera du joueur :
## - le decalage de la camera dans la direction visee (style Metroid Dread) ;
## - les limites de la salle (sol et murs), sans collision physique.
##
## Les limites sont lues dans un [CollisionShape2D] rectangulaire place dans le
## niveau (par defaut `RoomBounds/CollisionShape2D`). Comme il s'agit des bords
## du cadre de la PhantomCamera, la vue ne peut jamais depasser le sol ni les
## murs de la salle.

## Decalage maximal de la camera dans la direction visee (en pixels monde).
@export var aim_offset: Vector2 = Vector2(140.0, 90.0)
## Vitesse de lissage du decalage de visee (plus grand = plus reactif).
@export var aim_lerp_speed: float = 8.0
## Chemin vers le [CollisionShape2D] qui delimite la salle. Le chemin est
## relatif a la camera. Laisser vide pour desactiver les limites de salle.
## [b]Note :[/b] la forme doit etre un rectangle non tourne et non mis a
## l'echelle.
@export var room_bounds_path: NodePath = NodePath("../../RoomBounds/CollisionShape2D")

var _player: Player


func _ready() -> void:
	super._ready()
	# En edition on conserve uniquement le comportement de base de la
	# PhantomCamera : evite d'ecraser les valeurs sauvegardees dans la scene.
	if Engine.is_editor_hint():
		return
	_player = get_parent() as Player
	_apply_room_limits()

	# Au changement de niveau, le joueur est replace sur un spawn apres le
	# chargement de la scene : on recentre alors la camera sans glissement.
	LevelManager.level_changed.connect(_on_level_changed)


func _physics_process(delta: float) -> void:
	if not Engine.is_editor_hint():
		_update_aim_offset(delta)
	super._physics_process(delta)


func _on_level_changed(_scene_path: String) -> void:
	snap_to_player()


## Recentre instantanement la camera sur le joueur, bornes de salle incluses.
## A utiliser apres un deplacement brutal du joueur (changement de niveau) pour
## eviter que la camera ne glisse depuis sa position precedente.
func snap_to_player() -> void:
	if not is_instance_valid(follow_target):
		return

	# Repart d'une base propre : pas d'inertie de visee ni de lookahead.
	_reset_lookahead()
	_follow_velocity_ref = Vector2.ZERO
	_rotation_velocity_ref = 0.0

	# Position desiree, bornee au rectangle de la salle comme le fait la
	# PhantomCamera lors d'un deplacement normal.
	var target := _get_target_position_offset()
	if _limit_inactive_pcam and not _tween_skip:
		target = _set_limit_clamp_position(target)

	global_position = target
	_follow_target_position = target
	_is_previous_tick_valid = true
	_transform_output = Transform2D(global_transform.get_rotation(), target)

	# Force le Camera2D de l'hote a suivre immediatement (sans interpolation).
	if is_instance_valid(_phantom_camera_manager):
		_phantom_camera_manager.pcam_teleport.emit(self)


## Applique le rectangle de la salle comme limites de la camera.
func _apply_room_limits() -> void:
	# Un limit_target explicite a la priorite : la PhantomCamera gere alors
	# elle-meme ses limites et refuserait nos valeurs.
	if room_bounds_path.is_empty() or not limit_target.is_empty():
		return

	var room_shape := get_node_or_null(room_bounds_path) as CollisionShape2D
	if room_shape == null or room_shape.shape == null:
		return

	var room_rect: Rect2 = room_shape.shape.get_rect()
	room_rect.position += room_shape.global_position

	limit_left = roundi(room_rect.position.x)
	limit_top = roundi(room_rect.position.y)
	limit_right = roundi(room_rect.end.x)
	limit_bottom = roundi(room_rect.end.y)


## Decale la camera vers la direction visee, comme dans Metroid Dread.
func _update_aim_offset(delta: float) -> void:
	if _player == null:
		return

	var target_offset := Vector2.ZERO
	if _player.is_aiming and _player.aim_direction != Vector2.ZERO:
		target_offset = Vector2(
			_player.aim_direction.x * aim_offset.x,
			_player.aim_direction.y * aim_offset.y
		)

	# Lissage exponentiel : fluide et independant du framerate.
	var weight := 1.0 - exp(-aim_lerp_speed * delta)
	follow_offset = follow_offset.lerp(target_offset, weight)
