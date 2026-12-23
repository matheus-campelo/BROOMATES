shader_type spatial;
// Arco de caixa/promocao (portao): vermelho promocional desbotado com
// faixa creme, filete amarelo e juntas de painel. Coordenadas locais.
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.74, 0.31, 0.24, 1.0);
uniform vec4 cream : source_color = vec4(0.93, 0.86, 0.72, 1.0);
uniform vec4 market_yellow : source_color = vec4(0.96, 0.76, 0.20, 1.0);
uniform vec4 seam_color : source_color = vec4(0.52, 0.22, 0.18, 1.0);
uniform float roughness_value : hint_range(0.0, 1.0) = 0.84;

varying vec3 local_pos;
varying vec3 local_normal;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec3 col = base_color.rgb;
	col *= 0.95 + 0.08 * hash12(floor(local_pos.xz * 3.0) + floor(local_pos.y * 3.0));
	// Faixas horizontais a cada 1,1 m (placa de oferta empilhada).
	float phase = fract(local_pos.y / 1.1);
	float cream_band = smoothstep(0.62, 0.66, phase) * (1.0 - smoothstep(0.86, 0.90, phase));
	col = mix(col, cream.rgb, cream_band * 0.92);
	float yellow_line = smoothstep(0.90, 0.93, phase) * (1.0 - smoothstep(0.97, 1.0, phase));
	col = mix(col, market_yellow.rgb, yellow_line);
	// Juntas verticais de painel.
	float seam_u = abs(local_normal.z) > abs(local_normal.x) ? local_pos.x : local_pos.z;
	float seam = 1.0 - smoothstep(0.012, 0.03, min(fract(seam_u / 0.8), 1.0 - fract(seam_u / 0.8)) * 0.8);
	col = mix(col, seam_color.rgb, seam * 0.7);
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.34;
}
