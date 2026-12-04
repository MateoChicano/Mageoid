extends Control

var _message_label : Label = null

func set_health(health : int) -> void:
	$HUDContainer/HealthManager/HealthBook/HealthLabel.text = str(health)

func set_ammo(ammo : int) -> void:
	$HUDContainer/AmmoLabel.text = str(ammo)

func set_weapon(weapon_name : String) -> void:
	for weapon in $HUDContainer/WeaponContainer.get_children() :
		if weapon.text == weapon_name :
			weapon.modulate = Color.GREEN
		else :
			weapon.modulate = Color.WHITE


func add_weapon(weapon_name : String) -> void :
	var weapon_label : Label = Label.new()
	weapon_label.text = weapon_name
	$HUDContainer/WeaponContainer.add_child(weapon_label)


## Affiche un message temporaire (deblocage de capacite, info...).
func show_message(text : String, duration : float = 2.5) -> void:
	if _message_label == null:
		_message_label = Label.new()
		_message_label.anchor_left = 0.0
		_message_label.anchor_right = 1.0
		_message_label.offset_left = 8.0
		_message_label.offset_top = 88.0
		_message_label.offset_bottom = 160.0
		_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_message_label.add_theme_color_override("font_color", Color(1, 0.88, 0.35))
		add_child(_message_label)
	_message_label.text = text
	_message_label.visible = true
	await get_tree().create_timer(duration).timeout
	if _message_label and _message_label.text == text:
		_message_label.visible = false
