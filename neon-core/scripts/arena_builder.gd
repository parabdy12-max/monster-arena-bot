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
	_add_pylons(room, accent, index)
	_add_arches(room, accent, index)
	_add_sector_details(room, zone, accent, index)

	var ambience := PlasmaFactory.add_glow_light(room, accent, 1.05, 17.0, Vector3(0, 3.0, 0))
	room_ambience.append(ambience)

func _add_floor_circuits(parent: Node3D, accent: Color, index: int) -> void:
	for i in range(4):
		var radius := 5.2 + float(i) * 3.45
		var ring := MeshInstance3D.new()
		ring.name = "Flux_Circuit_%d" % i
		ring.mesh = PlasmaFactory.torus_mesh(radius, 0.075 if i < 3 else 0.11, 112, 10)
		ring.material_override = PlasmaFactory.circuit(accent.lightened(0.35), accent.darkened(0.42), 4.8 + float(i) * 0.65, 0.65 + float(i) * 0.12)
		ring.position = Vector3(0, 0.025 + float(i) * 0.006, 0)
		parent.add_child(ring)
	for i in range(20):
		var angle := TAU * float(i) / 20.0
		var node := MeshInstance3D.new()
		var gem := PlasmaFactory.sphere_mesh(0.16, 0.3, 10, 8)
		node.mesh = gem
		node.material_override = PlasmaFactory.emissive(accent.lightened(0.28), 2.2)
		node.position = Vector3(cos(angle) * 14.2, 0.13, sin(angle) * 14.2)
		parent.add_child(node)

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
		foot.mesh = PlasmaFactory.torus_mesh(0.76, 0.06, 48, 8)
		foot.material_override = PlasmaFactory.circuit(accent, accent.darkened(0.6), 4.0, 0.4)
		foot.position = p + Vector3(0, 0.12, 0)
		parent.add_child(foot)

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
	for i in range(room_ambience.size()):
		room_ambience[i].light_energy = 1.25 if i == active_room else 0.38
