extends Node3D

const BASE := "res://assets/kenney_nature-kit/Models/GLTF format/"

func _ready() -> void:
	_spawn()

func _spawn() -> void:
	# Schusskorridor: |x| < 3.5 und -42 < z < 2, hier nichts platzieren.

	var back_pines = [
		["tree_pineTallA",-6,8,5.0,0.0],["tree_pineTallB",-10,6,5.5,0.5],["tree_pineTallC",-14,4,4.8,1.1],
		["tree_pineTallD",-18,2,5.2,0.2],["tree_pineTallA",6,8,5.0,2.8],["tree_pineTallB",10,6,5.5,3.2],
		["tree_pineTallC",14,4,4.8,2.1],["tree_pineTallD",18,2,5.2,3.9],["tree_pineTallA",-8,12,6.0,0.7],
		["tree_pineTallB",8,12,6.0,3.5],["tree_pineTallC",-4,16,6.5,1.4],["tree_pineTallD",4,16,6.5,2.7],
		["tree_pineTallA",-12,16,5.8,0.3],["tree_pineTallB",12,16,5.8,3.8],["tree_pineTallC",-2,20,6.0,2.1],
		["tree_pineTallD",2,20,6.0,4.5],["tree_pineTallA",-16,20,5.5,1.0],["tree_pineTallB",16,20,5.5,3.0],
		["tree_pineTallA",-20,10,5.0,0.9],["tree_pineTallB",20,10,5.0,3.1],["tree_pineTallC",-24,4,5.2,1.6],
		["tree_pineTallD",24,4,5.2,4.4],["tree_pineTallA",-22,-4,5.5,0.4],["tree_pineTallB",22,-4,5.5,3.7],
		["tree_pineTallC",-26,-10,5.0,2.0],["tree_pineTallD",26,-10,5.0,5.0],["tree_pineTallA",-28,-20,5.2,1.3],
		["tree_pineTallB",28,-20,5.2,4.1],["tree_pineTallC",-30,-30,5.0,0.6],["tree_pineTallD",30,-30,5.0,3.6],
		["tree_pineTallA",-5,24,6.5,1.8],["tree_pineTallB",5,24,6.5,4.3],["tree_pineTallC",-18,24,5.5,0.2],
		["tree_pineTallD",18,24,5.5,3.5],["tree_pineTallA",-32,-15,5.0,2.4],["tree_pineTallB",32,-15,5.0,5.2],
		["tree_pineTallC",-34,-25,5.2,1.0],["tree_pineTallD",34,-25,5.2,4.0],["tree_pineTallA",-9,28,6.0,0.9],
		["tree_pineTallB",9,28,6.0,3.3],["tree_pineTallC",-22,14,5.5,1.7],["tree_pineTallD",22,14,5.5,4.5],
	]

	var left_trees = [
		["tree_oak",-5,-2,4.0,1.2],["tree_default",-7,-6,3.8,0.8],["tree_fat",-6,-12,4.2,0.3],
		["tree_tall",-9,-16,4.5,1.7],["tree_oak",-12,-20,4.0,2.2],["tree_simple",-8,-25,3.8,0.6],
		["tree_tall",-11,-30,5.0,1.0],["tree_default",-5,-35,4.2,2.5],["tree_pineTallB",-15,-18,5.5,0.2],
		["tree_pineTallC",-18,-28,5.0,1.3],["tree_oak",-13,-8,4.0,3.1],["tree_fat",-16,-14,4.5,0.9],
		["tree_tall",-20,-20,5.0,2.4],["tree_simple",-14,-35,4.2,1.8],["tree_oak",-9,-4,3.8,0.5],
		["tree_default",-11,-10,4.0,2.8],["tree_fat",-13,-24,4.2,1.5],["tree_tall",-16,-38,5.0,3.2],
		["tree_pineTallA",-21,-10,5.5,0.8],["tree_pineTallD",-23,-24,5.0,2.1],
		["tree_oak",-17,-5,4.0,3.5],["tree_default",-19,-15,3.8,1.0],["tree_fat",-22,-32,4.5,0.4],
		["tree_tall",-25,-18,5.0,2.8],["tree_simple",-24,-8,4.2,1.6],["tree_oak",-10,-40,4.0,0.7],
		["tree_pineTallB",-26,-35,5.5,3.0],["tree_pineTallC",-28,-12,5.0,1.4],
	]

	var right_trees = [
		["tree_oak",5,-2,4.0,5.0],["tree_default",7,-6,3.8,4.5],["tree_fat",6,-12,4.2,5.8],
		["tree_tall",9,-16,4.5,4.2],["tree_oak",12,-20,4.0,5.5],["tree_simple",8,-25,3.8,4.8],
		["tree_tall",11,-30,5.0,5.1],["tree_default",5,-35,4.2,6.0],["tree_pineTallA",15,-18,5.5,5.3],
		["tree_pineTallD",18,-28,5.0,4.6],["tree_oak",13,-8,4.0,3.9],["tree_fat",16,-14,4.5,5.7],
		["tree_tall",20,-20,5.0,4.0],["tree_simple",14,-35,4.2,5.2],["tree_oak",9,-4,3.8,5.8],
		["tree_default",11,-10,4.0,4.0],["tree_fat",13,-24,4.2,5.3],["tree_tall",16,-38,5.0,4.7],
		["tree_pineTallB",21,-10,5.5,5.6],["tree_pineTallC",23,-24,5.0,4.2],
		["tree_oak",17,-5,4.0,3.5],["tree_default",19,-15,3.8,5.8],["tree_fat",22,-32,4.5,4.0],
		["tree_tall",25,-18,5.0,5.2],["tree_simple",24,-8,4.2,3.8],["tree_oak",10,-40,4.0,5.5],
		["tree_pineTallA",26,-35,5.5,4.4],["tree_pineTallD",28,-12,5.0,3.1],
	]

	var behind_target = [
		["tree_pineTallA",-4,-44,5.5,0.1],["tree_pineTallB",0,-46,6.0,1.5],["tree_pineTallC",4,-44,5.5,3.0],
		["tree_pineTallD",-8,-48,5.8,0.8],["tree_pineTallA",8,-48,5.8,2.3],["tree_oak",0,-52,4.5,4.1],
		["tree_pineTallB",-12,-46,5.5,1.9],["tree_pineTallC",12,-46,5.5,4.7],["tree_fat",-5,-50,4.8,0.5],
		["tree_tall",5,-50,4.8,3.3],["tree_pineTallD",-16,-50,5.5,1.2],["tree_pineTallA",16,-50,5.5,3.8],
		["tree_pineTallB",-2,-54,6.0,2.5],["tree_pineTallC",2,-54,6.0,5.0],["tree_pineTallD",-18,-44,5.5,0.3],
		["tree_pineTallA",18,-44,5.5,4.2],["tree_simple",-10,-54,4.5,1.8],["tree_default",10,-54,4.5,3.6],
		["tree_pineTallB",-6,-58,6.0,0.7],["tree_pineTallC",6,-58,6.0,3.1],
	]

	var rocks = [
		["rock_largeA",-4,-1,3.5,0.5],["rock_largeC",4,-1,3.2,2.1],["rock_largeB",-7,-8,4.0,1.3],
		["rock_largeE",7,-8,3.8,3.7],["rock_tallA",-6,-18,4.2,0.9],["rock_tallC",6,-18,4.0,4.5],
		["rock_largeD",-9,-30,4.5,2.0],["rock_largeF",9,-30,3.8,5.1],["rock_tallB",-4,6,3.2,1.8],
		["rock_tallD",4,6,3.5,3.3],["rock_largeA",17,-8,4.2,1.1],["rock_largeB",-17,-8,4.0,0.7],
		["rock_tallE",15,-22,4.5,3.4],["rock_tallF",-15,-22,4.2,1.9],["rock_largeC",-10,-3,3.8,2.5],
		["rock_largeD",10,-3,3.5,5.5],["rock_tallA",-20,-15,4.0,0.6],["rock_tallB",20,-15,4.0,3.8],
		["rock_largeF",-12,-40,4.5,1.2],["rock_largeA",12,-40,4.2,4.0],["rock_tallC",-8,-1,3.5,3.0],
		["rock_tallD",8,-1,3.5,5.8],["rock_largeE",-19,-35,4.0,0.3],["rock_largeF",19,-35,4.0,4.6],
		["rock_tallA",-14,-7,3.8,1.7],["rock_tallB",14,-7,3.8,5.2],["rock_largeA",-25,-5,4.2,2.3],
		["rock_largeB",25,-5,4.2,5.0],["rock_tallC",-22,-28,4.0,0.8],["rock_tallD",22,-28,4.0,3.5],
		["rock_largeC",-5,4,3.5,1.4],["rock_largeD",5,4,3.5,4.8],["rock_tallE",-18,-42,4.2,1.0],
		["rock_tallF",18,-42,4.2,3.9],["rock_largeE",-11,-16,3.8,2.6],["rock_largeF",11,-16,3.8,5.4],
		["rock_tallA",-24,-18,4.0,0.4],["rock_tallB",24,-18,4.0,4.3],["rock_largeA",-8,-44,4.5,1.6],
		["rock_largeB",8,-44,4.5,3.2],["rock_tallC",-16,-4,3.5,2.9],["rock_tallD",16,-4,3.5,5.6],
	]

	var bushes = [
		["plant_bushLarge",-4,-0.5,3.2,0.3],["plant_bushLarge",4,-0.5,3.2,2.7],
		["plant_bushLargeTriangle",-7,-4,3.5,0.5],["plant_bushLargeTriangle",7,-4,3.5,3.9],
		["plant_bushDetailed",-10,-10,4.0,2.1],["plant_bushDetailed",10,-10,4.0,4.6],
		["plant_bushSmall",-5,-14,3.0,1.4],["plant_bushSmall",5,-14,3.0,5.0],
		["plant_bush",-3,2,3.0,1.0],["plant_bush",3,2,3.0,4.2],
		["plant_bushLarge",-13,-5,3.5,1.7],["plant_bushLarge",13,-5,3.5,4.3],
		["plant_bushDetailed",-11,-22,3.8,0.8],["plant_bushDetailed",11,-22,3.8,5.6],
		["plant_bushLargeTriangle",-16,-32,4.0,2.3],["plant_bushLargeTriangle",16,-32,4.0,5.1],
		["plant_bushSmall",-8,-18,3.0,0.9],["plant_bushSmall",8,-18,3.0,4.4],
		["plant_bush",-15,-12,3.2,2.6],["plant_bush",15,-12,3.2,5.8],
		["plant_bushLarge",-18,-25,3.5,1.1],["plant_bushLarge",18,-25,3.5,3.5],
		["plant_bushDetailed",-6,-38,3.8,0.2],["plant_bushDetailed",6,-38,3.8,4.0],
		["plant_bushSmall",-20,-8,3.0,1.5],["plant_bushSmall",20,-8,3.0,4.8],
		["plant_bushLargeTriangle",-9,-28,3.5,3.2],["plant_bushLargeTriangle",9,-28,3.5,0.4],
		["plant_bush",-22,-18,3.2,2.0],["plant_bush",22,-18,3.2,5.3],
		["plant_bushLarge",-4,-42,3.5,0.6],["plant_bushLarge",4,-42,3.5,3.0],
		["plant_bushDetailed",-14,-38,4.0,1.8],["plant_bushDetailed",14,-38,4.0,4.2],
		["plant_bushSmall",-24,-30,3.0,0.7],["plant_bushSmall",24,-30,3.0,3.8],
		["plant_bush",-18,-4,3.2,1.3],["plant_bush",18,-4,3.2,4.6],
		["plant_bushLargeTriangle",-26,-22,3.5,2.2],["plant_bushLargeTriangle",26,-22,3.5,5.0],
	]

	var stumps = [
		["stump_roundDetailed",-4.5,-4,3.5,0.8],["stump_roundDetailed",4.5,-4,3.5,3.2],
		["stump_old",-7,-20,3.8,1.5],["stump_old",7,-20,3.8,4.8],
		["stump_squareDetailed",-3.5,5,3.2,2.0],["stump_old",-9,-12,3.5,0.4],
		["stump_roundDetailed",9,-12,3.5,5.5],["stump_squareDetailed",-6,-28,3.8,1.1],
		["stump_old",-12,-32,3.8,2.7],["stump_roundDetailed",12,-32,3.5,5.0],
		["stump_squareDetailed",-17,-18,3.5,0.6],["stump_old",17,-18,3.8,4.2],
		["stump_roundDetailed",-20,-6,3.5,1.9],["stump_squareDetailed",20,-6,3.5,4.5],
		["stump_old",-14,-42,3.8,0.3],["stump_roundDetailed",14,-42,3.5,3.7],
		["stump_squareDetailed",-22,-26,3.5,2.4],["stump_old",22,-26,3.8,5.6],
		["stump_roundDetailed",-8,-36,3.5,1.2],["stump_squareDetailed",8,-36,3.5,3.4],
	]

	var mushrooms = [
		["mushroom_redGroup",-3.5,-3,2.8,0.4],["mushroom_tanGroup",3.5,-3,2.8,5.2],
		["mushroom_redTall",-5,-11,2.5,1.7],["mushroom_tanTall",5,-11,2.5,3.6],
		["mushroom_redGroup",-8,-6,2.8,2.2],["mushroom_tanGroup",8,-6,2.8,4.9],
		["mushroom_tanTall",-10,-18,2.5,0.7],["mushroom_redTall",10,-18,2.5,3.1],
		["mushroom_redGroup",-14,-2,2.8,1.3],["mushroom_tanGroup",14,-2,2.8,3.8],
		["mushroom_redTall",-12,-26,2.5,0.9],["mushroom_tanTall",12,-26,2.5,4.5],
		["mushroom_redGroup",-6,3,2.8,2.5],["mushroom_tanGroup",6,3,2.8,5.7],
		["mushroom_redTall",-18,-10,2.5,1.1],["mushroom_tanTall",18,-10,2.5,3.9],
		["mushroom_redGroup",-16,-34,2.8,0.3],["mushroom_tanGroup",16,-34,2.8,4.1],
		["mushroom_tanTall",-20,-22,2.5,2.8],["mushroom_redTall",20,-22,2.5,5.5],
		["mushroom_redGroup",-9,-40,2.8,1.6],["mushroom_tanGroup",9,-40,2.8,3.3],
		["mushroom_redTall",-24,-14,2.5,0.5],["mushroom_tanTall",24,-14,2.5,4.7],
	]

	var flowers = [
		["flower_redA",-4,1,2.5,0.3],["flower_redB",4,1,2.5,3.0],["flower_purpleA",-6,-2,2.5,1.4],
		["flower_purpleB",6,-2,2.5,4.5],["flower_yellowA",-5,-8,2.5,0.8],["flower_yellowB",5,-8,2.5,3.8],
		["flower_redC",-10,-5,2.5,2.2],["flower_purpleC",10,-5,2.5,5.1],["flower_yellowC",-8,4,2.5,1.0],
		["flower_redA",8,4,2.5,4.2],["flower_purpleA",-12,-14,2.5,0.5],["flower_purpleB",12,-14,2.5,3.5],
		["flower_yellowA",-15,-2,2.5,1.8],["flower_yellowB",15,-2,2.5,4.9],["flower_redB",-7,-20,2.5,2.6],
		["flower_redC",7,-20,2.5,5.3],["flower_purpleC",-18,-8,2.5,0.1],["flower_yellowC",18,-8,2.5,3.7],
		["flower_redA",-11,-30,2.5,1.2],["flower_redB",11,-30,2.5,4.0],
	]

	var all_groups = [back_pines, left_trees, right_trees, behind_target,
					  rocks, bushes, stumps, mushrooms, flowers]

	for group in all_groups:
		for item in group:
			_place(item[0], item[1], item[2], item[3], item[4])


