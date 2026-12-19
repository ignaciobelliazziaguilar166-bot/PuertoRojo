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
varying vec3 local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7) + seed);
	p += dot(p, p + 27.42);
	return fract(p.x * p.y);
}

float noise(vec2 p){
	vec2 i=floor(p); vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	float a=hash21(i); float b=hash21(i+vec2(1,0)); float c=hash21(i+vec2(0,1)); float d=hash21(i+vec2(1,1));
	return mix(mix(a,b,f.x), mix(c,d,f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_pos = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float roof = step(0.55, abs(n.y));

	vec2 uv = abs(n.x) > abs(n.z) ? vec2(world_pos.z, world_pos.y) : vec2(world_pos.x, world_pos.y);
	vec2 cell = uv / window_size;
	vec2 id = floor(cell);
	vec2 f = fract(cell);

	// marco y vidrio
	float frame_outer = step(0.10, f.x) * step(f.x, 0.90) * step(0.18, f.y) * step(f.y, 0.86);
	float frame_inner = step(0.18, f.x) * step(f.x, 0.82) * step(0.26, f.y) * step(f.y, 0.78);
	float frame = frame_outer - frame_inner;
	float glass = frame_inner;
	// división de ventana
	float mullion = step(0.48, f.x) * step(f.x, 0.52) * glass;
	glass *= (1.0 - mullion);
	frame = clamp(frame + mullion * 0.7, 0.0, 1.0);

	float rnd = hash21(id);
	float lit = step(1.0 - lit_ratio, rnd);
	float color_mix = step(0.55, hash21(id + vec2(13.7, 3.1)));
	vec3 wc = mix(window_warm, window_cool, color_mix);
	float flicker = 0.85 + 0.15 * sin(TIME * (1.2 + rnd*2.0) + rnd * 40.0);
	float band = step(0.9, hash21(vec2(id.y, seed + 2.0)));
	wc = mix(wc, vec3(0.9, 0.95, 1.0), band * 0.45);

	// cortinas/persianas
	float curtain = smoothstep(0.35, 0.75, hash21(id + 7.3));
	float interior = mix(0.25, 0.95, noise(f*vec2(2.0,6.0) + id*0.1));

	// muro concreto con suciedad
	float grime = noise(uv * 0.18 + seed) * 0.18;
	float streak = smoothstep(0.55, 0.9, noise(vec2(uv.x*0.7, uv.y*0.05))) * 0.12;
	float bottom = 1.0 - smoothstep(0.0, 10.0, world_pos.y);
	vec3 concrete = base_color * (0.82 + 0.25 * noise(uv*0.6));
	concrete *= (1.0 - grime - streak*0.6);
	concrete = mix(concrete, concrete * 0.55, bottom * 0.35);

	vec3 wall_albedo = mix(concrete, concrete * 0.35, frame_outer);
	wall_albedo = mix(wall_albedo, vec3(0.03,0.04,0.06), glass * 0.75);
	float wall_rough = mix(0.86, 0.42, frame);
	wall_rough = mix(wall_rough, 0.08, glass);
	float wall_metal = mix(0.02, 0.35, frame);
	wall_metal = mix(wall_metal, 0.25, glass);

	vec3 emission = vec3(0.0);
	emission += wc * glass * lit * flicker * window_energy * mix(0.45, 1.0, interior);
	emission += wc * glass * lit * curtain * 0.15;
	// reflejo falso en vidrio apagado
	emission += vec3(0.05,0.08,0.14) * glass * (1.0 - lit) * (0.3 + 0.2*noise(uv*1.5));

	// plantas bajas: locales comerciales
	float street_level = 1.0 - smoothstep(0.4, 3.8, world_pos.y);
	vec3 shop = mix(vec3(1.0, 0.35, 0.55), vec3(0.25, 0.85, 1.0), hash21(vec2(floor(world_pos.x * 0.2), floor(world_pos.z * 0.2))));
	emission += shop * street_level * frame_outer * 0.35;

	ALBEDO = mix(wall_albedo, base_color * 0.45, roof);
	ROUGHNESS = mix(wall_rough, 0.95, roof);
	METALLIC = mix(wall_metal, 0.0, roof);
	EMISSION = emission * (1.0 - roof);
}
