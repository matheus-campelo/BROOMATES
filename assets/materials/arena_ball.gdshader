shader_type spatial;
// Bola promocional gigante: amarelo mercadinho, faixa vermelha de
// oferta e selo creme. UV da esfera.
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.94, 0.70, 0.18, 1.0);
uniform vec4 stripe_color : source_color = vec4(0.76, 0.30, 0.24, 1.0);
uniform vec4 seal_color : source_color = vec4(0.93, 0.86, 0.72, 1.0);
uniform float roughness_value : hint_range(0.0, 1.0) = 0.78;

void fragment() {
	vec3 col = base_color.rgb;
	float stripe = smoothstep(0.40, 0.44, UV.y) * (1.0 - smoothstep(0.56, 0.60, UV.y));
	col = mix(col, stripe_color.rgb, stripe);
	float seal = 1.0 - smoothstep(0.07, 0.10, distance(UV, vec2(0.25, 0.30)));
	col = mix(col, seal_color.rgb, seal);
	float seal_dot = 1.0 - smoothstep(0.025, 0.04, distance(UV, vec2(0.25, 0.30)));
	col = mix(col, stripe_color.rgb, seal_dot);
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.38;
}
