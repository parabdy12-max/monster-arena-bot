extends Node3D
class_name NeonCoreMain

const ARENA_SCRIPT = preload("res://scripts/arena_builder.gd")
const PLAYER_SCRIPT = preload("res://scripts/player_core.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy_core.gd")
const HUD_SCRIPT = preload("res://scripts/touch_hud.gd")
const AUDIO_SCRIPT = preload("res://scripts/audio_director.gd")

const POWER_NAMES := ["AZURE", "CRIMSON", "VIOLET", "AEGIS", "FLUX", "CHRONO"]
const POWER_COLORS := [Color("#29dfff"), Color("#ff4e55"), Color("#bd6aff"), Color("#82aaff"), Color("#66ffd0"), Color("#ffd56e")]
const ROOM_WAVES: Array[int] = [2, 2, 2, 2, 2, 1, 1, 1, 2]
const ROOM_NAMES := ["NEON CATACOMBS", "NEON CATACOMBS", "NEON CATACOMBS", "REACTOR FOUNDRY", "REACTOR FOUNDRY", "REACTOR FOUNDRY", "VOID OBSERVATORY", "VOID OBSERVATORY", "VOID OBSERVATORY"]

var arena: ArenaBuilder
var player: PlayerCore
var hud: TouchHUD
var audio: AudioDirector
var camera: Camera3D
var enemies: Array[EnemyCore] = []
var projectiles: Array[Dictionary] = []
var drops: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
var power_fields: Array[Dictionary] = []
var inventory: Array[int] = [0, 0, 0, 0, 0, 0]
var selected_power := 0
var wave := 0
var room_index := 0
var waves_done_in_room := 0
var score := 0
var enemies_spawned := 0
var shot_cooldown := 0.0
var contact_cooldown := 0.0
var wave_intermission := 0.0
var awaiting_next_room := false
var next_room_index := -1
var slow_field_time := 0.0
var mobile_dash_requested := false
var audio_toggle_cooldown := 0.0
var status_message := "ENTER THE CATACOMBS"
var paused := false
var game_over := false
var victory := false
var high_score := 0
var best_wave := 0
var saved_music_enabled := true
var saved_sfx_enabled := true
var total_time := 0.0
var save_config := ConfigFile.new()
const SAVE_PATH := "user://neon_core_progress.cfg"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_load_progress()
	_setup_environment()
	arena = ARENA_SCRIPT.new()
	arena.name = "Procedural_9_Room_World"
	add_child(arena)
	arena.build()
	player = PLAYER_SCRIPT.new()
	player.name = "Player_Core"
	player.initialize(self)
	add_child(player)
	player.global_position = arena.get_room_center(0) + Vector3(0, 0, 8.0)
	player.player_died.connect(_on_player_died)
	camera = Camera3D.new()
	camera.name = "Arena_Camera"
	camera.fov = 88.0
	camera.near = 0.1
	camera.far = 260.0
	add_child(camera)
	var layer := CanvasLayer.new()
	layer.name = "Mobile_HUD_Layer"
	layer.layer = 10
	add_child(layer)
	hud = HUD_SCRIPT.new()
	hud.name = "Touch_HUD"
	layer.add_child(hud)
	audio = AUDIO_SCRIPT.new()
	audio.name = "Procedural_Audio_Director"
	add_child(audio)
	audio.apply_saved_settings(saved_music_enabled, saved_sfx_enabled)
	arena.set_active_room(0)
	_begin_wave()

func _setup_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#01030a")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#192544")
	environment.ambient_light_energy = 0.19
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color("#0b1930")
	environment.fog_light_energy = 0.42
	environment.fog_density = 0.0045
	environment.fog_sky_affect = 0.04
	environment.fog_sun_scatter = 0.08
	environment.glow_enabled = true
	environment.glow_intensity = 0.96
	environment.glow_strength = 1.02
	environment.glow_bloom = 0.075
	environment.glow_hdr_threshold = 1.42
	environment.glow_hdr_scale = 1.12
	for level in range(1, 7):
		environment.set_glow_level(level, true)
	world.environment = environment
	add_child(world)
	var key_light := DirectionalLight3D.new()
	key_light.name = "Cold_Rim_Light"
	key_light.rotation = Vector3(deg_to_rad(-52.0), deg_to_rad(28.0), deg_to_rad(-9.0))
	key_light.light_color = Color("#617da8")
	key_light.light_energy = 0.48
	key_light.shadow_enabled = true
	key_light.directional_shadow_max_distance = 78.0
	add_child(key_light)

