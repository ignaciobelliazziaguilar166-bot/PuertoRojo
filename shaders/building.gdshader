shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.035, 0.042, 0.060);
uniform vec3 window_warm : source_color = vec3(1.0, 0.72, 0.34);
uniform vec3 window_cool : source_color = vec3(0.30, 0.68, 1.0);
uniform float seed = 0.0;
uniform float lit_ratio = 0.42;
uniform float window_energy = 1.25;
uniform vec2 window_size = vec2(2.9, 3.3);

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7) + seed);
	p += dot(p, p + 27.42);
	return fract(p.x * p.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float roof = step(0.5, abs(n.y));

	vec2 uv = abs(n.x) > abs(n.z) ? vec2(world_pos.z, world_pos.y) : vec2(world_pos.x, world_pos.y);
	vec2 cell = uv / window_size;
	vec2 id = floor(cell);
	vec2 f = fract(cell);

	float frame = step(0.16, f.x) * step(f.x, 0.84) * step(0.24, f.y) * step(f.y, 0.80);
	float lit = step(1.0 - lit_ratio, hash21(id));
	float color_mix = step(0.55, hash21(id + vec2(13.7, 3.1)));
	vec3 wc = mix(window_warm, window_cool, color_mix);
	float flicker = 0.82 + 0.18 * sin(TIME * 1.9 + hash21(id) * 40.0);
	float band = step(0.88, hash21(vec2(id.y, seed)));
	wc = mix(wc, vec3(0.9, 0.95, 1.0), band * 0.5);

	vec3 wall_albedo = mix(base_color, base_color * 0.25, frame);
	float wall_rough = mix(0.82, 0.16, frame);
	float wall_metal = mix(0.0, 0.55, frame);
	vec3 emission = wc * frame * lit * flicker * window_energy;

	// plantas bajas: locales comerciales
	float street_level = 1.0 - smoothstep(0.4, 3.4, world_pos.y);
	vec3 shop = mix(vec3(1.0, 0.35, 0.55), vec3(0.25, 0.85, 1.0), hash21(vec2(floor(world_pos.x * 0.2), floor(world_pos.z * 0.2))));
	emission += shop * street_level * frame * 0.45;

	ALBEDO = mix(wall_albedo, base_color * 0.55, roof);
	ROUGHNESS = mix(wall_rough, 0.94, roof);
	METALLIC = mix(wall_metal, 0.0, roof);
	EMISSION = emission * (1.0 - roof);
}