func _place(model: String, x: float, z: float, sc: float, rot_y: float) -> void:
	var path := BASE + model + ".glb"
	var packed = load(path) as PackedScene
	if not packed:
		return
	var node = packed.instantiate()
	node.position = Vector3(x, 0.0, z)
	node.scale    = Vector3(sc, sc, sc)
	node.rotation.y = rot_y
	var impact_kind := _impact_kind_for_model(model)
	if impact_kind != "":
		node.set_meta("impact_kind", impact_kind)
		node.add_to_group("impact_" + impact_kind)
	add_child(node)
	_add_physics_to_model(node, impact_kind)
	
func _impact_kind_for_model(model: String) -> String:
	if model.begins_with("tree") or model.begins_with("stump") or model.begins_with("log"):
		return "wood"
	if model.begins_with("rock") or model.begins_with("stone") or model.begins_with("cliff"):
		return "stone"
	return ""

# --- Automatische Physik und Aufprallart für Umgebungsmodelle ---
func _add_physics_to_model(current_node: Node, impact_kind: String = "") -> void:
	if impact_kind != "":
		current_node.set_meta("impact_kind", impact_kind)
		current_node.add_to_group("impact_" + impact_kind)

	# Wenn dieser Node ein 3D-Mesh ist, automatisch eine Kollision erzeugen.
	if current_node is MeshInstance3D:
		current_node.create_trimesh_collision()
		
		# Die automatisch erzeugte Physik finden und auf Layer 1 (Umgebung) setzen.
		for child in current_node.get_children():
			if child is StaticBody3D:
				child.collision_layer = 1
				child.collision_mask = 1 
				if impact_kind != "":
					child.set_meta("impact_kind", impact_kind)
					child.add_to_group("impact_" + impact_kind)
	
	# Falls das Modell weitere Untermodelle enthält, diese ebenfalls durchsuchen.
	for child in current_node.get_children():
		_add_physics_to_model(child, impact_kind)