func _process(delta: float) -> void:
	total_time += delta
	audio_toggle_cooldown = maxf(0.0, audio_toggle_cooldown - delta)
	if Input.is_action_just_pressed("pause"):
		_toggle_pause()
	if (game_over or victory) and Input.is_key_pressed(KEY_R):
		_restart_run()
		return
	var input_data: Dictionary = hud.consume_frame_inputs()
	if bool(input_data.get("restart", false)):
		_restart_run()
		return
	selected_power = hud.selected_slot
	if bool(input_data.get("pause", false)):
		_toggle_pause()
	if bool(input_data.get("power", false)):
		_use_power()
	if bool(input_data.get("pickup", false)):
		_pickup_nearest_drop()
	if bool(input_data.get("dash", false)):
		mobile_dash_requested = true
	if bool(input_data.get("audio", false)) and audio_toggle_cooldown <= 0.0:
		audio.toggle_music()
		_save_settings()
		audio_toggle_cooldown = 0.4
	if Input.is_key_pressed(KEY_1):
		selected_power = 0
	elif Input.is_key_pressed(KEY_2):
		selected_power = 1
	elif Input.is_key_pressed(KEY_3):
		selected_power = 2
	elif Input.is_key_pressed(KEY_4):
		selected_power = 3
	elif Input.is_key_pressed(KEY_5):
		selected_power = 4
	elif Input.is_key_pressed(KEY_6):
		selected_power = 5
	if Input.is_key_pressed(KEY_M) and audio_toggle_cooldown <= 0.0:
		audio.toggle_music()
		_save_settings()
		audio_toggle_cooldown = 0.4

	if paused or game_over or victory:
		_update_hud()
		return
	if wave_intermission > 0.0:
		wave_intermission -= delta
		if wave_intermission <= 0.0 and not awaiting_next_room:
			_begin_wave()
	if awaiting_next_room and next_room_index >= 0:
		if player.global_position.distance_to(arena.get_room_center(next_room_index)) < 14.0:
			room_index = next_room_index
			next_room_index = -1
			awaiting_next_room = false
			waves_done_in_room = 0
			arena.set_active_room(room_index)
			status_message = ROOM_NAMES[room_index]
			_begin_wave()
	slow_field_time = maxf(0.0, slow_field_time - delta)
	shot_cooldown = maxf(0.0, shot_cooldown - delta)
	contact_cooldown = maxf(0.0, contact_cooldown - delta)
	_update_camera(delta)
	_update_power_fields(delta)
	_update_projectiles(delta)
	_update_hazards(delta)
	_update_drops(delta)
	_update_enemy_list()
	_update_hud()

func _physics_process(delta: float) -> void:
	if paused or game_over or victory or not is_instance_valid(player):
		return
	var move := Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"), Input.get_action_strength("move_back") - Input.get_action_strength("move_forward"))
	var fire := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_F)
	var dash_pressed := Input.is_action_just_pressed("dash") or mobile_dash_requested
	mobile_dash_requested = false
	move += hud.move_vector
	move = move.limit_length(1.0)
	player.update_motion(delta, move, Vector2.ZERO, dash_pressed)
	if (fire or hud.fire_down) and shot_cooldown <= 0.0:
		_fire_player()
	if Input.is_action_just_pressed("use_power"):
		_use_power()

func _update_camera(delta: float) -> void:
	var focus := player.global_position + Vector3(0, 0.8, 0)
	var desired := player.global_position + Vector3(0, 40.0, 19.0)
	camera.global_position = camera.global_position.lerp(desired, 1.0 - exp(-delta * 4.8))
	camera.look_at(focus, Vector3.UP)

func _begin_wave() -> void:
	if wave >= 15:
		_finish_victory()
		return
	wave += 1
	enemies_spawned = 0
	status_message = "WAVE %02d  //  INCOMING" % wave
	if wave == 5 or wave == 10 or wave == 15:
		audio.play_boss()
		var boss_kind := 7 if wave == 15 else (1 if wave == 10 else 3)
		_spawn_enemy(boss_kind, true, false, arena.get_room_center(room_index) + Vector3(0, 0, -7.0))
		for i in range(3):
			_spawn_enemy(randi_range(0, 4), false, false, _random_spawn_position())
	else:
		var amount := mini(14, 3 + int(float(wave) * 0.68))
		for i in range(amount):
			_spawn_enemy(_choose_enemy_kind(), false, wave >= 8 and randf() < 0.15, _random_spawn_position())
	best_wave = maxi(best_wave, wave)

func _choose_enemy_kind() -> int:
	var pool: Array[int] = [0, 0, 1]
	if wave >= 2: pool.append(2)
	if wave >= 3: pool.append(3)
	if wave >= 4: pool.append(4)
	if wave >= 6: pool.append(5)
	if wave >= 7: pool.append(6)
	if wave >= 8: pool.append(7)
	return pool[randi_range(0, pool.size() - 1)]

func _random_spawn_position() -> Vector3:
	var center := arena.get_room_center(room_index)
	var angle := randf_range(0.0, TAU)
	return center + Vector3(cos(angle), 0.0, sin(angle)) * randf_range(8.0, 13.0)

