extends Node

const HUDContentScene := preload("res://HUDContent.tscn")

# --- Einstellungen aus dem Menü ---
var total_arrows: int = 5
var current_arrows: int = 5
var target_apple_size: float = 1.0

# --- Gesundheitssystem ---
var man_health: float = 100.0
var game_finished := false

# --- Rundensystem ---
var current_round: int = 1
var max_rounds: int = 3

const ARROWS_LOSS_PER_ROUND: int = 1
const ROUND_ADVANCE_ARROW_BONUS: int = 2
const MAX_CURRENT_ARROWS: int = 5
const APPLE_SCALE_PER_ROUND: Array = [1.0, 0.72, 0.50]

# 0=Sehr kurz  1=Kurz  2=Mittel  3=Lang  4=Sehr lang
var distance_preset: int = 2
const DISTANCE_PRESETS: Array = [
	[-4.0,  -6.0,  -8.0],   # Sehr kurz
	[-6.0,  -9.0, -13.0],   # Kurz
	[-9.0, -14.0, -20.0],   # Mittel
	[-13.0,-20.0, -28.0],   # Lang
	[-18.0,-27.0, -38.0],   # Sehr lang
]

# --- Punktesystem (rundenübergreifend) ---
var total_score: int = 0
var high_score: int = 0      
var last_score: int = 0      
const SAVE_PATH := "user://highscore.json"
const APPLE_SCORE_BASE:  int = 1000   # wird pro Runde mit current_round multipliziert
const DAMAGE_PENALTY_BODY: float = 4.0  # Schaden * dieser Faktor = Punktabzug
const DAMAGE_PENALTY_LIMB: float = 2.0

# --- HUD-Referenzen ---
var hud_layer: CanvasLayer
var health_bar: ProgressBar
var arrows_container: HBoxContainer
var score_label: Label
var round_label: Label
var result_overlay: Control
var result_label: Label
var crosshair_node: Control
var arrows_root: Control   # Pfeil-Panel
var power_bar: ProgressBar
var hud_content: Control
var vr_hud_panel: Node
var vr_result_panel: Node
var preserve_arrows_on_setup := false
func _ready() -> void:
	load_highscore()

func setup_game() -> void:
	man_health = 100.0
	game_finished = false
	if preserve_arrows_on_setup:
		current_arrows = clampi(current_arrows, 0, MAX_CURRENT_ARROWS)
		preserve_arrows_on_setup = false
	else:
		current_arrows = clampi(total_arrows, 1, MAX_CURRENT_ARROWS)

	await get_tree().process_frame

	_build_hud()
	_apply_round_settings()
	_update_hud()

	print("--- Runde %d | Pfeile: %d | Punktzahl: %d ---" % [current_round, current_arrows, total_score])


func reset_full_game() -> void:
	total_score = 0
	current_round = 1
	game_finished = false
	man_health = 100.0
	current_arrows = clampi(total_arrows, 1, MAX_CURRENT_ARROWS)
	preserve_arrows_on_setup = false

	if hud_layer and is_instance_valid(hud_layer):
		hud_layer.queue_free()

	hud_layer = null
	health_bar = null
	arrows_container = null
	score_label = null
	round_label = null
	result_overlay = null
	result_label = null
	crosshair_node = null
	arrows_root = null
	power_bar = null
	hud_content = null
	vr_hud_panel = null
	vr_result_panel = null


func register_vr_hud(hud: Node) -> void:
	vr_hud_panel = hud
	_update_hud()
	set_power_bar_state(0.0, false)


func clear_vr_hud(hud: Node = null) -> void:
	if hud == null or hud == vr_hud_panel:
		vr_hud_panel = null


func register_vr_result_panel(panel: Node) -> void:
	vr_result_panel = panel


func clear_vr_result_panel(panel: Node = null) -> void:
	if panel == null or panel == vr_result_panel:
		vr_result_panel = null


