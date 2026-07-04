extends XROrigin3D

const VRMenuInputBridge := preload("res://VRMenuInputBridge.gd")
const VRHudPanel := preload("res://VRHudPanel.gd")
const VRResultPanel := preload("res://VRResultPanel.gd")

@export var arrow_scene: PackedScene
@export var shoot_power: float = 18.0

# --- Spanneinstellungen ---
@export var min_power: float = 8.0
@export var max_power: float = 28.0
@export var charge_speed: float = 15.0
@export var max_arrow_pullback: float = 0.5

@onready var arrow_spawn: Marker3D = $XRCamera3D/ArrowSpawn
@onready var right_controller: XRController3D = $RightHand_Arrow
@onready var left_controller: XRController3D = $LeftHand_Bow
@onready var pause_menu: Control = get_tree().current_scene.get_node_or_null("UI/PauseMenu")
@onready var pause_buttons: VBoxContainer = get_tree().current_scene.get_node_or_null("UI/PauseMenu/VBoxContainer")

var pause_open := false
var xr_active := false
var left_debug_mesh: MeshInstance3D
var right_debug_mesh: MeshInstance3D
var left_tracking_known := false
var right_tracking_known := false
var left_tracking_active := false
var right_tracking_active := false
var xr_last_button_states := {}
var xr_last_analog_values := {}
var xr_pointer_beam: MeshInstance3D
var xr_pointer_hit_marker: MeshInstance3D
var xr_pause_button_was_pressed := false
var vr_pause_panel_body: StaticBody3D
var vr_pause_panel_mesh: MeshInstance3D
var vr_pause_viewport: SubViewport
var vr_pause_bridge: Node3D
var vr_pause_beam: MeshInstance3D
var vr_pause_hit_marker: MeshInstance3D
var vr_hud_panel: Node3D
var vr_hud_recenter_timer := 0.0
var vr_hud_needs_position := false
var vr_result_panel: Node3D
var vr_result_needs_position := false
var vr_is_drawing := false
var vr_grip_was_pressed := false
var vr_current_draw_ratio := 0.0
var vr_arrow_preview: Node3D
var vr_draw_line: MeshInstance3D

# --- Ladezustandsvariablen ---
var is_charging := false
var current_power: float = 0.0
var original_arrow_spawn_z: float = 0.0
var draw_sfx_player: AudioStreamPlayer3D
var draw_sfx_playback: AudioStreamGeneratorPlayback
var draw_sfx_phase: float = 0.0
var draw_sfx_noise_hold: float = 0.0

const DRAW_SFX_SAMPLE_RATE := 22050.0
const XR_ANALOG_LOG_THRESHOLD := 0.05
const XR_POINTER_MAX_DISTANCE := 12.0
const ENABLE_VR_WORLD_RAY := false
const VR_UI_LAYER := 1 << 19
const XR_POINTER_ENVIRONMENT_MASK := 1 << 0
const XR_POINTER_COLLISION_MASK := XR_POINTER_ENVIRONMENT_MASK
const VR_PAUSE_VIEWPORT_SIZE := Vector2i(960, 540)
const VR_PAUSE_PANEL_WIDTH := 1.2
const VR_PAUSE_PANEL_HEIGHT := 0.675
const VR_PAUSE_PANEL_DISTANCE := 1.6
const VR_PAUSE_PANEL_LAYER := VR_UI_LAYER
const VR_HUD_LOCAL_OFFSET := Vector3(-0.12, -0.99, -2.2)
const VR_HUD_RECENTER_ANGLE_DEGREES := 55.0
const VR_HUD_RECENTER_DELAY := 2.0
const VR_MIN_DRAW := 0.15
const VR_MAX_DRAW := 0.75
const VR_MIN_RELEASE_RATIO := 0.08
const VR_PREVIEW_FORWARD_OFFSET := 0.175
const VR_PREVIEW_PULLBACK := 0.45
const VR_PREVIEW_VISUAL_SCALE := Vector3(1.0, 1.0, 1.40)
const VR_DRAW_LINE_THICKNESS := 0.012
const DEBUG_XR_INPUT := false
const DEBUG_XR_TRACKING := false
const SHOW_XR_CONTROLLER_DEBUG_MESHES := false
const XR_ANALOG_ACTIONS := ["trigger", "grip"]
const XR_PAUSE_BUTTON_ACTIONS := [
	"by_button",
]
const XR_BUTTON_ACTIONS := [
	"trigger_click",
	"grip_click",
	"menu_button",
	"primary_click",
	"secondary_click",
	"ax_button",
	"by_button",
]

