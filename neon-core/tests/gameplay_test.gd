extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	# A dropped core must enter the inventory when the player is in pickup range.
	main._drop_power(main.player.global_position, 2)
	main._pickup_nearest_drop()
	if int(main.inventory[2]) != 1:
		push_error("GAMEPLAY: pickup did not update inventory")
		quit(1)
		return

	# Using a stored core must consume exactly one charge and create the effect.
	main.selected_power = 2
	main._use_power()
	if int(main.inventory[2]) != 0:
		push_error("GAMEPLAY: power use did not consume inventory")
		quit(1)
		return
	if main.projectiles.is_empty():
		push_error("GAMEPLAY: violet convergence did not create its projectile")
		quit(1)
		return

	# Pause must stop the run and resume cleanly.
	main._toggle_pause()
	if not main.paused or not main.get_tree().paused:
		push_error("GAMEPLAY: pause did not freeze the game tree")
		quit(1)
		return
	main._toggle_pause()
	if main.paused or main.get_tree().paused:
		push_error("GAMEPLAY: resume did not clear pause")
		quit(1)
		return

	# Enemy damage must emit defeat and remove the entity after a frame.
	var enemy = main._spawn_enemy(0, false, false, main.player.global_position + Vector3(3, 0, 0))
	enemy.take_damage(enemy.health + 1.0)
	await process_frame
	await process_frame
	var found_alive := false
	for current in main.enemies:
		if is_instance_valid(current) and current == enemy:
			found_alive = true
	if found_alive:
		push_error("GAMEPLAY: defeated enemy remained active")
		quit(1)
		return

	# Exercise all six procedural powers and verify each consumes one stored charge.
	for power_id in range(6):
		main.inventory[power_id] = 1
		main.selected_power = power_id
		main._use_power()
		if int(main.inventory[power_id]) != 0:
			push_error("GAMEPLAY: power %d was not consumed" % power_id)
			quit(1)
			return
		match power_id:
			0:
				if main.power_fields.is_empty():
					push_error("GAMEPLAY: Azure gravity field was not created")
					quit(1)
					return
			2:
				if main.projectiles.is_empty():
					push_error("GAMEPLAY: Violet convergence projectile missing")
					quit(1)
					return
			3:
				if main.player.shield_time <= 0.0:
					push_error("GAMEPLAY: Aegis shield did not activate")
					quit(1)
					return
			4:
				if main.player.dash_time <= 0.0:
					push_error("GAMEPLAY: Flux Step did not activate")
					quit(1)
					return
			5:
				if main.slow_field_time <= 0.0:
					push_error("GAMEPLAY: Chrono Field did not activate")
					quit(1)
					return

	var boss: EnemyCore = main._spawn_enemy(7, true, false, main.player.global_position + Vector3(6, 0, 0))
	main._update_hud()
	if main.hud.boss_max <= 0.0 or main.hud.boss_name.is_empty():
		push_error("GAMEPLAY: boss HUD was not populated")
		quit(1)
		return
	var boss_health_before: float = boss.health

	# The Crimson Nova must visibly affect the boss health value.
	main._activate_crimson_nova()
	if boss.health >= boss_health_before:
		push_error("GAMEPLAY: Crimson Nova did not reduce boss health")
		quit(1)
		return

	# A gravity field must pull an enemy toward its center.
	var gravity_probe: EnemyCore = main._spawn_enemy(0, false, false, main.player.global_position + Vector3(6, 0, 0))
	var gravity_start: float = gravity_probe.global_position.distance_to(main.player.global_position)
	main._activate_gravity_well()
	main._update_power_fields(0.1)
	if gravity_probe.global_position.distance_to(main.player.global_position) >= gravity_start:
		push_error("GAMEPLAY: Azure Singularity did not pull an enemy")
		quit(1)
		return

	var schedule_total := 0
	for count in main.ROOM_WAVES:
		schedule_total += count
	if schedule_total != 15:
		push_error("GAMEPLAY: room schedule does not contain 15 waves")
		quit(1)
		return

	var touch: TouchHUD = main.get("hud") as TouchHUD
	touch.move_vector = Vector2(0.8, 0.2)
	touch.fire_down = true
	touch.dash_just_pressed = true
	var touch_frame: Dictionary = touch.consume_frame_inputs()
	if not bool(touch_frame.get("dash", false)) or touch.move_vector.length() < 0.5 or not touch.fire_down:
		push_error("GAMEPLAY: simultaneous mobile movement/fire/dash state failed")
		quit(1)
		return

	main._on_player_died()
	if not main.get_tree().paused or not main.hud.game_over:
		push_error("GAMEPLAY: game-over did not freeze the arena")
		quit(1)
		return
	if touch._classify(Vector2(400, 300)) != "restart":
		push_error("GAMEPLAY: restart touch target was not available")
		quit(1)
		return
	main.get_tree().paused = false

	print("GAMEPLAY PASS: pickup/use, six powers, boss HUD/damage, gravity field, pause/resume, game-over/restart, 15-wave schedule, mobile input")
	main.queue_free()
	await process_frame
	quit(0)
