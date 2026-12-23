shader_type spatial;
// Gondola de supermercado (pilares de slalom, prateleira baixa,
// plataforma-caixa): menta metalico fosco, linhas de prateleira com
// regua de preco amarela, furos de encaixe e topo promocional opcional.
// Coordenadas locais: serve cilindro e caixa sem UV sob medida.
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.36, 0.62, 0.52, 1.0);
uniform vec4 shelf_color : source_color = vec4(0.22, 0.44, 0.38, 1.0);
uniform vec4 rail_color : source_color = vec4(0.96, 0.76, 0.20, 1.0);
uniform vec4 promo_color : source_color = vec4(0.76, 0.30, 0.24, 1.0);
uniform float promo_top_y : hint_range(-10.0, 10.0) = 10.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.80;

varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	float side_u = abs(local_normal.z) > abs(local_normal.x)
		? local_pos.x : local_pos.z;
	// Cilindro: u pelo angulo para os furos acompanharem a volta.
	if (abs(local_normal.y) < 0.55 && length(local_pos.xz) > 0.01
			&& abs(abs(local_normal.x) - abs(local_normal.z)) < 0.99) {
		side_u = atan(local_pos.z, local_pos.x) * 0.45;
	}
	vec3 col = base_color.rgb;
	// Furos de encaixe da gondola (grade 0,18 m).
	vec2 hole_grid = vec2(fract(side_u / 0.18), fract(local_pos.y / 0.18));
	float hole = 1.0 - smoothstep(0.10, 0.20, distance(hole_grid, vec2(0.5)));
	col = mix(col, shelf_color.rgb, hole * 0.55);
	// Prateleiras a cada 0,55 m: sombra da linha + regua de preco amarela.
	float shelf_phase = fract(local_pos.y / 0.55);
	float shelf_line = 1.0 - smoothstep(0.015, 0.045, min(shelf_phase, 1.0 - shelf_phase) * 0.55);
	col = mix(col, shelf_color.rgb, shelf_line * 0.9);
	float rail = smoothstep(0.03, 0.05, shelf_phase * 0.55)
		* (1.0 - smoothstep(0.09, 0.12, shelf_phase * 0.55));
	col = mix(col, rail_color.rgb, rail * 0.95);
	// Topo promocional (pilares de slalom viram ponta de gondola em oferta).
	col = mix(col, promo_color.rgb, smoothstep(promo_top_y, promo_top_y + 0.06, local_pos.y));
	// Tampa superior solida mais clara (prateleira de cima).
	float cap = smoothstep(0.55, 0.85, local_normal.y);
	col = mix(col, base_color.rgb * 1.12, cap);
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.36;
}
