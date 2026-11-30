extends Control

var _message_label : Label = null

func set_health(health : int) -> void:
	$HealthLabel.text = str(health)

func set_ammo(ammo : int) -> void:
	$AmmoLabel.text = str(ammo)

func set_weapon(weapon_name : String) -> void:
	for weapon in $WeaponContainer.get_children() :
		if weapon.text == weapon_name :
			weapon.modulate = Color.GREEN
		else :
			weapon.modulate = Color.WHITE


func add_weapon(weapon_name : String) -> void :
	var weapon_label : Label = Label.new()
	weapon_label.text = weapon_name
	$WeaponContainer.add_child(weapon_label)


## Affiche un message temporaire (déblocage de capacité, info...).
func show_message(text : String, duration : float = 2.5) -> void:
	if _message_label == null:
		_message_label = Label.new()
		_message_label.position = Vector2(0, 56)
		_message_label.add_theme_color_override("font_color", Color(1, 0.88, 0.35))
		add_child(_message_label)
	_message_label.text = text
	_message_label.visible = true
	await get_tree().create_timer(duration).timeout
	if _message_label and _message_label.text == text:
		_message_label.visible = false
