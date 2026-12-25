shader_type sky;
// The air the islands float in: a late afternoon, with the sun's disc, a few streaks of
// cloud above the horizon and a sea of clouds below it.
// Never reads TIME: a sky that moves has its light computed again on every frame.

uniform vec3 top_color : source_color;
uniform vec3 middle_color : source_color;
uniform vec3 horizon_color : source_color;
uniform vec3 cloud_light : source_color;
uniform vec3 cloud_shade : source_color;
uniform vec3 cloud_deep : source_color;
uniform vec3 sun_color : source_color;
uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;

float puffs(vec2 place) {
	return texture(cloud_noise, place).r * 0.66 + texture(cloud_noise, place * 0.34 + 0.6).r * 0.34;
}

void sky() {
	float up = EYEDIR.y;
	vec3 to_sun = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, -1.0, 0.0);
	float facing = max(dot(EYEDIR, to_sun), 0.0);

	vec3 air = mix(horizon_color, middle_color, smoothstep(0.0, 0.26, up));
	air = mix(air, top_color, smoothstep(0.16, 0.85, up));
	air += sun_color * (0.22 * pow(facing, 6.0) + 0.5 * pow(facing, 60.0));

	// Streaks: far away, so they lie flat and thin out upwards.
	vec2 above = EYEDIR.xz / (abs(up) + 0.16);
	float thick = puffs(above * vec2(0.1, 0.17));
	float streak = smoothstep(0.46, 0.78, thick) * smoothstep(0.02, 0.1, up) * smoothstep(0.6, 0.2, up);
	air = mix(air, mix(cloud_shade, cloud_light, smoothstep(0.5, 0.8, thick) + 0.5 * facing), streak * 0.8);

	float disc = smoothstep(0.99875, 0.99915, facing);
	air = mix(air, sun_color * 7.0, disc * (1.0 - 0.75 * streak));

	// The sea: a plane below everybody, of round tops lit from the side of the sun.
	vec2 below = EYEDIR.xz / max(-up, 0.03) * 0.1;
	float height = puffs(below);
	float lit = smoothstep(-0.12, 0.16, height - puffs(below + to_sun.xz * 0.022));
	vec3 sea = mix(cloud_deep, cloud_shade, smoothstep(0.25, 0.55, height));
	sea = mix(sea, cloud_light, lit * smoothstep(0.3, 0.75, height));
	sea += sun_color * 0.2 * pow(facing, 5.0);
	COLOR = mix(air, mix(horizon_color, sea, smoothstep(-0.01, -0.2, up)), smoothstep(0.0, -0.012, up));
}
