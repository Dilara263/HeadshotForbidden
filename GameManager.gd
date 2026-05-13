extends Node

@export var health_bar: ProgressBar
@export var win_label: Label

var health := 3

func _ready():
	if health_bar:
		health_bar.max_value = health
		health_bar.value = health

	if win_label:
		win_label.visible = false


func hit_man():
	health -= 1

	print("Adam vuruldu! Kalan can:", health)

	if health_bar:
		health_bar.value = health

	if health <= 0:
		print("OYUN BITTI")

		await get_tree().create_timer(2.0).timeout
		get_tree().quit()


func hit_apple():
	print("KAZANDIN!")

	if win_label:
		win_label.visible = true
