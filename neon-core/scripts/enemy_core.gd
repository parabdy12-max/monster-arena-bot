extends Node3D
class_name EnemyCore

signal defeated(enemy: EnemyCore, enemy_kind: int, is_boss: bool)

const TYPE_NAMES := ["Wisp Runner", "Bastion Brute", "Siphon Leech", "Arc Sentry", "Prism Splitter", "Phase Stalker", "Rift Sapper", "Choir Oracle"]
const COLORS := [Color("#28eaff"), Color("#ff884d"), Color("#e85cff"), Color("#ffd15f"), Color("#68ffb7"), Color("#a58aff"), Color("#ff4e8c"), Color("#7f9dff")]

var enemy_kind := 0
var is_boss := false
var is_elite := false
var health := 26.0
var max_health := 26.0
var speed := 4.0
var contact_damage := 7.0
var attack_timer := 1.8
var phase_timer := 0.0
var blink_timer := 0.0
var target: Node3D
var game_ref: Node
var core_material: ShaderMaterial
var visual_root: Node3D
var body: MeshInstance3D
var boss_bar_phase := 0

func configure(game: Node, player: Node3D, kind: int, boss: bool = false, elite: bool = false) -> void:
	game_ref = game
	target = player
	enemy_kind = clampi(kind, 0, 7)
	is_boss = boss
	is_elite = elite
	health = 820.0 if boss else (105.0 if elite else 32.0 + float(enemy_kind) * 7.0)
	max_health = health
	speed = [6.8, 2.8, 4.1, 0.0, 4.3, 6.2, 3.8, 2.5][enemy_kind] * (0.88 if boss else 1.0)
	contact_damage = [6.0, 16.0, 9.0, 8.0, 7.0, 10.0, 10.0, 4.0][enemy_kind] * (1.8 if boss else 1.0)
	attack_timer = randf_range(1.1, 2.7)
	_build_visual()

func _build_visual() -> void:
	visual_root = Node3D.new()
	visual_root.name = "Procedural_Entity"
	add_child(visual_root)
	var tint: Color = COLORS[enemy_kind]
	var energy := 8.8 if is_boss else (6.5 if is_elite else 5.0)
	core_material = PlasmaFactory.plasma(Color("#030817"), tint, Color("#ffffff"), energy, float(enemy_kind) * 3.7, 0.9 + float(enemy_kind) * 0.08)
	body = MeshInstance3D.new()
	body.name = "Plasma_Silhouette"
	body.mesh = _body_mesh()
	body.material_override = core_material
	body.position.y = 1.0
	visual_root.add_child(body)
	_add_archetype_details(tint)
	var armor := MeshInstance3D.new()
	var armor_mesh := TorusMesh.new()
	armor_mesh.inner_radius = 1.85 if is_boss else 0.72
	armor_mesh.outer_radius = 2.04 if is_boss else 0.84
	armor_mesh.rings = 64
	armor_mesh.ring_segments = 10
	armor.mesh = armor_mesh
	armor.material_override = PlasmaFactory.standard_metal(Color("#111b31"), 0.9, 0.21)
	armor.position.y = 1.0
	armor.rotation.x = deg_to_rad(23.0)
	visual_root.add_child(armor)
	for i in range(2 if not is_boss else 5):
		var orbit := Node3D.new()
		orbit.position.y = 1.0
		orbit.rotation.x = deg_to_rad(35.0 + float(i) * 31.0)
		visual_root.add_child(orbit)
		var ring := MeshInstance3D.new()
		ring.mesh = PlasmaFactory.torus_mesh(1.0 + float(i) * (0.18 if not is_boss else 0.26), 0.045, 72, 8)
		ring.material_override = PlasmaFactory.circuit(tint.lightened(0.3), tint.darkened(0.55), 4.5 + (2.0 if is_boss else 0.0), 0.75)
		orbit.add_child(ring)
		var shard := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.28, 0.55, 0.28) if not is_boss else Vector3(0.52, 1.05, 0.52)
		shard.mesh = prism
		shard.material_override = PlasmaFactory.plasma(Color("#050b1a"), tint, Color("#ffffff"), 4.0, float(i) * 2.1, 1.0)
		shard.position.x = 1.0 + float(i) * (0.18 if not is_boss else 0.26)
		orbit.add_child(shard)
		orbit.set_meta("orbit_speed", 0.45 + float(i) * 0.12)
	PlasmaFactory.add_glow_light(visual_root, tint, 2.6 if not is_boss else 7.2, 5.5 if not is_boss else 12.0, Vector3(0, 1.0, 0))

