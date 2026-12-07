class_name BulletTrail extends Node2D
## Trainee de particules lisse pour projectiles rapides.
##
## Un GPUParticles2D classique emet toutes ses particules a la position du
## projectile au moment de la frame. A 1500 px/s et 60 fps, cela cree un
## "paquet" tous les 25 px : des tas de particules a intervalles reguliers.
##
## Ici, on interpole l'emission le long du segment parcouru entre deux frames.
## La trainee reste donc continue quelle que soit la vitesse du projectile.
## Implementation compatible avec le renderer GL Compatibility (contrairement
## a GPUParticles2D.emit_particle(), indisponible dans ce mode).
##
## Utilisation : ajouter ce noeud comme enfant du projectile. Il lit
## automatiquement la position globale de son parent.

@export_group("Apparence")
## Couleur au niveau du projectile.
@export var color_start: Color = Color(1.0, 0.9, 0.45, 0.55)
## Couleur en fin de vie des particules (mettre l'alpha a 0 pour disparaitre).
@export var color_end: Color = Color(1.0, 0.2, 0.0, 0.0)
## Taille initiale des particules (le sprite de base fait 32 px).
@export var start_scale: float = 0.45
## Variation aleatoire de taille (0.3 = +/-30 %).
@export var size_variation: float = 0.3

@export_group("Trainee")
## Duree de vie d'une particule, en secondes.
@export var lifetime: float = 0.22
## Variation aleatoire de duree de vie (0.3 = +/-30 %).
@export var lifetime_variation: float = 0.3
## Distance entre deux particules le long du trajet, en pixels.
@export var spacing: float = 4.0
## Nombre maximum de particules affichees simultanement.
@export var max_particles: int = 96
## Ecart aleatoire perpendiculaire au trajet, en pixels.
@export var spread: float = 2.0
## Vitesse de derive aleatoire des particules, en px/s.
@export var drift: float = 14.0

class TrailParticle:
	var sprite: Sprite2D
	var velocity: Vector2
	var age: float
	var max_age: float
	var initial_scale: float

static var _texture: GradientTexture2D = null

var _particles: Array[TrailParticle] = []
var _pool: Array[Sprite2D] = []
var _material: CanvasItemMaterial
var _last_position: Vector2
var _accumulator: float = 0.0
var _has_started: bool = false
var _emitting: bool = true
var _detached: bool = false


func _ready() -> void:
	# Le noeud vit dans le repere monde : ses particules ne doivent pas suivre
	# le projectile, sinon elles "collent" au boulet au lieu de former une trainee.
	top_level = true
	transform = Transform2D.IDENTITY
	_ensure_resources()


func _process(delta: float) -> void:
	if _emitting:
		_emit_along_path()
	_update_particles(delta)

	if _detached and _particles.is_empty():
		queue_free()


## Detache la trainee du projectile pour qu'elle finisse de s'effacer apres
## un impact au lieu de disparaitre d'un coup avec lui.
func detach() -> void:
	if _detached:
		return
	_detached = true
	_emitting = false

	var scene := get_tree().current_scene
	if scene == null:
		return
	if get_parent() == scene:
		return

	var world_transform := global_transform
	get_parent().remove_child(self)
	scene.add_child(self)
	global_transform = world_transform


func _emit_along_path() -> void:
	var source := get_parent() as Node2D
	if source == null:
		return

	var current := source.global_position
	if not _has_started:
		_last_position = current
		_has_started = true
		return

	var segment := current - _last_position
	var distance := segment.length()
	if distance <= 0.0001:
		return

	var direction := segment / distance
	var perpendicular := direction.orthogonal()

	# _accumulator contient la distance deja parcourue depuis la derniere
	# particule emise. On avance de spacing en spacing le long du segment.
	var total := _accumulator + distance
	var travelled := spacing - _accumulator
	while travelled <= distance:
		if _particles.size() < max_particles:
			var spawn_position := _last_position + direction * travelled
			spawn_position += perpendicular * randf_range(-spread, spread)
			_spawn(spawn_position)
		travelled += spacing

	_accumulator = fposmod(total, spacing)
	_last_position = current


func _spawn(world_position: Vector2) -> void:
	var sprite := _acquire_sprite()
	sprite.visible = true
	sprite.position = world_position
	sprite.rotation = randf() * TAU

	var particle := TrailParticle.new()
	particle.sprite = sprite
	particle.age = 0.0
	particle.max_age = lifetime * randf_range(1.0 - lifetime_variation, 1.0 + lifetime_variation)
	particle.initial_scale = start_scale * randf_range(1.0 - size_variation, 1.0 + size_variation)
	particle.velocity = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized() * randf_range(0.0, drift)

	sprite.scale = Vector2.ONE * particle.initial_scale
	sprite.modulate = color_start
	_particles.append(particle)


func _update_particles(delta: float) -> void:
	for i in range(_particles.size() - 1, -1, -1):
		var particle := _particles[i]
		particle.age += delta
		var t := particle.age / particle.max_age
		if t >= 1.0:
			_release_particle(i)
			continue

		particle.sprite.position += particle.velocity * delta
		particle.sprite.modulate = color_start.lerp(color_end, t)
		particle.sprite.scale = Vector2.ONE * particle.initial_scale * (1.0 - t)


func _acquire_sprite() -> Sprite2D:
	if not _pool.is_empty():
		return _pool.pop_back()

	var sprite := Sprite2D.new()
	sprite.texture = _texture
	sprite.material = _material
	add_child(sprite)
	return sprite


func _release_particle(index: int) -> void:
	var particle := _particles[index]
	particle.sprite.visible = false
	_pool.append(particle.sprite)
	_particles.remove_at(index)


func _ensure_resources() -> void:
	if _texture == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		gradient.colors = PackedColorArray([
			Color(1, 1, 1, 1),
			Color(1, 1, 1, 0.65),
			Color(1, 1, 1, 0),
		])

		_texture = GradientTexture2D.new()
		_texture.gradient = gradient
		_texture.fill = GradientTexture2D.FILL_RADIAL
		_texture.fill_from = Vector2(0.5, 0.5)
		_texture.fill_to = Vector2(0.5, 0.0)
		_texture.width = 32
		_texture.height = 32

	_material = CanvasItemMaterial.new()
	_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
