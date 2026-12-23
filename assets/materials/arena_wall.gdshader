shader_type spatial;
// Muro perimetral como parede de mercadinho: azulejo menta embaixo,
// creme em cima, faixa promocional vermelha desbotada + filete amarelo.
// Posicao de mundo: funciona nos 4 muros sem UV por peca.
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 tile_mint : source_color = vec4(0.36, 0.62, 0.52, 1.0);
uniform vec4 cream : source_color = vec4(0.93, 0.86, 0.72, 1.0);
uniform vec4 promo_red : source_color = vec4(0.76, 0.30, 0.24, 1.0);
uniform vec4 market_yellow : source_color = vec4(0.94, 0.71, 0.16, 1.0);
uniform vec4 cap_mint : source_color = vec4(0.20, 0.42, 0.37, 1.0);
uniform vec4 grout_color : source_color = vec4(0.26, 0.40, 0.34, 1.0);
uniform float roughness_value : hint_range(0.0, 1.0) = 0.88;

varying vec3 world_pos;
varying vec3 world_normal;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float u = abs(world_normal.x) > abs(world_normal.z) ? world_pos.z : world_pos.x;
	float y = world_pos.y;
	vec3 col = cream.rgb;
	// Azulejo menta ate 0,62 m com rejunte de 1 m x 0,31 m.
	float tile_zone = 1.0 - smoothstep(0.60, 0.65, y);
	vec3 tile = tile_mint.rgb * (0.96 + 0.07 * hash12(vec2(floor(u), floor(y / 0.31))));
	float gu = min(fract(u), 1.0 - fract(u));
	float gy = min(fract(y / 0.31), 1.0 - fract(y / 0.31)) * 0.31;
	float grout = max(1.0 - smoothstep(0.02, 0.045, gu),
		1.0 - smoothstep(0.015, 0.04, gy));
	tile = mix(tile, grout_color.rgb, grout * 0.8);
	col = mix(col, tile, tile_zone);
	// Faixa promocional + filete amarelo + arremate superior menta escuro.
	col = mix(col, promo_red.rgb, smoothstep(1.14, 1.18, y) * (1.0 - smoothstep(1.36, 1.40, y)));
	col = mix(col, market_yellow.rgb, smoothstep(1.40, 1.43, y) * (1.0 - smoothstep(1.48, 1.51, y)));
	col = mix(col, cap_mint.rgb, smoothstep(1.51, 1.56, y));
	// Sujeira leve: pe da parede escurece, escorrido ocasional.
	col *= mix(0.78, 1.0, smoothstep(0.0, 0.22, y));
	float streak = smoothstep(0.86, 0.98, hash12(vec2(floor(u * 2.0), 7.0)));
	col *= 1.0 - streak * 0.10 * (1.0 - smoothstep(0.2, 1.3, y));
	// Topo do muro: arremate solido.
	col = mix(col, cap_mint.rgb, smoothstep(0.6, 0.9, world_normal.y));
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.32;
}
