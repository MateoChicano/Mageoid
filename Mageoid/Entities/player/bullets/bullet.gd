class_name Bullet extends Node2D

@export var speed : int
@export var damage : int 

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	position += transform.x * speed * delta

func _on_bullet_body_entered(_body) -> void:
	var trail := get_node_or_null("Trail")
	if trail != null and trail.has_method("detach"):
		trail.detach()
	self.queue_free()
