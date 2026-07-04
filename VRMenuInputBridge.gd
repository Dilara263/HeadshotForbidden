extends Node3D

const VR_UI_RAY_MASK := 1 << 19
const POINTER_MAX_DISTANCE := 6.0
const TRIGGER_PRESS_THRESHOLD := 0.55

var panel_body: StaticBody3D
var panel_mesh: MeshInstance3D
var panel_width := 1.6
var panel_height := 0.9
var ui_viewport: SubViewport
var controller: XRController3D
var beam: MeshInstance3D
var hit_marker: MeshInstance3D
var show_beam := true

var _last_mouse_pos := Vector2.ZERO
var _hovering := false
var _pressed := false
var _input_enabled := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func set_input_enabled(is_enabled: bool) -> void:
	_input_enabled = is_enabled
	if not _input_enabled:
		_pressed = false
		_hovering = false
		_set_pointer_visible(false)

func _exit_tree() -> void:
	_input_enabled = false
	_pressed = false
	_hovering = false

func _process(_delta: float) -> void:
	if not _input_enabled or not _has_required_nodes():
		return

	var controller_active := controller.has_method("get_is_active") and controller.get_is_active()
	_set_pointer_visible(controller_active)
	if not controller_active:
		_clear_hover()
		return

	var origin := controller.global_position
	var direction := -controller.global_transform.basis.z.normalized()
	var end := origin + direction * POINTER_MAX_DISTANCE
	var query := PhysicsRayQueryParameters3D.create(origin, end)
	query.collision_mask = VR_UI_RAY_MASK
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.get("collider") != panel_body:
		_update_beam(POINTER_MAX_DISTANCE)
		_clear_hover()
		return

	var hit_position := hit["position"] as Vector3
	_update_beam(origin.distance_to(hit_position))
	hit_marker.visible = true
	hit_marker.global_position = hit_position

	var pixel_pos := _world_hit_to_viewport_pixel(hit_position)
	if pixel_pos.x < 0.0 or pixel_pos.y < 0.0:
		_clear_hover()
		return

	_send_mouse_motion(pixel_pos)
	_update_trigger(pixel_pos)

func _has_required_nodes() -> bool:
	return panel_body != null and panel_mesh != null and ui_viewport != null and controller != null and beam != null and hit_marker != null

func _can_push_input() -> bool:
	if not _input_enabled:
		return false
	if not is_inside_tree() or get_tree() == null:
		return false
	if ui_viewport == null or not is_instance_valid(ui_viewport):
		return false
	if ui_viewport.is_queued_for_deletion() or not ui_viewport.is_inside_tree():
		return false
	if ui_viewport.get_tree() != get_tree():
		return false
	return true

func _queue_viewport_input(event: InputEvent) -> void:
	if not _can_push_input():
		return
	_push_viewport_input(event)

func _push_viewport_input(event: InputEvent) -> void:
	if not _can_push_input():
		return
	ui_viewport.push_input(event, true)

func _set_pointer_visible(is_visible: bool) -> void:
	if beam:
		beam.visible = is_visible and show_beam
	if not is_visible and hit_marker:
		hit_marker.visible = false

func _world_hit_to_viewport_pixel(hit_position: Vector3) -> Vector2:
	var local_hit := panel_body.global_transform.affine_inverse() * hit_position
	var u := (local_hit.x / panel_width) + 0.5
	var v := 0.5 - (local_hit.y / panel_height)
	if u < 0.0 or u > 1.0 or v < 0.0 or v > 1.0:
		return Vector2(-1.0, -1.0)

	return Vector2(u * ui_viewport.size.x, v * ui_viewport.size.y)

func _send_mouse_motion(pixel_pos: Vector2) -> void:
	if not _can_push_input():
		return

	var event := InputEventMouseMotion.new()
	event.position = pixel_pos
	event.global_position = pixel_pos
	event.relative = pixel_pos - _last_mouse_pos
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if _pressed else 0
	_queue_viewport_input(event)
	_last_mouse_pos = pixel_pos
	_hovering = true

func _update_trigger(pixel_pos: Vector2) -> void:
	if not controller.has_method("get_float") or not _can_push_input():
		return

	var trigger_value := float(controller.get_float(&"trigger"))
	var should_press := trigger_value >= TRIGGER_PRESS_THRESHOLD
	if should_press == _pressed:
		return

	_pressed = should_press
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = _pressed
	event.position = pixel_pos
	event.global_position = pixel_pos
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if _pressed else 0
	_queue_viewport_input(event)

func _clear_hover() -> void:
	var can_push_input := _can_push_input()
	if _pressed:
		if can_push_input:
			var release_event := InputEventMouseButton.new()
			release_event.button_index = MOUSE_BUTTON_LEFT
			release_event.pressed = false
			release_event.position = _last_mouse_pos
			release_event.global_position = _last_mouse_pos
			release_event.button_mask = 0
			_queue_viewport_input(release_event)
		_pressed = false

	if _hovering:
		var exit_pos := Vector2(-10000.0, -10000.0)
		if can_push_input:
			var motion := InputEventMouseMotion.new()
			motion.position = exit_pos
			motion.global_position = exit_pos
			motion.relative = exit_pos - _last_mouse_pos
			_queue_viewport_input(motion)
		_last_mouse_pos = exit_pos
		_hovering = false

	if hit_marker:
		hit_marker.visible = false

func _update_beam(distance: float) -> void:
	var safe_distance := maxf(distance, 0.03)
	var beam_mesh := beam.mesh as BoxMesh
	if beam_mesh:
		beam_mesh.size = Vector3(0.01, 0.01, safe_distance)
	beam.position = Vector3(0.0, 0.0, -safe_distance * 0.5)
