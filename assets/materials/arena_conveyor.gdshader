shader_type spatial;
// Rampa como esteira de caixa: cinta teal escura com taliscas
// transversais e trilhos laterais amarelos de seguranca.
render_mode diffuse_burley, specular_schlick_ggx;

#include "toy.gdshaderinc"

uniform vec2 belt_tone;
uniform vec2 slat_tone;
uniform vec2 rail_tone;
// How fast the belt runs, along +Z, and how strong its arrows are.
uniform float scroll_mps = 0.0;
uniform float arrow_share : hint_range(0.0, 1.0) = 0.35;
uniform float half_width : hint_range(0.1, 5.0) = 1.5;
uniform float roughness_value : hint_range(0.0, 1.0);

varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec3 col = palette(belt_tone);
	float along = local_pos.z - TIME * scroll_mps;
	float slat_phase = fract(along / 0.55);
	float slat = smoothstep(0.0, 0.06, slat_phase) * (1.0 - smoothstep(0.10, 0.16, slat_phase));
	col = mix(col, palette(slat_tone), slat);
	float chevron = 1.0 - smoothstep(0.03, 0.06,
		abs(fract((along + abs(local_pos.x) * 0.6) / 1.1) - 0.5) * 1.1);
	col = mix(col, palette(rail_tone), chevron * arrow_share);
	float rail = smoothstep(half_width - 0.28, half_width - 0.20, abs(local_pos.x));
	col = mix(col, palette(rail_tone), rail);
	// Laterais/fundo da esteira: carenagem menta escura.
	float top = smoothstep(0.45, 0.85, local_normal.y);
	col = mix(palette(slat_tone) * 0.75, col, top);
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.34;
}