func _set_arrow_draw_offset(offset: float) -> void:
	if not arrow_spawn:
		return

	for child in arrow_spawn.get_children():
		if child is Node3D and not (child is AudioStreamPlayer3D):
			child.position.z = offset

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_xr()
	_setup_controller_debug_meshes()
	_setup_xr_pointer()
	_setup_vr_pause_panel()
	_setup_vr_hud.call_deferred()
	_setup_vr_result_panel.call_deferred()
	_setup_vr_bow_feedback.call_deferred()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Kameraachsen zurücksetzen, falls vom vorherigen Frame noch Neigung übrig ist.
	$XRCamera3D.rotation = Vector3.ZERO

	if arrow_spawn:
		original_arrow_spawn_z = arrow_spawn.position.z
		_setup_draw_sfx()

	if pause_menu:
		pause_menu.visible = false
		pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
		pause_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
		pause_menu.offset_left = 0
		pause_menu.offset_top = 0
		pause_menu.offset_right = 0
		pause_menu.offset_bottom = 0

	var color_rect := get_tree().current_scene.get_node_or_null("UI/PauseMenu/ColorRect")
	if color_rect:
		color_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		color_rect.offset_left = 0; color_rect.offset_top = 0
		color_rect.offset_right = 0; color_rect.offset_bottom = 0
		color_rect.color = Color(0.0, 0.0, 0.0, 0.55)

	if pause_buttons:
		# Hintergrundkarte zuerst hinzufügen, damit sie hinter den Buttons liegt.
		var card_style := StyleBoxFlat.new()
		card_style.bg_color      = Color(0.07, 0.08, 0.10, 0.96)
		card_style.border_color  = Color(0.62, 0.28, 0.04, 0.85)
		card_style.set_border_width_all(1)
		card_style.border_width_top           = 3
		card_style.corner_radius_top_left     = 10
		card_style.corner_radius_top_right    = 10
		card_style.corner_radius_bottom_left  = 10
		card_style.corner_radius_bottom_right = 10
		card_style.shadow_color = Color(0, 0, 0, 0.55)
		card_style.shadow_size  = 20

		var card := Panel.new()
		card.set_anchors_preset(Control.PRESET_CENTER)
		card.offset_left   = -160
		card.offset_top    = -130
		card.offset_right  =  160
		card.offset_bottom =  130
		card.add_theme_stylebox_override("panel", card_style)
		pause_menu.add_child(card)
		# Karte nach unten verschieben; das erste Child wird ganz hinten gerendert.
		pause_menu.move_child(card, 1)

		var pause_title := Label.new()
		pause_title.text = "PAUSE"
		pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pause_title.add_theme_font_size_override("font_size", 20)
		pause_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
		pause_title.set_anchors_preset(Control.PRESET_CENTER)
		pause_title.offset_left   = -130
		pause_title.offset_top    = -118
		pause_title.offset_right  =  130
		pause_title.offset_bottom =  -90
		pause_menu.add_child(pause_title)

		pause_buttons.custom_minimum_size = Vector2(280, 160)
		pause_buttons.set_anchors_preset(Control.PRESET_CENTER)
		pause_buttons.offset_left   = -140
		pause_buttons.offset_top    = -80
		pause_buttons.offset_right  =  140
		pause_buttons.offset_bottom =  100
		pause_buttons.add_theme_constant_override("separation", 12)

	var resume_button  := get_tree().current_scene.get_node_or_null("UI/PauseMenu/VBoxContainer/ResumeButton")
	var restart_button := get_tree().current_scene.get_node_or_null("UI/PauseMenu/VBoxContainer/RestartButton")
	var quit_button    := get_tree().current_scene.get_node_or_null("UI/PauseMenu/VBoxContainer/QuitButton")

	var btn_data: Array = [
		[resume_button,  "Weiter",     Color(0.62, 0.28, 0.04), Color(0.82, 0.40, 0.06)],
		[restart_button, "Neustarten", Color(0.15, 0.17, 0.20), Color(0.24, 0.27, 0.32)],
		[quit_button,    "Hauptmenü",  Color(0.15, 0.17, 0.20), Color(0.30, 0.12, 0.12)],
	]
	for entry in btn_data:
		var btn: Button = entry[0]
		if not btn:
			continue
		btn.text = entry[1]
		btn.custom_minimum_size = Vector2(260, 46)
		btn.add_theme_font_size_override("font_size", 15)
		btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
		btn.add_theme_stylebox_override("normal",  _btn_style(entry[2]))
		btn.add_theme_stylebox_override("hover",   _btn_style(entry[3]))
		btn.add_theme_stylebox_override("pressed", _btn_style(entry[2].darkened(0.25)))

	if resume_button:
		resume_button.pressed.connect(_resume_game)
	if restart_button:
		restart_button.pressed.connect(_restart_game)
	if quit_button:
		quit_button.pressed.connect(_go_to_main_menu)

	if has_node("/root/GameManager"):
		get_node("/root/GameManager").setup_game()

func _process(delta: float) -> void:
	_update_xr_pause_input()
	_update_controller_tracking_debug()
	_update_xr_input_debug()
	_update_xr_pointer()
	_update_vr_hud_recenter(delta)
	_update_vr_result_position()
	_update_vr_bow_input(delta)

func _physics_process(delta: float) -> void:
	if xr_active:
		return
	if pause_open:
		return

	# Eingabeerkennung für die Aktion "shoot" aus der Input Map.
	if Input.is_action_just_pressed("shoot"):
		if not is_charging:
			var can_shoot = true
			if has_node("/root/GameManager"):
				var gm = get_node("/root/GameManager")
				if gm.game_finished or gm.current_arrows <= 0:
					can_shoot = false

			if can_shoot:
				is_charging = true
				current_power = min_power
				_start_draw_sfx()

	# Ladezyklus und Animation auslösen.
	if is_charging:
		current_power += charge_speed * delta
		current_power = clamp(current_power, min_power, max_power)

		var ratio := (current_power - min_power) / (max_power - min_power)
		_update_draw_sfx(ratio)

		# Den zentralen Kraftbalken im GameManager füllen und anzeigen.
		if has_node("/root/GameManager"):
			var gm = get_node("/root/GameManager")
			if gm.has_method("set_power_bar_state"):
				gm.set_power_bar_state(ratio * 100.0, true)

		# Nur das sichtbare Pfeilmodell zurückziehen; der echte Spawnpunkt bleibt fest.
		if arrow_spawn:
			arrow_spawn.position.z = original_arrow_spawn_z
			_set_arrow_draw_offset(ratio * max_arrow_pullback)

		# Beim Loslassen schießen.
		if Input.is_action_just_released("shoot"):
			is_charging = false
			_stop_draw_sfx()
			if arrow_spawn:
				arrow_spawn.position.z = original_arrow_spawn_z
				_set_arrow_draw_offset(0.0)

			_fire_arrow(current_power)
			current_power = 0.0

			# GameManager-Balken zurücksetzen und ausblenden.
			if has_node("/root/GameManager"):
				var gm = get_node("/root/GameManager")
				if gm.has_method("set_power_bar_state"):
					gm.set_power_bar_state(0.0, false)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause_menu()
		return

	if pause_open:
		return

	if not xr_active and event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		$XRCamera3D.rotate_y(deg_to_rad(-event.relative.x * 0.1))
		$XRCamera3D.rotate_x(deg_to_rad(-event.relative.y * 0.1))
		$XRCamera3D.rotation.x = clamp($XRCamera3D.rotation.x, deg_to_rad(-60), deg_to_rad(60))
		$XRCamera3D.rotation.z = 0.0

