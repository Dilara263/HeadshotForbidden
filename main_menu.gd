extends Control

const VRMenuInputBridge := preload("res://VRMenuInputBridge.gd")
const VRMenuEnvironment := preload("res://VRMenuEnvironment.gd")
const VR_MENU_VIEWPORT_SIZE := Vector2i(1280, 720)
const VR_MENU_PANEL_WIDTH := 1.6
const VR_MENU_PANEL_HEIGHT := 0.9
const VR_MENU_PANEL_DISTANCE := 1.8
const VR_UI_LAYER := 1 << 19
const VR_MENU_PANEL_LAYER := VR_UI_LAYER

@onready var background: ColorRect       = $Background
@onready var title: Label                = $Title
@onready var menu_buttons: VBoxContainer = $MenuButtons
@onready var difficulty_panel: Panel     = $DifficultyPanel

@onready var arrow_count_slider: HSlider = $DifficultyPanel/ArrowCountSlider
@onready var apple_size_slider:  HSlider = $DifficultyPanel/AppleSizeSlider
@onready var man_health_slider:  HSlider = $DifficultyPanel/ManHealthSlider

var arrow_value_label:    Label
var apple_value_label:    Label
var distance_value_label: Label
var close_options_button: Button
var tagline_label: Label
var highscore_label: Label
var vr_embedded := false
var xr_active := false
var vr_menu_rig: Node3D


const DISTANCE_NAMES: Array = ["Sehr kurz", "Kurz", "Mittel", "Lang", "Sehr lang"]


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# Root-Node an die Viewportgröße anpassen.
	var vp_size := get_viewport().get_visible_rect().size
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = vp_size

	# Fallback-Hintergrund
	background.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	background.size = vp_size
	background.color = Color(0.07, 0.08, 0.10, 1.0)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Hintergrundbild füllt den Bildschirm mit beibehaltenem Seitenverhältnis.
	var bg_tex := TextureRect.new()
	bg_tex.texture = load("res://assets/main_menu_background.png") as Texture2D
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	bg_tex.size = vp_size
	add_child(bg_tex)
	move_child(bg_tex, background.get_index() + 1)

	_setup_title()
	_setup_buttons()
	_setup_options_ui()
	_setup_sliders()
	_setup_highscore_label()

	difficulty_panel.visible = false
	menu_buttons.visible     = true

	$MenuButtons/StartButton.pressed.connect(_on_start_pressed)
	$MenuButtons/SettingsButton.pressed.connect(_on_settings_pressed)
	$MenuButtons/ExitButton.pressed.connect(_on_exit_pressed)

	arrow_count_slider.value_changed.connect(_update_value_labels)
	apple_size_slider.value_changed.connect(_update_value_labels)
	man_health_slider.value_changed.connect(_update_value_labels)

	_update_value_labels(0)
	_save_settings()

	if not vr_embedded and _setup_xr():
		_set_screen_menu_visible(false)
		_setup_vr_menu()


# ---------------------------------------------------------------------------
# Titel
# ---------------------------------------------------------------------------
func _setup_title() -> void:
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title.offset_left   = -260
	title.offset_top    = -220
	title.offset_right  =  260
	title.offset_bottom = -120
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	title.text = "KOPFSCHUSS VERBOTEN"
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 2)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Untertitel
	tagline_label = Label.new()
	tagline_label.text = "Triff den Apfel, nicht den Kopf"
	tagline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline_label.add_theme_font_size_override("font_size", 14)
	tagline_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.90))
	tagline_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.80))
	tagline_label.add_theme_constant_override("shadow_offset_x", 1)
	tagline_label.add_theme_constant_override("shadow_offset_y", 1)
	tagline_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tagline_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	tagline_label.offset_left   = -320
	tagline_label.offset_top    = -118
	tagline_label.offset_right  =  320
	tagline_label.offset_bottom =  -96
	add_child(tagline_label)


