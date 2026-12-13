shader_type sky;
render_mode use_debanding;

uniform vec3 zenith_color : source_color = vec3(0.010, 0.014, 0.038);
uniform vec3 horizon_color : source_color = vec3(0.115, 0.055, 0.155);
uniform vec3 city_glow : source_color = vec3(0.42, 0.11, 0.09);
uniform vec3 moon_dir = vec3(-0.42, 0.36, -0.68);
uniform vec3 moon_color : source_color = vec3(0.72, 0.83, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y, -1.0, 1.0);
	vec3 col = mix(horizon_color, zenith_color, smoothstep(-0.02, 0.62, h));
	float glow = exp(-abs(h) * 8.0);
	col += city_glow * glow * 0.45;

	// estrellas
	if (h > 0.015) {
		vec2 sp = vec2(atan(dir.z, dir.x) * 1.7, asin(clamp(dir.y, -1.0, 1.0)));
		vec2 grid = sp * vec2(150.0, 95.0);
		vec2 id = floor(grid);
		vec2 f = fract(grid) - 0.5;
		float star = smoothstep(0.16, 0.0, length(f)) * step(0.982, hash21(id));
		float twinkle = 0.6 + 0.4 * sin(TIME * 1.7 + hash21(id) * 31.0);
		col += vec3(0.72, 0.83, 1.0) * star * twinkle * smoothstep(0.02, 0.24, h) * 1.5;
	}

	// luna y halo
	vec3 md = normalize(moon_dir);
	float md_dot = dot(dir, md);
	float moon = smoothstep(0.99930, 0.99962, md_dot);
	float halo = pow(max(md_dot, 0.0), 800.0) * 0.65 + pow(max(md_dot, 0.0), 55.0) * 0.10;
	col += moon_color * (moon * 2.6 + halo);

	// nubes finas
	vec2 cp = dir.xz / max(0.12, dir.y + 0.28) * 0.65;
	float clouds = sin(cp.x * 1.2 + TIME * 0.008) * 0.5 + sin(cp.y * 1.6 - TIME * 0.006) * 0.5;
	clouds += sin((cp.x + cp.y) * 2.7) * 0.25;
	clouds = smoothstep(0.55, 1.15, clouds) * smoothstep(0.02, 0.3, h);
	col = mix(col, vec3(0.09, 0.08, 0.14), clouds * 0.38);

	COLOR = col;
}