func _setup_xr() -> void:
	var xr_interface := XRServer.find_interface("OpenXR")
	if xr_interface and xr_interface.is_initialized():
		get_viewport().use_xr = true
		xr_active = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		print_debug("OpenXR initialized. XR viewport enabled.")
	else:
		get_viewport().use_xr = false
		xr_active = false
		push_warning("OpenXR is not initialized. Continuing in PC test mode.")

func _setup_controller_debug_meshes() -> void:
	left_debug_mesh = _make_controller_debug_mesh(
		"LeftControllerDebugMesh",
		Color(0.1, 0.55, 1.0, 1.0),
		Vector3(0.12, 0.05, 0.05)
	)
	right_debug_mesh = _make_controller_debug_mesh(
		"RightControllerDebugMesh",
		Color(1.0, 0.2, 0.12, 1.0),
		Vector3(0.05, 0.12, 0.05)
	)

	if left_controller:
		left_controller.add_child(left_debug_mesh)
	if right_controller:
		right_controller.add_child(right_debug_mesh)

	_set_controller_debug_meshes_visible(xr_active and SHOW_XR_CONTROLLER_DEBUG_MESHES)

func _make_controller_debug_mesh(mesh_name: String, color: Color, size: Vector3) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = mesh_name
	mesh_instance.position = Vector3(0.0, 0.0, -0.08)

	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box

	var debug_material := StandardMaterial3D.new()
	debug_material.albedo_color = color
	debug_material.emission_enabled = true
	debug_material.emission = color
	debug_material.emission_energy_multiplier = 0.35
	mesh_instance.material_override = debug_material

	return mesh_instance

func _set_controller_debug_meshes_visible(is_visible: bool) -> void:
	if left_debug_mesh:
		left_debug_mesh.visible = is_visible
	if right_debug_mesh:
		right_debug_mesh.visible = is_visible

func _setup_xr_pointer() -> void:
	xr_pointer_beam = MeshInstance3D.new()
	xr_pointer_beam.name = "RightPointerBeam"
	xr_pointer_beam.visible = false

	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(0.008, 0.008, XR_POINTER_MAX_DISTANCE)
	xr_pointer_beam.mesh = beam_mesh
	xr_pointer_beam.position = Vector3(0.0, 0.0, -XR_POINTER_MAX_DISTANCE * 0.5)
	xr_pointer_beam.material_override = _make_unshaded_material(Color(0.2, 0.9, 1.0, 0.75))

	if right_controller:
		right_controller.add_child(xr_pointer_beam)

	xr_pointer_hit_marker = MeshInstance3D.new()
	xr_pointer_hit_marker.name = "RightPointerHitMarker"
	xr_pointer_hit_marker.visible = false

	var marker_mesh := SphereMesh.new()
	marker_mesh.radius = 0.035
	marker_mesh.height = 0.07
	xr_pointer_hit_marker.mesh = marker_mesh
	xr_pointer_hit_marker.material_override = _make_unshaded_material(Color(1.0, 0.85, 0.1, 1.0))
	_add_runtime_child(xr_pointer_hit_marker)

func _make_unshaded_material(color: Color) -> StandardMaterial3D:
	var unshaded_material := StandardMaterial3D.new()
	unshaded_material.albedo_color = color
	unshaded_material.emission_enabled = true
	unshaded_material.emission = color
	unshaded_material.emission_energy_multiplier = 0.5
	unshaded_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return unshaded_material

func _add_runtime_child(child: Node) -> void:
	var scene_root := get_tree().current_scene
	if scene_root != null and scene_root.is_inside_tree():
		scene_root.add_child.call_deferred(child)
	else:
		add_child.call_deferred(child)

func _setup_vr_bow_feedback() -> void:
	if not xr_active:
		return
	if vr_arrow_preview and is_instance_valid(vr_arrow_preview):
		return
	if not arrow_scene:
		return

	vr_arrow_preview = arrow_scene.instantiate() as Node3D
	vr_arrow_preview.name = "VRArrowPreview"
	vr_arrow_preview.visible = false
	vr_arrow_preview.process_mode = Node.PROCESS_MODE_ALWAYS
	vr_arrow_preview.scale = VR_PREVIEW_VISUAL_SCALE
	_prepare_preview_arrow(vr_arrow_preview)

	_add_runtime_child(vr_arrow_preview)

func _prepare_preview_arrow(preview_arrow: Node) -> void:
	if preview_arrow == null:
		return

	preview_arrow.set("preview_mode", true)
	if preview_arrow is RigidBody3D:
		var rigid_preview := preview_arrow as RigidBody3D
		rigid_preview.freeze = true
		rigid_preview.sleeping = true
		rigid_preview.linear_velocity = Vector3.ZERO
		rigid_preview.angular_velocity = Vector3.ZERO
		rigid_preview.contact_monitor = false
		rigid_preview.collision_layer = 0
		rigid_preview.collision_mask = 0

	_disable_preview_physics_nodes(preview_arrow)