func set_power_bar_state(value: float, is_visible: bool) -> void:
	var clamped_value := clampf(value, 0.0, 100.0)
	if hud_content and is_instance_valid(hud_content) and hud_content.has_method("set_power_bar_state"):
		hud_content.set_power_bar_state(clamped_value, is_visible and not _is_xr_active())

	if _has_valid_vr_hud() and vr_hud_panel.has_method("set_power_bar_state"):
		vr_hud_panel.set_power_bar_state(clamped_value, is_visible and _is_xr_active())


func _apply_round_settings() -> void:
	var scale_val: float = APPLE_SCALE_PER_ROUND[current_round - 1]
	var preset_distances: Array = DISTANCE_PRESETS[clamp(distance_preset, 0, 4)]
	var dist_val: float = preset_distances[current_round - 1]

	var apple = get_tree().current_scene.find_child("AppleHitbox", true, false)
	if apple:
		apple.scale = Vector3.ONE * (2.0 * target_apple_size * scale_val)

	var man = get_tree().current_scene.find_child("TargetMan", true, false)
	if man:
		man.position.z = dist_val


func arrow_fired() -> void:
	if game_finished:
		return

	current_arrows -= 1
	current_arrows = max(current_arrows, 0)
	_update_hud()

	if current_arrows <= 0:
		await get_tree().create_timer(1.8).timeout
		if not game_finished:
			game_over(false, "Keine Pfeile mehr!")


func handle_hit(hit_type: String) -> void:
	if game_finished:
		return

	print("TREFFER ERKANNT: ", hit_type)

	match hit_type:
		"apple":
			_on_apple_hit()
		"head":
			man_health = 0.0
			_update_hud()
			game_over(false, "Kopfschuss verboten!")
		"body":
			_deal_damage(randf_range(25.0, 30.0), DAMAGE_PENALTY_BODY)
		"arm", "leg":
			_deal_damage(randf_range(15.0, 20.0), DAMAGE_PENALTY_LIMB)
		"target_center":
			_add_bonus_score(1000, "VOLLTREFFER!")
		"target_inner":
			_add_bonus_score(500, "Guter Schuss!")
		"target_outer":
			_add_bonus_score(100, "Getroffen!")
			
func _add_bonus_score(points: int, message: String) -> void:
	total_score += points
	_update_hud()
	print(message + " | +" + str(points) + " Pkt | Neue Punktzahl: " + str(total_score))

func _deal_damage(amount: float, penalty_mult: float) -> void:
	man_health = max(man_health - amount, 0.0)
	var penalty: int = int(amount * penalty_mult)
	total_score = total_score - penalty
	_update_hud()
	print("Schaden: %.1f%% | -%d Pkt | Punktzahl: %d" % [amount, penalty, total_score])

	if man_health <= 0.0:
		game_over(false, "Der Mann ist tot!")

func award_dynamic_target(points: int, label: String, world_position: Vector3) -> void:
	if game_finished:
		return

	total_score += points
	_update_hud()
	_show_score_popup(points, label, world_position)
	print("%s getroffen | +%d Pkt | Punktzahl: %d" % [label, points, total_score])


func _on_apple_hit() -> void:
	var bonus: int = APPLE_SCORE_BASE * current_round
	total_score += bonus
	game_finished = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_hide_crosshair()
	_update_hud()
	print("+%d Pkt (Apfel) | Punktzahl: %d" % [bonus, total_score])

	if current_round >= max_rounds:
		_show_final_win_screen()
	else:
		_show_round_complete_screen()


func game_over(won: bool, message: String = "") -> void:
	if game_finished:
		return

	game_finished = true
	check_and_save_highscore()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_hide_crosshair()
	_show_result_screen(won, message)


