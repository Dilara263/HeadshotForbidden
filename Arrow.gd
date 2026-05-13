extends RigidBody3D

@export var life_time := 5.0
@export var rotate_speed := 12.0
@export var min_rotate_velocity := 0.2

var flying := false
var stuck := false

func _ready():
	add_to_group("arrow")
	gravity_scale = 1.0
	linear_damp = 0.08
	angular_damp = 0.05
	
	await get_tree().create_timer(life_time).timeout
	queue_free()

func launch(direction: Vector3, power: float):
	flying = true
	stuck = false
	freeze = false
	
	linear_velocity = direction.normalized() * power
	angular_velocity = Vector3.ZERO
	
	look_at(global_position + direction.normalized(), Vector3.UP)

func _physics_process(delta):
	if flying and not stuck and linear_velocity.length() > min_rotate_velocity:
		var dir := linear_velocity.normalized()
		var target_basis := Basis.looking_at(dir, Vector3.UP)
		global_transform.basis = global_transform.basis.slerp(target_basis, rotate_speed * delta)