func _spawn_enemy(kind: int, boss: bool = false, elite: bool = false, at_position: Vector3 = Vector3.INF) -> EnemyCore:
	var enemy: EnemyCore = ENEMY_SCRIPT.new()
	enemy.configure(self, player, kind, boss, elite)
	add_child(enemy)
	enemy.global_position = _random_spawn_position() if at_position == Vector3.INF else at_position
	enemy.defeated.connect(_on_enemy_defeated)
	enemies.append(enemy)
	enemies_spawned += 1
	return enemy

func _nearest_enemy() -> EnemyCore:
	var best: EnemyCore
	var best_distance := INF
	for enemy in enemies:
		if is_instance_valid(enemy):
			var distance := player.global_position.distance_squared_to(enemy.global_position)
			if distance < best_distance:
				best_distance = distance
				best = enemy
	return best

func _fire_player() -> void:
	var target := _nearest_enemy()
	var direction := player.aim_direction
	if target:
		direction = target.global_position - player.global_position
		direction.y = 0.0
		direction = direction.normalized()
	player.aim_direction = direction
	_spawn_projectile(player.global_position + Vector3(0, 1.0, 0) + direction * 0.8, direction, Color("#6defff"), 21.0, 15.0, true)
	shot_cooldown = 0.19
	audio.play_shot()

func _spawn_projectile(pos: Vector3, direction: Vector3, color: Color, speed: float, damage: float, friendly: bool, radius: float = 0.19, power_id: int = -1, blast_radius: float = 0.0) -> void:
	var node := MeshInstance3D.new()
	node.mesh = PlasmaFactory.sphere_mesh(radius, radius * 2.0, 20, 12)
	node.material_override = PlasmaFactory.plasma(Color("#030817"), color, Color("#ffffff"), 7.5 if friendly else 5.2, randf() * 7.0, 1.8)
	add_child(node)
	node.global_position = pos
	var tail := MeshInstance3D.new()
	var tail_mesh := CylinderMesh.new()
	tail_mesh.top_radius = radius * 0.34
	tail_mesh.bottom_radius = radius * 0.34
	tail_mesh.height = radius * 4.2
	tail.mesh = tail_mesh
	tail.material_override = PlasmaFactory.emissive(color, 2.0)
	tail.rotation.x = PI * 0.5
	tail.position.z = -radius * 1.5
	node.add_child(tail)
	if power_id == 2:
		var convergence_rig := Node3D.new()
		convergence_rig.name = "Violet_Orbit_Filaments"
		node.add_child(convergence_rig)
		for orbit_index in range(3):
			var orbit := Node3D.new()
			orbit.rotation = Vector3(deg_to_rad(38.0 + float(orbit_index) * 34.0), 0.0, deg_to_rad(float(orbit_index) * 47.0))
			convergence_rig.add_child(orbit)
			var orbit_ring := MeshInstance3D.new()
			orbit_ring.mesh = PlasmaFactory.torus_mesh(radius * (1.32 + float(orbit_index) * 0.46), 0.045 + float(orbit_index) * 0.012, 72, 8)
			orbit_ring.material_override = PlasmaFactory.circuit(Color("#f7ecff"), color, 7.0 + float(orbit_index) * 0.8, 1.4)
			orbit.add_child(orbit_ring)
			var shard := MeshInstance3D.new()
			var shard_mesh := PrismMesh.new()
			shard_mesh.size = Vector3(radius * 0.28, radius * 0.9, radius * 0.28)
			shard.mesh = shard_mesh
			shard.material_override = PlasmaFactory.plasma(Color("#10051e"), color, Color("#ffffff"), 5.2, float(orbit_index) * 3.1, 1.7)
			shard.position.x = radius * (1.32 + float(orbit_index) * 0.46)
			orbit.add_child(shard)
		var crown := MeshInstance3D.new()
		crown.mesh = PlasmaFactory.torus_mesh(radius * 0.88, 0.055, 96, 10)
		crown.material_override = PlasmaFactory.circuit(Color("#ffffff"), color.lightened(0.25), 6.7, 1.9)
		crown.position.y = radius * 0.25
		node.add_child(crown)
	projectiles.append({"node": node, "direction": direction.normalized(), "speed": speed, "damage": damage, "friendly": friendly, "life": 4.2, "power_id": power_id, "blast_radius": blast_radius})

func spawn_enemy_orb(pos: Vector3, direction: Vector3, color: Color, speed: float, damage: float) -> void:
	_spawn_projectile(pos + Vector3(0, 0.8, 0), direction, color, speed, damage, false, 0.24)

