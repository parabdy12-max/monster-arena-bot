extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("SMOKE: main scene could not be loaded")
		quit(1)
		return
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	if not main.has_method("debug_snapshot"):
		push_error("SMOKE: debug snapshot missing")
		quit(1)
		return
	var snapshot: Dictionary = main.debug_snapshot()
	if int(snapshot.get("rooms", 0)) != 9:
		push_error("SMOKE: expected nine connected rooms")
		quit(1)
		return
	if int(snapshot.get("enemy_types", 0)) != 8:
		push_error("SMOKE: expected eight enemy archetypes")
		quit(1)
		return
	if int(snapshot.get("power_types", 0)) != 6:
		push_error("SMOKE: expected six power types")
		quit(1)
		return
	if int(snapshot.get("wave", 0)) != 1:
		push_error("SMOKE: first wave did not start")
		quit(1)
		return
	print("SMOKE PASS: scene boot, 9 rooms, 8 enemy types, 6 powers, wave 1")
	main.queue_free()
	await process_frame
	quit(0)
