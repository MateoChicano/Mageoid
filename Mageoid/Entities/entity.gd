class_name Entity extends CharacterBody2D

@export var health : int

const GRAVITY : int = 1500

## Empeche de mourir plusieurs fois (ex: plusieurs projectiles touchant la meme frame).
var is_dead : bool = false

func take_damage(amt_taken : int) -> void:
    if is_dead or is_queued_for_deletion() :
        return
    health -= amt_taken
    if health <= 0 :
        die()

func die() -> void:
    if is_dead :
        return
    is_dead = true
    self.queue_free()