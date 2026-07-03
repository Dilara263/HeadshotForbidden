extends Control

@export var scale_profile := "pc"

var health_bar: ProgressBar
var arrows_container: HBoxContainer
var score_label: Label
var round_label: Label
var crosshair_node: Control
var power_bar: ProgressBar
var _is_vr_profile := false

var _last_score: int = -999999
var _last_round: int = -1
var _last_max_rounds: int = -1
var _last_arrows: int = -1
var _last_max_arrows: int = -1
var _last_health: float = -1.0
var _last_power_value: float = -1.0
var _last_power_visible := false

func _ready() -> void:
	_is_vr_profile = scale_profile == "vr"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_content()

func update_values(total_score: int, current_round: int, max_rounds: int, current_arrows: int, max_arrows: int, man_health: float) -> void:
	if total_score == _last_score and current_round == _last_round and max_rounds == _last_max_rounds and current_arrows == _last_arrows and max_arrows == _last_max_arrows and is_equal_approx(man_health, _last_health):
		return

	_last_score = total_score
	_last_round = current_round
	_last_max_rounds = max_rounds
	_last_arrows = current_arrows
	_last_max_arrows = max_arrows
	_last_health = man_health

	if health_bar:
		health_bar.value = man_health
		health_bar.add_theme_stylebox_override("fill", _health_fill_style(man_health))

	if arrows_container:
		for child in arrows_container.get_children():
			child.queue_free()
		for i in range(max_arrows):
			arrows_container.add_child(_make_arrow_icon(i < current_arrows))

	if score_label:
		score_label.text = _format_score(total_score)
	if round_label:
		round_label.text = "%d / %d" % [current_round, max_rounds]

func set_power_bar_state(value: float, is_visible: bool) -> void:
	var clamped_value := clampf(value, 0.0, 100.0)
	if is_equal_approx(clamped_value, _last_power_value) and is_visible == _last_power_visible:
		return

	_last_power_value = clamped_value
	_last_power_visible = is_visible

	if power_bar:
		power_bar.value = clamped_value
		power_bar.visible = is_visible

func hide_crosshair() -> void:
	if crosshair_node and is_instance_valid(crosshair_node):
		crosshair_node.visible = false

