extends Node3D

const ResultOverlayContentScene := preload("res://ResultOverlayContent.tscn")
const VRMenuInputBridge := preload("res://VRMenuInputBridge.gd")

const VIEWPORT_SIZE := Vector2i(1280, 720)
const PANEL_WIDTH := 1.6
const PANEL_HEIGHT := 0.9
const UI_LAYER := 1 << 19

var controller: XRController3D
var panel_body: StaticBody3D
var bridge: Node3D

var _viewport: SubViewport
var _content: Control
var _beam: MeshInstance3D
var _hit_marker: MeshInstance3D

func setup(right_controller: XRController3D) -> void:
	controller = right_controller

func _ready() -> void:
	_build_panel()
	set_panel_visible(false)

func show_round_complete(current_round: int, score_text: String, primary_callable: Callable, menu_callable: Callable) -> void:
	if not _content or not is_instance_valid(_content):
		return
	_content.call("show_round_complete", current_round, score_text)
	_content.call("connect_buttons", primary_callable, menu_callable)
	set_panel_visible(true)

func show_final_win(score_text: String, primary_callable: Callable, menu_callable: Callable) -> void:
	if not _content or not is_instance_valid(_content):
		return
	_content.call("show_final_win", score_text)
	_content.call("connect_buttons", primary_callable, menu_callable)
	set_panel_visible(true)

func show_result(won: bool, message: String, score_text: String, primary_callable: Callable, menu_callable: Callable) -> void:
	if not _content or not is_instance_valid(_content):
		return
	_content.call("show_result", won, message, score_text)
	_content.call("connect_buttons", primary_callable, menu_callable)
	set_panel_visible(true)

func hide_panel() -> void:
	if _content and is_instance_valid(_content):
		_content.call("hide_overlay")
	set_panel_visible(false)

func set_panel_visible(is_visible: bool) -> void:
	if panel_body:
		panel_body.visible = is_visible
		panel_body.collision_layer = UI_LAYER if is_visible else 0
	if bridge:
		if bridge.has_method("set_input_enabled"):
			bridge.set_input_enabled(is_visible)
		bridge.set_process(is_visible)
	if _beam:
		_beam.visible = false
	if _hit_marker:
		_hit_marker.visible = false

func position_in_front_of(camera: XRCamera3D, distance: float = 1.7) -> void:
	if not panel_body or not panel_body.is_inside_tree() or not camera or not camera.is_inside_tree():
		return

	var forward: Vector3 = -camera.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.001:
		forward = Vector3.FORWARD
	forward = forward.normalized()

	var panel_position: Vector3 = camera.global_position + forward * distance
	panel_position.y = camera.global_position.y
	panel_body.global_position = panel_position
	panel_body.look_at(camera.global_position, Vector3.UP)
	panel_body.rotate_y(PI)

func _build_panel() -> void:
	_viewport = SubViewport.new()
	_viewport.name = "VRResultViewport"
	_viewport.size = VIEWPORT_SIZE
	_viewport.disable_3d = true
	_viewport.transparent_bg = true
	_viewport.gui_disable_input = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_viewport)

	_content = ResultOverlayContentScene.instantiate() as Control
	_viewport.add_child(_content)

	panel_body = StaticBody3D.new()
	panel_body.name = "VRResultPanelBody"
	panel_body.collision_layer = UI_LAYER
	panel_body.collision_mask = 0
	panel_body.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(panel_body)

	var panel_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(PANEL_WIDTH, PANEL_HEIGHT, 0.02)
	panel_shape.shape = box_shape
	panel_body.add_child(panel_shape)

	var panel_mesh := MeshInstance3D.new()
	panel_mesh.name = "VRResultPanelMesh"
	var quad := QuadMesh.new()
	quad.size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	panel_mesh.mesh = quad
	panel_mesh.material_override = _viewport_material(_viewport)
	panel_body.add_child(panel_mesh)

	if controller:
		_beam = MeshInstance3D.new()
		_beam.name = "VRResultPointerBeam"
		_beam.visible = false
		var beam_mesh := BoxMesh.new()
		beam_mesh.size = Vector3(0.012, 0.012, distance_to_panel())
		_beam.mesh = beam_mesh
		_beam.position = Vector3(0.0, 0.0, -distance_to_panel() * 0.5)
		_beam.material_override = _unshaded_material(Color(0.2, 0.9, 1.0, 0.85))
		controller.add_child(_beam)

	_hit_marker = MeshInstance3D.new()
	_hit_marker.name = "VRResultHitMarker"
	_hit_marker.visible = false
	var marker_mesh := SphereMesh.new()
	marker_mesh.radius = 0.025
	marker_mesh.height = 0.05
	_hit_marker.mesh = marker_mesh
	_hit_marker.material_override = _unshaded_material(Color(1.0, 0.85, 0.1, 1.0))
	add_child(_hit_marker)

	if controller:
		bridge = VRMenuInputBridge.new()
		bridge.name = "VRResultInputBridge"
		bridge.panel_body = panel_body
		bridge.panel_mesh = panel_mesh
		bridge.panel_width = PANEL_WIDTH
		bridge.panel_height = PANEL_HEIGHT
		bridge.ui_viewport = _viewport
		bridge.controller = controller
		bridge.beam = _beam
		bridge.hit_marker = _hit_marker
		bridge.show_beam = false
		bridge.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(bridge)

func distance_to_panel() -> float:
	return 1.7

func _viewport_material(viewport: SubViewport) -> StandardMaterial3D:
	var panel_material := StandardMaterial3D.new()
	panel_material.albedo_texture = viewport.get_texture()
	panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	panel_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return panel_material

func _unshaded_material(color: Color) -> StandardMaterial3D:
	var unshaded_material := StandardMaterial3D.new()
	unshaded_material.albedo_color = color
	unshaded_material.emission_enabled = true
	unshaded_material.emission = color
	unshaded_material.emission_energy_multiplier = 0.5
	unshaded_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return unshaded_material