func _disable_preview_physics_nodes(node: Node) -> void:
	if node is CollisionShape3D:
		(node as CollisionShape3D).disabled = true
	elif node is RayCast3D:
		(node as RayCast3D).enabled = false
	elif node is CollisionObject3D:
		var collision_object := node as CollisionObject3D
		collision_object.collision_layer = 0
		collision_object.collision_mask = 0

	for child in node.get_children():
		_disable_preview_physics_nodes(child)

func _hide_vr_bow_feedback() -> void:
	if vr_arrow_preview and is_instance_valid(vr_arrow_preview):
		vr_arrow_preview.visible = false

func _update_vr_bow_feedback() -> void:
	if not xr_active or not vr_is_drawing or not left_controller or not right_controller:
		_hide_vr_bow_feedback()
		return
	if not vr_arrow_preview or not is_instance_valid(vr_arrow_preview):
		return

	var bow_forward := -left_controller.global_transform.basis.z.normalized()
	var preview_position := left_controller.global_position + bow_forward * (VR_PREVIEW_FORWARD_OFFSET - vr_current_draw_ratio * VR_PREVIEW_PULLBACK)
	vr_arrow_preview.visible = true
	vr_arrow_preview.global_position = preview_position
	if absf(bow_forward.dot(Vector3.UP)) < 0.98:
		vr_arrow_preview.look_at(preview_position + bow_forward, Vector3.UP)
	else:
		vr_arrow_preview.look_at(preview_position + bow_forward, Vector3.RIGHT)

func _setup_vr_hud() -> void:
	if not xr_active:
		return
	if vr_hud_panel and is_instance_valid(vr_hud_panel):
		return

	var camera := get_node_or_null("XRCamera3D") as XRCamera3D
	if not camera:
		return

	vr_hud_panel = VRHudPanel.new()
	vr_hud_panel.name = "VRHudPanel"
	_add_runtime_child(vr_hud_panel)
	vr_hud_needs_position = true

	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm.has_method("register_vr_hud"):
			gm.register_vr_hud(vr_hud_panel)

func _clear_vr_hud_registration() -> void:
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm.has_method("clear_vr_hud"):
			gm.clear_vr_hud(vr_hud_panel)

func _setup_vr_result_panel() -> void:
	if not xr_active or not right_controller:
		return
	if vr_result_panel and is_instance_valid(vr_result_panel):
		return

	vr_result_panel = VRResultPanel.new()
	vr_result_panel.name = "VRResultPanel"
	vr_result_panel.call("setup", right_controller)
	_add_runtime_child(vr_result_panel)
	vr_result_needs_position = true

	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm.has_method("register_vr_result_panel"):
			gm.register_vr_result_panel(vr_result_panel)

func _clear_vr_result_registration() -> void:
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm.has_method("clear_vr_result_panel"):
			gm.clear_vr_result_panel(vr_result_panel)

func _position_vr_result_panel() -> void:
	if not vr_result_panel or not is_instance_valid(vr_result_panel) or not vr_result_panel.is_inside_tree():
		return
	var camera := get_node_or_null("XRCamera3D") as XRCamera3D
	if not camera or not camera.is_inside_tree():
		return
	if vr_result_panel.has_method("position_in_front_of"):
		vr_result_panel.call("position_in_front_of", camera, 1.7)

func _update_vr_result_position() -> void:
	if not vr_result_needs_position:
		return
	if not vr_result_panel or not is_instance_valid(vr_result_panel) or not vr_result_panel.is_inside_tree():
		return
	_position_vr_result_panel()
	vr_result_needs_position = false

func _update_vr_hud_recenter(delta: float) -> void:
	if not xr_active or not vr_hud_panel or not is_instance_valid(vr_hud_panel):
		vr_hud_recenter_timer = 0.0
		return
	if not vr_hud_panel.is_inside_tree():
		return

	var camera := get_node_or_null("XRCamera3D") as XRCamera3D
	if not camera or not camera.is_inside_tree():
		return

	if vr_hud_needs_position:
		_position_vr_hud_panel()
		vr_hud_needs_position = false
		return

	var camera_forward: Vector3 = _horizontal_camera_forward(camera)
	var panel_direction: Vector3 = vr_hud_panel.global_position - camera.global_position
	panel_direction.y = 0.0
	if panel_direction.length() < 0.001:
		vr_hud_recenter_timer = 0.0
		return

	var angle: float = rad_to_deg(camera_forward.angle_to(panel_direction.normalized()))
	if angle >= VR_HUD_RECENTER_ANGLE_DEGREES:
		vr_hud_recenter_timer += delta
		if vr_hud_recenter_timer >= VR_HUD_RECENTER_DELAY:
			_position_vr_hud_panel()
			vr_hud_recenter_timer = 0.0
	else:
		vr_hud_recenter_timer = 0.0

func _position_vr_hud_panel() -> void:
	if not vr_hud_panel or not is_instance_valid(vr_hud_panel) or not vr_hud_panel.is_inside_tree():
		return

	var camera := get_node_or_null("XRCamera3D") as XRCamera3D
	if not camera or not camera.is_inside_tree():
		return

	var forward: Vector3 = _horizontal_camera_forward(camera)
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var target_position: Vector3 = camera.global_position
	target_position += right * VR_HUD_LOCAL_OFFSET.x
	target_position += Vector3.UP * VR_HUD_LOCAL_OFFSET.y
	target_position += forward * absf(VR_HUD_LOCAL_OFFSET.z)

	vr_hud_panel.global_position = target_position
	var look_target: Vector3 = Vector3(camera.global_position.x, vr_hud_panel.global_position.y, camera.global_position.z)
	vr_hud_panel.look_at(look_target, Vector3.UP)
	vr_hud_panel.rotate_y(PI)

