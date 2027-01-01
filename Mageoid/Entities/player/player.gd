class_name Player extends Entity

@export var speed: int = 300
@export var jumpforce: int = 700
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12
@export var invincibility_time: float = 2.0

@onready var handgun: Node2D = $handgun
@onready var body_sprite: Sprite2D = $Sprite2D
@onready var hurtbox: Area2D = $hurtbox
@onready var idle_timer: Timer = $Timers/idle_timer
@onready var walljump_timer: Timer = $Timers/walljump_timer
@onready var heads_up_display: Control = $HUDLayer/HeadsUpDisplay


var max_health: int = 100
var facing: Vector2 = Vector2.RIGHT
var aim_direction: Vector2 = Vector2.ZERO
var is_aiming: bool = false
var grapple_point: Node2D = null
var can_move: bool = true
var can_jump: bool = true
var is_crouched: bool = false
var is_morph: bool = false
var is_grappled: bool = false
var is_invincible: bool = false
var invincibility_timer: float = 0.0
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0

## Elan conserve en arrivant dans un niveau via une transition (metroidvania).
var entry_velocity: Vector2 = Vector2.ZERO
var entry_timer: float = 0.0
var entry_interruptible: bool = true

const knockback_force: int = 1000

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group(&"player")
	if not UpgradeManager.ability_unlocked.is_connected(_on_ability_unlocked):
		UpgradeManager.ability_unlocked.connect(_on_ability_unlocked)
	heads_up_display.set_health(health)


## Raccourci lisible pour les tests de capacite.
func has_ability(ability: int) -> bool:
	return UpgradeManager.has_ability(ability)


## Force de saut actuelle (High Jump inclus).
func get_jump_force() -> float:
	var force := float(jumpforce)
	if has_ability(PlayerAbilities.Ability.HIGH_JUMP):
		force *= 1.2
	return force


func _on_ability_unlocked(ability: int) -> void:
	if heads_up_display and heads_up_display.has_method("show_message"):
		heads_up_display.show_message("Capacite debloquee : %s" % PlayerAbilities.get_display_name(ability))


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	_update_coyote_time(delta)
	_update_jump_buffer(delta)
	_update_invincibility(delta)
	_update_entry_motion(delta)

	if !self.is_on_floor():
		self.velocity.y += self.GRAVITY * delta


	get_input()
	move_and_slide()

	if is_grappled and is_instance_valid(grapple_point):
		grapple(delta)


## Lance un court deplacement automatique (entree/sortie de porte).
## `interruptible` : le joueur peut reprendre la main en poussant dans l'autre sens.
func start_entry_motion(direction: Vector2, speed: float, duration: float = 0.3, interruptible: bool = true) -> void:
	if direction == Vector2.ZERO:
		return

	direction = direction.normalized()
	entry_velocity = direction * speed
	entry_timer = maxf(duration, 0.0)
	entry_interruptible = interruptible

	if absf(direction.x) > 0.01:
		facing = Vector2(signf(direction.x), 0.0)
		if body_sprite:
			body_sprite.flip_h = facing.x < 0.0
		if handgun and handgun.sprite:
			handgun.sprite.flip_v = facing.x < 0.0


func _update_entry_motion(delta: float) -> void:
	entry_timer = maxf(entry_timer - delta, 0.0)


func _update_coyote_time(delta: float) -> void:
	if is_on_floor() and not is_grappled:
		coyote_timer = coyote_time
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)


func _update_jump_buffer(delta: float) -> void:
	jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)


func _update_invincibility(delta: float) -> void:
	if not is_invincible:
		return
	invincibility_timer = maxf(invincibility_timer - delta, 0.0)
	if invincibility_timer > 0.0:
		if body_sprite:
			body_sprite.modulate.a = 0.35 if int(invincibility_timer / 0.1) % 2 == 0 else 1.0
		return
	is_invincible = false
	if body_sprite:
		body_sprite.modulate.a = 1.0
	_check_hurtbox_overlap()


func _start_invincibility() -> void:
	if invincibility_time <= 0.0:
		return
	is_invincible = true
	invincibility_timer = invincibility_time


func _check_hurtbox_overlap() -> void:
	if hurtbox == null or is_dead or is_queued_for_deletion():
		return
	for body in hurtbox.get_overlapping_bodies():
		hurt_box_entered(body)
		if is_invincible or is_dead or is_queued_for_deletion():
			break


func take_damage(amt_taken: int) -> void:
	if is_invincible or is_dead or is_queued_for_deletion():
		return
	super.take_damage(amt_taken)
	if not is_dead and not is_queued_for_deletion():
		_start_invincibility()

func get_facing() -> Vector2:
	return facing

func get_morph() -> bool:
	return is_morph

