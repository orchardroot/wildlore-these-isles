shader_type spatial;
// The zone's ground: vertex colour like the solid material, plus weather. Vertex alpha 0 marks hard
// surfaces (roads, cobbles, platforms) that darken and shine when `wet`; `frost` rimes the flat tops.
// Soft ground has alpha 1, or 0.5 at a corner touching water (damp, see below).
// Medium and High graphics (SkyAndLight.apply_quality) add these touches, all 0 on Low so it looks as it always has:
// `ao` darkens the ground at the foot of walls and banks (UV.x, baked per corner by ZoneBuilder), `detail` mottles
// soft ground (UV.y: 1 grass, 0.5 paths and sand, 0 paving and floors) and `clouds` drifts cloud shadows over it.
// With `detail` on, grass also gets brushed blades, paths and sand meet it with a worn, ragged edge (UV2.x the
// sides that meet it, UV2.y the packed colour across the edge, ZoneBuilder.wear_mask/wear_partner), ground by the water is
// damp and dark, and in the rain puddles gather on paving and paths with raindrops ringing in them.
uniform float wet = 0.0;
uniform float frost = 0.0;
uniform float ao = 0.0;
uniform float detail = 0.0;
uniform float clouds = 0.0;
// The season on the soft ground (Seasonal.tint_ground sets these from the date, as it does for the trees): spring freshens
// the grass and scatters daisies, autumn burns it to ochre, winter bleaches it pale. Roads and floors (UV.y 0) never change.
uniform float spring = 0.0;
uniform float autumn = 0.0;
uniform float winter = 0.0;
uniform vec2 cloud_drift = vec2(0.35, 0.12);  // world units a second

varying float up;
varying vec3 world_pos;
varying vec2 local_pos;  // the mesh's own x and z: tile edges fall on whole numbers

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Value noise from a 256x256 table of random values (Meshes.noise_texture): one bilinear fetch, nudged to the
// smoothstep curve, gives what four hashes and three mixes did, at a fraction of the cost on the 2013 iMac.
uniform sampler2D noise_tex : filter_linear, repeat_enable;

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(noise_tex, (i + f + 0.5) / 256.0, 0.0).r;
}

// ZoneBuilder.pack_colour: 6 bits a channel, plus one.
vec3 unpack_colour(float packed) {
	float p = floor(packed + 0.5) - 1.0;
	float r = floor(p / 4096.0);
	float g = floor((p - r * 4096.0) / 64.0);
	float b = p - r * 4096.0 - g * 64.0;
	return vec3(r, g, b) / 63.0;
}

void vertex() {
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_pos = VERTEX.xz;
}