func _horizontal_camera_forward(camera: XRCamera3D) -> Vector3:
	var forward: Vector3 = -camera.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.001:
		return Vector3.FORWARD
	return forward.normalized()

func _update_xr_pointer() -> void:
	if not ENABLE_VR_WORLD_RAY:
		if xr_pointer_beam:
			xr_pointer_beam.visible = false
		if xr_pointer_hit_marker:
			xr_pointer_hit_marker.visible = false
		return

	var right_active := right_controller != null and right_controller.is_inside_tree() and right_controller.has_method("get_is_active") and right_controller.get_is_active()
	var pointer_visible := xr_active and right_active and not pause_open
	if xr_pointer_beam:
		xr_pointer_beam.visible = pointer_visible
	if xr_pointer_hit_marker:
		xr_pointer_hit_marker.visible = false

	if not pointer_visible or not is_inside_tree():
		return

	var origin := right_controller.global_position
	var direction := -right_controller.global_transform.basis.z.normalized()
	var end := origin + direction * XR_POINTER_MAX_DISTANCE

	var query := PhysicsRayQueryParameters3D.create(origin, end)
	query.collision_mask = XR_POINTER_COLLISION_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = true

	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var distance := XR_POINTER_MAX_DISTANCE
	if not hit.is_empty():
		var hit_position := hit["position"] as Vector3
		distance = origin.distance_to(hit_position)
		if xr_pointer_hit_marker and xr_pointer_hit_marker.is_inside_tree():
			xr_pointer_hit_marker.visible = true
			xr_pointer_hit_marker.global_position = hit_position

	_update_pointer_beam_length(distance)

func _update_pointer_beam_length(distance: float) -> void:
	if not xr_pointer_beam:
		return

	var beam_mesh := xr_pointer_beam.mesh as BoxMesh
	if beam_mesh:
		beam_mesh.size = Vector3(0.008, 0.008, maxf(distance, 0.02))
	xr_pointer_beam.position = Vector3(0.0, 0.0, -maxf(distance, 0.02) * 0.5)

func _update_xr_pause_input() -> void:
	if not xr_active:
		xr_pause_button_was_pressed = false
		return

	var menu_pressed := _is_any_xr_pause_button_pressed()
	if menu_pressed and not xr_pause_button_was_pressed:
		_toggle_pause_menu()
	xr_pause_button_was_pressed = menu_pressed

func _is_any_xr_pause_button_pressed() -> bool:
	for action_name in XR_PAUSE_BUTTON_ACTIONS:
		var button := StringName(action_name)
		if _is_controller_button_pressed(left_controller, button) or _is_controller_button_pressed(right_controller, button):
			return true
	return false

func _is_controller_button_pressed(controller: XRController3D, action_name: StringName) -> bool:
	return controller != null and controller.has_method("is_button_pressed") and controller.is_button_pressed(action_name)

func _setup_vr_pause_panel() -> void:
	if not xr_active or not right_controller:
		return

	vr_pause_viewport = SubViewport.new()
	vr_pause_viewport.name = "VRPauseViewport"
	vr_pause_viewport.size = VR_PAUSE_VIEWPORT_SIZE
	vr_pause_viewport.disable_3d = true
	vr_pause_viewport.transparent_bg = true
	vr_pause_viewport.gui_disable_input = false
	vr_pause_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vr_pause_viewport.process_mode = Node.PROCESS_MODE_ALWAYS
	_add_runtime_child(vr_pause_viewport)

	var pause_root := _build_vr_pause_ui()
	vr_pause_viewport.add_child(pause_root)

	vr_pause_panel_body = StaticBody3D.new()
	vr_pause_panel_body.name = "VRPausePanelBody"
	vr_pause_panel_body.collision_layer = VR_PAUSE_PANEL_LAYER
	vr_pause_panel_body.collision_mask = 0
	vr_pause_panel_body.visible = false
	vr_pause_panel_body.process_mode = Node.PROCESS_MODE_ALWAYS
	_add_runtime_child(vr_pause_panel_body)

	var panel_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(VR_PAUSE_PANEL_WIDTH, VR_PAUSE_PANEL_HEIGHT, 0.02)
	panel_shape.shape = box_shape
	vr_pause_panel_body.add_child(panel_shape)

	vr_pause_panel_mesh = MeshInstance3D.new()
	vr_pause_panel_mesh.name = "VRPausePanelMesh"
	var quad := QuadMesh.new()
	quad.size = Vector2(VR_PAUSE_PANEL_WIDTH, VR_PAUSE_PANEL_HEIGHT)
	vr_pause_panel_mesh.mesh = quad
	vr_pause_panel_mesh.material_override = _make_viewport_panel_material(vr_pause_viewport)
	vr_pause_panel_body.add_child(vr_pause_panel_mesh)

	vr_pause_beam = MeshInstance3D.new()
	vr_pause_beam.name = "VRPausePointerBeam"
	vr_pause_beam.visible = false
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(0.012, 0.012, VR_PAUSE_PANEL_DISTANCE)
	vr_pause_beam.mesh = beam_mesh
	vr_pause_beam.position = Vector3(0.0, 0.0, -VR_PAUSE_PANEL_DISTANCE * 0.5)
	vr_pause_beam.material_override = _make_unshaded_material(Color(0.2, 0.9, 1.0, 0.85))
	right_controller.add_child(vr_pause_beam)

	vr_pause_hit_marker = MeshInstance3D.new()
	vr_pause_hit_marker.name = "VRPauseHitMarker"
	vr_pause_hit_marker.visible = false
	var marker_mesh := SphereMesh.new()
	marker_mesh.radius = 0.025
	marker_mesh.height = 0.05
	vr_pause_hit_marker.mesh = marker_mesh
	vr_pause_hit_marker.material_override = _make_unshaded_material(Color(1.0, 0.85, 0.1, 1.0))
	_add_runtime_child(vr_pause_hit_marker)

	vr_pause_bridge = VRMenuInputBridge.new()
	vr_pause_bridge.name = "VRPauseInputBridge"
	vr_pause_bridge.panel_body = vr_pause_panel_body
	vr_pause_bridge.panel_mesh = vr_pause_panel_mesh
	vr_pause_bridge.panel_width = VR_PAUSE_PANEL_WIDTH
	vr_pause_bridge.panel_height = VR_PAUSE_PANEL_HEIGHT
	vr_pause_bridge.ui_viewport = vr_pause_viewport
	vr_pause_bridge.controller = right_controller
	vr_pause_bridge.beam = vr_pause_beam
	vr_pause_bridge.hit_marker = vr_pause_hit_marker
	vr_pause_bridge.process_mode = Node.PROCESS_MODE_ALWAYS
	_add_runtime_child(vr_pause_bridge)

	_set_vr_pause_panel_visible(false)