# ---------------------------------------------------------------------------
# HUD-Aufbau
# ---------------------------------------------------------------------------
func _build_hud() -> void:
	if hud_layer and is_instance_valid(hud_layer):
		hud_layer.queue_free()

	hud_layer = CanvasLayer.new()
	hud_layer.name = "GameHUD"
	hud_layer.visible = not _is_xr_active()
	get_tree().current_scene.add_child(hud_layer)

	var hud_root := Control.new()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_layer.add_child(hud_root)

	hud_content = HUDContentScene.instantiate() as Control
	hud_root.add_child(hud_content)

	# --- Ortak stil ---
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.08, 0.14, 0.96)
	panel_style.border_color = Color(0.18, 0.22, 0.32, 1.0)
	panel_style.set_border_width_all(1)
	panel_style.corner_radius_top_left    = 10
	panel_style.corner_radius_top_right   = 10
	panel_style.corner_radius_bottom_left = 10
	panel_style.corner_radius_bottom_right = 10
	panel_style.content_margin_left   = 6
	panel_style.content_margin_right  = 6
	panel_style.content_margin_top    = 6
	panel_style.content_margin_bottom = 6

	# Panelhöhe: oberes Padding + Balkenzeile + Trenner + Pfeilzeile + unteres Padding
	var panel_h := 14 + 20 + 8 + 28 + 10   # = 80

	# --- Linkes Hauptpanel: Gesundheitsbalken + Pfeilsymbole ---
	var left_panel := Panel.new()
	left_panel.position = Vector2(20, 20)
	left_panel.size     = Vector2(190, panel_h)
	left_panel.visible = false
	left_panel.add_theme_stylebox_override("panel", panel_style)
	hud_root.add_child(left_panel)

	# Herzsymbol, quadratisch und auf Höhe des Gesundheitsbalkens.
	var hp_lbl := Label.new()
	hp_lbl.text = "♥"
	hp_lbl.position = Vector2(8, 12)
	hp_lbl.size = Vector2(16, 16)
	hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_lbl.add_theme_font_size_override("font_size", 12)
	hp_lbl.add_theme_color_override("font_color", Color(0.92, 0.20, 0.20))
	left_panel.add_child(hp_lbl)

	# Gesundheitsbalken direkt neben dem Herzsymbol, vertikal zentriert.
	health_bar = ProgressBar.new()
	health_bar.position = Vector2(28, 12)
	health_bar.size = Vector2(152, 16)
	health_bar.show_percentage = false
	health_bar.min_value = 0.0
	health_bar.max_value = 100.0
	left_panel.add_child(health_bar)

	# Trenner
	var divider := ColorRect.new()
	divider.color = Color(0.25, 0.27, 0.30, 0.55)
	divider.position = Vector2(8, 42)
	divider.size = Vector2(174, 1)
	left_panel.add_child(divider)

	# Pfeilsymbol-Zeile
	arrows_container = HBoxContainer.new()
	arrows_container.position = Vector2(8, 50)
	arrows_container.size = Vector2(174, 24)
	arrows_container.add_theme_constant_override("separation", 3)
	left_panel.add_child(arrows_container)

	arrows_root = left_panel

	# --- Rechtes Panel: Runde + Punkte ---
	var right_panel := Panel.new()
	right_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right_panel.visible = false
	right_panel.offset_left   = -190
	right_panel.offset_top    =  20
	right_panel.offset_right  = -16
	right_panel.offset_bottom =  112
	right_panel.add_theme_stylebox_override("panel", panel_style)
	hud_root.add_child(right_panel)

	# Rundenüberschrift, klein und dezent.
	var runde_caption := Label.new()
	runde_caption.text = "RUNDE"
	runde_caption.add_theme_font_size_override("font_size", 10)
	runde_caption.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
	runde_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	runde_caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	runde_caption.offset_top    = 8
	runde_caption.offset_bottom = 22
	right_panel.add_child(runde_caption)

	# Rundennummer, groß und hell.
	round_label = Label.new()
	round_label.text = "%d / %d" % [current_round, max_rounds]
	round_label.add_theme_font_size_override("font_size", 26)
	round_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.4))
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	round_label.offset_top    = 20
	round_label.offset_bottom = 52
	right_panel.add_child(round_label)

	# Punkteüberschrift
	var score_caption := Label.new()
	score_caption.text = "PUNKTE"
	score_caption.add_theme_font_size_override("font_size", 10)
	score_caption.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
	score_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	score_caption.offset_top    = 52
	score_caption.offset_bottom = 64
	right_panel.add_child(score_caption)

	# Punktewert
	score_label = Label.new()
	score_label.text = "0"
	score_label.add_theme_font_size_override("font_size", 16)
	score_label.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	score_label.offset_top    = 62
	score_label.offset_bottom = 90
	right_panel.add_child(score_label)

	# --- Ergebnis-Overlay ---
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
	result_panel.offset_left   = -220
	result_panel.offset_top    = -140
	result_panel.offset_right  =  220
	result_panel.offset_bottom =  140
	result_panel.add_theme_stylebox_override("panel", panel_style)
	result_overlay.add_child(result_panel)

	result_label = Label.new()
	result_label.position = Vector2(20, 20)
	result_label.size = Vector2(400, 70)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 26)
	result_panel.add_child(result_label)

	# Punkteübersicht im Overlay.
	var overlay_score := Label.new()
	overlay_score.name = "OverlayScore"
	overlay_score.position = Vector2(20, 90)
	overlay_score.size = Vector2(400, 28)
	overlay_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_score.add_theme_font_size_override("font_size", 16)
	overlay_score.add_theme_color_override("font_color", Color(1.0, 0.88, 0.4))
	result_panel.add_child(overlay_score)

	var primary_btn := Button.new()
	primary_btn.name = "PrimaryButton"
	primary_btn.text = "Neustarten"
	primary_btn.position = Vector2(60, 128)
	primary_btn.size = Vector2(320, 40)
	primary_btn.pressed.connect(_restart_game)
	result_panel.add_child(primary_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Hauptmenü"
	menu_btn.position = Vector2(60, 176)
	menu_btn.size = Vector2(320, 40)
	menu_btn.pressed.connect(_go_to_main_menu)
	result_panel.add_child(menu_btn)

	# --- Crosshair ---
	crosshair_node = Control.new()
	crosshair_node.visible = false
	crosshair_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crosshair_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(crosshair_node)

	var ch_h := ColorRect.new()
	ch_h.color = Color(1, 1, 1, 0.85)
	ch_h.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ch_h.offset_left = -9; ch_h.offset_right = 9
	ch_h.offset_top  = -1; ch_h.offset_bottom = 1
	crosshair_node.add_child(ch_h)

	var ch_v := ColorRect.new()
	ch_v.color = Color(1, 1, 1, 0.85)
	ch_v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ch_v.offset_left = -1; ch_v.offset_right = 1
	ch_v.offset_top  = -9; ch_v.offset_bottom = 9
	crosshair_node.add_child(ch_v)

# --- Kraftbalken im HUD ---
	power_bar = ProgressBar.new()
	power_bar.name = "PowerBar"
	power_bar.show_percentage = false
	power_bar.visible = false # Wird nur beim Spannen des Bogens angezeigt.

	# Größe und mittige Bildschirmposition.
	power_bar.custom_minimum_size = Vector2(160, 12)
	power_bar.size = Vector2(160, 12)
	power_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	power_bar.offset_left = -80
	power_bar.offset_top = 40 # Liegt etwas unter dem Fadenkreuz.

	# Dunkler Panelstil passend zu den anderen UI-Elementen.
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.06, 0.08, 0.14, 0.85)
	bg_style.border_color = Color(0.18, 0.22, 0.32, 1.0)
	bg_style.set_border_width_all(1)
	bg_style.set_corner_radius_all(6)

	# Kräftige orange Füllung passend zum Spielthema.
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.95, 0.48, 0.06)
	fill_style.set_corner_radius_all(5)

	power_bar.add_theme_stylebox_override("background", bg_style)
	power_bar.add_theme_stylebox_override("fill", fill_style)

	hud_root.add_child(power_bar)

