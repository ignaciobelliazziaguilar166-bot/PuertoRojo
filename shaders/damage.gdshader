shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.85, 0.02, 0.06, 1.0);

void fragment() {
	float d = length(UV - 0.5) * 1.45;
	float v = smoothstep(0.34, 0.95, d);
	COLOR = vec4(tint.rgb, v * intensity * 0.9);
}
