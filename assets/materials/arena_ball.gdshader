shader_type spatial;
// Bola promocional gigante: amarelo mercadinho, faixa vermelha de
// oferta e selo creme. UV da esfera.
render_mode diffuse_burley, specular_schlick_ggx;

#include "toy.gdshaderinc"

uniform vec2 base_tone;
uniform vec2 stripe_tone;
uniform vec2 seal_tone;
uniform float roughness_value : hint_range(0.0, 1.0);

void fragment() {
	vec3 col = palette(base_tone);
	float stripe = smoothstep(0.40, 0.44, UV.y) * (1.0 - smoothstep(0.56, 0.60, UV.y));
	col = mix(col, palette(stripe_tone), stripe);
	float seal = 1.0 - smoothstep(0.07, 0.10, distance(UV, vec2(0.25, 0.30)));
	col = mix(col, palette(seal_tone), seal);
	float seal_dot = 1.0 - smoothstep(0.025, 0.04, distance(UV, vec2(0.25, 0.30)));
	col = mix(col, palette(stripe_tone), seal_dot);
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.38;
}