func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var data: Dictionary = projectiles[i]
		var node: Node3D = data["node"]
		if not is_instance_valid(node):
			projectiles.remove_at(i)
			continue
		data["life"] = float(data["life"]) - delta
		node.global_position += data["direction"] * float(data["speed"]) * delta
		for child in node.get_children():
			if child.has_meta("orbit_speed"):
				child.rotate_y(delta * float(child.get_meta("orbit_speed")))
		var hit := false
		if bool(data["friendly"]):
			for enemy in enemies:
				if is_instance_valid(enemy) and node.global_position.distance_to(enemy.global_position + Vector3(0, 0.9, 0)) < (1.35 if not enemy.is_boss else 2.7):
					enemy.take_damage(float(data["damage"]))
					hit = true
					if float(data["blast_radius"]) > 0.0:
						_apply_area_damage(node.global_position, float(data["blast_radius"]), float(data["damage"]) * 0.65)
					break
		elif node.global_position.distance_to(player.global_position + Vector3(0, 0.9, 0)) < 1.25:
			player.take_damage(float(data["damage"]))
			hit = true
		if hit or float(data["life"]) <= 0.0:
			if float(data["blast_radius"]) > 0.0 and not hit:
				_apply_area_damage(node.global_position, float(data["blast_radius"]), float(data["damage"]) * 0.5)
			if int(data["power_id"]) == 2:
				_spawn_energy_burst(node.global_position, Color("#c178ff"), 5.0)
			node.queue_free()
			projectiles.remove_at(i)
		else:
			projectiles[i] = data

func _on_enemy_defeated(enemy: EnemyCore, kind: int, boss: bool) -> void:
	score += 220 if boss else (90 if enemy.is_elite else 45)
	player.add_energy(6.0 if boss else 2.2)
	_spawn_energy_burst(enemy.global_position, EnemyCore.COLORS[kind], 2.4 if not boss else 6.0)
	if kind == 4 and not boss:
		for i in range(2):
			_spawn_enemy(0, false, false, enemy.global_position + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)))
	if boss:
		_drop_power(enemy.global_position + Vector3(-1.4, 0.2, 0), randi_range(0, 5))
		_drop_power(enemy.global_position + Vector3(1.4, 0.2, 0), randi_range(0, 5))
	elif randf() < (0.25 if not enemy.is_elite else 0.60):
		_drop_power(enemy.global_position, randi_range(0, 5))
	audio.play_hit()

func _update_enemy_list() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		if not is_instance_valid(enemies[i]):
			enemies.remove_at(i)
	if enemies.is_empty() and enemies_spawned > 0 and not awaiting_next_room and wave_intermission <= 0.0 and not game_over and not victory:
		_wave_cleared()

func _wave_cleared() -> void:
	waves_done_in_room += 1
	wave_intermission = 2.8
	player.heal(7.5)
	player.add_energy(18.0)
	audio.play_wave_clear()
	if wave % 2 == 0:
		player.max_health += 2.0
		player.heal(2.0)
		player.move_speed += 0.12
	if wave == 15:
		_finish_victory()
	elif waves_done_in_room >= ROOM_WAVES[room_index]:
		if room_index >= 8:
			_finish_victory()
		else:
			awaiting_next_room = true
			next_room_index = room_index + 1
			status_message = "GATE OPEN  //  MOVE TO NEXT SECTOR"
	else:
		status_message = "WAVE CLEAR  //  CORE RECHARGED"

func _finish_victory() -> void:
	victory = true
	paused = false
	get_tree().paused = true
	status_message = "THE CORE IS STABLE"
	_save_progress()
	_update_hud()

func _on_player_died() -> void:
	game_over = true
	get_tree().paused = true
	status_message = "CORE COLLAPSED"
	_save_progress()
	_update_hud()

func _restart_run() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _toggle_pause() -> void:
	if game_over or victory:
		return
	paused = not paused
	get_tree().paused = paused
	status_message = "PAUSED" if paused else "SYSTEM ONLINE"
	if audio:
		audio.set_paused(paused)
		if not paused:
			audio.play_tone(410.0, 0.15, 0.12, 250.0)

func _spawn_energy_burst(pos: Vector3, color: Color, size: float) -> void:
	var burst := MeshInstance3D.new()
	burst.mesh = PlasmaFactory.torus_mesh(0.25, 0.055, 64, 8)
	burst.material_override = PlasmaFactory.circuit(color.lightened(0.25), color.darkened(0.35), 8.5, 1.8)
	add_child(burst)
	burst.global_position = pos + Vector3(0, 0.1, 0)
	var tween := create_tween()
	tween.tween_property(burst, "scale", Vector3.ONE * size, 0.42)
	tween.parallel().tween_property(burst, "transparency", 1.0, 0.42)
	tween.tween_callback(burst.queue_free)

