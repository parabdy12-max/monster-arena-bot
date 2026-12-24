shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform vec4 core_color : source_color = vec4(0.45, 0.94, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.02, 0.25, 0.72, 1.0);
uniform float energy : hint_range(0.0, 20.0, 0.1) = 6.0;
uniform float pulse_speed = 0.8;
uniform float segments = 28.0;
uniform float gap = 0.16;
uniform float flow_speed = 1.0;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	float angle = atan(v_uv.y - 0.5, v_uv.x - 0.5) / 6.2831853 + 0.5;
	float radial = length(v_uv - vec2(0.5)) * 2.0;
	float lane = smoothstep(0.34, 0.48, radial) * (1.0 - smoothstep(0.53, 0.68, radial));
	float segment_pos = fract(angle * segments + TIME * flow_speed);
	float segment_mask = smoothstep(gap, gap + 0.035, segment_pos) * (1.0 - smoothstep(0.90, 0.96, segment_pos));
	float pulse = pow(max(0.0, sin((angle * segments - TIME * flow_speed) * 6.2831853)), 10.0);
	float filament = smoothstep(0.38, 0.46, radial) * (1.0 - smoothstep(0.47, 0.51, radial));
	float intensity = lane * (0.34 + 0.66 * segment_mask) + pulse * lane * 0.8 + filament * 0.2;
	float breathing = 0.86 + 0.14 * sin(TIME * pulse_speed + angle * 9.0);
	vec3 c = mix(edge_color.rgb, core_color.rgb, clamp(segment_mask * 0.74 + pulse * 0.8, 0.0, 1.0));
	ALBEDO = c * 0.35;
	EMISSION = c * intensity * energy * breathing;
}
