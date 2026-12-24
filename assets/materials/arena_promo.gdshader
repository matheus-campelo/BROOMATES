shader_type spatial;
// Arco de caixa/promocao (portao): vermelho promocional desbotado com
// faixa creme, filete amarelo e juntas de painel. Coordenadas locais.
render_mode diffuse_burley, specular_schlick_ggx;

#include "toy.gdshaderinc"

uniform vec2 base_tone;
uniform vec2 cream_tone;
uniform vec2 market_yellow_tone;
uniform vec2 seam_tone;
uniform float roughness_value : hint_range(0.0, 1.0);

varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec3 col = palette(base_tone);
	col *= 0.95 + 0.08 * hash12(floor(local_pos.xz * 3.0) + floor(local_pos.y * 3.0));
	// Faixas horizontais a cada 1,1 m (placa de oferta empilhada).
	float phase = fract(local_pos.y / 1.1);
	float cream_band = smoothstep(0.62, 0.66, phase) * (1.0 - smoothstep(0.86, 0.90, phase));
	col = mix(col, palette(cream_tone), cream_band * 0.92);
	float yellow_line = smoothstep(0.90, 0.93, phase) * (1.0 - smoothstep(0.97, 1.0, phase));
	col = mix(col, palette(market_yellow_tone), yellow_line);
	// Juntas verticais de painel.
	float seam_u = abs(local_normal.z) > abs(local_normal.x) ? local_pos.x : local_pos.z;
	float seam = 1.0 - smoothstep(0.012, 0.03, min(fract(seam_u / 0.8), 1.0 - fract(seam_u / 0.8)) * 0.8);
	col = mix(col, palette(seam_tone), seam * 0.7);
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.34;
}