func spawn_telegraph(pos: Vector3, color: Color, radius: float) -> void:
	var ring := MeshInstance3D.new()
	ring.mesh = PlasmaFactory.torus_mesh(radius, 0.075, 72, 10)
	ring.material_override = PlasmaFactory.circuit(color.lightened(0.25), color.darkened(0.5), 6.8, 2.2)
	ring.position = pos + Vector3(0, 0.07, 0)
	add_child(ring)
	var tween := create_tween()
	tween.tween_property(ring, "scale", Vector3.ONE * 1.4, 0.65)
	tween.tween_property(ring, "transparency", 1.0, 0.2)
	tween.tween_callback(ring.queue_free)

func enemy_ground_pulse(pos: Vector3, damage: float, color: Color, radius: float = 6.5) -> void:
	spawn_telegraph(pos, color, radius)
	hazards.append({"position": pos, "radius": radius, "damage": damage, "life": 0.55, "triggered": false})

func spawn_hazard(pos: Vector3, color: Color) -> void:
	var marker := MeshInstance3D.new()
	marker.mesh = PlasmaFactory.torus_mesh(0.85, 0.10, 52, 8)
	marker.material_override = PlasmaFactory.circuit(color, color.darkened(0.5), 5.5, 1.45)
	marker.position = pos + Vector3(0, 0.08, 0)
	add_child(marker)
	hazards.append({"position": pos, "radius": 2.2, "damage": 10.0, "life": 4.8, "node": marker, "triggered": false})

func _update_hazards(delta: float) -> void:
	for i in range(hazards.size() - 1, -1, -1):
		var item: Dictionary = hazards[i]
		item["life"] = float(item["life"]) - delta
		if not bool(item["triggered"]) and float(item["life"]) <= 0.0 and player.global_position.distance_to(item["position"]) < float(item["radius"]):
			player.take_damage(float(item["damage"]))
			item["triggered"] = true
		if float(item["life"]) <= 0.0:
			if item.has("node") and is_instance_valid(item["node"]):
				item["node"].queue_free()
			hazards.remove_at(i)
		else:
			hazards[i] = item

func enemy_contact(damage: float) -> void:
	if contact_cooldown > 0.0:
		return
	contact_cooldown = 0.72
	player.take_damage(damage)

func enemy_drain(amount: float) -> void:
	var nearest := _nearest_enemy()
	if nearest and player.global_position.distance_to(nearest.global_position) < 4.2:
		player.energy = maxf(0.0, player.energy - amount)
		player.energy_changed.emit(player.energy)

func heal_nearby_enemies(pos: Vector3, radius: float, amount: float) -> void:
	spawn_telegraph(pos, Color("#7d9dff"), radius)
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.global_position.distance_to(pos) < radius:
			enemy.heal(amount)

func spawn_boss_minions(pos: Vector3, count: int) -> void:
	for i in range(count):
		_spawn_enemy(randi_range(0, 2), false, true, pos + Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-4.0, 4.0)))

func _drop_power(pos: Vector3, power_id: int) -> void:
	var root := Node3D.new()
	root.name = "Power_Core_" + POWER_NAMES[power_id]
	var body := MeshInstance3D.new()
	body.mesh = PlasmaFactory.sphere_mesh(0.56, 1.12, 32, 24)
	body.material_override = PlasmaFactory.plasma(Color("#030615"), POWER_COLORS[power_id], Color("#ffffff"), 8.0, float(power_id) * 3.3, 1.45)
	root.add_child(body)
	for i in range(3):
		var ring := MeshInstance3D.new()
		ring.mesh = PlasmaFactory.torus_mesh(0.72 + float(i) * 0.18, 0.035, 64, 8)
		ring.material_override = PlasmaFactory.circuit(POWER_COLORS[power_id].lightened(0.25), POWER_COLORS[power_id].darkened(0.5), 5.8, 0.8 + float(i) * 0.22)
		ring.rotation.x = deg_to_rad(25 + i * 36)
		ring.rotation.z = deg_to_rad(i * 42)
		root.add_child(ring)
	PlasmaFactory.add_glow_light(root, POWER_COLORS[power_id], 2.7, 4.7, Vector3(0, 0, 0))
	add_child(root)
	root.global_position = pos + Vector3(0, 1.0, 0)
	drops.append({"node": root, "power": power_id, "life": 18.0})

func _update_drops(delta: float) -> void:
	for i in range(drops.size() - 1, -1, -1):
		var item: Dictionary = drops[i]
		var node: Node3D = item["node"]
		if not is_instance_valid(node):
			drops.remove_at(i)
			continue
		item["life"] = float(item["life"]) - delta
		node.rotate_y(delta * 0.8)
		node.position.y = 1.0 + sin(total_time * 2.1 + float(i)) * 0.15
		if float(item["life"]) <= 0.0:
			node.queue_free()
			drops.remove_at(i)
		else:
			drops[i] = item

