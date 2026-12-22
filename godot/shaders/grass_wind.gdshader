shader_type spatial;
render_mode cull_disabled;
uniform vec4 grass_color : source_color = vec4(0.22,0.53,0.28,1.0);
uniform float wind_strength = 0.16;
uniform float wind_speed = 1.3;
void vertex() {
	float sway = sin(TIME * wind_speed + VERTEX.x * 1.7 + VERTEX.z) * wind_strength;
	VERTEX.x += sway * UV.y;
	VERTEX.z += cos(TIME * wind_speed * 0.7 + VERTEX.x) * wind_strength * 0.35 * UV.y;
}
void fragment() {
	ALBEDO = grass_color.rgb * (0.82 + UV.y * 0.18);
	ROUGHNESS = 0.95;
}
