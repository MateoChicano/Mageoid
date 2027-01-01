extends StaticBody2D

## Trappe au-dessus d'un passage vertical : on la traverse en montant, on tient
## dessus, et on appuie sur "bas" pour descendre dans la salle du dessous.

const DROP_TIME := 0.35

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _detector: Area2D = $Detector

var _timer := 0.0


func _physics_process(delta: float) -> void:
	_timer = maxf(_timer - delta, 0.0)
	if Input.is_action_just_pressed("down") and _detector.has_overlapping_bodies():
		_timer = DROP_TIME
	_shape.disabled = _timer > 0.0