func _hide_crosshair() -> void:
	if hud_content and is_instance_valid(hud_content) and hud_content.has_method("hide_crosshair"):
		hud_content.hide_crosshair()
	if _has_valid_vr_hud() and vr_hud_panel.has_method("hide_crosshair"):
		vr_hud_panel.hide_crosshair()


# ---------------------------------------------------------------------------
# HUD aktualisieren
# ---------------------------------------------------------------------------
func _update_hud() -> void:
	if hud_layer and is_instance_valid(hud_layer):
		hud_layer.visible = not _is_xr_active()

	var max_arrows := MAX_CURRENT_ARROWS
	if hud_content and is_instance_valid(hud_content) and hud_content.has_method("update_values"):
		hud_content.update_values(total_score, current_round, max_rounds, current_arrows, max_arrows, man_health)

	_update_vr_hud()

	if not health_bar:
		return

	health_bar.value = man_health

	var ratio := man_health / 100.0
	var bar_color: Color
	if ratio > 0.5:
		bar_color = Color(0.2, 0.85, 0.3)
	elif ratio > 0.25:
		bar_color = Color(0.95, 0.78, 0.1)
	else:
		bar_color = Color(0.95, 0.2, 0.2)

	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = bar_color
	fill_style.corner_radius_top_left    = 3
	fill_style.corner_radius_top_right   = 3
	fill_style.corner_radius_bottom_left = 3
	fill_style.corner_radius_bottom_right = 3
	health_bar.add_theme_stylebox_override("fill", fill_style)

	# Pfeilsymbole
	for child in arrows_container.get_children():
		child.queue_free()
	for i in range(max_arrows):
		arrows_container.add_child(_make_arrow_icon(i < current_arrows))

	# Punkte und Runde aktualisieren.
	if score_label:
		score_label.text = _format_score(total_score)
	if round_label:
		round_label.text = "%d / %d" % [current_round, max_rounds]