func _build_vr_pause_ui() -> Control:
	var root := Control.new()
	root.name = "VRPauseUI"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS

	var panel := Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -210
	panel.offset_top = -145
	panel.offset_right = 210
	panel.offset_bottom = 145
	root.add_child(panel)

	var title_label := Label.new()
	title_label.text = "PAUSE"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 34)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
	title_label.position = Vector2(40, 28)
	title_label.size = Vector2(340, 52)
	panel.add_child(title_label)

	var buttons := VBoxContainer.new()
	buttons.position = Vector2(70, 100)
	buttons.size = Vector2(280, 180)
	buttons.add_theme_constant_override("separation", 14)
	panel.add_child(buttons)

	var resume_button := _make_vr_pause_button("Weiter", Color(0.62, 0.28, 0.04), Color(0.82, 0.40, 0.06))
	resume_button.pressed.connect(_resume_game)
	buttons.add_child(resume_button)

	var restart_button := _make_vr_pause_button("Neustarten", Color(0.15, 0.17, 0.20), Color(0.24, 0.27, 0.32))
	restart_button.pressed.connect(_restart_game)
	buttons.add_child(restart_button)

	var menu_button := _make_vr_pause_button("Hauptmenü", Color(0.15, 0.17, 0.20), Color(0.30, 0.12, 0.12))
	menu_button.pressed.connect(_go_to_main_menu)
	buttons.add_child(menu_button)

	return root

func _make_vr_pause_button(text: String, normal_col: Color, hover_col: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(280, 48)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	button.add_theme_stylebox_override("normal", _btn_style(normal_col))
	button.add_theme_stylebox_override("hover", _btn_style(hover_col))
	button.add_theme_stylebox_override("pressed", _btn_style(normal_col.darkened(0.25)))
	return button

func _vr_pause_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.08, 0.10, 0.96)
	style.border_color = Color(0.62, 0.28, 0.04, 0.85)
	style.set_border_width_all(2)
	style.border_width_top = 5
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 20
	return style

func _make_viewport_panel_material(viewport: SubViewport) -> StandardMaterial3D:
	var panel_material := StandardMaterial3D.new()
	panel_material.albedo_texture = viewport.get_texture()
	panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	panel_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return panel_material

func _set_vr_pause_panel_visible(is_visible: bool) -> void:
	if vr_pause_panel_body:
		vr_pause_panel_body.visible = is_visible
		vr_pause_panel_body.collision_layer = VR_PAUSE_PANEL_LAYER if is_visible else 0
	if vr_pause_bridge:
		if vr_pause_bridge.has_method("set_input_enabled"):
			vr_pause_bridge.set_input_enabled(is_visible)
		vr_pause_bridge.set_process(is_visible)
	if vr_pause_beam:
		vr_pause_beam.visible = false
	if vr_pause_hit_marker:
		vr_pause_hit_marker.visible = false

func _position_vr_pause_panel() -> void:
	if not vr_pause_panel_body or not vr_pause_panel_body.is_inside_tree() or not is_inside_tree():
		return

	var camera := $XRCamera3D
	if not camera.is_inside_tree():
		return

	var forward: Vector3 = -camera.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.001:
		forward = Vector3.FORWARD
	forward = forward.normalized()

	var panel_position: Vector3 = camera.global_position + forward * VR_PAUSE_PANEL_DISTANCE
	panel_position.y = camera.global_position.y
	vr_pause_panel_body.global_position = panel_position
	vr_pause_panel_body.look_at(camera.global_position, Vector3.UP)
	vr_pause_panel_body.rotate_y(PI)

func _update_controller_tracking_debug() -> void:
	_set_controller_debug_meshes_visible(xr_active and SHOW_XR_CONTROLLER_DEBUG_MESHES)
	if not xr_active or not DEBUG_XR_TRACKING:
		return

	var left_active := left_controller != null and left_controller.has_method("get_is_active") and left_controller.get_is_active()
	var right_active := right_controller != null and right_controller.has_method("get_is_active") and right_controller.get_is_active()

	if not left_tracking_known or left_active != left_tracking_active:
		left_tracking_known = true
		left_tracking_active = left_active
		print("XR left controller tracking: " + ("active" if left_active else "inactive"))

	if not right_tracking_known or right_active != right_tracking_active:
		right_tracking_known = true
		right_tracking_active = right_active
		print("XR right controller tracking: " + ("active" if right_active else "inactive"))

