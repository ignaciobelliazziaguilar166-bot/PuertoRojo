shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 asphalt_color : source_color = vec3(0.048, 0.052, 0.062);
uniform vec3 wet_color : source_color = vec3(0.018, 0.020, 0.028);

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += vnoise(p) * a;
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float grain = hash21(floor(p * 30.0));
	float patch = fbm(p * 0.11);
	float wet = smoothstep(0.48, 0.66, patch);
	float fine = fbm(p * 0.9);
	float crack = smoothstep(0.72, 0.95, fine) * 0.18;

	ALBEDO = mix(asphalt_color * (0.72 + 0.46 * grain), wet_color, wet * 0.7);
	ALBEDO *= 1.0 - crack;
	ROUGHNESS = mix(0.52 + 0.24 * grain, 0.075, wet * 0.9);
	METALLIC = mix(0.12, 0.72, wet);
	SPECULAR = 0.45;
}
