class_name DynamicTarget
extends StaticBody3D

@export var score: int = 250
@export var label: String = "Ziel"
@export var radius: float = 0.34
@export var target_color: Color = Color(0.08, 0.85, 1.0)
@export var accent_color: Color = Color(1.0, 0.52, 0.08)
@export var drift_radius: float = 0.65
@export var drift_speed: float = 1.2
@export var move_axis: Vector3 = Vector3.RIGHT

var _base_position: Vector3
var _time_offset: float = 0.0

func configure(points: int, display_name: String, main_color: Color, secondary_color: Color, size: float, movement: Vector3) -> void:
	score = points
	label = display_name
	target_color = main_color
	accent_color = secondary_color
	radius = size
	move_axis = movement.normalized() if movement.length() > 0.01 else Vector3.RIGHT

func _ready() -> void:
	add_to_group("dynamic_target")
	set_meta("score", score)
	set_meta("label", label)
	collision_layer = 8
	collision_mask = 4
	_base_position = global_position
	_time_offset = randf() * TAU

	_build_body()

func _process(delta: float) -> void:
	_time_offset += delta * drift_speed
	var side_offset := move_axis * sin(_time_offset) * drift_radius
	var bob_offset := Vector3.UP * sin(_time_offset * 1.7) * 0.12
	global_position = _base_position + side_offset + bob_offset
	rotation.y += delta * 1.4

func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	shape.shape = sphere
	add_child(shape)

	var mesh_node := MeshInstance3D.new()
	mesh_node.name = "GlowOrb"
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = radius
	sphere_mesh.height = radius * 2.0
	sphere_mesh.radial_segments = 24
	sphere_mesh.rings = 12
	mesh_node.mesh = sphere_mesh
	mesh_node.material_override = _make_material(target_color, 1.45)
	add_child(mesh_node)

	var ring := MeshInstance3D.new()
	ring.name = "ScoreRing"
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.88
	torus.outer_radius = radius * 1.02
	ring.mesh = torus
	ring.rotation.x = PI * 0.5
	ring.material_override = _make_material(accent_color, 1.15)
	add_child(ring)

	var label_3d := Label3D.new()
	label_3d.name = "ScoreLabel"
	label_3d.text = str(score)
	label_3d.position = Vector3(0.0, radius + 0.28, 0.0)
	label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_3d.pixel_size = 0.016
	label_3d.modulate = Color(1.0, 0.95, 0.68)
	add_child(label_3d)

func _make_material(color: Color, emission_energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = emission_energy
	mat.roughness = 0.35
	return mat
