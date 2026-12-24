extends Node3D
class_name PlayerCore

signal health_changed(value: float)
signal energy_changed(value: float)
signal player_died

var game_ref: Node
var health := 100.0
var max_health := 100.0
var energy := 100.0
var max_energy := 100.0
var shield_time := 0.0
var dash_time := 0.0
var dash_cooldown := 0.0
var invulnerable_time := 0.0
var move_speed := 10.6
var dash_speed := 27.0
var aim_direction := Vector3.FORWARD
var velocity := Vector3.ZERO
var is_dashing := false
var core: MeshInstance3D
var core_material: ShaderMaterial
var orbit_rigs: Array[Node3D] = []
var trail_timer := 0.0
var trail_nodes: Array[MeshInstance3D] = []

func initialize(owner: Node) -> void:
	game_ref = owner
	_build_visual()

func _build_visual() -> void:
	core_material = PlasmaFactory.plasma(Color("#041129"), Color("#27dcff"), Color("#ffffff"), 7.8, 1.37, 1.18)
	core = MeshInstance3D.new()
	core.name = "Living_Plasma_Core"
	core.mesh = PlasmaFactory.sphere_mesh(0.78, 1.56, 48, 32)
	core.material_override = core_material
	core.position.y = 1.08
	add_child(core)

	var inner := MeshInstance3D.new()
	inner.name = "White_Hot_Heart"
	inner.mesh = PlasmaFactory.sphere_mesh(0.27, 0.54, 32, 24)
	inner.material_override = PlasmaFactory.emissive(Color("#d8fbff"), 7.5)
	inner.position = Vector3(0, 1.12, 0)
	add_child(inner)

	for i in range(3):
		var rig := Node3D.new()
		rig.name = "Orbit_Rig_%d" % i
		rig.position.y = 1.08
		rig.rotation = Vector3(deg_to_rad(30.0 + float(i) * 28.0), 0, deg_to_rad(35.0 + float(i) * 42.0))
		add_child(rig)
		orbit_rigs.append(rig)

		var ring := MeshInstance3D.new()
		ring.mesh = PlasmaFactory.torus_mesh(1.1 + float(i) * 0.22, 0.035 + float(i) * 0.008, 96, 8)
		var tint: Color = [Color("#61f5ff"), Color("#6a8fff"), Color("#d28aff")][i]
		ring.material_override = PlasmaFactory.circuit(tint, tint.darkened(0.55), 4.3 + float(i) * 0.8, 0.75)
		rig.add_child(ring)

		var satellite := MeshInstance3D.new()
		satellite.mesh = PlasmaFactory.sphere_mesh(0.13 + float(i) * 0.025, 0.28, 16, 12)
		satellite.material_override = PlasmaFactory.plasma(Color("#06102b"), tint, Color("#ffffff"), 4.0, float(i) * 2.6, 1.5)
		satellite.position = Vector3(1.1 + float(i) * 0.22, 0, 0)
		rig.add_child(satellite)

	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.76
	base_mesh.bottom_radius = 0.92
	base_mesh.height = 0.16
	base_mesh.radial_segments = 48
	base.mesh = base_mesh
	base.material_override = PlasmaFactory.standard_metal(Color("#101d35"), 0.88, 0.22)
	base.position.y = 0.18
	add_child(base)

	var halo := MeshInstance3D.new()
	halo.mesh = PlasmaFactory.torus_mesh(0.85, 0.045, 96, 10)
	halo.material_override = PlasmaFactory.circuit(Color("#e1ffff"), Color("#1a80ca"), 5.4, 1.25)
	halo.position.y = 0.28
	add_child(halo)

	PlasmaFactory.add_glow_light(self, Color("#23dfff"), 3.6, 7.5, Vector3(0, 1.5, 0))

