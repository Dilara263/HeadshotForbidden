extends Node

@export var arrow_scene: PackedScene
@export var arrow_spawn: Node3D
@export var camera: Camera3D
@export var screen_arrow: Node3D
@export var power_bar: ProgressBar

@export var min_angle := -30.0
@export var max_angle := 60.0
@export var angle_speed := 45.0

@export var min_power := 10.0
@export var max_power := 80.0
@export var charge_speed := 40.0

@export var smoothing_frames := 5

var current_angle := 0.0
var current_power := 0.0
var is_charging := false

var recent_directions: Array[Vector3] = []

func _process(delta):
	if Input.is_action_pressed("aim_up"):
		current_angle += angle_speed * delta

	if Input.is_action_pressed("aim_down"):
		current_angle -= angle_speed * delta

	current_angle = clamp(current_angle, min_angle, max_angle)

	if screen_arrow:
		screen_arrow.rotation_degrees.x = current_angle

	if Input.is_action_just_pressed("shoot"):
		is_charging = true
		current_power = min_power
		recent_directions.clear()

	if Input.is_action_pressed("shoot") and is_charging:
		current_power += charge_speed * delta
		current_power = clamp(current_power, min_power, max_power)
		store_direction()

	if Input.is_action_just_released("shoot") and is_charging:
		is_charging = false
		shoot_arrow()
		current_power = 0.0
		recent_directions.clear()

	if power_bar:
		var percent := 0.0
		if current_power > 0.0:
			percent = ((current_power - min_power) / (max_power - min_power)) * 100.0
		power_bar.value = percent

func get_arrow_direction() -> Vector3:
	var forward := -camera.global_transform.basis.z
	var right := camera.global_transform.basis.x
	
	return forward.rotated(right, deg_to_rad(current_angle)).normalized()

func store_direction():
	var direction := get_arrow_direction()
	recent_directions.append(direction)
	
	if recent_directions.size() > smoothing_frames:
		recent_directions.pop_front()

func get_smoothed_direction() -> Vector3:
	if recent_directions.is_empty():
		return get_arrow_direction()
	
	var sum := Vector3.ZERO
	
	for direction in recent_directions:
		sum += direction
	
	return sum.normalized()

func calculate_arrow_speed() -> float:
	var ratio: float = (current_power - min_power) / (max_power - min_power)
	ratio = clampf(ratio, 0.0, 1.0)
	
	var curved_power: float = ratio * ratio
	
	return lerpf(min_power, max_power, curved_power)

func shoot_arrow():
	var arrow = arrow_scene.instantiate()
	get_tree().current_scene.add_child(arrow)

	arrow.global_transform = arrow_spawn.global_transform

	var direction := get_smoothed_direction()
	var final_speed := calculate_arrow_speed()

	arrow.look_at(arrow.global_position + direction, Vector3.UP)
	arrow.launch(direction, final_speed)
