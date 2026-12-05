shader_type spatial;
render_mode cull_disabled, specular_disabled;
// The far scenery behind a battle (BattleBackdrop): vertex-coloured ridges, treelines and roofs that fade into the
// sky's colour with distance (aerial perspective) and sink into a low mist in the valleys, so the stage stands in
// front of a landscape with depth instead of a wall. Lit by the sun like the stage, but the haze is emitted, so a
// far hill glows the colour of the sky at golden hour and goes to a blue silhouette at night.
uniform vec3 haze : source_color = vec3(0.62, 0.76, 0.86);
uniform float near_d = 20.0;    // no haze nearer than this (metres from the camera)
uniform float far_d = 110.0;    // full haze here
uniform float strength = 0.82;  // how far the farthest things go into the haze (1: gone)
uniform float mist = 0.35;      // the low valley mist, 0..1
uniform float mist_top = 3.0;   // how high it reaches (world y)
varying float dist;
varying float wy;

void vertex() {
	dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float k = clamp((dist - near_d) / max(1.0, far_d - near_d), 0.0, 1.0);
	k = strength * (1.0 - (1.0 - k) * (1.0 - k));  // eases in fast, so even the middle distance softens
	float m = mist * (1.0 - smoothstep(-4.0, mist_top, wy)) * smoothstep(near_d * 0.6, near_d * 1.6, dist);
	k = clamp(k + m * (1.0 - k), 0.0, 1.0);
	ALBEDO = COLOR.rgb * (1.0 - k);
	EMISSION = haze * k;
	ROUGHNESS = 1.0;
}
