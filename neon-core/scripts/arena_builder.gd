extends Node3D
class_name ArenaBuilder

const ROOM_SIZE := 36.0
const ROOM_STEP := 48.0
const ROUTE_COORDS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(1, 0), Vector2i(0, 0), Vector2i(-1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)
]
const ZONE_COLORS: Array[Color] = [
	Color("#23ddff"), Color("#ff693e"), Color("#b56cff")
]

var room_centers: Array[Vector3] = []
var room_nodes: Array[Node3D] = []
var room_ambience: Array[OmniLight3D] = []
var active_room := 0
var reactor_rigs: Array[Node3D] = []

func _process(delta: float) -> void:
	for rig in reactor_rigs:
		if is_instance_valid(rig):
			rig.rotate_y(delta * float(rig.get_meta("rotation_speed", 0.12)))

func build() -> void:
	for i in range(9):
		var coord := ROUTE_COORDS[i]
		var center := Vector3(float(coord.x) * ROOM_STEP, 0.0, float(coord.y) * ROOM_STEP)
		room_centers.append(center)
		var room := Node3D.new()
		room.name = "Room_%02d" % (i + 1)
		room.position = center
		add_child(room)
		room_nodes.append(room)
		_build_room(room, i)
	_build_corridors()

func _build_room(room: Node3D, index: int) -> void:
	var zone := int(index / 3)
	var accent: Color = ZONE_COLORS[zone]
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(ROOM_SIZE, ROOM_SIZE)
	plane.subdivide_width = 16
	plane.subdivide_depth = 16
	floor.mesh = plane
	floor.material_override = PlasmaFactory.floor_material(Color("#050913"), accent)
	floor.position.y = -0.22
	room.add_child(floor)

	var underlay := MeshInstance3D.new()
	var under_mesh := CylinderMesh.new()
	under_mesh.top_radius = 18.4
	under_mesh.bottom_radius = 18.8
	under_mesh.height = 0.34
	under_mesh.radial_segments = 96
	underlay.mesh = under_mesh
	underlay.material_override = PlasmaFactory.standard_metal(Color("#091326"), 0.92, 0.24)
	underlay.position.y = -0.42
	room.add_child(underlay)

	_add_floor_circuits(room, accent, index)
	_add_reactor(room, accent, index)
	_add_pylons(room, accent, index)
	_add_arches(room, accent, index)
	_add_perimeter_panels(room, accent)
	_add_sector_details(room, zone, accent, index)

	var ambience := PlasmaFactory.add_glow_light(room, accent, 0.72, 15.0, Vector3(0, 3.0, 0))
	room_ambience.append(ambience)

func _add_floor_circuits(parent: Node3D, accent: Color, index: int) -> void:
	# Thick raised neon conduits: the floor stays dark while the actual circuit geometry carries the light.
	for i in range(5):
		var radius := 4.8 + float(i) * 2.85
		var ring := MeshInstance3D.new()
		ring.name = "Flux_Circuit_%d" % i
		var thickness := 0.16 if i == 0 or i == 4 else 0.125
		ring.mesh = PlasmaFactory.torus_mesh(radius, thickness, 144, 14)
		ring.material_override = PlasmaFactory.circuit(accent.lightened(0.42), accent.darkened(0.28), 6.2 + float(i) * 0.72, 0.56 + float(i) * 0.15)
		ring.position = Vector3(0, 0.09 + float(i) * 0.014, 0)
		parent.add_child(ring)

	# Radial energy bridges connect the orbit bands without turning the whole floor into a light source.
	for i in range(16):
		var angle := TAU * float(i) / 16.0
		var rail := MeshInstance3D.new()
		rail.name = "Radial_Flux_Bridge_%02d" % i
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(6.5, 0.075, 0.13)
		rail.mesh = rail_mesh
		rail.material_override = PlasmaFactory.circuit(Color("#eaffff"), accent, 5.7 + float(i % 4) * 0.35, 0.7 + float(i % 3) * 0.12)
		rail.position = Vector3(cos(angle) * 9.85, 0.15, sin(angle) * 9.85)
		rail.rotation.y = -angle
		parent.add_child(rail)

	for i in range(24):
		var angle := TAU * float(i) / 24.0
		var node := MeshInstance3D.new()
		node.name = "Orbit_Node_%02d" % i
		node.mesh = PlasmaFactory.sphere_mesh(0.19, 0.36, 16, 12)
		node.material_override = PlasmaFactory.emissive(accent.lightened(0.38), 3.25)
		node.position = Vector3(cos(angle) * 14.55, 0.2, sin(angle) * 14.55)
		parent.add_child(node)

	# Metallic service plates add readable depth between the outer conduit and room wall.
	for i in range(12):
		var angle := TAU * float(i) / 12.0
		var plate := MeshInstance3D.new()
		plate.name = "Outer_Service_Plate_%02d" % i
		var plate_mesh := BoxMesh.new()
		plate_mesh.size = Vector3(1.65, 0.22, 1.1)
		plate.mesh = plate_mesh
		plate.material_override = PlasmaFactory.standard_metal(Color("#0b1a2c"), 0.94, 0.23)
		plate.position = Vector3(cos(angle) * 16.15, -0.02, sin(angle) * 16.15)
		plate.rotation.y = -angle
		parent.add_child(plate)
		var plate_trace := MeshInstance3D.new()
		var trace_mesh := BoxMesh.new()
		trace_mesh.size = Vector3(1.22, 0.045, 0.055)
		plate_trace.mesh = trace_mesh
		plate_trace.material_override = PlasmaFactory.circuit(Color("#efffff"), accent.darkened(0.15), 4.8, 0.55)
		plate_trace.position = plate.position + Vector3(0, 0.15, 0)
		plate_trace.rotation.y = -angle
		parent.add_child(plate_trace)