func _pickup_nearest_drop() -> void:
	var best_index := -1
	var best_distance := 3.4
	for i in range(drops.size()):
		var node: Node3D = drops[i]["node"]
		if not is_instance_valid(node):
			continue
		var distance := player.global_position.distance_to(node.global_position)
		if distance < best_distance:
			best_distance = distance
			best_index = i
	if best_index < 0:
		status_message = "MOVE CLOSER TO A POWER CORE"
		return
	var item: Dictionary = drops[best_index]
	var power_id := int(item["power"])
	inventory[power_id] = mini(9, inventory[power_id] + 1)
	item["node"].queue_free()
	drops.remove_at(best_index)
	status_message = POWER_NAMES[power_id] + " STORED  //  TAP POWER"
	audio.play_pickup()

func _use_power() -> void:
	if paused or game_over or victory:
		return
	if inventory[selected_power] <= 0:
		status_message = "NO " + POWER_NAMES[selected_power] + " CORE"
		return
	inventory[selected_power] -= 1
	audio.play_power(selected_power)
	match selected_power:
		0:
			_activate_gravity_well()
		1:
			_activate_crimson_nova()
		2:
			_activate_violet_convergence()
		3:
			player.enable_shield(7.0)
			_spawn_shield_visual()
			status_message = "PRISM AEGIS  //  SHIELD ACTIVE"
		4:
			player.dash_time = 0.72
			player.dash_cooldown = 0.0
			player.invulnerable_time = 0.78
			_spawn_energy_burst(player.global_position, POWER_COLORS[4], 4.0)
			status_message = "FLUX STEP  //  PHASE TRACE"
		5:
			slow_field_time = 6.5
			var chrono_visual := _spawn_field_visual(player.global_position, POWER_COLORS[5], 13.0, 6.5)
			power_fields.append({"type": 5, "position": player.global_position, "radius": 13.0, "life": 6.5, "node": chrono_visual})
			status_message = "CHRONO FIELD  //  TIME DILATED"

func _activate_gravity_well() -> void:
	var pos := player.global_position
	var field := _spawn_field_visual(pos, POWER_COLORS[0], 10.5, 4.8)
	power_fields.append({"type": 0, "position": pos, "radius": 10.5, "life": 4.8, "node": field})
	status_message = "AZURE SINGULARITY  //  GRAVITY WELL"

func _activate_crimson_nova() -> void:
	var pos := player.global_position
	_spawn_nova_visual(pos, 13.0)
	for enemy in enemies:
		if is_instance_valid(enemy):
			var offset: Vector3 = enemy.global_position - pos
			offset.y = 0.0
			if offset.length() <= 13.0:
				enemy.take_damage(48.0)
				enemy.global_position += offset.normalized() * 4.0
	_spawn_energy_burst(pos, POWER_COLORS[1], 13.0)
	status_message = "CRIMSON NOVA  //  IMPACT RELEASED"

func _activate_violet_convergence() -> void:
	var target := _nearest_enemy()
	var direction := player.aim_direction
	if target:
		direction = target.global_position - player.global_position
		direction.y = 0.0
		direction = direction.normalized()
	_spawn_violet_charge(player.global_position + Vector3(0, 1.2, 0))
	_spawn_projectile(player.global_position + Vector3(0, 1.2, 0) + direction * 1.4, direction, POWER_COLORS[2], 18.0, 170.0, true, 1.12, 2, 9.0)
	_spawn_energy_burst(player.global_position, POWER_COLORS[2], 4.0)
	status_message = "VIOLET CONVERGENCE  //  CORE RELEASED"