func get_input() -> void:
	var horizontal_input = Input.get_axis("left", "right")
	var input_direction = Input.get_vector("left", "right", "up", "down")
	is_aiming = false

	if input_direction:
		handgun.rotation = input_direction.angle()

	# Le joueur peut reprendre la main immediatement en poussant dans l'autre sens.
	if entry_interruptible and entry_timer > 0.0 and absf(horizontal_input) > 0.1:
		if signf(horizontal_input) != signf(entry_velocity.x):
			entry_timer = 0.0

	if can_move and !is_grappled:
		if entry_timer > 0.0:
			if absf(entry_velocity.x) >= absf(entry_velocity.y):
				self.velocity.x = entry_velocity.x
			else:
				self.velocity.y = entry_velocity.y
		else:
			self.velocity = lerp(self.velocity, Vector2(horizontal_input * speed, self.velocity.y), 0.25)

	if Input.is_action_pressed("left"):
		is_crouched = false
		self.facing = Vector2.LEFT
		body_sprite.flip_h = true
		handgun.sprite.flip_v = true

	if Input.is_action_pressed("right"):
		is_crouched = false
		self.facing = Vector2.RIGHT
		body_sprite.flip_h = false
		handgun.sprite.flip_v = false

	if Input.is_action_just_pressed("up"):
		if is_morph:
			is_morph = false
			is_crouched = has_ability(PlayerAbilities.Ability.CROUCH)
			can_jump = true
		else:
			is_crouched = false
	
	if Input.is_action_pressed("up"):
		idle_timer.start()
		handgun.visible = true
		if facing == Vector2.LEFT:
			handgun.sprite.flip_v = true
		else:
			handgun.sprite.flip_v = false
		# facing = Vector2.UP
	
	if Input.is_action_just_pressed("down") and is_on_floor():
		if is_crouched:
			if has_ability(PlayerAbilities.Ability.MORPH_BALL):
				is_crouched = false
				is_morph = true
				can_jump = false
		elif has_ability(PlayerAbilities.Ability.CROUCH):
			is_crouched = true

	
	if Input.is_action_just_pressed("jump"):
		is_crouched = false
		# Memorise la pression : elle reste valable quelques frames (input buffer).
		jump_buffer_timer = jump_buffer_time

	var jump_force := get_jump_force()
	# Saut au sol : accepte une pression faite juste avant l'atterrissage.
	if jump_buffer_timer > 0.0 and (self.is_on_floor() or coyote_timer > 0.0):
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		self.velocity.y = - jump_force
		# Pression relachee avant l'atterrissage : on garde un petit saut.
		if not Input.is_action_pressed("jump") and self.velocity.y < - jump_force / 3.:
			self.velocity.y = - jump_force / 3.
	elif Input.is_action_just_pressed("jump") and self.is_on_wall() and has_ability(PlayerAbilities.Ability.WALL_JUMP):
		jump_buffer_timer = 0.0
		walljump_timer.start()
		can_move = false
		coyote_timer = 0.0
		self.velocity.y = - jump_force
		if facing == Vector2.LEFT:
			self.velocity.x += jump_force / 2.
			facing = Vector2.RIGHT
			body_sprite.flip_h = false
		else:
			self.velocity.x -= jump_force / 2.
			facing = Vector2.LEFT
			body_sprite.flip_h = true
	
	if (Input.is_action_just_released("jump")):
		if self.velocity.y < -get_jump_force() / 3.:
			self.velocity.y = - get_jump_force() / 3.
	
		
	if Input.is_action_just_pressed("grappling") and grapple_point and has_ability(PlayerAbilities.Ability.GRAPPLE_BEAM):
		is_grappled = true
		coyote_timer = 0.0
		
	if Input.is_action_just_released("grappling") and is_grappled:
		is_grappled = false
		self.velocity.y *= 1.5
		self.velocity.x += facing.x * 200
	
	if Input.is_action_pressed("aim") and has_ability(PlayerAbilities.Ability.AIM):
		idle_timer.start()
		handgun.visible = true
		velocity.x /= 3
		is_aiming = true

		if is_on_floor():
			velocity = Vector2.ZERO
			can_jump = false
		else:
			can_jump = true
		var dir: Vector2 = input_direction.normalized()
		handgun.rotation = dir.angle()
		aim_direction = dir

		if dir.x < 0:
			body_sprite.flip_h = true
			handgun.sprite.flip_v = true
			facing = Vector2.LEFT
		else:
			body_sprite.flip_h = false
			handgun.sprite.flip_v = false
			facing = Vector2.RIGHT

	if Input.is_action_just_released("aim"):
		handgun.rotation = facing.angle()
	

func hurt_box_entered(body: Node2D) -> void:
	if is_invincible or is_dead or is_queued_for_deletion():
		return
	if not ("damage" in body):
		return
	var damage : int = body.damage
	if health - damage > 0:
		var knockback_dir: Vector2 = Vector2(facing.x * -1, -1).normalized()
		velocity.x = knockback_dir.x * 5000
		velocity.y = knockback_dir.y * 500
		take_damage(damage)
		heads_up_display.set_health(health)
		await blink()
	else:
		take_damage(damage)
		heads_up_display.set_health(max(health, 0))
		print("Game over")
		get_tree().call_deferred("reload_current_scene")

func _on_idle_timer_timeout() -> void:
	handgun.visible = false
	if body_sprite.flip_h:
		facing = Vector2.LEFT
	else:
		facing = Vector2.RIGHT
	handgun.rotation = facing.angle()
	idle_timer.start()

func blink() -> void:
	body_sprite.modulate.v = 15
	await get_tree().create_timer(0.05).timeout
	if not is_instance_valid(self) or is_queued_for_deletion():
		return
	body_sprite.modulate.v = 1
	await get_tree().create_timer(0.05).timeout

func _on_walljump_timeout() -> void:
	can_move = true

func grapple(delta) -> void :
	var offset := global_position - grapple_point.global_position
	var distance := offset.length()
	var horizontal_input := Input.get_axis("left", "right")
	
	if distance <= grapple_point.grapple_length or distance == 0.0:
		return

	var rope_direction := offset / distance
	var tangent := Vector2(rope_direction.y, -rope_direction.x)

	velocity += tangent * horizontal_input * 400 * delta

	global_position = grapple_point.global_position + rope_direction * grapple_point.grapple_length

	var outward_speed := velocity.dot(rope_direction)
	if outward_speed > 0.0:
		velocity -= rope_direction * outward_speed 


func _on_walljump_timer_timeout() -> void:
	can_move = true
