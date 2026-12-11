shader_type canvas_item;

uniform vec4 vignette_color : source_color = vec4(0.06, 0.16, 0.28, 1.0);
uniform vec4 sun_glow_color : source_color = vec4(1.0, 0.97, 0.84, 1.0);
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.10;
uniform float sun_glow_strength : hint_range(0.0, 0.4) = 0.09;
uniform float warmth : hint_range(0.0, 1.0) = 0.20;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered * vec2(1.12, 1.0));
	float vig = smoothstep(0.45, 0.96, dist) * vignette_strength;

	// Crisp top-left tropical island sunlight wash
	float sun_dist = length(UV - vec2(0.16, 0.08));
	float sun = pow(clamp(1.0 - sun_dist * 0.92, 0.0, 1.0), 2.4) * sun_glow_strength * (0.75 + warmth * 0.45);

	vec3 col = mix(vignette_color.rgb, sun_glow_color.rgb, clamp(sun / max(vig + sun, 0.0001), 0.0, 1.0));
	float alpha = clamp(vig + sun, 0.0, 0.34);
	COLOR = vec4(col, alpha);
}
