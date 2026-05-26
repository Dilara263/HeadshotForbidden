extends Control

@onready var background: ColorRect = $Background
@onready var title: Label = $Title
@onready var menu_buttons: VBoxContainer = $MenuButtons
@onready var difficulty_panel: Panel = $DifficultyPanel

@onready var arrow_count_slider: HSlider = $DifficultyPanel/ArrowCountSlider
@onready var apple_size_slider: HSlider = $DifficultyPanel/AppleSizeSlider
@onready var man_health_slider: HSlider = $DifficultyPanel/ManHealthSlider

var menu_card: Panel
var arrow_value_label: Label
var apple_value_label: Label
var hits_value_label: Label
var close_options_button: Button

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	_build_menu_card()
	_setup_layout()
	_setup_options_ui()
	_setup_sliders()
	_style_controls()

	difficulty_panel.visible = false
	menu_buttons.visible = true

	$MenuButtons/StartButton.pressed.connect(_on_start_pressed)
	$MenuButtons/SettingsButton.pressed.connect(_on_settings_pressed)
	$MenuButtons/ExitButton.pressed.connect(_on_exit_pressed)

	arrow_count_slider.value_changed.connect(_update_value_labels)
	apple_size_slider.value_changed.connect(_update_value_labels)
	man_health_slider.value_changed.connect(_update_value_labels)

	_update_value_labels(0)
	_save_settings()

func _build_menu_card() -> void:
	menu_card = Panel.new()
	menu_card.name = "MenuCard"
	add_child(menu_card)
	move_child(menu_card, 1)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.06, 0.065, 0.96)
	style.border_color = Color(0.22, 0.24, 0.26, 1.0)
	style.set_border_width_all(2)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 18
	style.shadow_offset = Vector2(0, 8)

	menu_card.add_theme_stylebox_override("panel", style)

func _setup_layout() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0.02, 0.022, 0.026, 1.0)

	menu_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu_card.offset_left = -260
	menu_card.offset_top = -220
	menu_card.offset_right = 260
	menu_card.offset_bottom = 220

	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title.offset_left = -220
	title.offset_top = -165
	title.offset_right = 220
	title.offset_bottom = -110
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text = "Headshot Forbidden"

	menu_buttons.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu_buttons.offset_left = -120
	menu_buttons.offset_top = -40
	menu_buttons.offset_right = 120
	menu_buttons.offset_bottom = 115
	menu_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_buttons.add_theme_constant_override("separation", 12)

	difficulty_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	difficulty_panel.offset_left = -240
	difficulty_panel.offset_top = -115
	difficulty_panel.offset_right = 240
	difficulty_panel.offset_bottom = 175

func _setup_options_ui() -> void:
	for child in difficulty_panel.get_children():
		if child is Label:
			child.queue_free()
		if child is Button and child.name == "CloseOptionsButton":
			child.queue_free()

	var panel_title := Label.new()
	panel_title.text = "Optionen"
	panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_title.position = Vector2(30, 18)
	panel_title.size = Vector2(420, 30)
	difficulty_panel.add_child(panel_title)

	_add_option_label("Pfeile", Vector2(35, 62))
	_add_option_label("Apfelgröße", Vector2(35, 127))
	_add_option_label("Tod nach Körpertreffern", Vector2(35, 192))

	arrow_value_label = _add_value_label(Vector2(350, 62))
	apple_value_label = _add_value_label(Vector2(350, 127))
	hits_value_label = _add_value_label(Vector2(350, 192))

	_position_slider(arrow_count_slider, Vector2(35, 92))
	_position_slider(apple_size_slider, Vector2(35, 157))
	_position_slider(man_health_slider, Vector2(35, 222))

	close_options_button = Button.new()
	close_options_button.name = "CloseOptionsButton"
	close_options_button.text = "×"
	close_options_button.position = Vector2(215, 250)
	close_options_button.size = Vector2(50, 32)
	close_options_button.add_theme_font_size_override("font_size", 22)
	close_options_button.add_theme_stylebox_override("normal", _button_style(Color(0.14, 0.15, 0.17, 1.0)))
	close_options_button.add_theme_stylebox_override("hover", _button_style(Color(0.28, 0.18, 0.18, 1.0)))
	close_options_button.add_theme_stylebox_override("pressed", _button_style(Color(0.1, 0.08, 0.08, 1.0)))
	close_options_button.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95, 1.0))
	close_options_button.pressed.connect(_close_options_panel)
	difficulty_panel.add_child(close_options_button)