func _update_xr_input_debug() -> void:
	if not xr_active or not DEBUG_XR_INPUT:
		return

	_update_controller_input_debug("left", left_controller)
	_update_controller_input_debug("right", right_controller)

func _update_controller_input_debug(hand_name: String, controller: XRController3D) -> void:
	if controller == null:
		return

	for action_name in XR_BUTTON_ACTIONS:
		_log_xr_button_change(hand_name, controller, action_name)

	for action_name in XR_ANALOG_ACTIONS:
		_log_xr_analog_change(hand_name, controller, action_name)

func _log_xr_button_change(hand_name: String, controller: XRController3D, action_name: String) -> void:
	if not controller.has_method("is_button_pressed"):
		return

	var key := hand_name + ":" + action_name
	var pressed := controller.is_button_pressed(StringName(action_name))
	if not xr_last_button_states.has(key):
		xr_last_button_states[key] = pressed
		return

	if xr_last_button_states[key] == pressed:
		return

	xr_last_button_states[key] = pressed
	print("XR %s %s %s" % [hand_name, _format_xr_action_name(action_name), "pressed" if pressed else "released"])

func _log_xr_analog_change(hand_name: String, controller: XRController3D, action_name: String) -> void:
	if not controller.has_method("get_float"):
		return

	var key := hand_name + ":" + action_name
	var value := float(controller.get_float(StringName(action_name)))
	var previous := 0.0
	if xr_last_analog_values.has(key):
		previous = float(xr_last_analog_values[key])
	elif absf(value) < XR_ANALOG_LOG_THRESHOLD:
		xr_last_analog_values[key] = value
		return

	if absf(value - previous) < XR_ANALOG_LOG_THRESHOLD:
		return

	xr_last_analog_values[key] = value
	print("XR %s %s value: %.2f" % [hand_name, _format_xr_action_name(action_name), value])

func _format_xr_action_name(action_name: String) -> String:
	match action_name:
		"trigger_click":
			return "trigger"
		"grip_click":
			return "grip"
		"menu_button":
			return "menu button"
		"primary_click":
			return "primary button"
		"secondary_click":
			return "secondary button"
		"ax_button":
			return "A/X button"
		"by_button":
			return "B/Y button"
		_:
			return action_name

func _toggle_pause_menu() -> void:
	if pause_open:
		_resume_game()
	else:
		is_charging = false
		current_power = 0.0
		_stop_draw_sfx()
		if arrow_spawn:
			arrow_spawn.position.z = original_arrow_spawn_z
			_set_arrow_draw_offset(0.0)
		if has_node("/root/GameManager"):
			var gm = get_node("/root/GameManager")
			if gm.has_method("set_power_bar_state"):
				gm.set_power_bar_state(0.0, false)

		pause_open = true
		get_tree().paused = true
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		if pause_menu:
			pause_menu.visible = not xr_active
		if xr_active:
			_set_vr_pause_panel_visible(true)
			_position_vr_pause_panel.call_deferred()

func _resume_game() -> void:
	get_tree().paused = false
	pause_open = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if pause_menu:
		pause_menu.visible = false
	_set_vr_pause_panel_visible(false)

func _restart_game() -> void:
	get_tree().paused = false
	_cancel_vr_draw()
	_set_vr_pause_panel_visible(false)
	_clear_vr_hud_registration()
	_clear_vr_result_registration()
	if has_node("/root/GameManager"):
		get_node("/root/GameManager").reset_full_game()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	get_tree().reload_current_scene()

func _go_to_main_menu() -> void:
	get_tree().paused = false
	_cancel_vr_draw()
	_set_vr_pause_panel_visible(false)
	_clear_vr_hud_registration()
	_clear_vr_result_registration()
	if has_node("/root/GameManager"):
		get_node("/root/GameManager").reset_full_game()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://MainMenu.tscn")

func _update_vr_bow_input(delta: float) -> void:
	if not xr_active:
		vr_grip_was_pressed = false
		if vr_is_drawing:
			_cancel_vr_draw()
		return
	if pause_open:
		vr_grip_was_pressed = false
		if vr_is_drawing:
			_cancel_vr_draw()
		return
	if not left_controller or not right_controller:
		return
	if vr_is_drawing and not _can_continue_vr_draw():
		_cancel_vr_draw()
		return

	var grip_pressed := _is_controller_button_pressed(right_controller, &"grip_click")
	if not grip_pressed and right_controller.has_method("get_float"):
		grip_pressed = float(right_controller.get_float(&"grip")) >= 0.55

	if grip_pressed and not vr_grip_was_pressed:
		_start_vr_draw()
	elif grip_pressed and vr_is_drawing:
		_update_vr_draw(delta)
	elif not grip_pressed and vr_grip_was_pressed:
		_release_vr_draw()

	vr_grip_was_pressed = grip_pressed

func _start_vr_draw() -> void:
	if not _can_start_vr_draw():
		return

	vr_is_drawing = true
	vr_current_draw_ratio = 0.0
	current_power = min_power
	_start_draw_sfx()
	_update_vr_draw(0.0)

func _update_vr_draw(_delta: float) -> void:
	if not vr_is_drawing:
		return

	vr_current_draw_ratio = _get_vr_draw_ratio()
	current_power = lerpf(min_power, max_power, vr_current_draw_ratio)
	_update_draw_sfx(vr_current_draw_ratio)
	_update_vr_bow_feedback()

	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm.has_method("set_power_bar_state"):
			gm.set_power_bar_state(vr_current_draw_ratio * 100.0, true)

