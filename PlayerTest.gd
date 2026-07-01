extends XROrigin3D

@export var arrow_scene: PackedScene
@export var shoot_power: float = 18.0

# --- Spanneinstellungen ---
@export var min_power: float = 8.0
@export var max_power: float = 28.0
@export var charge_speed: float = 15.0
@export var max_arrow_pullback: float = 0.5

@onready var arrow_spawn: Marker3D = $XRCamera3D/ArrowSpawn
@onready var pause_menu: Control = get_tree().current_scene.get_node_or_null("UI/PauseMenu")
@onready var pause_buttons: VBoxContainer = get_tree().current_scene.get_node_or_null("UI/PauseMenu/VBoxContainer")

var pause_open := false

# --- Ladezustandsvariablen ---
var is_charging := false
var current_power: float = 0.0
var original_arrow_spawn_z: float = 0.0
var draw_sfx_player: AudioStreamPlayer3D
var draw_sfx_playback: AudioStreamGeneratorPlayback
var draw_sfx_phase: float = 0.0
var draw_sfx_noise_hold: float = 0.0

const DRAW_SFX_SAMPLE_RATE := 22050.0

func _set_arrow_draw_offset(offset: float) -> void:
	if not arrow_spawn:
		return

	for child in arrow_spawn.get_children():
		if child is Node3D and not (child is AudioStreamPlayer3D):
			child.position.z = offset

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Kameraachsen zurücksetzen, falls vom vorherigen Frame noch Neigung übrig ist.
	$XRCamera3D.rotation = Vector3.ZERO

	if arrow_spawn:
		original_arrow_spawn_z = arrow_spawn.position.z
		_setup_draw_sfx()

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
		# Hintergrundkarte zuerst hinzufügen, damit sie hinter den Buttons liegt.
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
		# Karte nach unten verschieben; das erste Child wird ganz hinten gerendert.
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

func _physics_process(delta: float) -> void:
	if pause_open:
		return

	# Eingabeerkennung für die Aktion "shoot" aus der Input Map.
	if Input.is_action_just_pressed("shoot"):
		if not is_charging:
			var can_shoot = true
			if has_node("/root/GameManager"):
				var gm = get_node("/root/GameManager")
				if gm.game_finished or gm.current_arrows <= 0:
					can_shoot = false

			if can_shoot:
				is_charging = true
				current_power = min_power
				_start_draw_sfx()

	# Ladezyklus und Animation auslösen.
	if is_charging:
		current_power += charge_speed * delta
		current_power = clamp(current_power, min_power, max_power)

		var ratio := (current_power - min_power) / (max_power - min_power)
		_update_draw_sfx(ratio)

		# Den zentralen Kraftbalken im GameManager füllen und anzeigen.
		if has_node("/root/GameManager"):
			var gm = get_node("/root/GameManager")
			if gm.power_bar:
				gm.power_bar.visible = true
				gm.power_bar.value = ratio * 100.0

		# Nur das sichtbare Pfeilmodell zurückziehen; der echte Spawnpunkt bleibt fest.
		if arrow_spawn:
			arrow_spawn.position.z = original_arrow_spawn_z
			_set_arrow_draw_offset(ratio * max_arrow_pullback)

		# Beim Loslassen schießen.
		if Input.is_action_just_released("shoot"):
			is_charging = false
			_stop_draw_sfx()
			if arrow_spawn:
				arrow_spawn.position.z = original_arrow_spawn_z
				_set_arrow_draw_offset(0.0)

			_fire_arrow(current_power)
			current_power = 0.0

			# GameManager-Balken zurücksetzen und ausblenden.
			if has_node("/root/GameManager"):
				var gm = get_node("/root/GameManager")
				if gm.power_bar:
					gm.power_bar.value = 0.0
					gm.power_bar.visible = false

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

func _toggle_pause_menu() -> void:
	if pause_open:
		_resume_game()
	else:
		is_charging = false
		current_power = 0.0
		_stop_draw_sfx()
		if arrow_spawn:
			arrow_spawn.position.z = original_arrow_spawn_z
			_set_arrow_draw_offset(0.0)
		if has_node("/root/GameManager"):
			var gm = get_node("/root/GameManager")
			if gm.power_bar:
				gm.power_bar.value = 0.0
				gm.power_bar.visible = false

		pause_open = true
		get_tree().paused = true
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		if pause_menu:
			pause_menu.visible = true

func _resume_game() -> void:
	get_tree().paused = false
	pause_open = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if pause_menu:
		pause_menu.visible = false

func _restart_game() -> void:
	get_tree().paused = false
	if has_node("/root/GameManager"):
		get_node("/root/GameManager").reset_full_game()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	get_tree().reload_current_scene()

func _go_to_main_menu() -> void:
	get_tree().paused = false
	if has_node("/root/GameManager"):
		get_node("/root/GameManager").reset_full_game()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://MainMenu.tscn")

func _fire_arrow(final_power: float) -> void:
	if not arrow_scene:
		push_warning("Achtung: Pfeilszene ist nicht definiert! Bitte im Inspector zuweisen.")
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
	arrow_instance.linear_velocity = forward_direction * final_power

	if has_node("/root/GameManager"):
		get_node("/root/GameManager").arrow_fired()
			
	if has_node("XRCamera3D/ArrowSpawn/ShootSound"):
		$XRCamera3D/ArrowSpawn/ShootSound.play()

func _setup_draw_sfx() -> void:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = DRAW_SFX_SAMPLE_RATE
	stream.buffer_length = 0.18

	draw_sfx_player = AudioStreamPlayer3D.new()
	draw_sfx_player.name = "BowDrawCreak"
	draw_sfx_player.stream = stream
	draw_sfx_player.volume_db = -18.0
	draw_sfx_player.max_distance = 18.0
	arrow_spawn.add_child(draw_sfx_player)

func _start_draw_sfx() -> void:
	if not draw_sfx_player:
		return

	draw_sfx_phase = randf() * TAU
	draw_sfx_noise_hold = randf_range(-1.0, 1.0)
	draw_sfx_player.play()
	draw_sfx_playback = draw_sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _update_draw_sfx(ratio: float) -> void:
	if not draw_sfx_player or not draw_sfx_player.playing:
		return
	if not draw_sfx_playback:
		draw_sfx_playback = draw_sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if not draw_sfx_playback:
		return

	var clamped_ratio := clampf(ratio, 0.0, 1.0)
	draw_sfx_player.volume_db = lerpf(-22.0, -9.0, clamped_ratio)
	draw_sfx_player.pitch_scale = lerpf(0.82, 1.24, clamped_ratio)

	var frames := draw_sfx_playback.get_frames_available()
	var frequency := lerpf(75.0, 190.0, clamped_ratio)
	var amplitude := lerpf(0.025, 0.13, clamped_ratio)
	for i in range(frames):
		draw_sfx_phase = fmod(draw_sfx_phase + TAU * frequency / DRAW_SFX_SAMPLE_RATE, TAU)
		if i % 95 == 0:
			draw_sfx_noise_hold = lerpf(draw_sfx_noise_hold, randf_range(-1.0, 1.0), 0.55)
		var scrape := sin(draw_sfx_phase) * 0.65 + draw_sfx_noise_hold * 0.35
		var tension_pulse := 0.72 + 0.28 * sin(draw_sfx_phase * 0.37)
		var sample := scrape * amplitude * tension_pulse
		draw_sfx_playback.push_frame(Vector2(sample, sample))

func _stop_draw_sfx() -> void:
	if draw_sfx_player and draw_sfx_player.playing:
		draw_sfx_player.stop()
	draw_sfx_playback = null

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