func _add_reactor(parent: Node3D, accent: Color, index: int) -> void:
	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 4.35
	base_mesh.bottom_radius = 4.7
	base_mesh.height = 0.62
	base_mesh.radial_segments = 12
	base.mesh = base_mesh
	base.material_override = PlasmaFactory.standard_metal(Color("#07101e"), 0.94, 0.2)
	base.position.y = 0.16
	parent.add_child(base)

	for i in range(3):
		var deck := MeshInstance3D.new()
		deck.mesh = PlasmaFactory.torus_mesh(3.55 - float(i) * 0.58, 0.14 if i == 0 else 0.095, 128, 12)
		deck.material_override = PlasmaFactory.circuit(accent.lightened(0.42), accent.darkened(0.36), 7.0 + float(i) * 0.9, 0.62 + float(i) * 0.16)
		deck.position.y = 0.55 + float(i) * 0.16
		parent.add_child(deck)

	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var support := MeshInstance3D.new()
		var support_mesh := BoxMesh.new()
		support_mesh.size = Vector3(0.34, 2.45, 0.42)
		support.mesh = support_mesh
		support.material_override = PlasmaFactory.standard_metal(Color("#0c1728"), 0.93, 0.19)
		support.position = Vector3(cos(angle) * 2.85, 1.38, sin(angle) * 2.85)
		support.rotation.y = -angle
		parent.add_child(support)

		var support_rail := MeshInstance3D.new()
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(0.045, 2.1, 0.06)
		support_rail.mesh = rail_mesh
		support_rail.material_override = PlasmaFactory.circuit(Color("#f3ffff"), accent, 5.3, 0.8 + float(i % 3) * 0.16)
		support_rail.position = support.position + Vector3(cos(angle) * 0.19, 0, sin(angle) * 0.19)
		support_rail.rotation.y = -angle
		parent.add_child(support_rail)

	var crown := Node3D.new()
	crown.name = "Suspended_Reactor_Crown"
	crown.position.y = 3.85
	crown.set_meta("rotation_speed", -0.18)
	parent.add_child(crown)
	reactor_rigs.append(crown)

	var upper_ring := MeshInstance3D.new()
	upper_ring.mesh = PlasmaFactory.torus_mesh(3.9, 0.105, 128, 12)
	upper_ring.material_override = PlasmaFactory.circuit(Color("#ffffff"), accent, 7.4, 1.2)
	crown.add_child(upper_ring)

	var inner_ring := MeshInstance3D.new()
	inner_ring.mesh = PlasmaFactory.torus_mesh(2.85, 0.075, 112, 10)
	inner_ring.material_override = PlasmaFactory.circuit(accent.lightened(0.35), accent.darkened(0.4), 5.7, -0.9)
	inner_ring.rotation.x = deg_to_rad(48.0)
	crown.add_child(inner_ring)

	var core_rig := Node3D.new()
	core_rig.name = "Plasma_Heart_Orbit"
	core_rig.position.y = 1.8
	crown.add_child(core_rig)
	var heart := MeshInstance3D.new()
	heart.mesh = PlasmaFactory.sphere_mesh(0.94, 1.88, 48, 32)
	heart.material_override = PlasmaFactory.plasma(Color("#020817"), accent, Color("#ffffff"), 7.4, float(index) * 1.71, 1.25)
	core_rig.add_child(heart)

	var heart_inner := MeshInstance3D.new()
	heart_inner.mesh = PlasmaFactory.sphere_mesh(0.29, 0.58, 32, 24)
	heart_inner.material_override = PlasmaFactory.emissive(Color("#f2ffff"), 8.0)
	core_rig.add_child(heart_inner)

	for i in range(3):
		var orbit := Node3D.new()
		orbit.rotation = Vector3(deg_to_rad(32.0 + float(i) * 34.0), 0.0, deg_to_rad(float(i) * 51.0))
		core_rig.add_child(orbit)
		var orbit_ring := MeshInstance3D.new()
		orbit_ring.mesh = PlasmaFactory.torus_mesh(1.38 + float(i) * 0.42, 0.035 + float(i) * 0.009, 96, 8)
		orbit_ring.material_override = PlasmaFactory.circuit(accent.lightened(0.45), accent.darkened(0.5), 5.2 + float(i) * 0.8, 0.95)
		orbit.add_child(orbit_ring)
		var shard := MeshInstance3D.new()
		var shard_mesh := PrismMesh.new()
		shard_mesh.size = Vector3(0.22, 0.72, 0.22)
		shard.mesh = shard_mesh
		shard.material_override = PlasmaFactory.plasma(Color("#061024"), accent, Color("#ffffff"), 4.2, float(i) * 2.8, 1.4)
		shard.position.x = 1.38 + float(i) * 0.42
		orbit.add_child(shard)

	var light := PlasmaFactory.add_glow_light(crown, accent, 5.8, 16.0, Vector3(0, 1.8, 0))
	light.light_volumetric_fog_energy = 0.8

