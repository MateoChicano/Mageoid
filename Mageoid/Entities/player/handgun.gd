extends Node2D

enum Bullets {
	BULLET ,
	FIRE,
	ICE,
	ARCANE,
	LIGHTNING,
}

@export var default_bullet : Bullets

@onready var player : Player = self.get_parent()
@onready var idle_timer : Timer = player.get_node("Timers/idle_timer")
@onready var charge_timer : Timer = player.get_node("Timers/charge_timer")
@onready var heads_up_display : Control = player.get_node("HUDLayer/HeadsUpDisplay")

@onready var sprite : Sprite2D = $Sprite2D
@onready var handgun_pos : float = self.position.x
@onready var charge_ball : Node2D = $cannon/charge_ball

var bullet_scene : PackedScene

const BOMB_SCENE : PackedScene = preload("res://Entities/player/bullets/bomb.tscn")

## Multiplicateur de degats applique au tir charge.
const CHARGED_DAMAGE_MULTIPLIER : int = 5
## echelle du tir charge (le projectile charge est plus gros que le normal).
const CHARGED_BULLET_SCALE : Vector2 = Vector2(2, 2)
## Reduit la vitesse du tir charge
const CHARGED_SPEED_MULTIPLIER : float =  0.4
var missile_scene : PackedScene = load("res://Entities/player/bullets/missile.tscn")

var current_bullet : String
var available_weapons : Array = []
var current_weapon : String = ""
var weapon_index : int = 0

var max_ammo : int = 100
var ammo : int = max_ammo

var is_charging : bool = false
var is_spazer : bool = true

@export var spazer_spacing : float = 16.0

func _ready() -> void:
	self.visible = false
	charge_ball.visible = false
	if not UpgradeManager.ability_unlocked.is_connected(_on_ability_unlocked):
		UpgradeManager.ability_unlocked.connect(_on_ability_unlocked)
	_refresh_weapons()
	heads_up_display.set_ammo(ammo)

	match default_bullet :
		Bullets.BULLET :
			current_bullet = "bullet"
		Bullets.FIRE :
			current_bullet = "fire"
		Bullets.ICE :
			current_bullet = "ice"
		Bullets.ARCANE :
			current_bullet = "arcane"
		Bullets.LIGHTNING :
			current_bullet = "lightning"
	set_bullet(current_bullet)


func _has_ability(ability: int) -> bool:
	return UpgradeManager.has_ability(ability)


func _on_ability_unlocked(_ability: int) -> void:
	_refresh_weapons()


## Reconstruit la liste des armes speciales a partir des capacites debloquees.
func _refresh_weapons() -> void:
	if _has_ability(PlayerAbilities.Ability.MISSILES) and not available_weapons.has("Missile"):
		_add_weapon("Missile")
	if _has_ability(PlayerAbilities.Ability.SUPER_MISSILES) and not available_weapons.has("Super Missile"):
		_add_weapon("Super Missile")

	if available_weapons.is_empty():
		current_weapon = ""
		weapon_index = 0
		return

	if not available_weapons.has(current_weapon):
		weapon_index = 0
		current_weapon = available_weapons[0]
		heads_up_display.set_weapon(current_weapon)
		missile_scene = set_weapon(current_weapon)


## Version publique pour les anciens objets de type WEAPON.
func refresh_weapons() -> void:
	_refresh_weapons()


func _add_weapon(weapon_name: String) -> void:
	available_weapons.append(weapon_name)
	heads_up_display.add_weapon(weapon_name)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(_delta: float) -> void:
	get_input()

