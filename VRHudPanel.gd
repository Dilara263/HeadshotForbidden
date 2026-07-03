extends Node3D

const HUDContentScene := preload("res://HUDContent.tscn")
const VIEWPORT_SIZE := Vector2i(1280, 720)
const PANEL_SIZE := Vector2(1.30, 0.73125)

var _viewport: SubViewport
var _hud_content: Control

func _ready() -> void:
	_build_panel()

func update_values(total_score: int, current_round: int, max_rounds: int, current_arrows: int, max_arrows: int, man_health: float) -> void:
	if _hud_content and is_instance_valid(_hud_content) and _hud_content.has_method("update_values"):
		_hud_content.update_values(total_score, current_round, max_rounds, current_arrows, max_arrows, man_health)

func set_power_bar_state(value: float, is_visible: bool) -> void:
	if _hud_content and is_instance_valid(_hud_content) and _hud_content.has_method("set_power_bar_state"):
		_hud_content.set_power_bar_state(value, is_visible)

func hide_crosshair() -> void:
	if _hud_content and is_instance_valid(_hud_content) and _hud_content.has_method("hide_crosshair"):
		_hud_content.hide_crosshair()

func _build_panel() -> void:
	_viewport = SubViewport.new()
	_viewport.name = "VRHudViewport"
	_viewport.size = VIEWPORT_SIZE
	_viewport.disable_3d = true
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)

	_hud_content = HUDContentScene.instantiate() as Control
	_hud_content.set("scale_profile", "vr")
	_viewport.add_child(_hud_content)

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "VRHudPanelMesh"
	var quad := QuadMesh.new()
	quad.size = PANEL_SIZE
	mesh_instance.mesh = quad
	mesh_instance.material_override = _viewport_material(_viewport)
	add_child(mesh_instance)

func _viewport_material(viewport: SubViewport) -> StandardMaterial3D:
	var panel_material := StandardMaterial3D.new()
	panel_material.albedo_texture = viewport.get_texture()
	panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	panel_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	panel_material.no_depth_test = true
	return panel_material
