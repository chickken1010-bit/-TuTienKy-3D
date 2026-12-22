shader_type spatial;
render_mode diffuse_toon, specular_toon;
uniform vec4 shadow_tint : source_color = vec4(0.48, 0.57, 0.72, 1.0);
uniform vec4 rim_color : source_color = vec4(0.35, 0.78, 1.0, 1.0);
uniform float rim_power : hint_range(0.5, 6.0) = 2.4;
void fragment() {
	ALBEDO = COLOR.rgb;
}
void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float band = ndl > 0.72 ? 1.0 : (ndl > 0.28 ? 0.72 : 0.42);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * band * ATTENUATION;
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), rim_power);
	DIFFUSE_LIGHT += rim_color.rgb * rim * 0.28;
}
