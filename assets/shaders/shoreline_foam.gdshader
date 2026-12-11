shader_type canvas_item;

uniform vec4 wet_sand_color : source_color = vec4(0.66, 0.50, 0.26, 1.0);
uniform vec4 shallow_surf_color : source_color = vec4(0.28, 0.90, 0.96, 1.0);
uniform vec4 foam_color : source_color = vec4(0.96, 1.0, 1.0, 1.0);
uniform float pixel_size : hint_range(1.0, 8.0) = 2.0;

uniform sampler2D shore_sdf_tex : filter_linear, repeat_disable;
uniform vec2 sdf_grid_min = vec2(-4.0, -4.0);
uniform vec2 sdf_grid_size = vec2(36.0, 32.0);
uniform vec4 pier_rect = vec4(20.0, 15.0, 4.0, 2.0);

uniform vec2 tile_size = vec2(64.0, 64.0);

varying vec2 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 wp = floor(world_pos / pixel_size) * pixel_size;

	float gx = wp.x / tile_size.x;
	float gy = wp.y / tile_size.y;

	// Keep the wooden pier deck cleanly above the lapping surf
	if (gx >= pier_rect.x && gx <= pier_rect.x + pier_rect.z &&
		gy >= pier_rect.y && gy <= pier_rect.y + pier_rect.w) {
		discard;
	}

	vec2 sdf_uv = (vec2(gx, gy) - sdf_grid_min) / sdf_grid_size;
	if (sdf_uv.x < 0.0 || sdf_uv.x > 1.0 || sdf_uv.y < 0.0 || sdf_uv.y > 1.0) {
		discard;
	}

	// Signed distance in tiles: <0 on beach/land, 0 at coastline, >0 in water
	float sdf_raw = texture(shore_sdf_tex, sdf_uv).r;
	float dist_tiles = (sdf_raw - 0.5) * 8.0;

	// Only process the coastal band around the beach-ocean transition
	if (dist_tiles < -1.15 || dist_tiles > 2.2) {
		discard;
	}

	// Organic pixel noise to break up the isometric diamond stair-stepping
	float n_edge = value_noise(wp * 0.028 + vec2(TIME * 0.16, -TIME * 0.12));
	float n_bubble = value_noise(wp * 0.068 + vec2(-TIME * 0.25, TIME * 0.20));
	float n_fine = value_noise(wp * 0.12 - vec2(TIME * 0.10, TIME * 0.15));

	// Gentle rhythmic surf washing up onto the sand and receding
	float tide = sin(TIME * 1.85 + gx * 0.55 - gy * 0.35 + n_edge * 2.2) * 0.24;
	float organic_d = dist_tiles + (n_edge - 0.5) * 0.58 + tide;

	vec3 out_col = vec3(0.0);
	float out_alpha = 0.0;

	// 1. Damp wet-sand band right where the waves reach
	if (organic_d < 0.05 && organic_d > -0.58) {
		float wet_t = smoothstep(-0.58, -0.05, organic_d);
		out_col = wet_sand_color.rgb;
		out_alpha = wet_t * 0.30;
	}

	// 2. Translucent turquoise shallow water lapping over the jagged beach border
	if (organic_d >= -0.22 && organic_d < 1.35) {
		float surf_a = smoothstep(-0.22, 0.16, organic_d) * (1.0 - smoothstep(0.45, 1.35, organic_d));
		out_col = mix(out_col, shallow_surf_color.rgb, 0.85);
		out_alpha = max(out_alpha, surf_a * 0.62);
	}

	// 3. Primary frothy pixel seafoam crest right at the leading edge of the wave
	float foam_band1 = step(-0.24, organic_d) * step(organic_d, 0.10 + (n_bubble - 0.5) * 0.24);
	float foam_holes1 = step(0.32, n_bubble * 0.7 + n_fine * 0.3);
	float foam1 = foam_band1 * foam_holes1;

	// 4. Secondary receding lacy pixel foam band slightly further out in the shallows
	float tide2 = sin(TIME * 1.85 - 1.45 + gx * 0.55 - gy * 0.35 + n_edge * 1.8) * 0.18;
	float d2 = dist_tiles + (n_edge - 0.5) * 0.45 + tide2 - 0.48;
	float foam_band2 = step(-0.10, d2) * step(d2, 0.12);
	float foam2 = foam_band2 * step(0.50, n_bubble * 0.6 + n_fine * 0.4) * 0.75;

	float total_foam = clamp(foam1 + foam2, 0.0, 1.0);
	if (total_foam > 0.01) {
		out_col = mix(out_col, foam_color.rgb, total_foam);
		out_alpha = max(out_alpha, total_foam * 0.92);
	}

	if (out_alpha <= 0.01) {
		discard;
	}

	COLOR = vec4(out_col, out_alpha);
}
