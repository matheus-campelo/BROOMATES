shader_type spatial;

// Draws pieces of different plain colors in one call (MeshMerge): each point of the mesh
// brings its color, in sRGB, and in UV how rough it is and how much of a metal.

void vertex() {
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)),
			step(0.04045, COLOR.rgb));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = UV.x;
	METALLIC = UV.y;
}
