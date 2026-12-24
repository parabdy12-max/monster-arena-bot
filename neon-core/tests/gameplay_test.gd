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
	if not main.paused:
		push_error("GAMEPLAY: pause did not engage")
		quit(1)
		return
	main._toggle_pause()
	if main.paused:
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

	print("GAMEPLAY PASS: power pickup/use, pause/resume, enemy defeat")
	main.queue_free()
	await process_frame
	quit(0)
