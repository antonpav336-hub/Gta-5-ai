shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 paint_color : source_color = vec4(0.04, 0.42, 0.95, 1.0);
uniform vec4 reflection_tint : source_color = vec4(0.55, 0.82, 1.0, 1.0);
uniform float metallic_amount : hint_range(0.0, 1.0) = 0.82;
uniform float clearcoat_amount : hint_range(0.0, 1.0) = 0.9;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float fresnel = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.2);
	float stripe = smoothstep(0.12, 0.88, sin((VERTEX.y + VERTEX.z * 0.22) * 2.8) * 0.5 + 0.5);
	vec3 fake_reflection = mix(reflection_tint.rgb * 0.38, vec3(0.95, 0.98, 1.0), stripe * 0.55);
	ALBEDO = mix(paint_color.rgb, fake_reflection, fresnel * 0.42);
	METALLIC = metallic_amount;
	ROUGHNESS = mix(0.24, 0.11, fresnel);
	SPECULAR = 0.92;
	CLEARCOAT = clearcoat_amount;
	CLEARCOAT_GLOSS = 0.92;
	EMISSION = reflection_tint.rgb * fresnel * 0.035;
}
