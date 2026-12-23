shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 asphalt_color : source_color = vec4(0.055, 0.075, 0.11, 1.0);
uniform vec4 sheen_color : source_color = vec4(0.16, 0.38, 0.58, 1.0);
uniform float gloss : hint_range(0.0, 1.0) = 0.78;

void fragment() {
	float sweep = sin(UV.y * 42.0 - TIME * 1.8) * 0.5 + 0.5;
	float fine_lines = smoothstep(0.965, 1.0, sin(UV.y * 380.0 + UV.x * 17.0));
	float center_sheen = 1.0 - smoothstep(0.05, 0.48, abs(UV.x - 0.5));
	vec3 base = asphalt_color.rgb;
	vec3 reflection = sheen_color.rgb * (0.08 + sweep * 0.08 + fine_lines * 0.08);
	ALBEDO = base + reflection * (0.35 + center_sheen * 0.65);
	METALLIC = 0.22 * gloss;
	ROUGHNESS = mix(0.72, 0.26, gloss);
	SPECULAR = 0.78;
}
