extends Area3D

@export var game_manager: Node
@export var win_label: Label

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body.is_in_group("arrow"):
		if game_manager:
			game_manager.hit_apple()

		if win_label:
			win_label.visible = true

		body.queue_free()

		await get_tree().create_timer(2.0).timeout
		#get_tree().quit()
