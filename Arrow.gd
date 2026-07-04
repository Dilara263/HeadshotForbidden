extends RigidBody3D

var is_flying: bool = true
var already_hit := false
var preview_mode := false

const WOOD_IMPACT_SFX := preload("res://assets/dennish18-arrow-wood-impact-146418.mp3")
const BODY_IMPACT_SFX := preload("res://assets/dennish18-arrow-body-impact-146419.mp3")
const DEFAULT_STICK_FORWARD_OFFSET := 0.25
const GROUND_STICK_FORWARD_OFFSET := 0.55
const GROUND_STICK_SURFACE_OFFSET := -0.10
const GROUND_STICK_RAY_BACK := 1.2
const GROUND_STICK_RAY_FORWARD := 3.0

func _ready() -> void:
	if preview_mode:
		contact_monitor = false
		collision_layer = 0
		collision_mask = 0
		freeze = true
		sleeping = true
		return

	contact_monitor = true
	max_contacts_reported = 8
	# Der Pfeil muss auf Layer 3 liegen.
	collision_layer = 4
	# Layer 4 entspricht dem Maskenwert 8; Layer 1 bleibt fuer die Umgebung aktiv.
	collision_mask = 1 | 8

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	print("Pfeil bereit. Maske=", collision_mask)
	print("Pfeil-Layer: ", collision_layer, " Pfeil-Maske: ", collision_mask)
	
func _physics_process(_delta: float) -> void:
	if preview_mode:
		return
	if is_flying and linear_velocity.length() > 0.1:
		var direction = linear_velocity.normalized()

		if abs(direction.dot(Vector3.UP)) < 0.99:
			look_at(global_position + direction, Vector3.UP)
		else:
			look_at(global_position + direction, Vector3.RIGHT)

func _on_body_entered(body: Node) -> void:
	if preview_mode:
		return
	if already_hit:
		return
	already_hit = true

	var target := _resolve_hit_target(body)

	print("Pfeil kollidiert mit: ", target.name, " Gruppen=", target.get_groups())

	var hit_type := ""

	# Ab hier wird das aufgeloeste Ziel statt des rohen Body-Nodes geprueft.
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
	elif target.is_in_group("dynamic_target"):
		_hit_dynamic_target(target)
		return

	if hit_type != "":
		# Das Feststecken nutzt den urspruenglichen Body, damit der Pfeil korrekt haften bleibt.
		_spawn_impact_fx("target", global_position)
		_stick_to_target(body) 
		if has_node("/root/GameManager"):
			if hit_type == "head" or hit_type == "apple":
				await get_tree().create_timer(0.8).timeout

			get_node("/root/GameManager").handle_hit(hit_type)

		return

	var impact_kind := _get_impact_kind(body)
	_play_world_impact_sfx(impact_kind)
	_spawn_impact_fx(impact_kind, global_position)
	_stick_to_target(body, impact_kind)

func _resolve_hit_target(body: Node) -> Node:
	var current := body
	while current:
		if current.is_in_group("hitbox_apple") \
				or current.is_in_group("hitbox_head") \
				or current.is_in_group("hitbox_body") \
				or current.is_in_group("hitbox_arm") \
				or current.is_in_group("hitbox_leg") \
				or current.is_in_group("target_center") \
				or current.is_in_group("target_inner") \
				or current.is_in_group("target_outer") \
				or current.is_in_group("dynamic_target"):
			return current
		current = current.get_parent()

	return body

func _get_impact_kind(body: Node) -> String:
	var current := body
	while current:
		if current.has_meta("impact_kind"):
			return str(current.get_meta("impact_kind"))
		if current.is_in_group("impact_wood"):
			return "wood"
		if current.is_in_group("impact_stone"):
			return "stone"
		current = current.get_parent()
	return "ground"

func _hit_dynamic_target(target: Node) -> void:
	var target_3d := target as Node3D
	var hit_position := global_position
	var score := 250
	var label := "Ziel"

	if target.has_meta("score"):
		score = int(target.get_meta("score"))
	if target.has_meta("label"):
		label = str(target.get_meta("label"))

	_play_world_impact_sfx("target")
	_spawn_impact_fx("target", hit_position)

	is_flying = false
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	if has_node("/root/GameManager"):
		get_node("/root/GameManager").award_dynamic_target(score, label, hit_position)

	if target_3d and is_instance_valid(target_3d):
		target_3d.queue_free()
	queue_free()