# ---------------------------------------------------------------------------
# Buttons
# ---------------------------------------------------------------------------
func _setup_buttons() -> void:
	menu_buttons.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu_buttons.offset_left   = -140
	menu_buttons.offset_top    =  -70
	menu_buttons.offset_right  =   140
	menu_buttons.offset_bottom =   130
	menu_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_buttons.add_theme_constant_override("separation", 14)

	var buttons := menu_buttons.get_children()
	var labels  := ["Starten", "Optionen", "Beenden"]
	var normals := [
		Color(0.15, 0.38, 0.18, 1.0),
		Color(0.18, 0.20, 0.24, 1.0),
		Color(0.18, 0.20, 0.24, 1.0),
	]
	var hovers := [
		Color(0.22, 0.52, 0.25, 1.0),
		Color(0.26, 0.29, 0.34, 1.0),
		Color(0.34, 0.14, 0.14, 1.0),
	]
	for i in range(min(buttons.size(), labels.size())):
		var btn := buttons[i]
		if not btn is Button:
			continue
		btn.text = labels[i]
		btn.custom_minimum_size = Vector2(280, 50)
		btn.add_theme_font_size_override("font_size", 16)
		btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
		btn.add_theme_stylebox_override("normal",  _btn_style(normals[i]))
		btn.add_theme_stylebox_override("hover",   _btn_style(hovers[i]))
		btn.add_theme_stylebox_override("pressed", _btn_style(normals[i].darkened(0.25)))