func _add_perimeter_panels(parent: Node3D, accent: Color) -> void:
	var metal := PlasmaFactory.standard_metal(Color("#081222"), 0.94, 0.26)
	for side in range(4):
		var horizontal := side < 2
		var edge_sign := -1.0 if side % 2 == 0 else 1.0
		for segment in [-1.0, 1.0]:
			var panel := MeshInstance3D.new()
			var panel_mesh := BoxMesh.new()
			panel_mesh.size = Vector3(9.8, 4.9, 0.66) if horizontal else Vector3(0.66, 4.9, 9.8)
			panel.mesh = panel_mesh
			panel.material_override = metal
			panel.position = Vector3(segment * 11.0, 2.42, edge_sign * 17.55) if horizontal else Vector3(edge_sign * 17.55, 2.42, segment * 11.0)
			parent.add_child(panel)

			for strip_index in range(4):
				var strip := MeshInstance3D.new()
				var strip_mesh := BoxMesh.new()
				strip_mesh.size = Vector3(0.055, 4.2, 0.075) if horizontal else Vector3(0.075, 4.2, 0.055)
				strip.mesh = strip_mesh
				strip.material_override = PlasmaFactory.circuit(Color("#dffcff"), accent, 4.4, 0.65 + float(strip_index) * 0.12)
				var local_offset := -3.4 + float(strip_index) * 2.25
				strip.position = panel.position + (Vector3(local_offset, 0.0, -0.38 * edge_sign) if horizontal else Vector3(-0.38 * edge_sign, 0.0, local_offset))
				parent.add_child(strip)

		var lintel := MeshInstance3D.new()
		var lintel_mesh := BoxMesh.new()
		lintel_mesh.size = Vector3(12.5, 0.34, 0.82) if horizontal else Vector3(0.82, 0.34, 12.5)
		lintel.mesh = lintel_mesh
		lintel.material_override = PlasmaFactory.standard_metal(Color("#101e32"), 0.9, 0.22)
		lintel.position = Vector3(0, 5.05, edge_sign * 17.48) if horizontal else Vector3(edge_sign * 17.48, 5.05, 0)
		parent.add_child(lintel)

	var overhead := MeshInstance3D.new()
	overhead.mesh = PlasmaFactory.torus_mesh(16.1, 0.14, 160, 12)
	overhead.material_override = PlasmaFactory.circuit(Color("#f4ffff"), accent.darkened(0.18), 5.4, 0.42)
	overhead.position.y = 5.8
	parent.add_child(overhead)

