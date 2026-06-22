extends RigidBody3D

var is_flying: bool = true
var already_hit := false

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 8
# Ok Layer 3'te olmalı
	collision_layer = 4 # (Binary olarak 3. bit = 4)
	# Layer 4'ü görmek istiyorsak, 2'nin 3. kuvveti olan 8'i maske olarak vermeliyiz
	collision_mask = 1 | 8  # Eğer zemin (1) ve hedef (4. katman/8) ise bu doğru. 

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	print("Arrow ready. mask=", collision_mask)
	print("Ok Layer: ", collision_layer, " Ok Mask: ", collision_mask)
	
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

	# OKUN ÇARPTIĞI ŞEYİN KENDİSİNE VEYA EBEVEYNİNE BAKALIM
	var target = body
	if not target.get_groups() and target.get_parent():
		target = target.get_parent() # Eğer gövdenin grubu yoksa bir üstüne bak!

	print("Arrow collided with: ", target.name, " groups=", target.get_groups())

	var hit_type := ""

	# DİKKAT: Artık 'body' yerine 'target' değişkenini kontrol ediyoruz!
	if target.name == "AppleHitbox" or target.is_in_group("hitbox_apple"):
		hit_type = "apple"
		if has_node("SfxApple"): $SfxApple.play()
		
	elif target.name == "HeadHitbox" or target.is_in_group("hitbox_head"):
		hit_type = "head"
		if has_node("SfxHead"): $SfxHead.play()
		
	elif target.name in ["LeftArmHitbox", "RightArmHitbox", "ArmHitbox"] \
			or target.is_in_group("hitbox_arm"):
		hit_type = "arm"
		if has_node("SfxBody"): $SfxBody.play()
		
	elif target.name in ["LeftLegHitbox", "RightLegHitbox", "LegHitbox"] \
			or target.is_in_group("hitbox_leg"):
		hit_type = "leg"
		if has_node("SfxBody"): $SfxBody.play()
		
	elif target.name == "BodyHitbox" or target.is_in_group("hitbox_body"):
		hit_type = "body"
		if has_node("SfxBody"): $SfxBody.play()
		
	elif target.is_in_group("target_center"):
		hit_type = "target_center"
		
	elif target.is_in_group("target_inner"):
		hit_type = "target_inner"
		
	elif target.is_in_group("target_outer"):
		hit_type = "target_outer"

	if hit_type != "":
		# Okun saplanması orijinal gövdeye (body) yapılmalı, o yüzden burası 'body' kalıyor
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
	