func _update_vr_hud() -> void:
	if not _has_valid_vr_hud():
		return
	if not vr_hud_panel.has_method("update_values"):
		return

	vr_hud_panel.visible = _is_xr_active()
	var max_arrows := MAX_CURRENT_ARROWS
	vr_hud_panel.update_values(total_score, current_round, max_rounds, current_arrows, max_arrows, man_health)


func _has_valid_vr_hud() -> bool:
	return vr_hud_panel != null and is_instance_valid(vr_hud_panel)


func _has_valid_vr_result_panel() -> bool:
	return vr_result_panel != null and is_instance_valid(vr_result_panel)


func _is_xr_active() -> bool:
	return get_viewport() != null and get_viewport().use_xr


func _make_arrow_icon(active: bool) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = load("res://assets/arrowIcon.png") as Texture2D
	icon.custom_minimum_size = Vector2(22, 22)
	icon.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.modulate = Color(1, 1, 1, 1.0) if active else Color(0.3, 0.3, 0.32, 0.40)
	return icon


func _format_score(s: int) -> String:
	var negative := s < 0
	var str_s := str(abs(s))
	var result := ""
	var count := 0
	for i in range(str_s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "." + result
		result = str_s[i] + result
		count += 1
	return ("-" if negative else "") + result


# ---------------------------------------------------------------------------
# Bildschirm anzeigen
# ---------------------------------------------------------------------------
func _show_round_complete_screen() -> void:
	if not result_overlay:
		return

	result_overlay.visible = true
	result_label.text = "%d. Runde abgeschlossen!" % current_round
	result_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))

	var overlay_score = result_overlay.find_child("OverlayScore", true, false)
	if overlay_score:
		overlay_score.text = "Punkte: %s" % _format_score(total_score)

	var primary = result_overlay.find_child("PrimaryButton", true, false)
	if primary:
		primary.text = "Weiter"
		if primary.pressed.is_connected(_restart_game):
			primary.pressed.disconnect(_restart_game)
		if not primary.pressed.is_connected(_next_round):
			primary.pressed.connect(_next_round)

	if _has_valid_vr_result_panel() and vr_result_panel.has_method("show_round_complete"):
		vr_result_panel.call("show_round_complete", current_round, _format_score(total_score), Callable(self, "_next_round"), Callable(self, "_go_to_main_menu"))


