extends RigidBody3D

var is_flying: bool = true
var already_hit := false

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 8

	# TargetMan hitbox layer = 8. Ground genelde layer = 1.
	collision_layer = 4
	collision_mask = 1 | 8

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	print("Arrow ready. layer=", collision_layer, " mask=", collision_mask)

func _physics_process(_delta: float) -> void:
	if is_flying and linear_velocity.length() > 0.1:
		var direction = linear_velocity.normalized()

		if abs(direction.dot(Vector3.UP)) < 0.99:
			look_at(global_position + direction, Vector3.UP)
		else:
			look_at(global_position + direction, Vector3.RIGHT)

func _on_body_entered(body: Node) -> void:
	if already_hit:
		return

	already_hit = true

	print("Arrow collided with: ", body.name, " groups=", body.get_groups())

	var hit_type := ""

	if body.name == "AppleHitbox" or body.is_in_group("hitbox_apple"):
		hit_type = "apple"
	elif body.name == "HeadHitbox" or body.is_in_group("hitbox_head"):
		hit_type = "head"
	elif body.name in ["LeftArmHitbox", "RightArmHitbox", "ArmHitbox"] \
			or body.is_in_group("hitbox_arm"):
		hit_type = "arm"
	elif body.name in ["LeftLegHitbox", "RightLegHitbox", "LegHitbox"] \
			or body.is_in_group("hitbox_leg"):
		hit_type = "leg"
	elif body.name == "BodyHitbox" or body.is_in_group("hitbox_body"):
		hit_type = "body"

	if hit_type != "":
		_stick_to_target(body)
		if has_node("/root/GameManager"):
			if hit_type == "head" or hit_type == "apple":
				await get_tree().create_timer(0.8).timeout

			get_node("/root/GameManager").handle_hit(hit_type)

		return

	_stick_to_target(body)

func _stick_to_target(target: Node3D) -> void:
	is_flying = false
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	var forward = -global_transform.basis.z.normalized()
	# Oku biraz ileri it
	global_position += forward * 0.25
	call_deferred("reparent", target)
