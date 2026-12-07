extends VBoxContainer

## Builds the display settings: window mode (fullscreen, windowed, borderless)
## and the list of resolutions, grouped by aspect ratio.
## The aspect ratio is displayed on the right side of every resolution row.

const SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_SECTION := "display"

const MODES: Array[Dictionary] = [
	{"id": "fullscreen", "label": "Fullscreen"},
	{"id": "windowed", "label": "Windowed"},
	{"id": "borderless", "label": "Borderless Window"},
]

const RESOLUTIONS: Array[Dictionary] = [
	# 4:3
	{"size": Vector2i(1024, 768), "ratio": "4:3"},
	{"size": Vector2i(1280, 960), "ratio": "4:3"},
	{"size": Vector2i(1600, 1200), "ratio": "4:3"},
	{"size": Vector2i(1920, 1440), "ratio": "4:3"},
	# 16:9
	{"size": Vector2i(1280, 720), "ratio": "16:9"},
	{"size": Vector2i(1600, 900), "ratio": "16:9"},
	{"size": Vector2i(1920, 1080), "ratio": "16:9"},
	{"size": Vector2i(2560, 1440), "ratio": "16:9"},
	# 16:10
	{"size": Vector2i(1280, 800), "ratio": "16:10"},
	{"size": Vector2i(1680, 1050), "ratio": "16:10"},
	{"size": Vector2i(1920, 1200), "ratio": "16:10"},
	{"size": Vector2i(2560, 1600), "ratio": "16:10"},
]

var _current_mode := "windowed"
var _current_resolution := Vector2i(1920, 1080)

var _mode_group := ButtonGroup.new()
var _resolution_group := ButtonGroup.new()
var _mode_buttons: Array[Button] = []
var _resolution_buttons: Array[Button] = []
var _resolution_label: Label


func _ready() -> void:
	_build_ui()
	_apply_saved_settings()


func _build_ui() -> void:
	var mode_title := Label.new()
	mode_title.text = "Display Mode"
	mode_title.add_theme_font_size_override("font_size", 40)
	add_child(mode_title)

	for mode in MODES:
		var mode_id: String = mode["id"]
		var mode_label: String = mode["label"]
		var button := _create_mode_row(mode_id, mode_label)
		add_child(button)
		_mode_buttons.append(button)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 14)
	add_child(spacer)

	_resolution_label = Label.new()
	_resolution_label.text = "Resolution"
	_resolution_label.add_theme_font_size_override("font_size", 40)
	add_child(_resolution_label)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	for resolution in RESOLUTIONS:
		var resolution_size: Vector2i = resolution["size"]
		var ratio: String = resolution["ratio"]
		var button := _create_resolution_row(resolution_size, ratio)
		list.add_child(button)
		_resolution_buttons.append(button)


func _create_mode_row(mode_id: String, label_text: String) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.button_group = _mode_group
	button.custom_minimum_size = Vector2(0, 58)
	button.set_meta("mode", mode_id)
	button.pressed.connect(_on_mode_selected.bind(mode_id))

	var labels := _add_row_content(button)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_child(label)

	return button


func _create_resolution_row(resolution_size: Vector2i, ratio: String) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.button_group = _resolution_group
	button.custom_minimum_size = Vector2(0, 58)
	button.set_meta("resolution", resolution_size)
	button.pressed.connect(_on_resolution_selected.bind(resolution_size))

	var labels := _add_row_content(button)

	var resolution_label := Label.new()
	resolution_label.text = "%d × %d" % [resolution_size.x, resolution_size.y]
	resolution_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resolution_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	resolution_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_child(resolution_label)

	var ratio_label := Label.new()
	ratio_label.text = ratio
	ratio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ratio_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ratio_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.6))
	ratio_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_child(ratio_label)

	return button


func _add_row_content(button: Button) -> HBoxContainer:
	var labels := HBoxContainer.new()
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(labels)
	labels.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	labels.offset_left = 24
	labels.offset_right = -24
	return labels


func _apply_saved_settings() -> void:
	var config := ConfigFile.new()

	if config.load(SETTINGS_PATH) == OK:
		_current_mode = config.get_value(SETTINGS_SECTION, "mode", _current_mode)
		var width: int = config.get_value(SETTINGS_SECTION, "width", 0)
		var height: int = config.get_value(SETTINGS_SECTION, "height", 0)
		if width > 0 and height > 0:
			_current_resolution = Vector2i(width, height)
	else:
		_current_resolution = get_window().size

	_mark_mode(_current_mode)
	_mark_resolution(_current_resolution)
	_apply_mode(_current_mode)
	_update_resolution_availability()


func _mark_mode(mode: String) -> void:
	for button in _mode_buttons:
		if button.get_meta("mode") == mode:
			button.set_pressed_no_signal(true)
			break


func _mark_resolution(resolution_size: Vector2i) -> void:
	for button in _resolution_buttons:
		if button.get_meta("resolution", Vector2i.ZERO) == resolution_size:
			button.set_pressed_no_signal(true)
			break


func _on_mode_selected(mode: String) -> void:
	if mode == _current_mode:
		return

	# Remember the current window size so it can be restored when leaving fullscreen.
	if _current_mode != "fullscreen":
		_current_resolution = get_window().size
		_save_resolution(_current_resolution)

	_current_mode = mode
	_apply_mode(mode)
	_update_resolution_availability()
	_save_mode(mode)


func _on_resolution_selected(resolution_size: Vector2i) -> void:
	_current_resolution = resolution_size
	_save_resolution(resolution_size)

	if _current_mode != "fullscreen":
		_set_window_size(resolution_size)


func _apply_mode(mode: String) -> void:
	var window := get_window()

	match mode:
		"fullscreen":
			if window.mode != Window.MODE_EXCLUSIVE_FULLSCREEN:
				window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		"borderless":
			if window.mode != Window.MODE_WINDOWED:
				window.mode = Window.MODE_WINDOWED
			window.borderless = true
			_set_window_size(_current_resolution)
		_:
			if window.mode != Window.MODE_WINDOWED:
				window.mode = Window.MODE_WINDOWED
			window.borderless = false
			_set_window_size(_current_resolution)


func _set_window_size(resolution_size: Vector2i) -> void:
	var window := get_window()
	if window.size == resolution_size:
		return

	window.size = resolution_size
	window.move_to_center()


func _update_resolution_availability() -> void:
	var available := _current_mode != "fullscreen"
	for button in _resolution_buttons:
		button.disabled = not available
		button.modulate = Color.WHITE if available else Color(1.0, 1.0, 1.0, 0.45)
	_resolution_label.modulate = Color.WHITE if available else Color(1.0, 1.0, 1.0, 0.45)


func _save_mode(mode: String) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(SETTINGS_SECTION, "mode", mode)
	config.save(SETTINGS_PATH)


func _save_resolution(resolution_size: Vector2i) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(SETTINGS_SECTION, "width", resolution_size.x)
	config.set_value(SETTINGS_SECTION, "height", resolution_size.y)
	config.save(SETTINGS_PATH)
