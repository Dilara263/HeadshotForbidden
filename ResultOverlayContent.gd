extends Control

var result_label: Label
var overlay_score: Label
var primary_button: Button
var menu_button: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_content()

func show_round_complete(current_round: int, score_text: String) -> void:
	visible = true
	result_label.text = "%d. Runde abgeschlossen!" % current_round
	result_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	overlay_score.text = "Punkte: %s" % score_text
	primary_button.text = "Weiter"

func show_final_win(score_text: String) -> void:
	visible = true
	result_label.text = "Alle Runden bestanden!\nGlückwunsch!"
	result_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	overlay_score.text = "Endpunktzahl: %s" % score_text
	primary_button.text = "Neustarten"

func show_result(won: bool, message: String, score_text: String) -> void:
	visible = true
	if won:
		result_label.text = "Gewonnen!"
		result_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	else:
		result_label.text = "Spiel vorbei\n" + message
		result_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	overlay_score.text = "Gesamtpunktzahl: %s" % score_text
	primary_button.text = "Neustarten"

func connect_buttons(primary_callable: Callable, menu_callable: Callable) -> void:
	_disconnect_button(primary_button)
	_disconnect_button(menu_button)
	primary_button.pressed.connect(primary_callable)
	menu_button.pressed.connect(menu_callable)

func hide_overlay() -> void:
	visible = false

func _disconnect_button(button: Button) -> void:
	for connection in button.pressed.get_connections():
		button.pressed.disconnect(connection["callable"])

func _build_content() -> void:
	visible = false

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.07, 0.08, 0.10, 0.96)
	panel_style.border_color = Color(0.62, 0.28, 0.04, 0.85)
	panel_style.set_border_width_all(2)
	panel_style.border_width_top = 5
	panel_style.corner_radius_top_left = 10
	panel_style.corner_radius_top_right = 10
	panel_style.corner_radius_bottom_left = 10
	panel_style.corner_radius_bottom_right = 10
	panel_style.content_margin_left = 6
	panel_style.content_margin_right = 6
	panel_style.content_margin_top = 6
	panel_style.content_margin_bottom = 6

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.68)
	dim.visible = false
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var result_panel := Panel.new()
	result_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	result_panel.offset_left = -220
	result_panel.offset_top = -140
	result_panel.offset_right = 220
	result_panel.offset_bottom = 140
	result_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(result_panel)

	result_label = Label.new()
	result_label.position = Vector2(20, 20)
	result_label.size = Vector2(400, 70)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 26)
	result_panel.add_child(result_label)

	overlay_score = Label.new()
	overlay_score.name = "OverlayScore"
	overlay_score.position = Vector2(20, 90)
	overlay_score.size = Vector2(400, 28)
	overlay_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_score.add_theme_font_size_override("font_size", 16)
	overlay_score.add_theme_color_override("font_color", Color(1.0, 0.88, 0.4))
	result_panel.add_child(overlay_score)

	primary_button = Button.new()
	primary_button.name = "PrimaryButton"
	primary_button.text = "Neustarten"
	primary_button.position = Vector2(60, 128)
	primary_button.size = Vector2(320, 40)
	_apply_pause_button_style(primary_button, Color(0.62, 0.28, 0.04), Color(0.82, 0.40, 0.06))
	result_panel.add_child(primary_button)

	menu_button = Button.new()
	menu_button.text = "Hauptmenü"
	menu_button.position = Vector2(60, 176)
	menu_button.size = Vector2(320, 40)
	_apply_pause_button_style(menu_button, Color(0.15, 0.17, 0.20), Color(0.30, 0.12, 0.12))
	result_panel.add_child(menu_button)

func _apply_pause_button_style(button: Button, normal_col: Color, hover_col: Color) -> void:
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	button.add_theme_stylebox_override("normal", _btn_style(normal_col))
	button.add_theme_stylebox_override("hover", _btn_style(hover_col))
	button.add_theme_stylebox_override("pressed", _btn_style(normal_col.darkened(0.25)))

func _btn_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = color.lightened(0.18)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style
