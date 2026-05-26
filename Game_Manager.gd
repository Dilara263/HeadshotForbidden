extends Node

var total_arrows: int = 10
var current_arrows: int = 10

var target_apple_size: float = 1.0

var body_hits_to_kill: int = 4
var body_hits_taken: int = 0

var game_finished := false

var hud_layer: CanvasLayer
var health_bar: ProgressBar
var health_label: Label
var arrows_label: Label
var result_overlay: Control
var result_label: Label

func setup_game() -> void:
	current_arrows = total_arrows
	body_hits_taken = 0
	game_finished = false

	await get_tree().process_frame

	_build_hud()

	var apple = get_tree().current_scene.find_child("AppleHitbox", true, false)
	if apple:
		apple.scale = Vector3.ONE * (2.0 * target_apple_size)

	_update_hud()

	print("Pfeile: ", current_arrows, " | Apfelgröße: ", target_apple_size, " | Tod nach Körpertreffern: ", body_hits_to_kill)

func arrow_fired() -> void:
	if game_finished:
		return

	current_arrows -= 1
	current_arrows = max(current_arrows, 0)
	_update_hud()

	print("Verbleibende Pfeile: ", current_arrows)

	if current_arrows <= 0:
		await get_tree().create_timer(1.8).timeout

		if not game_finished:
			game_over(false, "Keine Pfeile mehr!")

func handle_hit(hit_type: String) -> void:
	if game_finished:
		return

	print("HIT DETECTED: ", hit_type)

	if hit_type == "apple":
		game_over(true, "Gewonnen!")

	elif hit_type == "head":
		game_over(false, "Kopfschuss verboten!")

	elif hit_type == "body":
		body_hits_taken += 1
		body_hits_taken = clamp(body_hits_taken, 0, body_hits_to_kill)

		_update_hud()

		print("Körpertreffer: ", body_hits_taken, "/", body_hits_to_kill)

		if body_hits_taken >= body_hits_to_kill:
			game_over(false, "Der Mann ist tot!")

func game_over(won: bool, message: String = "") -> void:
	if game_finished:
		return

	game_finished = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	_show_result_screen(won, message)

	if won:
		print("--- DU HAST GEWONNEN! ---")
	else:
		print("--- GAME OVER! ---")

func _build_hud() -> void:
	if hud_layer and is_instance_valid(hud_layer):
		hud_layer.queue_free()

	hud_layer = CanvasLayer.new()
	hud_layer.name = "GameHUD"
	get_tree().current_scene.add_child(hud_layer)

	var hud_root := Control.new()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_layer.add_child(hud_root)

	var top_panel := Panel.new()
	top_panel.position = Vector2(24, 24)
	top_panel.size = Vector2(360, 92)
	hud_root.add_child(top_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.045, 0.052, 0.88)
	panel_style.border_color = Color(0.26, 0.28, 0.32, 1.0)
	panel_style.set_border_width_all(1)
	panel_style.corner_radius_top_left = 6
	panel_style.corner_radius_top_right = 6
	panel_style.corner_radius_bottom_left = 6
	panel_style.corner_radius_bottom_right = 6
	top_panel.add_theme_stylebox_override("panel", panel_style)

	health_label = Label.new()
	health_label.position = Vector2(16, 10)
	health_label.size = Vector2(320, 24)
	top_panel.add_child(health_label)

	health_bar = ProgressBar.new()
	health_bar.position = Vector2(16, 38)
	health_bar.size = Vector2(328, 18)
	health_bar.show_percentage = false
	top_panel.add_child(health_bar)

	arrows_label = Label.new()
	arrows_label.position = Vector2(16, 62)
	arrows_label.size = Vector2(320, 24)
	top_panel.add_child(arrows_label)

	result_overlay = Control.new()
	result_overlay.visible = false
	result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.add_child(result_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.68)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_overlay.add_child(dim)

	var result_panel := Panel.new()
	result_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	result_panel.offset_left = -210
	result_panel.offset_top = -120
	result_panel.offset_right = 210
	result_panel.offset_bottom = 120
	result_overlay.add_child(result_panel)

	result_panel.add_theme_stylebox_override("panel", panel_style)

	result_label = Label.new()
	result_label.position = Vector2(20, 30)
	result_label.size = Vector2(380, 50)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 28)
	result_panel.add_child(result_label)

	var restart_button := Button.new()
	restart_button.text = "Neustarten"
	restart_button.position = Vector2(70, 110)
	restart_button.size = Vector2(280, 36)
	restart_button.pressed.connect(_restart_game)
	result_panel.add_child(restart_button)

	var menu_button := Button.new()
	menu_button.text = "Hauptmenü"
	menu_button.position = Vector2(70, 156)
	menu_button.size = Vector2(280, 36)
	menu_button.pressed.connect(_go_to_main_menu)
	result_panel.add_child(menu_button)

func _update_hud() -> void:
	if not health_bar:
		return

	var remaining_hits := body_hits_to_kill - body_hits_taken

	health_bar.min_value = 0
	health_bar.max_value = body_hits_to_kill
	health_bar.value = remaining_hits

	health_label.text = "Mann Leben: " + str(remaining_hits) + " / " + str(body_hits_to_kill)
	arrows_label.text = "Pfeile: " + str(current_arrows) + " / " + str(total_arrows)

func _show_result_screen(won: bool, message: String) -> void:
	if not result_overlay:
		return

	result_overlay.visible = true

	if won:
		result_label.text = "Gewonnen!"
		result_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55, 1.0))
	else:
		result_label.text = "Verloren!\n" + message
		result_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45, 1.0))

func _restart_game() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	get_tree().reload_current_scene()

func _go_to_main_menu() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://MainMenu.tscn")