func _add_archetype_details(tint: Color) -> void:
	match enemy_kind:
		0:
			for side in [-1.0, 1.0]:
				var wing := MeshInstance3D.new()
				var wing_mesh := PrismMesh.new()
				wing_mesh.size = Vector3(0.38, 1.25, 0.48)
				wing.mesh = wing_mesh
				wing.material_override = PlasmaFactory.plasma(Color("#061020"), tint, Color("#ffffff"), 4.8, side + 2.0, 1.6)
				wing.position = Vector3(side * 0.9, 1.18, 0.0)
				wing.rotation.z = -side * 0.42
				visual_root.add_child(wing)
		1:
			for side in [-1.0, 1.0]:
				for front in [-1.0, 1.0]:
					var plate := MeshInstance3D.new()
					var plate_mesh := BoxMesh.new()
					plate_mesh.size = Vector3(0.62, 0.48, 0.22)
					plate.mesh = plate_mesh
					plate.material_override = PlasmaFactory.standard_metal(Color("#18283a"), 0.96, 0.17)
					plate.position = Vector3(side * 0.82, 1.3, front * 0.62)
					plate.rotation.z = -side * 0.12
					visual_root.add_child(plate)
					var plate_edge := MeshInstance3D.new()
					var edge_mesh := BoxMesh.new()
					edge_mesh.size = Vector3(0.5, 0.045, 0.035)
					plate_edge.mesh = edge_mesh
					plate_edge.material_override = PlasmaFactory.circuit(Color("#ffffff"), tint, 4.5, 0.55)
					plate_edge.position = plate.position + Vector3(0, 0.25, front * 0.13)
					visual_root.add_child(plate_edge)
		2:
			for i in range(6):
				var angle := TAU * float(i) / 6.0
				var tentacle := MeshInstance3D.new()
				var tentacle_mesh := CylinderMesh.new()
				tentacle_mesh.top_radius = 0.045
				tentacle_mesh.bottom_radius = 0.13
				tentacle_mesh.height = 1.55
				tentacle_mesh.radial_segments = 8
				tentacle.mesh = tentacle_mesh
				tentacle.material_override = PlasmaFactory.plasma(Color("#071026"), tint, Color("#ffffff"), 3.3, float(i), 1.4)
				tentacle.position = Vector3(cos(angle) * 0.84, 0.62, sin(angle) * 0.84)
				tentacle.rotation.z = cos(angle) * 0.68
				tentacle.rotation.x = sin(angle) * 0.68
				visual_root.add_child(tentacle)
		3:
			for i in range(3):
				var angle := TAU * float(i) / 3.0
				var barrel := MeshInstance3D.new()
				var barrel_mesh := CylinderMesh.new()
				barrel_mesh.top_radius = 0.12
				barrel_mesh.bottom_radius = 0.23
				barrel_mesh.height = 1.28
				barrel_mesh.radial_segments = 8
				barrel.mesh = barrel_mesh
				barrel.material_override = PlasmaFactory.standard_metal(Color("#18263a"), 0.94, 0.18)
				barrel.position = Vector3(cos(angle) * 0.76, 1.38, sin(angle) * 0.76)
				barrel.rotation.z = -cos(angle) * 0.38
				barrel.rotation.x = sin(angle) * 0.38
				visual_root.add_child(barrel)
				var muzzle := MeshInstance3D.new()
				muzzle.mesh = PlasmaFactory.torus_mesh(0.17, 0.035, 28, 8)
				muzzle.material_override = PlasmaFactory.circuit(Color("#ffffff"), tint, 5.6, 1.5)
				muzzle.position = barrel.position + Vector3(cos(angle) * 0.5, 0.55, sin(angle) * 0.5)
				visual_root.add_child(muzzle)
		4:
			for i in range(7):
				var angle := TAU * float(i) / 7.0
				var shard := MeshInstance3D.new()
				var shard_mesh := PrismMesh.new()
				shard_mesh.size = Vector3(0.28, 0.82, 0.28)
				shard.mesh = shard_mesh
				shard.material_override = PlasmaFactory.plasma(Color("#061020"), tint.lightened(0.18), Color("#ffffff"), 5.0, float(i) * 1.3, 1.2)
				shard.position = Vector3(cos(angle) * 1.08, 1.0 + sin(angle * 2.0) * 0.22, sin(angle) * 1.08)
				shard.rotation.z = -cos(angle) * 0.32
				visual_root.add_child(shard)
		5:
			for side in [-1.0, 1.0]:
				var afterimage := MeshInstance3D.new()
				afterimage.mesh = _body_mesh()
				var after_mat := PlasmaFactory.plasma(Color("#07142b"), tint.lightened(0.2), Color("#ffffff"), 2.6, side + 5.0, 1.7)
				afterimage.material_override = after_mat
				afterimage.position = Vector3(side * 0.92, 0.92, -0.22)
				afterimage.scale = Vector3.ONE * 0.68
				afterimage.transparency = 0.62
				visual_root.add_child(afterimage)
		6:
			for i in range(8):
				var angle := TAU * float(i) / 8.0
				var mine_spike := MeshInstance3D.new()
				var spike_mesh := PrismMesh.new()
				spike_mesh.size = Vector3(0.24, 0.92, 0.24)
				mine_spike.mesh = spike_mesh
				mine_spike.material_override = PlasmaFactory.plasma(Color("#1b0717"), tint, Color("#ffffff"), 4.4, float(i) * 0.7, 1.8)
				mine_spike.position = Vector3(cos(angle) * 0.98, 0.95, sin(angle) * 0.98)
				mine_spike.rotation.z = -cos(angle) * 0.44
				visual_root.add_child(mine_spike)
		7:
			for i in range(3):
				var halo := MeshInstance3D.new()
				halo.mesh = PlasmaFactory.torus_mesh(1.05 + float(i) * 0.35, 0.052, 96, 9)
				halo.material_override = PlasmaFactory.circuit(Color("#f7ffff"), tint, 5.8 + float(i) * 0.8, 0.65 + float(i) * 0.2)
				halo.position.y = 1.0 + float(i) * 0.24
				halo.rotation.x = deg_to_rad(38.0 + float(i) * 38.0)
				halo.rotation.z = deg_to_rad(float(i) * 27.0)
				visual_root.add_child(halo)
				var glyph := MeshInstance3D.new()
				var glyph_mesh := PrismMesh.new()
				glyph_mesh.size = Vector3(0.33, 0.88, 0.33)
				glyph.mesh = glyph_mesh
				glyph.material_override = PlasmaFactory.plasma(Color("#060d22"), tint, Color("#ffffff"), 5.1, float(i) * 3.0, 1.0)
				glyph.position = Vector3(cos(float(i) * TAU / 3.0) * 1.58, 1.0, sin(float(i) * TAU / 3.0) * 1.58)
				visual_root.add_child(glyph)

