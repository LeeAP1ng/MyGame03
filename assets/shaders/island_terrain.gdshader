shader_type canvas_item;

uniform vec4 grass_main : source_color = vec4(0.45, 0.78, 0.30, 1.0);
uniform vec4 grass_light : source_color = vec4(0.54, 0.84, 0.35, 1.0);
uniform vec4 grass_deep : source_color = vec4(0.36, 0.69, 0.25, 1.0);
uniform vec4 grass_lip : source_color = vec4(0.31, 0.61, 0.22, 1.0);

uniform vec4 sand_dry : source_color = vec4(0.96, 0.85, 0.57, 1.0);
uniform vec4 sand_bright : source_color = vec4(0.99, 0.92, 0.69, 1.0);
uniform vec4 sand_damp : source_color = vec4(0.87, 0.72, 0.44, 1.0);
uniform vec4 sand_wet : source_color = vec4(0.73, 0.56, 0.32, 1.0);

uniform float pixel_size : hint_range(1.0, 8.0) = 2.0;

uniform sampler2D shore_sdf_tex : filter_linear, repeat_disable;
uniform vec2 sdf_grid_min = vec2(-4.0, -4.0);
uniform vec2 sdf_grid_size = vec2(88.0, 60.0);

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

	vec2 sdf_uv = (vec2(gx, gy) - sdf_grid_min) / sdf_grid_size;
	if (sdf_uv.x < 0.0 || sdf_uv.x > 1.0 || sdf_uv.y < 0.0 || sdf_uv.y > 1.0) {
		discard;
	}

	float sdf_raw = texture(shore_sdf_tex, sdf_uv).r;
	float dist_tiles = (sdf_raw - 0.5) * 8.0;

	// Quick reject deep open ocean
	if (dist_tiles > 0.65) {
		discard;
	}

	float n_edge = value_noise(wp * 0.014 + vec2(4.2, 8.7));
	float n_detail = value_noise(wp * 0.045 + vec2(11.3, 2.9));
	float n_patch = value_noise(wp * 0.010 + vec2(6.5, 3.1));

	// Organic curved pixel shoreline (< 0 on land/sand, > 0 ocean)
	float organic_d = dist_tiles + (n_edge - 0.5) * 0.54 + (n_detail - 0.5) * 0.16;
	if (organic_d > 0.06) {
		discard;
	}

	// Irregular scalloped beach width
	float beach_w = 1.65 + n_patch * 0.85 + (n_detail - 0.5) * 0.36;
	vec2 px_cell = floor(wp / (pixel_size * 2.0));
	float sp = hash21(px_cell);

	vec3 col = grass_main.rgb;
	if (organic_d > -beach_w) {
		// Irregular golden sandy beach with wet tidal swash, damp sand & dry sand
		if (organic_d > -0.26) {
			col = sand_wet.rgb;
		} else if (organic_d > -0.72) {
			col = sand_damp.rgb;
		} else {
			col = mix(sand_dry.rgb, sand_bright.rgb, step(0.62, n_detail));
			if (sp > 0.992) {
				col = vec3(0.98, 0.78, 0.78); // tiny pink seashell pixel
			} else if (sp < 0.015) {
				col = vec3(0.74, 0.66, 0.52); // tiny beach pebble
			}
		}
	} else {
		// Lush meadow grass with scalloped overhanging border edge
		if (organic_d > -beach_w - 0.18) {
			col = grass_lip.rgb;
		} else if (n_patch > 0.62) {
			col = grass_light.rgb;
		} else if (n_patch < 0.34) {
			col = grass_deep.rgb;
		}
		if (sp > 0.989 && organic_d < -beach_w - 0.35) {
			col = vec3(1.0, 0.96, 0.58); // pixel wildflower
		} else if (sp > 0.978 && sp <= 0.984) {
			col = grass_light.rgb;
		}
	}

	COLOR = vec4(col, 1.0);
}