func _add_pylons(parent: Node3D, accent: Color, index: int) -> void:
	var metal := PlasmaFactory.standard_metal(Color("#0a1424"), 0.9, 0.23)
	var points := [
		Vector3(-15.4, 0, -15.4), Vector3(15.4, 0, -15.4),
		Vector3(-15.4, 0, 15.4), Vector3(15.4, 0, 15.4)
	]
	for i in range(points.size()):
		var p: Vector3 = points[i]
		var pylon := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.58
		cylinder.bottom_radius = 0.9
		cylinder.height = 3.4
		cylinder.radial_segments = 8
		pylon.mesh = cylinder
		pylon.material_override = metal
		pylon.position = p + Vector3(0, 1.48, 0)
		parent.add_child(pylon)

		var cap := MeshInstance3D.new()
		cap.mesh = PlasmaFactory.sphere_mesh(0.62, 0.74, 20, 12)
		cap.material_override = PlasmaFactory.plasma(Color("#061020"), accent, Color("#f2ffff"), 4.4, float(index * 9 + i), 0.6)
		cap.position = p + Vector3(0, 3.38, 0)
		parent.add_child(cap)

		var foot := MeshInstance3D.new()
		foot.mesh = PlasmaFactory.torus_mesh(0.82, 0.11, 64, 10)
		foot.material_override = PlasmaFactory.circuit(accent.lightened(0.3), accent.darkened(0.45), 5.2, 0.48)
		foot.position = p + Vector3(0, 0.14, 0)
		parent.add_child(foot)
		PlasmaFactory.add_glow_light(parent, accent, 1.7, 6.8, p + Vector3(0, 3.0, 0))

func _add_arches(parent: Node3D, accent: Color, index: int) -> void:
	var positions := [Vector3(0, 0, -17.2), Vector3(0, 0, 17.2), Vector3(-17.2, 0, 0), Vector3(17.2, 0, 0)]
	for i in range(4):
		var arch := Node3D.new()
		arch.position = positions[i]
		if i >= 2:
			arch.rotation.y = PI * 0.5
		parent.add_child(arch)
		for side in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.22, 3.2, 0.22)
			post.mesh = box
			post.material_override = PlasmaFactory.standard_metal(Color("#101b2c"), 0.85, 0.2)
			post.position = Vector3(side * 4.8, 1.6, 0)
			arch.add_child(post)
			var strip := MeshInstance3D.new()
			var beam := BoxMesh.new()
			beam.size = Vector3(0.065, 2.8, 0.08)
			strip.mesh = beam
			strip.material_override = PlasmaFactory.circuit(accent.lightened(0.3), accent.darkened(0.4), 5.5, 0.7)
			strip.position = Vector3(side * 4.65, 1.7, -0.13)
			arch.add_child(strip)
		var lintel := MeshInstance3D.new()
		var lintel_mesh := BoxMesh.new()
		lintel_mesh.size = Vector3(10.0, 0.26, 0.36)
		lintel.mesh = lintel_mesh
		lintel.material_override = PlasmaFactory.standard_metal(Color("#121e31"), 0.9, 0.24)
		lintel.position = Vector3(0, 3.2, 0)
		arch.add_child(lintel)
		var top_light := MeshInstance3D.new()
		var light_mesh := BoxMesh.new()
		light_mesh.size = Vector3(7.7, 0.045, 0.08)
		top_light.mesh = light_mesh
		top_light.material_override = PlasmaFactory.circuit(accent.lightened(0.4), accent, 7.2, 1.3 + float(i) * 0.1)
		top_light.position = Vector3(0, 3.38, -0.23)
		arch.add_child(top_light)

