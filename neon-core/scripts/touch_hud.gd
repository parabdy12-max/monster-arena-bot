extends Control
class_name TouchHUD

var move_vector := Vector2.ZERO
var fire_down := false
var dash_just_pressed := false
var power_just_pressed := false
var pickup_just_pressed := false
var pause_just_pressed := false
var restart_just_pressed := false
var audio_just_pressed := false
var selected_slot := 0
var hp := 100.0
var energy := 100.0
var score := 0
var wave := 0
var room := 0
var room_name := "NEON CATACOMBS"
var inventory: Array[int] = [0, 0, 0, 0, 0, 0]
var status_text := "SYSTEM ONLINE"
var paused := false
var game_over := false
var victory := false
var boss_hp := 0.0
var boss_max := 0.0
var boss_name := ""
var touch_roles: Dictionary = {}
var mouse_role := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	queue_redraw()

func set_state(data: Dictionary) -> void:
	hp = float(data.get("hp", hp))
	energy = float(data.get("energy", energy))
	score = int(data.get("score", score))
	wave = int(data.get("wave", wave))
	room = int(data.get("room", room))
	room_name = str(data.get("room_name", room_name))
	inventory = data.get("inventory", inventory)
	selected_slot = int(data.get("selected_slot", selected_slot))
	status_text = str(data.get("status", status_text))
	paused = bool(data.get("paused", paused))
	game_over = bool(data.get("game_over", game_over))
	victory = bool(data.get("victory", victory))
	boss_hp = float(data.get("boss_hp", 0.0))
	boss_max = float(data.get("boss_max", 0.0))
	boss_name = str(data.get("boss_name", ""))
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_handle_press(event.index, event.position)
		else:
			_handle_release(event.index)
		accept_event()
	elif event is InputEventScreenDrag:
		_handle_drag(event.index, event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			mouse_role = _classify(event.position)
			_handle_role_start(mouse_role, event.position)
		else:
			_handle_role_end(mouse_role)
			mouse_role = ""
		accept_event()
	elif event is InputEventMouseMotion and not mouse_role.is_empty():
		_handle_role_drag(mouse_role, event.position)
		accept_event()

func _handle_press(index: int, pos: Vector2) -> void:
	var role := _classify(pos)
	touch_roles[index] = role
	_handle_role_start(role, pos)

func _handle_release(index: int) -> void:
	if not touch_roles.has(index):
		return
	_handle_role_end(str(touch_roles[index]))
	touch_roles.erase(index)

func _handle_drag(index: int, pos: Vector2) -> void:
	if touch_roles.has(index):
		_handle_role_drag(str(touch_roles[index]), pos)

func _classify(pos: Vector2) -> String:
	if game_over or victory:
		return "restart"
	var w := size.x
	var h := size.y
	if pos.distance_to(Vector2(116, h - 126)) < 100.0:
		return "move"
	if pos.distance_to(Vector2(w - 118, h - 126)) < 66.0:
		return "fire"
	if pos.distance_to(Vector2(w - 252, h - 114)) < 62.0:
		return "dash"
	if pos.distance_to(Vector2(w - 118, h - 252)) < 56.0:
		return "power"
	if pos.distance_to(Vector2(w - 252, h - 250)) < 56.0:
		return "pickup"
	if pos.distance_to(Vector2(w - 60, 54)) < 42.0:
		return "pause"
	if pos.distance_to(Vector2(w - 152, 54)) < 42.0:
		return "audio"
	for i in range(6):
		var slot_center := Vector2(w - 442 + float(i) * 62.0, 116.0)
		if pos.distance_to(slot_center) < 27.0:
			selected_slot = i
			queue_redraw()
			return "slot"
	return ""

func _handle_role_start(role: String, pos: Vector2) -> void:
	match role:
		"move":
			_update_move(pos)
		"fire":
			fire_down = true
		"dash":
			dash_just_pressed = true
		"power":
			power_just_pressed = true
		"pickup":
			pickup_just_pressed = true
		"pause":
			pause_just_pressed = true
		"restart":
			restart_just_pressed = true
		"audio":
			audio_just_pressed = true

func _handle_role_end(role: String) -> void:
	match role:
		"move":
			move_vector = Vector2.ZERO
		"fire":
			fire_down = false

func _handle_role_drag(role: String, pos: Vector2) -> void:
	if role == "move":
		_update_move(pos)

func _update_move(pos: Vector2) -> void:
	var center := Vector2(116, size.y - 126)
	move_vector = (pos - center).limit_length(72.0) / 72.0

func consume_frame_inputs() -> Dictionary:
	var result := {
		"dash": dash_just_pressed,
		"power": power_just_pressed,
		"pickup": pickup_just_pressed,
		"pause": pause_just_pressed,
		"restart": restart_just_pressed,
		"audio": audio_just_pressed
	}
	dash_just_pressed = false
	power_just_pressed = false
	pickup_just_pressed = false
	pause_just_pressed = false
	restart_just_pressed = false
	audio_just_pressed = false
	return result

func _draw() -> void:
	var w := size.x
	var h := size.y
	var font := ThemeDB.fallback_font
	var cyan := Color("#6defff")
	var violet := Color("#c18aff")
	var white := Color("#e8f7ff")
	draw_rect(Rect2(22, 18, 290, 76), Color(0.008, 0.018, 0.04, 0.80), true)
	draw_rect(Rect2(22, 18, 3, 76), cyan, true)
	draw_string(font, Vector2(40, 48), "NEON // CORE", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, white)
	draw_string(font, Vector2(40, 73), room_name, HORIZONTAL_ALIGNMENT_LEFT, 240, 10, Color("#7d9bb5"))

	draw_rect(Rect2(w - 405, 18, 340, 74), Color(0.008, 0.018, 0.04, 0.80), true)
	draw_string(font, Vector2(w - 388, 46), "WAVE  %02d / 15" % wave, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, cyan)
	draw_string(font, Vector2(w - 388, 72), "SCORE  %07d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, white)
	draw_string(font, Vector2(w - 185, 46), "SECTOR %02d / 09" % (room + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, violet)

	var colors := [Color("#26dfff"), Color("#ff514f"), Color("#bb70ff"), Color("#74a2ff"), Color("#55ffc4"), Color("#f8c56d")]
	for i in range(6):
		var center := Vector2(w - 442 + float(i) * 62.0, 116.0)
		var selected := i == selected_slot
		draw_circle(center, 23.0, Color(0.01, 0.025, 0.055, 0.94))
		draw_arc(center, 22.0, 0.0, TAU, 48, colors[i] if selected else colors[i].darkened(0.38), 2.4 if selected else 1.2, true)
		draw_circle(center, 6.0, colors[i])
		draw_string(font, center + Vector2(11, 5), str(inventory[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, white)

	var hp_rect := Rect2(24, h - 39, 280, 9)
	var energy_rect := Rect2(24, h - 20, 280, 6)
	draw_rect(hp_rect, Color(0.015, 0.025, 0.055, 0.9), true)
	draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * clampf(hp / 100.0, 0.0, 1.0), hp_rect.size.y)), Color("#ff4f72"), true)
	draw_rect(energy_rect, Color(0.015, 0.025, 0.055, 0.9), true)
	draw_rect(Rect2(energy_rect.position, Vector2(energy_rect.size.x * clampf(energy / 100.0, 0.0, 1.0), energy_rect.size.y)), violet, true)
	draw_string(font, Vector2(24, h - 47), "INTEGRITY  %03d%%" % int(hp), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, white)
	draw_string(font, Vector2(24, h - 27), "PHASE ENERGY  %03d%%" % int(energy), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#bca4ff"))

	var move_center := Vector2(116, h - 126)
	draw_circle(move_center, 76.0, Color(0.02, 0.08, 0.14, 0.42))
	draw_arc(move_center, 76.0, 0.0, TAU, 64, Color(0.24, 0.72, 0.9, 0.46), 2.0, true)
	draw_circle(move_center + move_vector * 45.0, 27.0, Color(0.13, 0.74, 0.95, 0.28))
	draw_arc(move_center + move_vector * 45.0, 27.0, 0.0, TAU, 40, Color("#aaf7ff"), 1.6, true)
	_draw_button(Vector2(w - 118, h - 126), 56.0, "FIRE", cyan, fire_down)
	_draw_button(Vector2(w - 252, h - 114), 51.0, "DASH", violet, false)
	_draw_button(Vector2(w - 118, h - 252), 46.0, "POWER", Color("#d58aff"), false)
	_draw_button(Vector2(w - 252, h - 250), 46.0, "PICK", Color("#76ffd3"), false)
	_draw_button(Vector2(w - 60, 54), 31.0, "II", white, paused)
	_draw_button(Vector2(w - 152, 54), 31.0, "SND", Color("#71f4da"), false)

	var map_origin := Vector2(w * 0.5 - 28.0, 38.0)
	for i in range(9):
		var map_pos := map_origin + Vector2(float(i % 3) * 13.0, float(i / 3) * 13.0)
		var map_color := Color("#46eaff") if i == room else Color(0.16, 0.32, 0.48, 0.8)
		draw_rect(Rect2(map_pos, Vector2(9, 9)), map_color, true)

	if not status_text.is_empty():
		draw_string(font, Vector2(w * 0.5 - 125, 160), status_text, HORIZONTAL_ALIGNMENT_CENTER, 250, 12, Color("#d3f7ff"))

	if boss_max > 0.0:
		var boss_bar := Rect2(w * 0.5 - 180.0, h - 92.0, 360.0, 8.0)
		draw_string(font, Vector2(w * 0.5 - 180.0, h - 100.0), boss_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 360, 10, Color("#f0dfff"))
		draw_rect(boss_bar, Color(0.018, 0.014, 0.04, 0.94), true)
		var boss_fill := Rect2(boss_bar.position, Vector2(boss_bar.size.x * clampf(boss_hp / boss_max, 0.0, 1.0), boss_bar.size.y))
		draw_rect(boss_fill, Color("#d85cff"), true)
		draw_rect(boss_bar, Color("#d9a6ff"), false, 1.0)

	if paused or game_over or victory:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.005, 0.018, 0.68), true)
		var title := "PAUSED" if paused else ("CORE COLLAPSED" if game_over else "SECTOR CONQUERED")
		var title_color := cyan if paused else (Color("#ff6684") if game_over else Color("#c58cff"))
		draw_string(font, Vector2(w * 0.5 - 150, h * 0.46), title, HORIZONTAL_ALIGNMENT_CENTER, 300, 30, title_color)
		draw_string(font, Vector2(w * 0.5 - 160, h * 0.53), "TAP PAUSE TO RESUME" if paused else "TAP ANYWHERE TO START AGAIN", HORIZONTAL_ALIGNMENT_CENTER, 320, 12, white)

func _draw_button(center: Vector2, radius: float, caption: String, color: Color, active: bool) -> void:
	draw_circle(center, radius, Color(color.r * 0.13, color.g * 0.16, color.b * 0.2, 0.42 if not active else 0.72))
	draw_arc(center, radius, 0.0, TAU, 56, color if active else color.lightened(0.1), 2.2 if active else 1.5, true)
	draw_string(ThemeDB.fallback_font, center + Vector2(-radius * 0.58, 4), caption, HORIZONTAL_ALIGNMENT_CENTER, radius * 1.16, 11, Color("#edfbff"))
