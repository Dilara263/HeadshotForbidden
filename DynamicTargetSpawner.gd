extends Node3D

const DYNAMIC_TARGET_SCRIPT := preload("res://DynamicTarget.gd")

@export var target_count: int = 8
@export var spawn_seed: int = 2806

func _ready() -> void:
	_spawn_targets()

func _spawn_targets() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = spawn_seed

	var lanes := [-6.4, -4.6, -3.2, 3.2, 4.6, 6.4]
	var palette := [
		[Color(0.08, 0.85, 1.0), Color(1.0, 0.52, 0.08), "Kugel"],
		[Color(0.65, 1.0, 0.18), Color(0.08, 0.85, 1.0), "Kristall"],
		[Color(1.0, 0.24, 0.18), Color(1.0, 0.86, 0.22), "Fass"],
	]

	for i in range(target_count):
		var lane_index := rng.randi_range(0, lanes.size() - 1)
		var x: float = lanes[lane_index] + rng.randf_range(-0.35, 0.35)
		var z: float = -8.0 - float(i) * 3.6 + rng.randf_range(-0.7, 0.7)
		var y: float = rng.randf_range(1.05, 2.35)
		var points := 150 + int(abs(z) * 18.0) + i * 20
		var palette_entry: Array = palette[i % palette.size()]

		var movement := Vector3.RIGHT
		if x > 0.0:
			movement = Vector3.LEFT
		if i % 3 == 0:
			movement = Vector3(0.35, 0.0, 1.0).normalized()

		var target := DYNAMIC_TARGET_SCRIPT.new()
		target.name = "DynamicTarget_%02d" % i
		target.configure(points, str(palette_entry[2]), palette_entry[0], palette_entry[1], rng.randf_range(0.26, 0.42), movement)
		target.drift_radius = rng.randf_range(0.35, 0.9)
		target.drift_speed = rng.randf_range(0.75, 1.45)
		target.position = Vector3(x, y, z)
		add_child(target)