func _add_sector_details(parent: Node3D, zone: int, accent: Color, index: int) -> void:
	var dark_metal := PlasmaFactory.standard_metal(Color("#0b1425"), 0.88, 0.29)
	for i in range(6):
		var angle := TAU * float(i) / 6.0
		var pedestal := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.2, 0.55, 1.2)
		pedestal.mesh = box
		pedestal.material_override = dark_metal
		pedestal.position = Vector3(cos(angle) * 11.6, 0.05, sin(angle) * 11.6)
		pedestal.rotation.y = angle
		parent.add_child(pedestal)
		var crystal := MeshInstance3D.new()
		var crystal_mesh := PrismMesh.new()
		crystal_mesh.size = Vector3(0.65, 1.25, 0.65)
		crystal.mesh = crystal_mesh
		crystal.material_override = PlasmaFactory.plasma(Color("#061020"), accent, Color("#ffffff"), 3.2, float(index * 11 + i), 1.1)
		crystal.position = pedestal.position + Vector3(0, 0.9, 0)
		crystal.rotation.y = angle * 0.7
		parent.add_child(crystal)
	if zone == 1:
		for i in range(4):
			var pipe := MeshInstance3D.new()
			var pipe_mesh := CylinderMesh.new()
			pipe_mesh.top_radius = 0.14
			pipe_mesh.bottom_radius = 0.14
			pipe_mesh.height = 23.0
			pipe.mesh = pipe_mesh
			pipe.material_override = PlasmaFactory.standard_metal(Color("#24151a"), 0.92, 0.21)
			pipe.position = Vector3(-12.0 + float(i) * 8.0, 1.3, 0)
			parent.add_child(pipe)
			var heat := MeshInstance3D.new()
			var heat_mesh := BoxMesh.new()
			heat_mesh.size = Vector3(0.11, 0.06, 20.0)
			heat.mesh = heat_mesh
			heat.material_override = PlasmaFactory.circuit(Color("#fff0d6"), accent, 4.8, 1.4)
			heat.position = pipe.position + Vector3(0, 1.2, 0)
			parent.add_child(heat)
	elif zone == 2:
		for i in range(3):
			var ring := MeshInstance3D.new()
			ring.mesh = PlasmaFactory.torus_mesh(7.5 + float(i) * 2.3, 0.12, 96, 10)
			ring.material_override = PlasmaFactory.circuit(Color("#ffffff"), accent, 5.3, 0.45 + float(i) * 0.2)
			ring.position = Vector3(0, 4.2 + float(i) * 1.9, 0)
			ring.rotation.x = deg_to_rad(13.0 + float(i) * 21.0)
			ring.rotation.z = deg_to_rad(float(i) * 14.0)
			parent.add_child(ring)

func _build_corridors() -> void:
	var corridor_mat := PlasmaFactory.floor_material(Color("#030712"), Color("#123e62"))
	for i in range(8):
		var a: Vector3 = room_centers[i]
		var b: Vector3 = room_centers[i + 1]
		var mid: Vector3 = (a + b) * 0.5
		var delta: Vector3 = b - a
		var mesh := BoxMesh.new()
		mesh.size = Vector3(ROOM_STEP - ROOM_SIZE + 1.0, 0.34, 13.0) if absf(delta.x) > 0.1 else Vector3(13.0, 0.34, ROOM_STEP - ROOM_SIZE + 1.0)
		var floor := MeshInstance3D.new()
		floor.mesh = mesh
		floor.material_override = corridor_mat
		floor.position = mid + Vector3(0, -0.22, 0)
		add_child(floor)

		var rail := MeshInstance3D.new()
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(mesh.size.x, 0.12, 0.12) if mesh.size.x > mesh.size.z else Vector3(0.12, 0.12, mesh.size.z)
		rail.mesh = rail_mesh
		rail.material_override = PlasmaFactory.circuit(Color("#77eaff"), Color("#0c4780"), 5.6, 0.8)
		rail.position = mid + Vector3(0, 0.05, 5.75 if mesh.size.z > mesh.size.x else 0)
		add_child(rail)
		var rail2 := rail.duplicate() as MeshInstance3D
		rail2.position = mid + Vector3(0, 0.05, -5.75 if mesh.size.z > mesh.size.x else 0)
		add_child(rail2)

func get_room_center(index: int) -> Vector3:
	return room_centers[clampi(index, 0, room_centers.size() - 1)]

func set_active_room(index: int) -> void:
	active_room = clampi(index, 0, 8)
	for i in range(room_nodes.size()):
		var nearby := absi(i - active_room) <= 1
		room_nodes[i].visible = nearby
		if i < room_ambience.size():
			room_ambience[i].light_energy = 1.25 if i == active_room else (0.32 if nearby else 0.0)
