shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform vec4 water_color : source_color = vec4(0.16,0.62,0.78,0.72);
uniform float wave_scale = 0.08;
uniform float wave_speed = 0.8;
void vertex() {
	VERTEX.y += sin(VERTEX.x * 1.7 + TIME * wave_speed) * wave_scale;
	VERTEX.y += cos(VERTEX.z * 2.1 + TIME * wave_speed * 1.3) * wave_scale * 0.55;
}
void fragment() {
	float ripple = 0.5 + 0.5 * sin(UV.x * 42.0 + UV.y * 25.0 + TIME * 2.0);
	ALBEDO = water_color.rgb * (0.82 + ripple * 0.18);
	ALPHA = water_color.a;
	METALLIC = 0.18;
	ROUGHNESS = 0.2;
	EMISSION = water_color.rgb * 0.08;
}
