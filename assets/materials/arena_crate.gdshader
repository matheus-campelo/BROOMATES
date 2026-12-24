shader_type spatial;
// Caixa de papelao/madeira de estoque: moldura escura, fita em cruz,
// faixa impressa promocional e etiqueta de preco amarela (UV da caixa).
// Variantes por uniform: papelao, pesada terracota, leve amarela, palete.
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.72, 0.50, 0.29, 1.0);
uniform vec4 frame_color : source_color = vec4(0.42, 0.28, 0.16, 1.0);
uniform vec4 tape_color : source_color = vec4(0.88, 0.80, 0.64, 1.0);
uniform vec4 stripe_color : source_color = vec4(0.76, 0.30, 0.24, 1.0);
uniform vec4 tag_color : source_color = vec4(0.96, 0.76, 0.20, 1.0);
uniform float roughness_value : hint_range(0.0, 1.0) = 0.86;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	vec3 col = base_color.rgb;
	col *= 0.96 + 0.07 * hash12(floor(uv * 9.0));
	// Faixa impressa desbotada.
	float stripe = smoothstep(0.66, 0.69, uv.y) * (1.0 - smoothstep(0.78, 0.81, uv.y));
	col = mix(col, stripe_color.rgb, stripe * 0.75);
	// Fita adesiva em cruz.
	float tape = max(1.0 - smoothstep(0.055, 0.075, abs(uv.x - 0.5)),
		1.0 - smoothstep(0.055, 0.075, abs(uv.y - 0.5)));
	col = mix(col, tape_color.rgb, tape * 0.85);
	// Moldura das bordas (leitura toy de caixa reforcada).
	float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	col = mix(frame_color.rgb, col, smoothstep(0.045, 0.085, edge));
	// Etiqueta de preco com ponto vermelho.
	vec2 tag_min = vec2(0.76, 0.10);
	vec2 tag_max = vec2(0.93, 0.27);
	float tag = step(tag_min.x, uv.x) * step(uv.x, tag_max.x)
		* step(tag_min.y, uv.y) * step(uv.y, tag_max.y);
	col = mix(col, tag_color.rgb, tag);
	float dot_mask = 1.0 - smoothstep(0.028, 0.04, distance(uv, vec2(0.845, 0.185)));
	col = mix(col, stripe_color.rgb, dot_mask);
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.32;
}
