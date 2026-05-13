extends Area3D

@export var game_manager: Node

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body.is_in_group("arrow"):
		if game_manager:
			game_manager.hit_man()

		#body.queue_free()