func _spawn_violet_charge(pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Violet_Convergence_Charge"
	var heart := MeshInstance3D.new()
	heart.mesh = PlasmaFactory.sphere_mesh(1.0, 2.0, 48, 32)
	heart.material_override = PlasmaFactory.plasma(Color("#10051e"), Color("#b96aff"), Color("#ffffff"), 9.4, 17.2, 1.9)
	root.add_child(heart)
	for i in range(4):
		var orbit := Node3D.new()
		orbit.rotation = Vector3(deg_to_rad(24.0 + float(i) * 27.0), 0.0, deg_to_rad(float(i) * 39.0))
		root.add_child(orbit)
		var ring := MeshInstance3D.new()
		ring.mesh = PlasmaFactory.torus_mesh(1.25 + float(i) * 0.42, 0.05, 96, 10)
		ring.material_override = PlasmaFactory.circuit(Color("#fff7ff"), Color("#c17cff"), 7.0 + float(i) * 0.55, 1.6)
		orbit.add_child(ring)
		var fragment := MeshInstance3D.new()
		var fragment_mesh := PrismMesh.new()
		fragment_mesh.size = Vector3(0.22, 0.78, 0.22)
		fragment.mesh = fragment_mesh
		fragment.material_override = PlasmaFactory.plasma(Color("#160923"), Color("#d28aff"), Color("#ffffff"), 5.4, float(i) * 2.3, 1.8)
		fragment.position.x = 1.25 + float(i) * 0.42
		orbit.add_child(fragment)
		orbit.set_meta("orbit_speed", 0.8 + float(i) * 0.22)
	PlasmaFactory.add_glow_light(root, Color("#c17cff"), 3.8, 7.5, Vector3.ZERO)
	add_child(root)
	root.global_position = pos
	var tween := create_tween()
	tween.tween_property(root, "scale", Vector3.ONE * 1.18, 0.22)
	tween.tween_interval(0.18)
	tween.tween_property(root, "scale", Vector3.ONE * 0.15, 0.3)
	tween.tween_callback(root.queue_free)

func _spawn_nova_visual(pos: Vector3, radius: float) -> void:
	var root := Node3D.new()
	root.name = "Crimson_Nova_Impact"
	var heart := MeshInstance3D.new()
	heart.mesh = PlasmaFactory.sphere_mesh(0.92, 1.84, 40, 28)
	heart.material_override = PlasmaFactory.plasma(Color("#1b0308"), Color("#ff3d54"), Color("#fff2ee"), 8.8, 24.0, 2.0)
	root.add_child(heart)
	for i in range(3):
		var ring := MeshInstance3D.new()
		ring.mesh = PlasmaFactory.torus_mesh(1.0 + float(i) * 0.72, 0.075, 112, 10)
		ring.material_override = PlasmaFactory.circuit(Color("#fff4ed"), Color("#ff4658"), 8.5 - float(i) * 0.7, 1.8 + float(i) * 0.2)
		ring.position.y = float(i) * 0.12
		root.add_child(ring)
	for i in range(16):
		var angle := TAU * float(i) / 16.0
		var ray := MeshInstance3D.new()
		var ray_mesh := PrismMesh.new()
		ray_mesh.size = Vector3(0.22, randf_range(1.0, 2.0), 0.22)
		ray.mesh = ray_mesh
		ray.material_override = PlasmaFactory.plasma(Color("#18050b"), Color("#ff5362"), Color("#ffffff"), 5.2, float(i), 1.65)
		ray.position = Vector3(cos(angle) * 1.2, 0.3, sin(angle) * 1.2)
		ray.rotation.z = -cos(angle) * 0.9
		ray.rotation.x = sin(angle) * 0.9
		root.add_child(ray)
	PlasmaFactory.add_glow_light(root, Color("#ff485c"), 5.2, radius + 7.0, Vector3(0, 1.0, 0))
	add_child(root)
	root.global_position = pos + Vector3(0, 0.2, 0)
	var tween := create_tween()
	tween.tween_property(root, "scale", Vector3.ONE * radius / 2.2, 0.36)
	tween.tween_interval(0.12)
	tween.tween_property(root, "scale", Vector3.ONE * radius * 0.88, 0.28)
	tween.tween_callback(root.queue_free)

func _spawn_shield_visual() -> void:
	var shield := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.8
	sphere.height = 3.6
	sphere.radial_segments = 32
	sphere.rings = 20
	shield.mesh = sphere
	shield.material_override = PlasmaFactory.plasma(Color("#071636"), Color("#78aaff"), Color("#ffffff"), 3.5, 9.2, 1.7)
	player.add_child(shield)
	shield.position = Vector3(0, 1.1, 0)
	var tween := create_tween()
	tween.tween_property(shield, "scale", Vector3.ONE * 1.24, 0.55)
	tween.tween_interval(5.8)
	tween.tween_property(shield, "transparency", 1.0, 0.45)
	tween.tween_callback(shield.queue_free)

func _spawn_field_visual(pos: Vector3, color: Color, radius: float, duration: float) -> Node3D:
	var visual := Node3D.new()
	visual.name = "Energy_Field_" + color.to_html(false)
	for i in range(3):
		var orbit := Node3D.new()
		orbit.position.y = 0.08 + float(i) * 0.14
		orbit.rotation.x = deg_to_rad(float(i) * 32.0)
		orbit.set_meta("orbit_speed", 0.45 + float(i) * 0.22)
		visual.add_child(orbit)
		var ring := MeshInstance3D.new()
		ring.mesh = PlasmaFactory.torus_mesh(radius * (0.54 + float(i) * 0.17), 0.07 + float(i) * 0.012, 128, 10)
		ring.material_override = PlasmaFactory.circuit(color.lightened(0.38), color.darkened(0.52), 7.4 + float(i) * 0.65, 1.3 + float(i) * 0.2)
		orbit.add_child(ring)
		orbit.set_meta("orbit_speed", 0.45 + float(i) * 0.22)
	var core := MeshInstance3D.new()
	core.mesh = PlasmaFactory.sphere_mesh(0.78, 1.56, 40, 28)
	core.material_override = PlasmaFactory.plasma(Color("#020611"), color, Color("#ffffff"), 7.0, radius + duration, 1.6)
	core.position.y = 1.08
	visual.add_child(core)
	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var shard := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.2, 0.72, 0.2)
		shard.mesh = prism
		shard.material_override = PlasmaFactory.plasma(Color("#071026"), color, Color("#ffffff"), 4.8, float(i) * 1.9, 1.6)
		shard.position = Vector3(cos(angle) * radius * 0.52, 0.4 + sin(angle * 2.0) * 0.15, sin(angle) * radius * 0.52)
		shard.rotation.z = -cos(angle) * 0.28
		visual.add_child(shard)
	PlasmaFactory.add_glow_light(visual, color, 2.4, radius + 5.0, Vector3(0, 1.1, 0))
	add_child(visual)
	visual.global_position = pos + Vector3(0, 0.05, 0)
	visual.scale = Vector3.ONE * 0.58
	var tween := create_tween()
	tween.tween_property(visual, "scale", Vector3.ONE, minf(0.32, duration * 0.28))
	tween.tween_interval(maxf(0.0, duration - 0.7))
	tween.tween_property(visual, "scale", Vector3.ONE * 1.12, 0.35)
	tween.tween_callback(visual.queue_free)
	return visual

