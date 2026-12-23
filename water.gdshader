// Still Here (Agge 2026-12-17): water that moves. Two layers of drifting
// ripples bend the surface, the sky shows in it at a low angle (fresnel), a
// soft swell lifts the mesh, sun glints come and go, a creek carries foam
// streaks downstream and a lake laps a thin line of foam on the shore.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform vec4 deep : source_color = vec4(0.09, 0.15, 0.17, 1.0);
uniform vec4 shallow : source_color = vec4(0.20, 0.29, 0.29, 1.0);
uniform vec4 sky : source_color = vec4(0.60, 0.68, 0.72, 1.0);
uniform vec4 foam_color : source_color = vec4(0.80, 0.84, 0.84, 1.0);
uniform vec2 flow = vec2(0.0, 0.0);      // world units per second the pattern drifts
uniform float swell = 1.0;               // vertex wave height
uniform float chop = 1.0;                // ripple strength in the normal
uniform float ripple_scale = 1.0;
uniform float creek = 0.0;               // 1 = foam streaks along the flow
uniform float shore_z = -9999.0;         // lake: foam line where the water meets the bank
uniform float sky_mix = 0.6;
uniform float rainfall = 0.0;
uniform float ice = 0.0;
uniform vec4 far_tint : source_color = vec4(0.13, 0.18, 0.16, 1.0); // the treeline mirrored far out                 // winter: calmer, greyer

varying vec3 wpos;
varying vec2 luv;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}
float surface(vec2 p, float t) {
	vec2 f = flow * t;
	float a = fbm(p * 0.85 * ripple_scale - f + vec2(t * 0.06, t * 0.035));
	float b = fbm(p * 1.9 * ripple_scale - f * 1.35 + vec2(-t * 0.05, t * 0.07));
	return a * 0.6 + b * 0.4;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	luv = UV;
	float t = TIME * (1.0 - ice);
	float calm = 1.0 - ice * 0.85;
	float h = sin(wpos.x * 0.55 + wpos.z * 0.2 + t * 0.9) * 0.025
		+ sin(wpos.z * 1.1 - t * 1.4 + wpos.x * 0.35) * 0.016
		+ sin((wpos.x - flow.x * t * 3.0) * 2.2) * 0.008 * length(flow);
	VERTEX.y += h * swell * calm;
}

void fragment() {
	float t = TIME * (1.0 - ice);
	// v0.99: decided per small square, like the ground it meets.
	vec2 p = floor(wpos.xz * 64.0) / 64.0;
	float e = 0.06;
	float n = surface(p, t);
	float nx = surface(p + vec2(e, 0.0), t);
	float nz = surface(p + vec2(0.0, e), t);
	float calm = 1.0 - ice * 0.8;
	// Far water is smoother: small ripples blur together with distance.
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float near = clamp(7.0 / max(dist, 0.1), 0.12, 1.0);
	vec3 nw = normalize(vec3((n - nx) * chop * calm * near * 9.0, 1.0, (n - nz) * chop * calm * near * 9.0));
	if (ice > .5) nw = vec3(0.0, 1.0, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 col = mix(deep.rgb, shallow.rgb, smoothstep(0.25, 0.75, n));
	col = mix(col, sky.rgb, clamp(fres * sky_mix, 0.0, 0.55));
	// Far out, the dark far shore lies mirrored in the water.
	col = mix(col, far_tint.rgb, (1.0-smoothstep(0.13, 0.35, near)) * 0.55);
	// Sun glints that wink in and out.
	float g = fbm(p * 3.1 + vec2(t * 0.25, -t * 0.18));
	col += smoothstep(0.74, 0.82, g) * 0.13 * sky.rgb * calm * near;
	// Creek: foam streaks pulled downstream, more of them near the banks and over stones.
	if (creek > 0.0) {
		float edge = abs(luv.y - 0.5) * 2.0;
		float streak = fbm(vec2((p.x - flow.x * t * 1.6) * 0.9, p.y * 7.0));
		float foam = smoothstep(0.62, 0.78, streak + edge * edge * 0.25) * creek;
		col = mix(col, foam_color.rgb, foam * 0.4);
	}
	// Lake: a thin line of foam that comes and goes with the lap of the water.
	// v0.94: the same bend as terrain.shoreline().
	float lx = wpos.x + 300.0;
	float d = wpos.z - shore_z - (sin(lx * 0.45) * 0.75 + sin(lx * 1.13 + 1.0) * 0.28) * smoothstep(3.0, 6.5, abs(lx - 0.8));
	if (d > -0.5 && d < 1.6) {
		float lap = 0.35 + 0.25 * sin(t * 1.3 + p.x * 0.6);
		// v0.99: a lacy edge a hand wide, not a white sheet: up close the
		// old one filled half the picture.
		d = floor(d * 64.0) / 64.0;
		float edge = smoothstep(lap - 0.10, lap - 0.02, d) * (1.0 - smoothstep(lap, lap + 0.06, d));
		// Up close it is bubbles and gaps, not flakes of paint.
		float close = 1.0 - smoothstep(2.0, 5.0, dist);
		float bubbles = mix(1.0, step(0.55, hash(p * 64.0 + floor(t * 1.5))), close);
		float lace = step(0.52, fbm(p * mix(7.0, 19.0, close) + vec2(t * 0.10, -t * 0.06))) * bubbles;
		float left_behind = (1.0 - smoothstep(0.0, lap, d)) * step(0.62, fbm(p * mix(9.0, 23.0, close) + vec2(3.0, t * 0.05))) * bubbles;
		col = mix(col, foam_color.rgb, clamp(edge * lace * 0.55 + left_behind * 0.22, 0.0, 0.6) * mix(1.0, 0.45, close));
	}
	if (rainfall > 0.0 && dist < 23.0 && ice < 0.5) {
		vec2 cell = p * 1.45;
		float seed = hash(floor(cell));
		float clock = t * (1.14 + seed*.66) + seed;
		float age = fract(clock);
		vec2 cycle = floor(cell)+floor(clock)*vec2(17.,7.);
		vec2 center = .25+.5*vec2(hash(cycle),hash(cycle+vec2(9.,19.)));
		float ring = abs(length(fract(cell)-center) - .235*age);
		float drop = (1.0-smoothstep(.018,.055,ring))*(1.0-age)*step(hash(cycle+8.),rainfall*.62);
		col = mix(col,foam_color.rgb,drop*.24*(1.0-smoothstep(12.,23.,dist)));
	}
	if (ice > .5) {
		// v0.94: it reads as ice, not as still water: pale and flat, long dark
		// cracks, and snow that the wind has left in low drifts.
		vec2 q = floor(p*14.0)/14.0;
		float seam = abs(vnoise(p*.45+vec2(vnoise(p*3.)*.09))-.47);
		float vein = abs(vnoise(p*1.3+vec2(7.,vnoise(p*5.)*.12))-.52);
		col = mix(vec3(.30,.40,.44),vec3(.42,.51,.54),fbm(q*.8));
		col = mix(col,sky.rgb,clamp(fres*.5,0.,.45));
		col += vec3(.10,.12,.13)*(1.0-smoothstep(.0,.012,vein))*.6;
		col *= 1.0-.45*(1.0-smoothstep(.001,.010,seam));
		float drift = fbm(vec2(q.x*.35,q.y*1.05)+vec2(3.));
		col = mix(col,vec3(.72,.78,.82),smoothstep(.50,.56,drift)*.85);
	}
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.65, 0.34, near), 0.4, ice);
	METALLIC = 0.0;
	SPECULAR = mix(0.02, 0.17, near * near);
}
