shader_type spatial;
// Bombona/barril de estoque: nervuras horizontais, rotulo creme com
// faixa promocional, ferrugem leve no pe. Tampa solida com anel.
render_mode diffuse_burley, specular_schlick_ggx;

#include "toy.gdshaderinc"

uniform vec2 base_tone;
uniform vec2 rib_tone;
uniform vec2 label_tone;
uniform vec2 stripe_tone;
uniform vec2 rust_tone;
uniform float roughness_value : hint_range(0.0, 1.0);

varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	float v = UV.y;
	vec3 col = palette(base_tone);
	// Rotulo creme desbotado com faixa promocional.
	float label = smoothstep(0.34, 0.37, v) * (1.0 - smoothstep(0.63, 0.66, v));
	col = mix(col, palette(label_tone), label * 0.92);
	float stripe = smoothstep(0.45, 0.475, v) * (1.0 - smoothstep(0.525, 0.55, v));
	col = mix(col, palette(stripe_tone), stripe * 0.85);
	// Nervuras em v = 0,16 / 0,50 nao (rotulo) / 0,84.
	float rib = max(1.0 - smoothstep(0.018, 0.035, abs(v - 0.16)),
		1.0 - smoothstep(0.018, 0.035, abs(v - 0.84)));
	col = mix(col, palette(rib_tone), rib);
	// Ferrugem/escorrido no pe.
	float streak = hash12(vec2(floor(UV.x * 28.0), 3.0));
	float rust = smoothstep(0.72, 0.95, streak) * (1.0 - smoothstep(0.02, 0.30, v));
	col = mix(col, palette(rust_tone), rust * 0.55);
	col *= 0.97 + 0.05 * hash12(floor(UV * vec2(36.0, 10.0)));
	// Tampa/fundo: solido com anel concentrico.
	float cap = smoothstep(0.55, 0.85, abs(local_normal.y));
	float ring = 1.0 - smoothstep(0.03, 0.06, abs(length(local_pos.xz) - 0.42));
	vec3 cap_col = mix(palette(rib_tone), palette(base_tone), ring * 0.7);
	col = mix(col, cap_col, cap);
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.35;
}
