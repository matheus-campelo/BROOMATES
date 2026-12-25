shader_type spatial;
// Chao da arena greybox (Onda 2): azulejo frio de supermercado com
// leitura de zonas por posicao de mundo.
// Zonas: sul (z>10) cais/decolagem quente, centro mercado, norte (z<-5)
// voo frio, oeste (x<-9) estoque, sudeste abismo/perigo. Linhas de
// fronteira + guias de corredor (aisle) pintadas no piso.
render_mode diffuse_burley, specular_schlick_ggx;

#include "toy.gdshaderinc"

uniform vec2 tile_a_tone;
uniform vec2 tile_b_tone;
uniform vec2 grout_tone;
uniform vec2 skirt_tone;
uniform vec2 line_cais_tone;
uniform vec2 line_voo_tone;
uniform vec2 line_aisle_tone;
uniform sampler2D noise : source_color, filter_linear_mipmap, repeat_enable;
uniform float noise_scale = 0.125;
uniform float roughness_value : hint_range(0.0, 1.0);

varying vec3 world_pos;
varying vec3 world_normal;

float triplanar_noise(vec3 p, vec3 normal) {
	vec3 weight = normal * normal;
	return texture(noise, p.zy).r * weight.x + texture(noise, p.xz).r * weight.y
		+ texture(noise, p.xy).r * weight.z;
}

float band_line(float dist_m, float half_width) {
	float aa = fwidth(dist_m) * 1.5 + 0.005;
	return 1.0 - smoothstep(half_width, half_width + aa, dist_m);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 p = world_pos.xz / 2.0; // azulejo de 2 m: escala legivel a pe/voo
	float checker = mod(floor(p.x) + floor(p.y), 2.0);
	vec3 col = mix(palette(tile_a_tone), palette(tile_b_tone), checker);
	col *= 0.97 + 0.06 * hash12(floor(p));
	// Lavagem de cor por zona (multiplicativa: preserva o xadrez).
	vec3 tint = vec3(1.0);
	tint = mix(tint, vec3(1.15, 1.00, 0.75), smoothstep(9.0, 11.5, world_pos.z));
	tint = mix(tint, vec3(0.79, 0.89, 1.17), smoothstep(-3.5, -6.5, world_pos.z));
	float estoque = smoothstep(-7.5, -10.0, world_pos.x)
		* smoothstep(10.0, 7.0, world_pos.z);
	tint = mix(tint, vec3(1.13, 0.92, 0.77), estoque * 0.8);
	float perigo = smoothstep(8.5, 11.0, world_pos.x)
		* smoothstep(8.0, 10.5, world_pos.z);
	tint = mix(tint, vec3(1.17, 0.84, 0.79), perigo * 0.85);
	col *= tint;
	// Rejunte.
	vec2 f = fract(p);
	float edge_m = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * 2.0;
	col = mix(col, palette(grout_tone), band_line(edge_m, 0.035) * 0.85);
	// Fronteiras de zona.
	col = mix(col, palette(line_cais_tone), band_line(abs(world_pos.z - 10.0), 0.14));
	col = mix(col, palette(line_voo_tone), band_line(abs(world_pos.z + 5.0), 0.14));
	// Guias de corredor do mercado: par amarelo tracejado rumo ao portao.
	float aisle_zone = smoothstep(10.5, 9.5, world_pos.z)
		* smoothstep(-5.5, -4.5, world_pos.z);
	float dash = step(0.45, fract(world_pos.z / 1.4));
	float aisle = max(band_line(abs(abs(world_pos.x) - 3.2), 0.09), 0.0);
	col = mix(col, palette(line_aisle_tone), aisle * aisle_zone * dash * 0.9);
	// Fronteira do estoque tracejada.
	float estoque_line = band_line(abs(world_pos.x + 9.0), 0.09)
		* step(0.45, fract(world_pos.z / 1.4))
		* smoothstep(9.0, 7.0, world_pos.z) * smoothstep(-15.0, -13.0, world_pos.z);
	col = mix(col, palette(line_aisle_tone), estoque_line * 0.75);
	// Lateral do bloco de chao: rodape concreto-menta escuro.
	float top = smoothstep(0.45, 0.85, world_normal.y);
	col = mix(palette(skirt_tone), col, top);
	ALBEDO = col * triplanar_noise(world_pos * noise_scale, world_normal);
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.32;
}
