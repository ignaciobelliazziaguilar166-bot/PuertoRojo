shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.5;
uniform float grain_amount : hint_range(0.0, 0.1) = 0.022;
uniform float chromatic : hint_range(0.0, 0.01) = 0.0011;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float ab = chromatic * length(c) * 1.7;
	vec3 col;
	col.r = texture(screen_texture, uv + c * ab).r;
	col.g = texture(screen_texture, uv).g;
	col.b = texture(screen_texture, uv - c * ab).b;

	float vig = smoothstep(0.92, 0.24, length(c));
	col *= mix(1.0 - vignette_strength, 1.0, vig);

	float grain = hash21(floor(uv * vec2(1600.0, 900.0)) + fract(TIME) * 97.0) - 0.5;
	col += grain * grain_amount;
	COLOR = vec4(col, 1.0);
}
