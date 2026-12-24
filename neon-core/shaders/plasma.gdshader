shader_type spatial;
render_mode cull_back, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.005, 0.025, 0.09, 1.0);
uniform vec4 plasma_color : source_color = vec4(0.04, 0.75, 1.0, 1.0);
uniform vec4 hot_color : source_color = vec4(0.92, 0.99, 1.0, 1.0);
uniform float energy : hint_range(0.0, 18.0, 0.1) = 5.0;
uniform float flow_speed : hint_range(0.0, 5.0, 0.05) = 0.85;
uniform float vein_scale : hint_range(1.0, 24.0, 0.5) = 8.0;
uniform float fresnel_power : hint_range(0.5, 8.0, 0.1) = 2.6;
uniform float turbulence : hint_range(0.0, 2.0, 0.05) = 0.75;
uniform float seed = 0.0;
uniform float pulse_speed = 1.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

float fbm(vec3 p) {
	float value = 0.0;
	float amp = 0.56;
	for (int i = 0; i < 4; i++) {
		value += noise3(p) * amp;
		p *= 2.03;
		amp *= 0.49;
	}
	return value;
}

float fbm_fast(vec3 p) {
	float first = noise3(p);
	float second = noise3(p * 2.03 + vec3(5.2, 1.7, 3.1));
	return first * 0.68 + second * 0.32;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = v_world_pos * (vein_scale * 0.16);
	float t = TIME * flow_speed;
	vec3 warp = vec3(
		fbm_fast(p + vec3(0.0, t * 0.42, seed)),
		fbm_fast(p + vec3(7.1, -t * 0.31, seed + 3.7)),
		fbm_fast(p + vec3(-4.2, t * 0.22, seed + 9.1))
	);
	float n = fbm(p + (warp - 0.5) * turbulence * 2.2 + vec3(t * 0.18, -t * 0.36, t * 0.12));
	float veins = smoothstep(0.48, 0.83, 1.0 - abs(n - 0.53) * 2.0);
	float filaments = smoothstep(0.74, 0.96, sin((n * 8.0 + warp.y * 3.0 + t) * 6.2831) * 0.5 + 0.5);
	float hot = clamp(veins * 0.72 + filaments * 0.22 + pow(n, 5.0) * 0.38, 0.0, 1.0);
	float pulse = 0.84 + 0.16 * sin(TIME * pulse_speed + seed * 5.0);
	float fresnel = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), fresnel_power);
	vec3 color = mix(deep_color.rgb, plasma_color.rgb, clamp(n * 1.55, 0.0, 1.0));
	color = mix(color, hot_color.rgb, hot * 0.88);
	ALBEDO = color * 0.52;
	METALLIC = 0.22;
	ROUGHNESS = 0.24 + (1.0 - hot) * 0.18;
	EMISSION = (plasma_color.rgb * (0.28 + veins * 1.7 + filaments * 0.35) + hot_color.rgb * (hot * 2.1 + fresnel * 0.72)) * energy * pulse * 0.32;
}
