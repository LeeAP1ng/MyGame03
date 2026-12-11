shader_type canvas_item;

uniform float sway_strength : hint_range(0.0, 24.0) = 3.5;
uniform float sway_speed : hint_range(0.0, 8.0) = 1.8;
uniform float phase_offset : hint_range(0.0, 6.28318) = 0.0;
uniform float shake_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	// Anchor the base (UV.y == 1.0) so roots/trunks stay planted while the canopy sways.
	float weight = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.4);
	float wind = sin(TIME * sway_speed + phase_offset) * sway_strength;
	float burst = sin(TIME * 38.0 + phase_offset) * 7.5 * shake_intensity;
	VERTEX.x += (wind + burst) * weight;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 rgb = mix(tex.rgb, vec3(1.0, 0.97, 0.86), hit_flash * 0.55);
	COLOR = vec4(rgb, tex.a) * COLOR;
}