void fragment() {
	vec3 c = COLOR.rgb;  // vertex colours arrive linear here, as the solid material sees them
	float hard = 1.0 - step(0.25, COLOR.a);
	float level = smoothstep(0.6, 0.95, up);
	float soft_mark = UV.y;
	float grass = smoothstep(0.7, 1.0, UV.y);
	float pathy = step(0.25, UV.y) * (1.0 - step(0.75, UV.y));  // paths, sand, scree and bog
	if (detail > 0.0) {
		vec2 wp = world_pos.xz;
		if (UV2.y > 0.5 && UV2.x > 0.5) {
			// a worn edge: along the sides marked in UV2.x the grass frays a little way onto the path, raggedly,
			// and the grass beside a path is trodden a shade darker
			vec3 other = unpack_colour(UV2.y);
			float mask = floor(UV2.x + 0.5);
			vec2 lp = fract(local_pos);
			float d = 1.0;
			if (mod(mask, 2.0) > 0.5) { d = min(d, lp.y); }
			if (mod(floor(mask / 2.0), 2.0) > 0.5) { d = min(d, 1.0 - lp.x); }
			if (mod(floor(mask / 4.0), 2.0) > 0.5) { d = min(d, 1.0 - lp.y); }
			if (floor(mask / 8.0) > 0.5) { d = min(d, lp.x); }
			float rag = 0.08 + (vnoise(wp * 3.1) - 0.5) * 0.16 + (vnoise(wp * 9.0) - 0.5) * 0.07;
			float to_grass = pathy * (1.0 - smoothstep(rag - 0.012, rag + 0.012, d)) * level;
			c = mix(c, other, to_grass);
			soft_mark = mix(soft_mark, 1.0, to_grass);
			grass = mix(grass, 1.0, to_grass);
			pathy *= 1.0 - to_grass;
			float trod = 1.0 - smoothstep(0.0, 0.14, d - max(rag, 0.0) * pathy);
			c *= 1.0 - trod * 0.08 * level;
		}
		// soft ground: broad patches of lusher and drier growth, then a fine speckle of tufts and clover
		float soft = soft_mark * level;
		float patches = vnoise(wp * 0.55) * 0.65 + vnoise(wp * 1.7) * 0.35;
		float speck = vnoise(wp * 9.0);
		vec3 lush = c * vec3(0.84, 0.95, 0.84);
		vec3 dry = c * vec3(1.06, 1.02, 0.84);
		c = mix(c, mix(lush, dry, smoothstep(0.3, 0.75, patches)), soft * detail * 0.45);
		c *= 1.0 + (speck - 0.5) * 0.16 * soft * detail;
		// grass: blades brushed in short upright strokes (long along z, which is up the screen), lighter at the tips
		float g = grass * level * detail;
		if (g > 0.0) {
			float blade = vnoise(vec2(wp.x * 13.0, wp.y * 3.0 + vnoise(wp * 2.5) * 1.5));
			float blade2 = vnoise(vec2(wp.x * 21.0 + 5.0, wp.y * 4.5));
			float strokes = smoothstep(0.35, 0.85, blade) * 0.6 + smoothstep(0.5, 0.9, blade2) * 0.4;
			c *= 1.0 + (strokes - 0.42) * 0.1 * g;
			c += vec3(0.012, 0.018, 0.004) * smoothstep(0.75, 0.95, blade2) * g;
		}
		// paths and sand: a scatter of small stones and a little grit
		float pg = pathy * level * detail;
		if (pg > 0.0) {
			vec2 cell = floor(wp * 6.0);
			vec2 inner = fract(wp * 6.0) - 0.5;
			float stone = step(0.82, hash(cell)) * (1.0 - smoothstep(0.12, 0.22, length(inner - (vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5) * 0.5)));
			c = mix(c, c * vec3(1.18, 1.15, 1.1), stone * 0.6 * pg);
			c *= 1.0 + (vnoise(wp * 14.0) - 0.5) * 0.1 * pg;
		}
		// damp ground at the water's edge: darker and cooler, a ragged tide line rather than a ruled one
		float damp = clamp((1.0 - COLOR.a) * 2.0, 0.0, 1.0) * (1.0 - hard);
		if (damp > 0.0) {
			float tide = smoothstep(0.3, 0.7, damp + (vnoise(wp * 3.2) - 0.5) * 0.4);
			c = mix(c, c * vec3(0.7, 0.74, 0.8), tide * level * detail);
		}
	}
	grass *= level;
	if (grass > 0.0) {
		float lum = dot(c, vec3(0.299, 0.587, 0.114));
		c = mix(c, c * vec3(0.9, 1.12, 0.78) + vec3(0.0, 0.025, 0.0), spring * 0.45 * grass);
		c = mix(c, vec3(0.62, 0.4, 0.14) * (0.55 + lum * 1.7), autumn * 0.62 * grass);
		c = mix(c, vec3(lum) * vec3(1.12, 1.16, 1.18) + vec3(0.07, 0.075, 0.085), winter * 0.55 * grass);
		if (spring > 0.0 && detail > 0.0) {
			float daisy = step(0.985, vnoise(world_pos.xz * 7.3 + 11.0));
			c = mix(c, mix(vec3(0.95, 0.95, 0.88), vec3(0.97, 0.85, 0.3), step(0.5, hash(floor(world_pos.xz * 7.3)))), daisy * spring * grass * 0.7);
		}
	}
	if (ao > 0.0) {
		float occ = smoothstep(0.0, 1.0, UV.x);
		c *= 1.0 - occ * ao * 0.42;
	}
	c *= 1.0 - wet * (0.12 + 0.24 * hard);
	float rough = mix(1.0, 0.32, wet * hard);
	float spec = 0.55 * wet * hard;
	if (wet > 0.05 && detail > 0.0) {
		// puddles in the dips of paving and paths, and rings where the rain lands in them
		float lie = (hard + pathy * 0.7) * level;
		float puddle = smoothstep(0.6, 0.7, vnoise(world_pos.xz * 0.7 + 3.0)) * lie * smoothstep(0.05, 0.5, wet);
		vec2 cell = floor(world_pos.xz * 2.5);
		vec2 inner = fract(world_pos.xz * 2.5) - 0.5 - (vec2(hash(cell + 1.7), hash(cell + 3.1)) - 0.5) * 0.4;
		float t = fract(TIME * 0.9 + hash(cell));
		float ring = (1.0 - smoothstep(0.0, 0.045, abs(length(inner) - t * 0.42))) * (1.0 - t);
		c = mix(c, c * 0.8 + vec3(0.02, 0.026, 0.036), puddle * 0.8);
		c += vec3(0.14, 0.15, 0.17) * ring * wet * max(puddle, hard * 0.4);
		rough = mix(rough, 0.06, puddle);
		spec = mix(spec, 0.8, puddle);
	}
	c = mix(c, vec3(0.6, 0.66, 0.74), frost * level * (0.38 - 0.14 * hard));
	if (clouds > 0.0) {
		vec2 cp = world_pos.xz * 0.07 + TIME * cloud_drift * 0.07;
		float cloud = smoothstep(0.52, 0.78, vnoise(cp) * 0.7 + vnoise(cp * 2.3 + 4.1) * 0.3);
		c *= 1.0 - cloud * clouds * 0.15;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
