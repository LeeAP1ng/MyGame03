shader_type canvas_item;

uniform vec4 deep_color : source_color = vec4(0.05, 0.48, 0.72, 1.0);
uniform vec4 mid_color : source_color = vec4(0.09, 0.68, 0.86, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.26, 0.88, 0.94, 1.0);
uniform vec4 caustic_color : source_color = vec4(0.68, 0.97, 1.0, 1.0);
uniform vec4 sparkle_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float pixel_size : hint_range(1.0, 8.0) = 2.0;

uniform sampler2D shore_sdf_tex : filter_linear, repeat_disable;
uniform vec2 sdf_grid_min = vec2(-4.0, -4.0);
uniform vec2 sdf_grid_size = vec2(36.0, 32.0);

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
	// Lock every sample to the world-space pixel grid (zero tile seams)
	vec2 wp = floor(world_pos / pixel_size) * pixel_size;

	float gx = wp.x / tile_size.x;
	float gy = wp.y / tile_size.y;
	vec2 sdf_uv = (vec2(gx, gy) - sdf_grid_min) / sdf_grid_size;
	// R channel stores 0.5 at exact coastline, >0.5 in ocean, <0.5 on land
	float sdf_raw = texture(shore_sdf_tex, clamp(sdf_uv, vec2(0.0), vec2(1.0))).r;
	float ocean_depth = clamp((sdf_raw - 0.5) * 2.0, 0.0, 1.0);

	// Dual-layer opposing scrolling pixel noise (inspired by 2D Pixel Art Water)
	vec2 wuv = wp * 0.014;
	float n1 = value_noise(wuv * 1.35 + vec2(TIME * 0.28, TIME * 0.16));
	float n2 = value_noise(wuv * 1.90 + vec2(-TIME * 0.22, TIME * 0.24));
	float n3 = value_noise(wuv * 3.10 + vec2(TIME * 0.14, -TIME * 0.18));

	// Distorted water blend & depth color bands
	float ripple = (n1 + n2) * 0.5;
	float depth_banded = clamp(ocean_depth + (ripple - 0.5) * 0.16, 0.0, 1.0);
	vec3 col = mix(shallow_color.rgb, mid_color.rgb, smoothstep(0.02, 0.36, depth_banded));
	col = mix(col, deep_color.rgb, smoothstep(0.32, 0.88, depth_banded));

	// Crisp pixel-art caustic web (bright where two noise waves intersect)
	float caustic_diff = abs(n1 - n2);
	float caustic_web = step(caustic_diff, 0.075) * step(0.46, ripple);
	col = mix(col, caustic_color.rgb, caustic_web * (0.48 - ocean_depth * 0.18));

	// Secondary soft pixel ripple highlights
	float soft_wave = step(0.64, ripple * 0.7 + n3 * 0.3);
	col = mix(col, shallow_color.rgb, soft_wave * 0.22);

	// Random twinkling pixel sunlight sparkles (world-space quantized)
	vec2 sp_cell = floor(wp / (pixel_size * 4.0));
	float sp_seed = hash21(sp_cell);
	float sp_pulse = sin(TIME * 3.2 + sp_seed * 40.0);
	float sparkle = step(0.965, sp_seed) * step(0.72, sp_pulse) * step(0.45, n1);
	col = mix(col, sparkle_color.rgb, sparkle * 0.85);

	COLOR = vec4(col, 1.0);
}