func update_motion(delta: float, move_input: Vector2, aim_input: Vector2, dash_pressed: bool) -> void:
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	dash_time = maxf(0.0, dash_time - delta)
	invulnerable_time = maxf(0.0, invulnerable_time - delta)
	shield_time = maxf(0.0, shield_time - delta)
	var move_dir := Vector3(move_input.x, 0.0, move_input.y)
	if move_dir.length_squared() > 1.0:
		move_dir = move_dir.normalized()
	if aim_input.length_squared() > 0.08:
		aim_direction = Vector3(aim_input.x, 0.0, aim_input.y).normalized()
	elif move_dir.length_squared() > 0.04:
		aim_direction = move_dir.normalized()

	if dash_pressed and dash_cooldown <= 0.0:
		dash_time = 0.22
		dash_cooldown = 1.12
		invulnerable_time = 0.32
		if move_dir.length_squared() > 0.04:
			aim_direction = move_dir.normalized()
		if game_ref:
			game_ref.call("on_player_dash")

	is_dashing = dash_time > 0.0
	var speed := dash_speed if is_dashing else move_speed
	if is_dashing:
		velocity = aim_direction * speed
	else:
		velocity = move_dir * speed
	global_position += velocity * delta
	global_position.y = 0.0
	global_position.x = clampf(global_position.x, -70.0, 70.0)
	global_position.z = clampf(global_position.z, -70.0, 70.0)

	trail_timer -= delta
	if is_dashing and trail_timer <= 0.0:
		trail_timer = 0.035
		_spawn_trail()
	_update_visual(delta)

func _update_visual(delta: float) -> void:
	core.rotation.y += delta * (2.4 if is_dashing else 0.7)
	core.scale = Vector3.ONE * (1.0 + sin(Time.get_ticks_msec() * 0.0032) * 0.035)
	for i in range(orbit_rigs.size()):
		var rig := orbit_rigs[i]
		rig.rotate_y(delta * (0.7 + float(i) * 0.32) * (-1.0 if i == 1 else 1.0))
		rig.rotate_x(delta * (0.15 + float(i) * 0.09))
		if is_dashing:
			rig.scale = Vector3.ONE * 1.12
		else:
			rig.scale = Vector3.ONE
	if is_dashing:
		core_material.set_shader_parameter("energy", 13.0)
	else:
		core_material.set_shader_parameter("energy", 7.8)
	if shield_time > 0.0:
		core_material.set_shader_parameter("plasma_color", Color("#7d9dff"))
	else:
		core_material.set_shader_parameter("plasma_color", Color("#27dcff"))

func _spawn_trail() -> void:
	var ghost := MeshInstance3D.new()
	ghost.mesh = PlasmaFactory.sphere_mesh(0.56, 1.12, 20, 14)
	var mat := PlasmaFactory.emissive(Color("#4feaff"), 1.1)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.22
	ghost.material_override = mat
	ghost.position = Vector3(0, 1.0, 0)
	add_child(ghost)
	trail_nodes.append(ghost)
	if trail_nodes.size() > 7:
		trail_nodes.pop_front().queue_free()
	var timer := get_tree().create_timer(0.22)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(ghost):
			trail_nodes.erase(ghost)
			ghost.queue_free()
	)

func take_damage(amount: float) -> void:
	if invulnerable_time > 0.0 or shield_time > 0.0:
		return
	health = maxf(0.0, health - amount)
	invulnerable_time = 0.42
	health_changed.emit(health)
	if core_material:
		core_material.set_shader_parameter("energy", 14.0)
		if game_ref:
			game_ref.call("on_player_hit")
	if health <= 0.0:
		player_died.emit()

func heal(amount: float) -> void:
	health = minf(max_health, health + amount)
	health_changed.emit(health)

func add_energy(amount: float) -> void:
	energy = clampf(energy + amount, 0.0, max_energy)
	energy_changed.emit(energy)

func spend_energy(amount: float) -> bool:
	if energy < amount:
		return false
	energy -= amount
	energy_changed.emit(energy)
	return true

func enable_shield(duration: float) -> void:
	shield_time = maxf(shield_time, duration)

func reset_player() -> void:
	health = max_health
	energy = max_energy
	shield_time = 0.0
	dash_cooldown = 0.0
	invulnerable_time = 1.0
	health_changed.emit(health)
	energy_changed.emit(energy)