func _release_vr_draw() -> void:
	if not vr_is_drawing:
		return

	var release_ratio := vr_current_draw_ratio
	var release_power := current_power
	_cancel_vr_draw()

	if release_ratio < VR_MIN_RELEASE_RATIO:
		return

	_fire_vr_arrow(release_power)

func _cancel_vr_draw() -> void:
	vr_is_drawing = false
	vr_current_draw_ratio = 0.0
	current_power = 0.0
	_stop_draw_sfx()
	_hide_vr_bow_feedback()

	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm.has_method("set_power_bar_state"):
			gm.set_power_bar_state(0.0, false)

func _can_start_vr_draw() -> bool:
	if not xr_active or pause_open or not left_controller or not right_controller:
		return false
	return _can_continue_vr_draw()

func _can_continue_vr_draw() -> bool:
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm.game_finished or gm.current_arrows <= 0:
			return false
	return true

func _get_vr_draw_ratio() -> float:
	if not left_controller or not right_controller:
		return 0.0

	var bow_forward := -left_controller.global_transform.basis.z.normalized()
	var bow_to_draw_hand := right_controller.global_position - left_controller.global_position
	var backward_draw := bow_to_draw_hand.dot(-bow_forward)
	var ratio := (backward_draw - VR_MIN_DRAW) / (VR_MAX_DRAW - VR_MIN_DRAW)
	return clampf(ratio, 0.0, 1.0)

func _fire_vr_arrow(final_power: float) -> void:
	if not arrow_scene:
		push_warning("Achtung: Pfeilszene ist nicht definiert! Bitte im Inspector zuweisen.")
		return
	if not left_controller:
		return

	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm.game_finished or gm.current_arrows <= 0:
			return

	var arrow_instance = arrow_scene.instantiate() as RigidBody3D
	get_tree().current_scene.add_child(arrow_instance)

	var forward_direction := -left_controller.global_transform.basis.z.normalized()
	var spawn_transform := left_controller.global_transform
	spawn_transform.origin = left_controller.global_position + forward_direction * 0.18
	arrow_instance.global_transform = spawn_transform
	arrow_instance.look_at(arrow_instance.global_position + forward_direction, Vector3.UP)

	arrow_instance.sleeping = false
	arrow_instance.linear_velocity = forward_direction * final_power

	if has_node("/root/GameManager"):
		get_node("/root/GameManager").arrow_fired()

	if has_node("XRCamera3D/ArrowSpawn/ShootSound"):
		$XRCamera3D/ArrowSpawn/ShootSound.play()

func _fire_arrow(final_power: float) -> void:
	if not arrow_scene:
		push_warning("Achtung: Pfeilszene ist nicht definiert! Bitte im Inspector zuweisen.")
		return

	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm.game_finished or gm.current_arrows <= 0:
			return

	var arrow_instance = arrow_scene.instantiate() as RigidBody3D
	get_tree().current_scene.add_child(arrow_instance)

	arrow_instance.global_transform = arrow_spawn.global_transform
	var forward_direction = -arrow_spawn.global_transform.basis.z.normalized()

	arrow_instance.sleeping = false
	arrow_instance.linear_velocity = forward_direction * final_power

	if has_node("/root/GameManager"):
		get_node("/root/GameManager").arrow_fired()
			
	if has_node("XRCamera3D/ArrowSpawn/ShootSound"):
		$XRCamera3D/ArrowSpawn/ShootSound.play()

func _setup_draw_sfx() -> void:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = DRAW_SFX_SAMPLE_RATE
	stream.buffer_length = 0.18

	draw_sfx_player = AudioStreamPlayer3D.new()
	draw_sfx_player.name = "BowDrawCreak"
	draw_sfx_player.stream = stream
	draw_sfx_player.volume_db = -18.0
	draw_sfx_player.max_distance = 18.0
	arrow_spawn.add_child(draw_sfx_player)

func _start_draw_sfx() -> void:
	if not draw_sfx_player:
		return

	draw_sfx_phase = randf() * TAU
	draw_sfx_noise_hold = randf_range(-1.0, 1.0)
	draw_sfx_player.play()
	draw_sfx_playback = draw_sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _update_draw_sfx(ratio: float) -> void:
	if not draw_sfx_player or not draw_sfx_player.playing:
		return
	if not draw_sfx_playback:
		draw_sfx_playback = draw_sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if not draw_sfx_playback:
		return

	var clamped_ratio := clampf(ratio, 0.0, 1.0)
	draw_sfx_player.volume_db = lerpf(-22.0, -9.0, clamped_ratio)
	draw_sfx_player.pitch_scale = lerpf(0.82, 1.24, clamped_ratio)

	var frames := draw_sfx_playback.get_frames_available()
	var frequency := lerpf(75.0, 190.0, clamped_ratio)
	var amplitude := lerpf(0.025, 0.13, clamped_ratio)
	for i in range(frames):
		draw_sfx_phase = fmod(draw_sfx_phase + TAU * frequency / DRAW_SFX_SAMPLE_RATE, TAU)
		if i % 95 == 0:
			draw_sfx_noise_hold = lerpf(draw_sfx_noise_hold, randf_range(-1.0, 1.0), 0.55)
		var scrape := sin(draw_sfx_phase) * 0.65 + draw_sfx_noise_hold * 0.35
		var tension_pulse := 0.72 + 0.28 * sin(draw_sfx_phase * 0.37)
		var sample := scrape * amplitude * tension_pulse
		draw_sfx_playback.push_frame(Vector2(sample, sample))

func _stop_draw_sfx() -> void:
	if draw_sfx_player and draw_sfx_player.playing:
		draw_sfx_player.stop()
	draw_sfx_playback = null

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