func _play_world_impact_sfx(kind: String) -> void:
	var stream: AudioStream = BODY_IMPACT_SFX
	if kind == "wood":
		stream = WOOD_IMPACT_SFX

	var player := AudioStreamPlayer3D.new()
	player.name = "ImpactSfx"
	player.stream = stream
	player.volume_db = -4.0 if kind == "stone" else -2.0
	player.pitch_scale = randf_range(0.88, 1.08)
	get_tree().current_scene.add_child(player)
	player.global_position = global_position
	player.finished.connect(player.queue_free)
	player.play()

func _spawn_impact_fx(kind: String, hit_position: Vector3) -> void:
	var scene := get_tree().current_scene
	if not scene:
		return

	var colors := [Color(0.62, 0.48, 0.30), Color(0.36, 0.23, 0.12)]
	var piece_count := 9
	if kind == "stone":
		colors = [Color(0.44, 0.43, 0.40), Color(0.22, 0.22, 0.23)]
		piece_count = 7
	elif kind == "target":
		colors = [Color(1.0, 0.52, 0.08), Color(0.35, 0.95, 1.0)]
		piece_count = 12
	elif kind == "ground":
		colors = [Color(0.45, 0.36, 0.25), Color(0.25, 0.21, 0.16)]

	var forward := -global_transform.basis.z.normalized()
	for i in range(piece_count):
		var chip := MeshInstance3D.new()
		chip.name = "ImpactChip"

		var mesh := BoxMesh.new()
		var chip_size := randf_range(0.025, 0.07)
		mesh.size = Vector3(chip_size, chip_size, chip_size)
		chip.mesh = mesh

		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[randi() % colors.size()]
		mat.roughness = 0.9
		chip.material_override = mat

		var scatter := Vector3(randf_range(-1.0, 1.0), randf_range(0.15, 1.0), randf_range(-1.0, 1.0)).normalized()
		var target_position := hit_position + forward * randf_range(0.05, 0.22) + scatter * randf_range(0.12, 0.45)
		chip.rotation = Vector3(randf(), randf(), randf()) * TAU
		scene.add_child(chip)
		chip.global_position = hit_position

		var tween := chip.create_tween()
		tween.set_parallel(true)
		tween.tween_property(chip, "global_position", target_position, randf_range(0.28, 0.46)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(chip, "scale", Vector3.ZERO, randf_range(0.32, 0.55)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.finished.connect(chip.queue_free)

func _stick_to_target(target: Node, impact_kind: String = "") -> void:
	is_flying = false
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	var forward = -global_transform.basis.z.normalized()
	if impact_kind == "ground":
		_set_ground_stick_position(forward)
	else:
		# Den Pfeil leicht nach vorne schieben.
		global_position += forward * DEFAULT_STICK_FORWARD_OFFSET
	var stuck_transform := global_transform

	# Laufzeitschutz gegen ungueltige Ziel-Nodes.
	if target and is_instance_valid(target) and target is Node3D:
		var target_3d := target as Node3D
		# Reparenting wird deferred ausgefuehrt; danach wird die globale Pose wiederhergestellt.
		call_deferred("_reparent_stuck_arrow", target_3d, stuck_transform)

func _reparent_stuck_arrow(target: Node3D, stuck_transform: Transform3D) -> void:
	if target == null or not is_instance_valid(target):
		return

	reparent(target, true)
	global_transform = stuck_transform

func _set_ground_stick_position(forward: Vector3) -> void:
	var space_state := get_world_3d().direct_space_state

	if space_state:
		var query := PhysicsRayQueryParameters3D.create(
			global_position - forward * GROUND_STICK_RAY_BACK,
			global_position + forward * GROUND_STICK_RAY_FORWARD
		)
		query.collision_mask = 1
		query.exclude = [get_rid()]
		query.collide_with_areas = false
		query.collide_with_bodies = true

		var hit := space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_position := hit["position"] as Vector3
			var hit_normal := hit["normal"] as Vector3
			global_position = hit_position + forward * GROUND_STICK_FORWARD_OFFSET + hit_normal * GROUND_STICK_SURFACE_OFFSET
			return

	global_position += forward * GROUND_STICK_FORWARD_OFFSET + Vector3.DOWN * 0.18