func _body_mesh() -> Mesh:
	if is_boss:
		var mesh := SphereMesh.new()
		mesh.radius = 2.05
		mesh.height = 4.1
		mesh.radial_segments = 48
		mesh.rings = 32
		return mesh
	match enemy_kind:
		0:
			return PlasmaFactory.sphere_mesh(0.72, 1.44, 32, 20)
		1:
			var box := BoxMesh.new()
			box.size = Vector3(1.85, 1.9, 1.85)
			return box
		2:
			return PlasmaFactory.sphere_mesh(0.88, 1.4, 28, 20)
		3:
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.62
			cylinder.bottom_radius = 0.98
			cylinder.height = 1.8
			cylinder.radial_segments = 8
			return cylinder
		4:
			var prism := PrismMesh.new()
			prism.size = Vector3(1.35, 1.7, 1.35)
			return prism
		5:
			var capsule := CapsuleMesh.new()
			capsule.radius = 0.62
			capsule.height = 1.9
			capsule.radial_segments = 24
			return capsule
		6:
			var cube := BoxMesh.new()
			cube.size = Vector3(1.35, 0.72, 1.35)
			return cube
		_:
			return PlasmaFactory.sphere_mesh(0.82, 1.64, 32, 24)

func _process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	attack_timer -= delta
	phase_timer += delta
	blink_timer = maxf(0.0, blink_timer - delta)
	visual_root.rotation.y += delta * (0.55 if not is_boss else 0.95)
	for child in visual_root.get_children():
		if child.has_meta("orbit_speed"):
			child.rotate_y(delta * float(child.get_meta("orbit_speed")))
	var to_player: Vector3 = target.global_position - global_position
	to_player.y = 0.0
	var distance := to_player.length()
	var direction := to_player.normalized() if distance > 0.01 else Vector3.ZERO
	var desired := Vector3.ZERO
	var slow_factor := 0.48 if game_ref and float(game_ref.get("slow_field_time")) > 0.0 else 1.0
	if is_boss:
		desired = direction * (speed * 0.7 if distance > 7.0 else -speed * 0.25)
		_boss_attack(direction)
	else:
		match enemy_kind:
			0:
				desired = direction * speed + Vector3(-direction.z, 0, direction.x) * sin(phase_timer * 2.3) * 0.9
			1:
				desired = direction * speed
				if attack_timer <= 0.0 and distance < 5.5:
					attack_timer = 3.0
					game_ref.call("enemy_ground_pulse", global_position, contact_damage * 1.4, COLORS[enemy_kind])
			2:
				var tangent := Vector3(-direction.z, 0, direction.x)
				desired = direction * (1.4 if distance > 5.0 else -1.6) + tangent * 3.1
				if attack_timer <= 0.0 and distance < 3.2:
					attack_timer = 2.6
					game_ref.call("enemy_drain", 8.0)
			3:
				desired = -direction * (speed * 0.8) if distance < 8.0 else direction * 0.4
				if attack_timer <= 0.0:
					attack_timer = 2.25
					_fire_pattern(direction, 1)
			4:
				desired = direction * speed
			5:
				desired = direction * speed * 0.78
				if attack_timer <= 0.0:
					attack_timer = 4.4
					blink_timer = 0.35
					game_ref.call("spawn_telegraph", global_position, COLORS[enemy_kind], 1.2)
					await get_tree().create_timer(0.38).timeout
					if is_inside_tree() and is_instance_valid(target):
						global_position = target.global_position + Vector3(randf_range(-4.5, 4.5), 0.0, randf_range(-4.5, 4.5))
			6:
				desired = direction * speed * 0.65
				if attack_timer <= 0.0:
					attack_timer = 3.6
					game_ref.call("spawn_hazard", global_position, COLORS[enemy_kind])
			7:
				desired = -direction * (speed * 0.65) if distance < 8.0 else direction * 0.35
				if attack_timer <= 0.0:
					attack_timer = 3.0
					game_ref.call("heal_nearby_enemies", global_position, 4.5, 12.0)
	if enemy_kind != 3 and distance < 1.75 and not is_boss:
		game_ref.call("enemy_contact", contact_damage)
	if enemy_kind == 3 and distance < 1.35:
		game_ref.call("enemy_contact", contact_damage * 0.65)
	desired.y = 0.0
	global_position += desired * slow_factor * delta
	global_position.y = 0.0
	body.rotation.z = sin(phase_timer * 1.35) * 0.12
	body.rotation.y += delta * (1.65 if is_boss else (1.0 if enemy_kind % 2 == 0 else -1.0)) * 0.45
	body.scale = Vector3.ONE * (0.65 + sin(phase_timer * 38.0) * 0.12) if blink_timer > 0.0 else Vector3.ONE

