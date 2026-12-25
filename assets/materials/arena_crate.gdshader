shader_type spatial;
// Caixa de papelao/madeira de estoque: moldura escura, fita em cruz,
// faixa impressa promocional e etiqueta de preco amarela (UV da caixa).
// Variantes por uniform: papelao, pesada terracota, leve amarela, palete.
render_mode diffuse_burley, specular_schlick_ggx;

#include "toy.gdshaderinc"

uniform vec2 base_tone;
uniform vec2 frame_tone;
uniform vec2 tape_tone;
uniform vec2 stripe_tone;
uniform vec2 tag_tone;
uniform float roughness_value : hint_range(0.0, 1.0);

void fragment() {
	vec2 uv = UV;
	vec3 col = palette(base_tone);
	col *= 0.96 + 0.07 * hash12(floor(uv * 9.0));
	// Faixa impressa desbotada.
	float stripe = smoothstep(0.66, 0.69, uv.y) * (1.0 - smoothstep(0.78, 0.81, uv.y));
	col = mix(col, palette(stripe_tone), stripe * 0.75);
	// Fita adesiva em cruz.
	float tape = max(1.0 - smoothstep(0.055, 0.075, abs(uv.x - 0.5)),
		1.0 - smoothstep(0.055, 0.075, abs(uv.y - 0.5)));
	col = mix(col, palette(tape_tone), tape * 0.85);
	// Moldura das bordas (leitura toy de caixa reforcada).
	float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	col = mix(palette(frame_tone), col, smoothstep(0.045, 0.085, edge));
	// Etiqueta de preco com ponto vermelho.
	vec2 tag_min = vec2(0.76, 0.10);
	vec2 tag_max = vec2(0.93, 0.27);
	float tag = step(tag_min.x, uv.x) * step(uv.x, tag_max.x)
		* step(tag_min.y, uv.y) * step(uv.y, tag_max.y);
	col = mix(col, palette(tag_tone), tag);
	float dot_mask = 1.0 - smoothstep(0.028, 0.04, distance(uv, vec2(0.845, 0.185)));
	col = mix(col, palette(stripe_tone), dot_mask);
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.32;
}
