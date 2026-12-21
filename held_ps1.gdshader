// Still Here (Agge 2026-12-17): held items in the look of late-90s console
// games, like Don't Sleep with the Fishes: few polygons, the detail painted
// in. Vertices snap to a coarse screen grid (the slight wobble), light is
// painted from above with a warm key and a cool fill, edges facing away go
// dark like an inked outline, and colour falls into bands with a dither.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
uniform bool use_tex = false;
uniform vec3 uv_scale = vec3(1.0);
uniform float metal = 0.0;
uniform float glow = 0.0;          // 1 = lit from inside (lens, flame)
uniform vec2 snap_res = vec2(320.0, 180.0);
uniform vec3 key_dir = vec3(-0.4, 0.8, 0.45);
uniform vec4 key_col : source_color = vec4(1.0, 0.9, 0.75, 1.0);
uniform vec4 fill_col : source_color = vec4(0.45, 0.52, 0.62, 1.0);
uniform float bands = 12.0;

varying vec3 vnorm;

void vertex() {
	vnorm = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 ndc = clip.xy / clip.w;
	ndc = floor(ndc * snap_res * 0.5 + 0.5) / (snap_res * 0.5);
	clip.xy = ndc * clip.w;
	POSITION = clip;
	UV = UV * uv_scale.xy;
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return m[i] / 16.0 - 0.5;
}

void fragment() {
	vec3 base = albedo.rgb;
	if (use_tex) base *= texture(tex, UV).rgb;
	vec3 n = normalize(vnorm);
	if (!FRONT_FACING) n = -n;
	vec3 kd = normalize((VIEW_MATRIX * vec4(key_dir, 0.0)).xyz);
	float lam = max(dot(n, kd), 0.0);
	float up = n.y * 0.5 + 0.5;
	vec3 lit = base * (fill_col.rgb * (0.55 + 0.25 * up) + key_col.rgb * lam * 0.85);
	// Metal: a hard, painted highlight band.
	float spec = pow(max(dot(reflect(-kd, n), vec3(0.0, 0.0, 1.0)), 0.0), 12.0);
	lit += key_col.rgb * spec * metal * 0.9;
	// Edges that turn away from you go dark, like an outline.
	float rim = 1.0 - clamp(dot(n, vec3(0.0, 0.0, 1.0)), 0.0, 1.0);
	lit *= 1.0 - smoothstep(0.55, 0.95, rim) * 0.55;
	lit = mix(lit, base * 1.15, glow);
	// Banding with an ordered dither.
	float d = bayer4(floor(FRAGCOORD.xy * 0.5)) * 0.6 / bands;
	lit = floor((lit + d) * bands + 0.5) / bands;
	ALBEDO = clamp(lit, 0.0, 1.0);
}
