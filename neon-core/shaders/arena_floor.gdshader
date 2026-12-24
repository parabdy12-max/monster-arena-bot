shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.006, 0.012, 0.026, 1.0);
uniform vec4 grid_color : source_color = vec4(0.015, 0.11, 0.19, 1.0);
uniform vec4 accent_color : source_color = vec4(0.05, 0.42, 0.60, 1.0);
uniform float grid_scale = 1.0;
uniform float wear = 0.12;
uniform float energy = 0.55;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz * grid_scale;
	vec2 line = abs(fract(p) - 0.5);
	float grid = smoothstep(0.432, 0.492, max(line.x, line.y));
	vec2 major_line = abs(fract(p * 0.25) - 0.5);
	float major = smoothstep(0.425, 0.49, max(major_line.x, major_line.y));
	float cell = hash21(floor(p));
	float scuff = smoothstep(0.78, 0.96, cell) * wear;
	float pulse = 0.82 + 0.18 * sin(TIME * 1.15 + dot(floor(p), vec2(0.21, 0.17)));
	vec3 albedo = base_color.rgb + grid_color.rgb * grid * 0.28 + accent_color.rgb * major * 0.045 + vec3(scuff * 0.08);
	ALBEDO = albedo;
	METALLIC = 0.84;
	ROUGHNESS = 0.28 + scuff * 0.24;
	EMISSION = grid_color.rgb * grid * energy * 0.58 * pulse + accent_color.rgb * major * 0.16;
}
