shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 asphalt_color : source_color = vec3(0.055, 0.058, 0.066);
uniform vec3 wet_color : source_color = vec3(0.012, 0.014, 0.020);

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
	for (int i = 0; i < 5; i++) {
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
	float grain = hash21(floor(p * 35.0));
	float macro = fbm(p * 0.08);
	float fine = fbm(p * 1.4);
	float puddle = smoothstep(0.58, 0.72, macro + fine*0.15);
	float wet = smoothstep(0.42, 0.62, macro) * 0.75;

	// marcas de desgaste / parches
	float patch = smoothstep(0.62, 0.9, fbm(p*0.35 + 10.0));
	float cracks = smoothstep(0.78, 0.92, fbm(p*2.2)) * 0.12;

	// leve suciedad en juntas
	float joints = smoothstep(0.97, 1.0, abs(sin(p.x*0.35))) * 0.03;

	vec3 base = asphalt_color * (0.78 + 0.35 * grain);
	base = mix(base, base*1.25, patch*0.25);
	base -= cracks;
	base -= joints;
	vec3 wet_col = mix(wet_color, vec3(0.03,0.04,0.06), puddle*0.2);

	ALBEDO = mix(base, wet_col, clamp(wet + puddle*0.5, 0.0, 1.0));
	ROUGHNESS = mix(0.62 + 0.22 * grain, 0.05, clamp(wet*0.85 + puddle, 0.0, 1.0));
	METALLIC = mix(0.02, 0.65, clamp(wet*0.6 + puddle*0.9, 0.0, 1.0));
	SPECULAR = mix(0.35, 0.75, puddle);
}
