extends Node3D

func _ready() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.35, 0.62, 0.95)
	sky_material.sky_horizon_color = Color(0.62, 0.82, 1.0)
	sky_material.ground_bottom_color = Color(0.35, 0.62, 0.95)
	sky_material.ground_horizon_color = Color(0.62, 0.82, 1.0)

	var sky := Sky.new()
	sky.sky_material = sky_material

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.8

	var world_environment := WorldEnvironment.new()
	world_environment.name = "VRMenuBlueEnvironment"
	world_environment.environment = environment
	add_child(world_environment)
