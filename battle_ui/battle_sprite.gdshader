shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_prepass_alpha;
// A creature on the battle diorama (CreatureActor). A Y-fixed billboard like the overworld's char_sprite, lit like
// the stage but never sinking below a share of its own colour (`lift`), with a rim of the sky's colour on the edge
// pixels. On top of that, the beats of a fight, all driven from GDScript tweens and none of them caring what the
// sprite looks like: a flash towards a colour (hits, a send-out), a grey-out and a lean (fainting), a dissolve with
// a glowing edge (fainting away, materialising from a snare) and a gentle sway of the top half (idle life).
uniform sampler2D tex_near : source_color, filter_nearest;
uniform sampler2D tex_fine : source_color, filter_linear;
uniform bool fine = false;           // a finely drawn sheet: filtered smoothly (see CreatureActor.fit_sheet)
uniform float bright = 1.12;         // the stage's standing lift of the creatures over the props
uniform float lift = 0.22;
uniform vec3 rim_colour : source_color = vec3(0.75, 0.85, 1.0);
uniform float rim = 0.14;
uniform vec4 flash = vec4(1.0, 1.0, 1.0, 0.0);  // rgb: towards this colour; a: how far (0..1)
uniform float grey = 0.0;            // 0..1: drained of colour (fainting)
uniform float dissolve = 0.0;        // 0..1: how much of it has crumbled away, the top first
uniform vec3 edge_colour : source_color = vec3(1.0, 0.85, 0.5);
uniform float lean = 0.0;            // shear of the top half sideways, in sprite heights (a faint tips over)
uniform float sway = 0.0;            // idle sway of the top half, in sprite heights
uniform float sway_speed = 1.3;
uniform float phase = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	// the top of the quad (UV.y 0) moves, the feet (UV.y 1) stay planted
	float h = 1.0 - UV.y;
	float side = sin(TIME * sway_speed + phase) * sway * h * h + lean * h;
	VERTEX.x += side * 2.2;  // the quad is 2.2 units tall in its own space (CreatureActor.HEIGHT)
	// faces the main camera in every pass: turned to the sun in the shadow pass it would cut through itself and
	// shade half the creature
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), MAIN_CAM_INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(MAIN_CAM_INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

vec2 tex_size() {
	return fine ? vec2(textureSize(tex_fine, 0)) : vec2(textureSize(tex_near, 0));
}

vec4 sample_at(vec2 uv) {
	return fine ? texture(tex_fine, uv) : texture(tex_near, uv);
}

void fragment() {
	vec4 c = sample_at(UV);
	c.rgb *= min(COLOR.rgb, vec3(1.0)) * bright;
	c.a *= COLOR.a;
	float lum = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	c.rgb = mix(c.rgb, vec3(lum) * vec3(0.78, 0.8, 0.88), grey);
	vec3 col = mix(c.rgb, flash.rgb, flash.a);
	vec3 glow = flash.rgb * flash.a * 0.9;
	if (dissolve > 0.0) {
		vec2 tsz = tex_size();
		vec2 cell = floor(UV * tsz / (fine ? 6.0 : 3.0));  // crumbs a few texels across
		float n = hash12(cell) * 0.6 + UV.y * 0.4;  // the top goes first
		float d = dissolve * 1.08;
		if (n < d - 0.04) {
			c.a = 0.0;
		} else if (n < d + 0.03) {
			glow += edge_colour * 1.6;
			col = edge_colour;
		}
	}
	ALBEDO = col;
	ALPHA = c.a;
	float open = 0.0;
	if (rim > 0.0) {  // off on Low graphics: no extra taps
		vec2 px = 1.0 / tex_size();
		open = 1.0 - min(min(sample_at(UV + vec2(px.x, 0.0)).a, sample_at(UV - vec2(px.x, 0.0)).a),
			min(sample_at(UV + vec2(0.0, px.y)).a, sample_at(UV - vec2(0.0, px.y)).a));
	}
	EMISSION = col * lift + rim_colour * rim * open * (1.0 - flash.a) + glow;
	ROUGHNESS = 1.0;
}
