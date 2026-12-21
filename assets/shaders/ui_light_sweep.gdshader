shader_type canvas_item;

uniform float sweep_speed : hint_range(0.1, 2.0) = 0.32;
uniform float sweep_width : hint_range(0.04, 0.5) = 0.12;
uniform float sweep_intensity : hint_range(0.0, 1.0) = 0.38;
uniform vec4 sweep_color : source_color = vec4(0.65, 0.95, 1.0, 1.0);

void fragment() {
	float phase = fract(TIME * sweep_speed);
	// Sweep only during the first 45% of each cycle so there is a clean pause between sweeps.
	float active_t = clamp(phase / 0.45, 0.0, 1.0);
	float active_mask = step(phase, 0.45);
	float sweep_pos = mix(-0.25, 1.35, active_t);
	float coord = SCREEN_UV.x + SCREEN_UV.y * 0.26;
	float band = smoothstep(sweep_width, 0.0, abs(coord - sweep_pos)) * active_mask;
	COLOR.rgb += sweep_color.rgb * band * sweep_intensity * COLOR.a;
}
