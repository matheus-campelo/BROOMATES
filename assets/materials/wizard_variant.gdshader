shader_type spatial;
// Variante de cor do mago (P2-P4) na GPU: remapeia a faixa teal do
// atlas P1 - manto/chapeu E o trim (punhos, frasco, barra), que na
// Onda 1 escapava da mascara estreita e ficava teal em toda variante.
// A mascara e suave (sem franja dura), o deslocamento de matiz preserva a
// variacao pintada e cada variante tem saturacao/valor proprios (amarelo
// claro de verdade, nao o petrol escuro com outro matiz).
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic;
uniform float target_hue : hint_range(0.0, 1.0) = 0.0;
uniform float saturation_scale : hint_range(0.0, 2.0) = 1.0;
uniform float value_scale : hint_range(0.0, 3.0) = 1.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.68;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.0;

// Matiz do teal petrol do atlas P1 (mediana dos pixels do manto: 0.547).
const float SOURCE_HUE = 0.547;

vec3 rgb_to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv_to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	// O atlas chega em linear (source_color); a direcao de arte foi
	// calibrada em sRGB, entao o remapeio roda em sRGB aproximado.
	vec3 srgb = pow(max(tex.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	vec3 hsv = rgb_to_hsv(srgb);
	float hue_dist = abs(fract(hsv.x - SOURCE_HUE + 0.5) - 0.5);
	// Banda larga p/ o trim medido no atlas: punho verde-salvia
	// matiz 0.39 sat 0.29 e frasco teal-acinzentado 0.47/0.25 (o vao
	// 0.28-0.36 do atlas e vazio; pele/barba/couro ficam fora).
	// (smoothstep c/ bordas invertidas e UB em GLSL e zerava o trim
	// neste driver - forma portavel: 1 - smoothstep(lo, hi, x).)
	// Rampa de saturacao baixa: no Compatibility o atlas nao decodifica
	// sRGB e a saturacao do trim cai p/ ~0.11 no espaco do shader (no
	// Forward+ fica ~0.25); o matiz ja isola a faixa, entao e seguro.
	float mask = (1.0 - smoothstep(0.155, 0.20, hue_dist))
		* smoothstep(0.04, 0.09, hsv.y);
	// Matiz converge p/ o alvo (variacao pintada comprimida a 30%):
	// deslocar o trim pelo delta inteiro o jogaria p/ magenta no P2;
	// convergindo, ele vira trim claro da propria cor da variante
	// (valor maior que o manto ja vem do atlas).
	float signed_dist = fract(hsv.x - SOURCE_HUE + 0.5) - 0.5;
	vec3 remapped = hsv_to_rgb(vec3(
		fract(target_hue + signed_dist * 0.30),
		clamp(hsv.y * saturation_scale, 0.0, 1.0),
		clamp(hsv.z * value_scale, 0.0, 1.0)));
	vec3 out_srgb = mix(srgb, remapped, mask);
	ALBEDO = pow(out_srgb, vec3(2.2));
	ROUGHNESS = roughness_value;
	METALLIC = metallic_value;
	SPECULAR = 0.5;
}
