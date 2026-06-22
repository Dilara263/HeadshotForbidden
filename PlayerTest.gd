extends XROrigin3D

@export var arrow_scene: PackedScene
@export var shoot_power: float = 18.0

@onready var arrow_spawn: Marker3D = $XRCamera3D/ArrowSpawn
@onready var pause_menu: Control = get_tree().current_scene.get_node_or_null("UI/PauseMenu")
@onready var pause_buttons: VBoxContainer = get_tree().current_scene.get_node_or_null("UI/PauseMenu/VBoxContainer")

var pause_open := false

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Kamera eksenini sıfırla — önceki frame'den kalan eğim varsa temizle
	$XRCamera3D.rotation = Vector3.ZERO

	if pause_menu:
		pause_menu.visible = false
		pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
		pause_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
		pause_menu.offset_left = 0
		pause_menu.offset_top = 0
		pause_menu.offset_right = 0
		pause_menu.offset_bottom = 0

	var color_rect := get_tree().current_scene.get_node_or_null("UI/PauseMenu/ColorRect")
	if color_rect:
		color_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		color_rect.offset_left = 0; color_rect.offset_top = 0
		color_rect.offset_right = 0; color_rect.offset_bottom = 0
		color_rect.color = Color(0.0, 0.0, 0.0, 0.55)

	if pause_buttons:
		# Önce arka kart ekle (butonların arkasında kalması için önce add_child)
		var card_style := StyleBoxFlat.new()
		card_style.bg_color      = Color(0.07, 0.08, 0.10, 0.96)
		card_style.border_color  = Color(0.62, 0.28, 0.04, 0.85)
		card_style.set_border_width_all(1)
		card_style.border_width_top           = 3
		card_style.corner_radius_top_left     = 10
		card_style.corner_radius_top_right    = 10
		card_style.corner_radius_bottom_left  = 10
		card_style.corner_radius_bottom_right = 10
		card_style.shadow_color = Color(0, 0, 0, 0.55)
		card_style.shadow_size  = 20

		var card := Panel.new()
		card.set_anchors_preset(Control.PRESET_CENTER)
		card.offset_left   = -160
		card.offset_top    = -130
		card.offset_right  =  160
		card.offset_bottom =  130
		card.add_theme_stylebox_override("panel", card_style)
		pause_menu.add_child(card)
		# Kart en alta (ilk child = en altta render)
		pause_menu.move_child(card, 1)

		var pause_title := Label.new()
		pause_title.text = "PAUSE"
		pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pause_title.add_theme_font_size_override("font_size", 20)
		pause_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
		pause_title.set_anchors_preset(Control.PRESET_CENTER)
		pause_title.offset_left   = -130
		pause_title.offset_top    = -118
		pause_title.offset_right  =  130
		pause_title.offset_bottom =  -90
		pause_menu.add_child(pause_title)

		pause_buttons.custom_minimum_size = Vector2(280, 160)
		pause_buttons.set_anchors_preset(Control.PRESET_CENTER)
		pause_buttons.offset_left   = -140
		pause_buttons.offset_top    = -80
		pause_buttons.offset_right  =  140
		pause_buttons.offset_bottom =  100
		pause_buttons.add_theme_constant_override("separation", 12)

	var resume_button  := get_tree().current_scene.get_node_or_null("UI/PauseMenu/VBoxContainer/ResumeButton")
	var restart_button := get_tree().current_scene.get_node_or_null("UI/PauseMenu/VBoxContainer/RestartButton")
	var quit_button    := get_tree().current_scene.get_node_or_null("UI/PauseMenu/VBoxContainer/QuitButton")

	var btn_data: Array = [
		[resume_button,  "Weiter",     Color(0.62, 0.28, 0.04), Color(0.82, 0.40, 0.06)],
		[restart_button, "Neustarten", Color(0.15, 0.17, 0.20), Color(0.24, 0.27, 0.32)],
		[quit_button,    "Hauptmenü",  Color(0.15, 0.17, 0.20), Color(0.30, 0.12, 0.12)],
	]
	for entry in btn_data:
		var btn: Button = entry[0]
		if not btn:
			continue
		btn.text = entry[1]
		btn.custom_minimum_size = Vector2(260, 46)
		btn.add_theme_font_size_override("font_size", 15)
		btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
		btn.add_theme_stylebox_override("normal",  _btn_style(entry[2]))
		btn.add_theme_stylebox_override("hover",   _btn_style(entry[3]))
		btn.add_theme_stylebox_override("pressed", _btn_style(entry[2].darkened(0.25)))

	if resume_button:
		resume_button.pressed.connect(_resume_game)
	if restart_button:
		restart_button.pressed.connect(_restart_game)
	if quit_button:
		quit_button.pressed.connect(_go_to_main_menu)

	if has_node("/root/GameManager"):
		get_node("/root/GameManager").setup_game()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause_menu()
		return

	if pause_open:
		return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		$XRCamera3D.rotate_y(deg_to_rad(-event.relative.x * 0.1))
		$XRCamera3D.rotate_x(deg_to_rad(-event.relative.y * 0.1))
		$XRCamera3D.rotation.x = clamp($XRCamera3D.rotation.x, deg_to_rad(-60), deg_to_rad(60))
		$XRCamera3D.rotation.z = 0.0
		
	if event.is_action_pressed("shoot") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		_fire_arrow()

func _toggle_pause_menu() -> void:
	if pause_open:
		_resume_game()
	else:
		pause_open = true
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

		if pause_menu:
			pause_menu.visible = true

func _resume_game() -> void:
	pause_open = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if pause_menu:
		pause_menu.visible = false

func _restart_game() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	get_tree().reload_current_scene()

func _go_to_main_menu() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://MainMenu.tscn")

func _fire_arrow() -> void:
	if not arrow_scene:
		push_warning("Achtung: Arrow Scene tanımlanmamış! Inspector'dan yükleyin.")
		return

	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm.game_finished or gm.current_arrows <= 0:
			return

	var arrow_instance = arrow_scene.instantiate() as RigidBody3D
	get_tree().current_scene.add_child(arrow_instance)

	arrow_instance.global_transform = arrow_spawn.global_transform

	var forward_direction = -arrow_spawn.global_transform.basis.z.normalized()

	arrow_instance.sleeping = false
	arrow_instance.linear_velocity = forward_direction * shoot_power

	if has_node("/root/GameManager"):
		get_node("/root/GameManager").arrow_fired()
			
		# Sesi çal
	if has_node("XRCamera3D/ArrowSpawn/ShootSound"):
		$XRCamera3D/ArrowSpawn/ShootSound.play()


func _btn_style(col: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color     = col
	s.border_color = col.lightened(0.3)
	s.set_border_width_all(1)
	s.corner_radius_top_left     = 6
	s.corner_radius_top_right    = 6
	s.corner_radius_bottom_left  = 6
	s.corner_radius_bottom_right = 6
	s.content_margin_top    = 10
	s.content_margin_bottom = 10
	s.content_margin_left   = 14
	s.content_margin_right  = 14
	return s