func _update_power_fields(delta: float) -> void:
	for i in range(power_fields.size() - 1, -1, -1):
		var field: Dictionary = power_fields[i]
		field["life"] = float(field["life"]) - delta
		if int(field["type"]) == 0:
			for enemy in enemies:
				if is_instance_valid(enemy):
					var offset: Vector3 = field["position"] - enemy.global_position
					offset.y = 0.0
					var distance := offset.length()
					if distance < float(field["radius"]) and distance > 0.2:
						enemy.global_position += offset.normalized() * (9.5 * delta)
						if distance < 2.0:
							enemy.take_damage(4.0 * delta)
		if field.has("node") and is_instance_valid(field["node"]):
			field["node"].rotate_y(delta * 0.72)
			for orbit in field["node"].get_children():
				if orbit.has_meta("orbit_speed"):
					orbit.rotate_y(delta * float(orbit.get_meta("orbit_speed")))
		if float(field["life"]) <= 0.0:
			_spawn_energy_burst(field["position"], POWER_COLORS[int(field["type"])], 5.0)
			power_fields.remove_at(i)
		else:
			power_fields[i] = field

func _apply_area_damage(pos: Vector3, radius: float, damage: float) -> void:
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.global_position.distance_to(pos) <= radius:
			enemy.take_damage(damage)

func _update_hud() -> void:
	if not hud or not player:
		return
	var boss_hp := 0.0
	var boss_max := 0.0
	var boss_name := ""
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.is_boss:
			boss_hp = enemy.health
			boss_max = enemy.max_health
			boss_name = EnemyCore.TYPE_NAMES[enemy.enemy_kind]
			break
	hud.set_state({"hp": player.health, "energy": player.energy, "score": score, "wave": wave, "room": room_index, "room_name": ROOM_NAMES[room_index], "inventory": inventory, "selected_slot": selected_power, "status": status_message, "paused": paused, "game_over": game_over, "victory": victory, "boss_hp": boss_hp, "boss_max": boss_max, "boss_name": boss_name})

func on_player_dash() -> void:
	audio.play_dash()

func on_player_hit() -> void:
	audio.play_hit()

func _load_progress() -> void:
	if save_config.load(SAVE_PATH) == OK:
		high_score = int(save_config.get_value("progress", "high_score", 0))
		best_wave = int(save_config.get_value("progress", "best_wave", 0))
		saved_music_enabled = bool(save_config.get_value("settings", "music_enabled", true))
		saved_sfx_enabled = bool(save_config.get_value("settings", "sfx_enabled", true))

func _save_settings() -> void:
	save_config.set_value("settings", "music_enabled", audio.music_enabled if audio else saved_music_enabled)
	save_config.set_value("settings", "sfx_enabled", audio.sfx_enabled if audio else saved_sfx_enabled)
	save_config.save(SAVE_PATH)

func _save_progress() -> void:
	high_score = maxi(high_score, score)
	save_config.set_value("progress", "high_score", high_score)
	save_config.set_value("progress", "best_wave", best_wave)
	_save_settings()

func debug_snapshot() -> Dictionary:
	return {"rooms": arena.room_centers.size() if arena else 0, "wave": wave, "room": room_index, "enemy_types": 8, "power_types": inventory.size(), "enemies": enemies.size(), "paused": paused, "health": player.health if player else 0.0}