func _build_content() -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.08, 0.14, 0.96)
	panel_style.border_color = Color(0.18, 0.22, 0.32, 1.0)
	panel_style.set_border_width_all(_profile_int(1, 2))
	panel_style.corner_radius_top_left = _profile_int(10, 20)
	panel_style.corner_radius_top_right = _profile_int(10, 20)
	panel_style.corner_radius_bottom_left = _profile_int(10, 20)
	panel_style.corner_radius_bottom_right = _profile_int(10, 20)
	panel_style.content_margin_left = _profile_int(6, 12)
	panel_style.content_margin_right = _profile_int(6, 12)
	panel_style.content_margin_top = _profile_int(6, 12)
	panel_style.content_margin_bottom = _profile_int(6, 12)

	var panel_h := _profile_float(14 + 20 + 8 + 28 + 10, 160.0)

	var left_panel := Panel.new()
	left_panel.position = _profile_vec2(Vector2(20, 20), Vector2(40, 40))
	left_panel.size = Vector2(_profile_float(190.0, 380.0), panel_h)
	left_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(left_panel)

	var hp_lbl := Label.new()
	hp_lbl.text = "♥"
	hp_lbl.position = _profile_vec2(Vector2(8, 12), Vector2(16, 24))
	hp_lbl.size = _profile_vec2(Vector2(16, 16), Vector2(32, 32))
	hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_lbl.add_theme_font_size_override("font_size", _profile_int(12, 24))
	hp_lbl.add_theme_color_override("font_color", Color(0.92, 0.20, 0.20))
	left_panel.add_child(hp_lbl)

	health_bar = ProgressBar.new()
	health_bar.position = _profile_vec2(Vector2(28, 12), Vector2(56, 24))
	health_bar.size = _profile_vec2(Vector2(152, 16), Vector2(304, 32))
	health_bar.show_percentage = false
	health_bar.min_value = 0.0
	health_bar.max_value = 100.0
	left_panel.add_child(health_bar)

	var divider := ColorRect.new()
	divider.color = Color(0.25, 0.27, 0.30, 0.55)
	divider.position = _profile_vec2(Vector2(8, 42), Vector2(16, 84))
	divider.size = _profile_vec2(Vector2(174, 1), Vector2(348, 2))
	left_panel.add_child(divider)

	arrows_container = HBoxContainer.new()
	arrows_container.position = _profile_vec2(Vector2(8, 50), Vector2(16, 100))
	arrows_container.size = _profile_vec2(Vector2(174, 24), Vector2(348, 48))
	arrows_container.add_theme_constant_override("separation", _profile_int(3, 6))
	left_panel.add_child(arrows_container)

	var right_panel := Panel.new()
	right_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right_panel.offset_left = _profile_float(-190.0, -380.0)
	right_panel.offset_top = _profile_float(20.0, 40.0)
	right_panel.offset_right = _profile_float(-16.0, -32.0)
	right_panel.offset_bottom = _profile_float(112.0, 224.0)
	right_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(right_panel)

	var runde_caption := Label.new()
	runde_caption.text = "RUNDE"
	runde_caption.add_theme_font_size_override("font_size", _profile_int(10, 20))
	runde_caption.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
	runde_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	runde_caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	runde_caption.offset_top = _profile_float(8.0, 16.0)
	runde_caption.offset_bottom = _profile_float(22.0, 44.0)
	right_panel.add_child(runde_caption)

	round_label = Label.new()
	round_label.text = "1 / 3"
	round_label.add_theme_font_size_override("font_size", _profile_int(26, 52))
	round_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.4))
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	round_label.offset_top = _profile_float(20.0, 40.0)
	round_label.offset_bottom = _profile_float(52.0, 104.0)
	right_panel.add_child(round_label)

	var score_caption := Label.new()
	score_caption.text = "PUNKTE"
	score_caption.add_theme_font_size_override("font_size", _profile_int(10, 20))
	score_caption.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
	score_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	score_caption.offset_top = _profile_float(52.0, 104.0)
	score_caption.offset_bottom = _profile_float(64.0, 128.0)
	right_panel.add_child(score_caption)

	score_label = Label.new()
	score_label.text = "0"
	score_label.add_theme_font_size_override("font_size", _profile_int(16, 32))
	score_label.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	score_label.offset_top = _profile_float(62.0, 124.0)
	score_label.offset_bottom = _profile_float(90.0, 180.0)
	right_panel.add_child(score_label)

	crosshair_node = Control.new()
	crosshair_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crosshair_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair_node.visible = not _is_vr_profile
	add_child(crosshair_node)

	var ch_h := ColorRect.new()
	ch_h.color = Color(1, 1, 1, 0.85)
	ch_h.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ch_h.offset_left = -9
	ch_h.offset_right = 9
	ch_h.offset_top = -1
	ch_h.offset_bottom = 1
	crosshair_node.add_child(ch_h)

	var ch_v := ColorRect.new()
	ch_v.color = Color(1, 1, 1, 0.85)
	ch_v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ch_v.offset_left = -1
	ch_v.offset_right = 1
	ch_v.offset_top = -9
	ch_v.offset_bottom = 9
	crosshair_node.add_child(ch_v)

	power_bar = ProgressBar.new()
	power_bar.name = "PowerBar"
	power_bar.show_percentage = false
	power_bar.visible = false
	power_bar.custom_minimum_size = _profile_vec2(Vector2(160, 12), Vector2(320, 28))
	power_bar.size = _profile_vec2(Vector2(160, 12), Vector2(320, 28))
	power_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	power_bar.offset_left = _profile_float(-80.0, -160.0)
	power_bar.offset_top = _profile_float(40.0, 80.0)

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.06, 0.08, 0.14, 0.85)
	bg_style.border_color = Color(0.18, 0.22, 0.32, 1.0)
	bg_style.set_border_width_all(_profile_int(1, 2))
	bg_style.set_corner_radius_all(_profile_int(6, 12))

	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.95, 0.48, 0.06)
	fill_style.set_corner_radius_all(_profile_int(5, 10))

	power_bar.add_theme_stylebox_override("background", bg_style)
	power_bar.add_theme_stylebox_override("fill", fill_style)
	add_child(power_bar)

func _health_fill_style(man_health: float) -> StyleBoxFlat:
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
	fill_style.corner_radius_top_left = _profile_int(3, 6)
	fill_style.corner_radius_top_right = _profile_int(3, 6)
	fill_style.corner_radius_bottom_left = _profile_int(3, 6)
	fill_style.corner_radius_bottom_right = _profile_int(3, 6)
	return fill_style

func _make_arrow_icon(active: bool) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = load("res://assets/arrowIcon.png") as Texture2D
	icon.custom_minimum_size = _profile_vec2(Vector2(22, 22), Vector2(46, 46))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.modulate = Color(1, 1, 1, 1.0) if active else Color(0.3, 0.3, 0.32, 0.40)
	return icon

func _profile_float(pc_value: float, vr_value: float) -> float:
	return vr_value if _is_vr_profile else pc_value

func _profile_int(pc_value: int, vr_value: int) -> int:
	return vr_value if _is_vr_profile else pc_value

func _profile_vec2(pc_value: Vector2, vr_value: Vector2) -> Vector2:
	return vr_value if _is_vr_profile else pc_value

func _format_score(score: int) -> String:
	var negative := score < 0
	var str_score := str(abs(score))
	var result := ""
	var count := 0
	for i in range(str_score.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "." + result
		result = str_score[i] + result
		count += 1
	return ("-" if negative else "") + result
