extends RefCounted
class_name PlasmaFactory

const PLASMA_SHADER: Shader = preload("res://shaders/plasma.gdshader")
const CIRCUIT_SHADER: Shader = preload("res://shaders/circuit.gdshader")
const FLOOR_SHADER: Shader = preload("res://shaders/arena_floor.gdshader")

static func plasma(base: Color, plasma_color: Color, hot: Color, energy: float = 5.0, seed_value: float = 0.0, speed: float = 0.85) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PLASMA_SHADER
	mat.set_shader_parameter("deep_color", base)
	mat.set_shader_parameter("plasma_color", plasma_color)
	mat.set_shader_parameter("hot_color", hot)
	mat.set_shader_parameter("energy", energy)
	mat.set_shader_parameter("seed", seed_value)
	mat.set_shader_parameter("flow_speed", speed)
	mat.set_shader_parameter("vein_scale", 8.0)
	mat.set_shader_parameter("turbulence", 0.9)
	return mat

static func circuit(core: Color, edge: Color, energy: float = 6.0, speed: float = 1.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = CIRCUIT_SHADER
	mat.set_shader_parameter("core_color", core)
	mat.set_shader_parameter("edge_color", edge)
	mat.set_shader_parameter("energy", energy)
	mat.set_shader_parameter("flow_speed", speed)
	return mat

static func floor_material(base: Color, accent: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FLOOR_SHADER
	mat.set_shader_parameter("base_color", base)
	mat.set_shader_parameter("grid_color", accent.darkened(0.18))
	mat.set_shader_parameter("accent_color", accent.lightened(0.12))
	mat.set_shader_parameter("grid_scale", 0.9)
	mat.set_shader_parameter("energy", 1.35)
	return mat

static func standard_metal(color: Color, metallic: float = 0.82, roughness: float = 0.28) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	return mat

static func emissive(color: Color, strength: float = 3.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color.darkened(0.35)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = strength
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

static func sphere_mesh(radius: float, height: float = -1.0, radial: int = 32, rings: int = 20) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height if height > 0.0 else radius * 2.0
	mesh.radial_segments = radial
	mesh.rings = rings
	return mesh

static func torus_mesh(inner_radius: float, thickness: float, radial: int = 96, tubular: int = 12) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = inner_radius + thickness
	mesh.rings = radial
	mesh.ring_segments = tubular
	return mesh

static func add_glow_light(parent: Node3D, color: Color, energy: float, distance: float, position: Vector3) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = distance
	light.shadow_enabled = false
	light.position = position
	parent.add_child(light)
	return light