func _show_final_win_screen() -> void:
	check_and_save_highscore()
	
	if not result_overlay:
		return

	result_overlay.visible = true
	result_label.text = "Alle Runden bestanden!\nGlückwunsch!"
	result_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))

	var overlay_score = result_overlay.find_child("OverlayScore", true, false)
	if overlay_score:
		overlay_score.text = "Endpunktzahl: %s" % _format_score(total_score)

	var primary = result_overlay.find_child("PrimaryButton", true, false)
	if primary:
		primary.text = "Neustarten"
		if primary.pressed.is_connected(_next_round):
			primary.pressed.disconnect(_next_round)
		if not primary.pressed.is_connected(_restart_game):
			primary.pressed.connect(_restart_game)

	if _has_valid_vr_result_panel() and vr_result_panel.has_method("show_final_win"):
		vr_result_panel.call("show_final_win", _format_score(total_score), Callable(self, "_restart_game"), Callable(self, "_go_to_main_menu"))


func _show_result_screen(won: bool, message: String) -> void:
	if not result_overlay:
		return

	result_overlay.visible = true

	if won:
		result_label.text = "Gewonnen!"
		result_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	else:
		result_label.text = "Spiel vorbei\n" + message
		result_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))

	var overlay_score = result_overlay.find_child("OverlayScore", true, false)
	if overlay_score:
		overlay_score.text = "Gesamtpunktzahl: %s" % _format_score(total_score)

	var primary = result_overlay.find_child("PrimaryButton", true, false)
	if primary:
		primary.text = "Neustarten"
		if primary.pressed.is_connected(_next_round):
			primary.pressed.disconnect(_next_round)
		if not primary.pressed.is_connected(_restart_game):
			primary.pressed.connect(_restart_game)

	if _has_valid_vr_result_panel() and vr_result_panel.has_method("show_result"):
		vr_result_panel.call("show_result", won, message, _format_score(total_score), Callable(self, "_restart_game"), Callable(self, "_go_to_main_menu"))


# ---------------------------------------------------------------------------
# Navigation
# ---------------------------------------------------------------------------
func _next_round() -> void:
	_hide_vr_result_panel()
	current_arrows = min(current_arrows + ROUND_ADVANCE_ARROW_BONUS, MAX_CURRENT_ARROWS)
	preserve_arrows_on_setup = true
	current_round += 1
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	get_tree().reload_current_scene()


func _restart_game() -> void:
	_hide_vr_result_panel()
	reset_full_game()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	get_tree().reload_current_scene()


func _go_to_main_menu() -> void:
	_hide_vr_result_panel()
	reset_full_game()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://MainMenu.tscn")


func _hide_vr_result_panel() -> void:
	if _has_valid_vr_result_panel() and vr_result_panel.has_method("hide_panel"):
		vr_result_panel.call("hide_panel")
	vr_result_panel = null

func _show_score_popup(points: int, label: String, world_position: Vector3) -> void:
	var scene := get_tree().current_scene
	if not scene:
		return

	var popup := Label3D.new()
	popup.name = "ScorePopup"
	popup.text = "+%d\n%s" % [points, label]
	popup.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	popup.pixel_size = 0.018
	popup.modulate = Color(1.0, 0.88, 0.28)
	scene.add_child(popup)
	popup.global_position = world_position + Vector3.UP * 0.35

	var tween := popup.create_tween()
	tween.tween_property(popup, "global_position", popup.global_position + Vector3.UP * 0.75, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.finished.connect(popup.queue_free)

# ---------------------------------------------------------------------------
# Highscore-Speichersystem
# ---------------------------------------------------------------------------
func check_and_save_highscore() -> void:
	last_score = total_score
	if total_score > high_score:
		high_score = total_score
		print("NEUER REKORD! ", high_score)
	save_highscore()

func save_highscore() -> void:
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		var data = {
			"highscore": high_score,
			"last_score": last_score
		}
		file.store_string(JSON.stringify(data))
		file.close()

func load_highscore() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			var content = file.get_as_text()
			file.close()
			
			var json = JSON.new()
			if json.parse(content) == OK:
				var data = json.get_data()
				if typeof(data) == TYPE_DICTIONARY:
					if data.has("highscore"):
						high_score = int(data["highscore"])
					if data.has("last_score"):
						last_score = int(data["last_score"])
					print("Rekord geladen. Bestwert: ", high_score, " Letzte Punktzahl: ", last_score)