func _btn_style(col: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color     = col
	s.border_color = col.lightened(0.3)
	s.set_border_width_all(1)
	s.corner_radius_top_left     = 6
	s.corner_radius_top_right    = 6
	s.corner_radius_bottom_left  = 6
	s.corner_radius_bottom_right = 6
	s.content_margin_top    = 10
	s.content_margin_bottom = 10
	s.content_margin_left   = 14
	s.content_margin_right  = 14
	return s


# ---------------------------------------------------------------------------
# Optionspanel
# ---------------------------------------------------------------------------
func _setup_options_ui() -> void:
	difficulty_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	difficulty_panel.offset_left   = -255
	difficulty_panel.offset_top    = -130
	difficulty_panel.offset_right  =  255
	difficulty_panel.offset_bottom =  185

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color     = Color(0.10, 0.11, 0.13, 1.0)
	panel_style.border_color = Color(0.30, 0.33, 0.38, 1.0)
	panel_style.set_border_width_all(1)
	panel_style.corner_radius_top_left     = 8
	panel_style.corner_radius_top_right    = 8
	panel_style.corner_radius_bottom_left  = 8
	panel_style.corner_radius_bottom_right = 8
	difficulty_panel.add_theme_stylebox_override("panel", panel_style)

	for child in difficulty_panel.get_children():
		if child is Label:
			child.queue_free()
		if child is Button and child.name == "CloseOptionsButton":
			child.queue_free()

	var panel_title := Label.new()
	panel_title.text = "Optionen"
	panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_title.position = Vector2(30, 14)
	panel_title.size = Vector2(450, 32)
	panel_title.add_theme_font_size_override("font_size", 17)
	panel_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
	difficulty_panel.add_child(panel_title)

	_add_opt_label("Pfeile",           Vector2(35, 60))
	_add_opt_label("Apfelgröße",       Vector2(35, 128))
	_add_opt_label("Schussweite",      Vector2(35, 196))

	arrow_value_label    = _add_val_label(Vector2(350, 60))
	apple_value_label    = _add_val_label(Vector2(350, 128))
	distance_value_label = _add_val_label(Vector2(300, 196))
	distance_value_label.size = Vector2(140, 26)

	_pos_slider(arrow_count_slider, Vector2(35,  90))
	_pos_slider(apple_size_slider,  Vector2(35, 158))
	_pos_slider(man_health_slider,  Vector2(35, 226))

	close_options_button = Button.new()
	close_options_button.name = "CloseOptionsButton"
	close_options_button.text = "Schließen"
	close_options_button.position = Vector2(165, 268)
	close_options_button.size = Vector2(180, 38)
	close_options_button.add_theme_font_size_override("font_size", 14)
	close_options_button.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	close_options_button.add_theme_stylebox_override("normal",  _btn_style(Color(0.20, 0.22, 0.26)))
	close_options_button.add_theme_stylebox_override("hover",   _btn_style(Color(0.34, 0.16, 0.14)))
	close_options_button.pressed.connect(_close_options_panel)
	difficulty_panel.add_child(close_options_button)


func _add_opt_label(text: String, pos: Vector2) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.size = Vector2(320, 26)
	lbl.add_theme_color_override("font_color", Color(0.88, 0.90, 0.94, 1.0))
	difficulty_panel.add_child(lbl)


func _add_val_label(pos: Vector2) -> Label:
	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.position = pos
	lbl.size = Vector2(90, 26)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
	difficulty_panel.add_child(lbl)
	return lbl


func _pos_slider(slider: HSlider, pos: Vector2) -> void:
	slider.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	slider.position = pos
	slider.size = Vector2(430, 24)


func _setup_sliders() -> void:
	arrow_count_slider.min_value = 3
	arrow_count_slider.max_value = 7
	arrow_count_slider.value     = 5
	arrow_count_slider.step      = 1

	apple_size_slider.min_value = 0.4
	apple_size_slider.max_value = 2.0
	apple_size_slider.value     = 1.0
	apple_size_slider.step      = 0.1

	man_health_slider.min_value = 1
	man_health_slider.max_value = 5
	man_health_slider.value     = 3
	man_health_slider.step      = 1


func _update_value_labels(_value: float) -> void:
	if arrow_value_label:
		arrow_value_label.text = str(int(arrow_count_slider.value))
	if apple_value_label:
		apple_value_label.text = "%.1fx" % apple_size_slider.value
	if distance_value_label:
		var idx: int = clamp(int(man_health_slider.value) - 1, 0, 4)
		distance_value_label.text = DISTANCE_NAMES[idx]
	_save_settings()


func _save_settings() -> void:
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		gm.total_arrows      = int(arrow_count_slider.value)
		gm.target_apple_size = apple_size_slider.value
		gm.distance_preset   = clamp(int(man_health_slider.value) - 1, 0, 4)


func _close_options_panel() -> void:
	_save_settings()
	difficulty_panel.visible = false
	menu_buttons.visible     = true
	title.visible            = true
	if tagline_label:
		tagline_label.visible = true
	if highscore_label:            
		highscore_label.visible = true


func _on_start_pressed() -> void:
	_disable_vr_menu_input()
	_save_settings()
	if has_node("/root/GameManager"):
		get_node("/root/GameManager").reset_full_game()
	get_tree().change_scene_to_file("res://Main.tscn")


func _on_settings_pressed() -> void:
	difficulty_panel.visible = true
	menu_buttons.visible     = false
	title.visible            = false
	if tagline_label:
		tagline_label.visible = false
	if highscore_label:           
		highscore_label.visible = false


func _on_exit_pressed() -> void:
	_disable_vr_menu_input()
	get_tree().quit()
	
func _disable_vr_menu_input() -> void:
	if not vr_menu_rig or not is_instance_valid(vr_menu_rig):
		return

	for child in vr_menu_rig.find_children("*", "Node", true, false):
		if child.has_method("set_input_enabled"):
			child.set_input_enabled(false)
		child.set_process(false)


# ---------------------------------------------------------------------------
# Punkteanzeige (Highscore & letzte Punktzahl)
# ---------------------------------------------------------------------------
func _setup_highscore_label() -> void:
	highscore_label = Label.new()
	highscore_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	highscore_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	highscore_label.add_theme_font_size_override("font_size", 15)
	highscore_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
	highscore_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	highscore_label.add_theme_constant_override("shadow_offset_x", 1)
	highscore_label.add_theme_constant_override("shadow_offset_y", 1)
	highscore_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	highscore_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	highscore_label.offset_left   = -250
	highscore_label.offset_top    = -94  
	highscore_label.offset_right  =  250
	highscore_label.offset_bottom = -70
	
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		highscore_label.text = "LETZTE PUNKTZAHL: " + str(gm.last_score) + "   |   BESTWERT: " + str(gm.high_score)
	else:
		highscore_label.text = "LETZTE PUNKTZAHL: 0   |   BESTWERT: 0"
		
	add_child(highscore_label)

func _setup_xr() -> bool:
	var xr_interface := XRServer.find_interface("OpenXR")
	if xr_interface and xr_interface.is_initialized():
		get_viewport().use_xr = true
		xr_active = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		return true

	get_viewport().use_xr = false
	xr_active = false
	return false

func _set_screen_menu_visible(screen_visible: bool) -> void:
	for child in get_children():
		if child is CanvasItem:
			child.visible = screen_visible

func _setup_vr_menu() -> void:
	vr_menu_rig = Node3D.new()
	vr_menu_rig.name = "VRMenuRig"
	add_child(vr_menu_rig)

	_setup_vr_menu_environment()

	var xr_origin := XROrigin3D.new()
	xr_origin.name = "XROrigin3D"
	vr_menu_rig.add_child(xr_origin)

	var xr_camera := XRCamera3D.new()
	xr_camera.name = "XRCamera3D"
	xr_origin.add_child(xr_camera)

	var right_controller := XRController3D.new()
	right_controller.name = "RightHand_MenuRay"
	right_controller.tracker = &"right_hand"
	xr_origin.add_child(right_controller)

	var menu_viewport := SubViewport.new()
	menu_viewport.name = "VRMenuViewport"
	menu_viewport.size = VR_MENU_VIEWPORT_SIZE
	menu_viewport.disable_3d = true
	menu_viewport.transparent_bg = false
	menu_viewport.gui_disable_input = false
	menu_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(menu_viewport)

	var menu_scene := load("res://MainMenu.tscn") as PackedScene
	var menu_content := menu_scene.instantiate()
	menu_content.set("vr_embedded", true)
	menu_viewport.add_child(menu_content)

	var panel_body := StaticBody3D.new()
	panel_body.name = "VRMenuPanelBody"
	panel_body.collision_layer = VR_MENU_PANEL_LAYER
	panel_body.collision_mask = 0
	vr_menu_rig.add_child(panel_body)

	var panel_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(VR_MENU_PANEL_WIDTH, VR_MENU_PANEL_HEIGHT, 0.02)
	panel_shape.shape = box_shape
	panel_body.add_child(panel_shape)

	var panel_mesh := MeshInstance3D.new()
	panel_mesh.name = "VRMenuPanelMesh"
	var quad := QuadMesh.new()
	quad.size = Vector2(VR_MENU_PANEL_WIDTH, VR_MENU_PANEL_HEIGHT)
	panel_mesh.mesh = quad
	panel_mesh.material_override = _make_vr_menu_panel_material(menu_viewport)
	panel_body.add_child(panel_mesh)

	var beam := MeshInstance3D.new()
	beam.name = "VRMenuPointerBeam"
	beam.visible = false
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(0.01, 0.01, VR_MENU_PANEL_DISTANCE)
	beam.mesh = beam_mesh
	beam.position = Vector3(0.0, 0.0, -VR_MENU_PANEL_DISTANCE * 0.5)
	beam.material_override = _make_unshaded_material(Color(0.2, 0.9, 1.0, 0.8))
	right_controller.add_child(beam)

	var hit_marker := MeshInstance3D.new()
	hit_marker.name = "VRMenuHitMarker"
	hit_marker.visible = false
	var marker_mesh := SphereMesh.new()
	marker_mesh.radius = 0.025
	marker_mesh.height = 0.05
	hit_marker.mesh = marker_mesh
	hit_marker.material_override = _make_unshaded_material(Color(1.0, 0.85, 0.1, 1.0))
	vr_menu_rig.add_child(hit_marker)

	var input_bridge := VRMenuInputBridge.new()
	input_bridge.name = "VRMenuInputBridge"
	input_bridge.panel_body = panel_body
	input_bridge.panel_mesh = panel_mesh
	input_bridge.panel_width = VR_MENU_PANEL_WIDTH
	input_bridge.panel_height = VR_MENU_PANEL_HEIGHT
	input_bridge.ui_viewport = menu_viewport
	input_bridge.controller = right_controller
	input_bridge.beam = beam
	input_bridge.hit_marker = hit_marker
	vr_menu_rig.add_child(input_bridge)

	_position_vr_menu_panel.call_deferred(xr_camera, panel_body)

func _setup_vr_menu_environment() -> void:
	var environment := VRMenuEnvironment.new()
	environment.name = "VRMenuEnvironment"
	vr_menu_rig.add_child(environment)

func _position_vr_menu_panel(xr_camera: XRCamera3D, panel_body: StaticBody3D) -> void:
	await get_tree().process_frame

	var camera_basis := xr_camera.global_transform.basis
	var forward: Vector3 = -camera_basis.z
	forward.y = 0.0
	if forward.length() < 0.001:
		forward = Vector3.FORWARD
	forward = forward.normalized()

	var panel_position: Vector3 = xr_camera.global_position + forward * VR_MENU_PANEL_DISTANCE
	panel_position.y = xr_camera.global_position.y
	panel_body.global_position = panel_position
	panel_body.look_at(xr_camera.global_position, Vector3.UP)
	panel_body.rotate_y(PI)

func _make_vr_menu_panel_material(menu_viewport: SubViewport) -> StandardMaterial3D:
	var panel_material := StandardMaterial3D.new()
	panel_material.albedo_texture = menu_viewport.get_texture()
	panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return panel_material

func _make_unshaded_material(color: Color) -> StandardMaterial3D:
	var unshaded_material := StandardMaterial3D.new()
	unshaded_material.albedo_color = color
	unshaded_material.emission_enabled = true
	unshaded_material.emission = color
	unshaded_material.emission_energy_multiplier = 0.5
	unshaded_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return unshaded_material