func _boss_attack(direction: Vector3) -> void:
	var phase := 0
	if health < max_health * 0.66:
		phase = 1
	if health < max_health * 0.32:
		phase = 2
	if attack_timer > 0.0:
		return
	boss_bar_phase = phase
	attack_timer = [2.4, 1.7, 1.15][phase]
	match phase:
		0:
			game_ref.call("enemy_ground_pulse", global_position, 18.0, Color("#35eaff"), 8.8)
		1:
			_fire_pattern(direction, 3)
			game_ref.call("spawn_boss_minions", global_position, 2)
		2:
			_fire_pattern(direction, 7)
			game_ref.call("enemy_ground_pulse", global_position, 26.0, Color("#e38aff"), 12.0)

func _fire_pattern(direction: Vector3, count: int) -> void:
	if count <= 1:
		game_ref.call("spawn_enemy_orb", global_position + Vector3(0, 1.2, 0), direction, COLORS[enemy_kind], 8.0 if not is_boss else 11.0, contact_damage)
		return
	for i in range(count):
		var angle := TAU * float(i) / float(count)
		var spread := Vector3(direction.x * cos(angle) - direction.z * sin(angle), 0.0, direction.x * sin(angle) + direction.z * cos(angle))
		game_ref.call("spawn_enemy_orb", global_position + Vector3(0, 1.0, 0), spread, COLORS[enemy_kind], 7.0 + float(boss_bar_phase), contact_damage * 0.8)

func take_damage(amount: float) -> void:
	health = maxf(0.0, health - amount)
	if core_material:
		core_material.set_shader_parameter("energy", 12.0)
		core_material.set_shader_parameter("flow_speed", 2.4)
	if health <= 0.0:
		defeated.emit(self, enemy_kind, is_boss)
		queue_free()

func heal(amount: float) -> void:
	health = minf(max_health, health + amount)
