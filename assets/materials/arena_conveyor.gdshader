shader_type spatial;
// Rampa como esteira de caixa: cinta teal escura com taliscas
// transversais e trilhos laterais amarelos de seguranca.
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 belt_color : source_color = vec4(0.16, 0.38, 0.40, 1.0);
uniform vec4 slat_color : source_color = vec4(0.24, 0.52, 0.52, 1.0);
uniform vec4 rail_color : source_color = vec4(0.96, 0.76, 0.20, 1.0);
uniform float half_width : hint_range(0.1, 5.0) = 1.5;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.84;

varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec3 col = belt_color.rgb;
	float slat_phase = fract(local_pos.z / 0.55);
	float slat = smoothstep(0.0, 0.06, slat_phase) * (1.0 - smoothstep(0.10, 0.16, slat_phase));
	col = mix(col, slat_color.rgb, slat);
	float chevron = 1.0 - smoothstep(0.03, 0.06,
		abs(fract((local_pos.z + abs(local_pos.x) * 0.6) / 1.1) - 0.5) * 1.1);
	col = mix(col, rail_color.rgb, chevron * 0.35);
	float rail = smoothstep(half_width - 0.28, half_width - 0.20, abs(local_pos.x));
	col = mix(col, rail_color.rgb, rail);
	// Laterais/fundo da esteira: carenagem menta escura.
	float top = smoothstep(0.45, 0.85, local_normal.y);
	col = mix(slat_color.rgb * 0.75, col, top);
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.34;
}