func _style_controls() -> void:
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.92, 0.93, 0.95, 1.0))

	for button in menu_buttons.get_children():
		if button is Button:
			button.custom_minimum_size = Vector2(240, 42)
			button.add_theme_font_size_override("font_size", 16)
			button.add_theme_stylebox_override("normal", _button_style(Color(0.14, 0.15, 0.17, 1.0)))
			button.add_theme_stylebox_override("hover", _button_style(Color(0.22, 0.24, 0.27, 1.0)))
			button.add_theme_stylebox_override("pressed", _button_style(Color(0.1, 0.11, 0.13, 1.0)))
			button.add_theme_color_override("font_color", Color(0.9, 0.92, 0.95, 1.0))

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.075, 0.08, 0.09, 1.0)
	panel_style.border_color = Color(0.24, 0.26, 0.29, 1.0)
	panel_style.set_border_width_all(1)
	panel_style.corner_radius_top_left = 6
	panel_style.corner_radius_top_right = 6
	panel_style.corner_radius_bottom_left = 6
	panel_style.corner_radius_bottom_right = 6
	difficulty_panel.add_theme_stylebox_override("panel", panel_style)

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.32, 0.34, 0.37, 1.0)
	style.set_border_width_all(1)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _add_option_label(text: String, pos: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = Vector2(300, 24)
	label.add_theme_color_override("font_color", Color(0.82, 0.84, 0.88, 1.0))
	difficulty_panel.add_child(label)

func _add_value_label(pos: Vector2) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.position = pos
	label.size = Vector2(90, 24)
	label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95, 1.0))
	difficulty_panel.add_child(label)
	return label

func _position_slider(slider: HSlider, pos: Vector2) -> void:
	slider.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	slider.position = pos
	slider.size = Vector2(410, 24)

func _setup_sliders() -> void:
	arrow_count_slider.min_value = 3
	arrow_count_slider.max_value = 20
	arrow_count_slider.value = 10
	arrow_count_slider.step = 1

	apple_size_slider.min_value = 0.4
	apple_size_slider.max_value = 2.0
	apple_size_slider.value = 1.0
	apple_size_slider.step = 0.1

	man_health_slider.min_value = 1
	man_health_slider.max_value = 10
	man_health_slider.value = 4
	man_health_slider.step = 1

func _update_value_labels(_value: float) -> void:
	if arrow_value_label:
		arrow_value_label.text = str(int(arrow_count_slider.value))

	if apple_value_label:
		apple_value_label.text = str(apple_size_slider.value).pad_decimals(1) + "x"

	if hits_value_label:
		hits_value_label.text = str(int(man_health_slider.value))

	_save_settings()

func _save_settings() -> void:
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		gm.total_arrows = int(arrow_count_slider.value)
		gm.target_apple_size = apple_size_slider.value
		gm.body_hits_to_kill = int(man_health_slider.value)

func _close_options_panel() -> void:
	_save_settings()
	difficulty_panel.visible = false
	menu_buttons.visible = true

func _on_start_pressed() -> void:
	_save_settings()
	get_tree().change_scene_to_file("res://Main.tscn")

func _on_settings_pressed() -> void:
	difficulty_panel.visible = true
	menu_buttons.visible = false

func _on_exit_pressed() -> void:
	get_tree().quit()