func get_input() -> void :

	var input_direction = Input.get_vector("left", "right", "up", "down")
	if !input_direction :
		self.rotation = player.get_facing().angle()
	if Input.is_action_just_pressed("attack") :
		if player.get_morph() :
			if _has_ability(PlayerAbilities.Ability.BOMBS) :
				is_charging = false
				charge_timer.stop()
				charge_ball.visible = false
				var bomb_instance = BOMB_SCENE.instantiate()
				bomb_instance.position = player.position
				get_tree().current_scene.add_child(bomb_instance)
			return
		else :
			idle_timer.start()
			charge_timer.start()
			self.visible = true
			if Input.is_action_pressed("weapon_switch") and not available_weapons.is_empty() :
				var ammo_consumed : int = 1
				match current_weapon :
					"Super Missile" :
						ammo_consumed = 10

				if ammo >= ammo_consumed :
					ammo-=ammo_consumed
					heads_up_display.set_ammo(ammo)
					if input_direction :
						shoot(input_direction, "missile")
					else :
						shoot(player.get_facing(), "missile")
					return
				else :
					return
			if input_direction :
				shoot(input_direction)
			else :
				shoot(player.get_facing())

	if Input.is_action_pressed("attack") :
		if not _has_ability(PlayerAbilities.Ability.CHARGE_BEAM) or Input.is_action_pressed("weapon_switch") or player.get_morph():
			pass
		else :
			if charge_timer.time_left < 0.5 :
				is_charging = true
				charge_ball.modulate = bullet_scene.instantiate().modulate
				charge_ball.visible = true
				charge_ball.scale = Vector2(1/charge_timer.time_left, 1/charge_timer.time_left)
				if charge_ball.scale > Vector2(10,10):
					charge_ball.scale = Vector2(10,10)
					player.blink()

	if Input.is_action_just_pressed("weapon_select") and not available_weapons.is_empty() :
		weapon_index = (weapon_index + 1) % available_weapons.size()
		current_weapon = available_weapons[weapon_index]
		heads_up_display.set_weapon(current_weapon)
		missile_scene = set_weapon(current_weapon)

	if Input.is_action_just_pressed("weapon_switch") :
		self.visible = true
		sprite.modulate = Color.RED

	if Input.is_action_just_released("weapon_switch") :
		idle_timer.start()
		sprite.modulate = Color.WHITE 


	if Input.is_action_just_released("attack") and is_charging:
		is_charging = false
		charge_ball.visible = false

		if charge_timer.is_stopped():
			# Timer finished: held long enough.
			var dir: Vector2 = input_direction if input_direction else player.get_facing()
			shoot(dir, "charge")
		else:
			# Released too soon; cancel the charge.
			charge_timer.stop()

func shoot(dir : Vector2, modifier : String = "") -> void :
	var offsets : Array[Vector2] = [Vector2.ZERO]
	if is_spazer and _has_ability(PlayerAbilities.Ability.SPAZER) :
		var perpendicular : Vector2 = dir.rotated(PI / 2.0).normalized() * spazer_spacing
		offsets = [-perpendicular, Vector2.ZERO, perpendicular]

	if modifier :
		match modifier :
			"missile" :
				var missile_instance = missile_scene.instantiate()
				get_tree().current_scene.add_child(missile_instance)
				missile_instance.global_position = self.get_node("cannon").global_position
				missile_instance.rotation = dir.angle()
			"charge" :
				for offset : Vector2 in offsets :
					var bullet_instance = bullet_scene.instantiate()
					bullet_instance.damage *= CHARGED_DAMAGE_MULTIPLIER
					bullet_instance.scale = CHARGED_BULLET_SCALE
					bullet_instance.speed *= CHARGED_SPEED_MULTIPLIER
					get_tree().current_scene.add_child(bullet_instance)
					bullet_instance.global_position = self.get_node("cannon").global_position + offset
					bullet_instance.rotation = dir.angle()
			_ :
				return

	else :
		for offset : Vector2 in offsets :
			var bullet_instance = bullet_scene.instantiate()
			get_tree().current_scene.add_child(bullet_instance)
			bullet_instance.transform = self.get_node("cannon").global_transform
			bullet_instance.position = self.get_node("cannon").global_position + offset
			bullet_instance.rotation = dir.angle()

func set_weapon(weapon_name : String) -> PackedScene :
	var weapon_path : String = "res://Entities/player/bullets/" + weapon_name.to_lower().replace(" ", "_") + ".tscn"
	return load(weapon_path)

func set_bullet(bullet_name : String) -> void :
	var bullet_path : String = "res://Entities/player/bullets/" + bullet_name.to_lower() + ".tscn"
	if ResourceLoader.exists(bullet_path):
		bullet_scene = load(bullet_path)
