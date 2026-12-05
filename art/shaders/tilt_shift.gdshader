shader_type canvas_item;
// Tilt-shift: a sharp band through the middle of the screen, increasingly soft towards the top and bottom, like a
// lens focused on a model village. Thirteen taps in two rings, up to `radius` pixels (at 720p; it scales with the
// screen), so the far distance really falls out of focus; the sharp band costs a single tap.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float strength = 0.6;
uniform float centre = 0.56;
uniform float band = 0.22;
uniform float radius = 10.0;
// Medium and High (SkyAndLight): a band of pale air over the top of the screen, the far distance, and a soft
// vignette. Both 0 by default.
uniform float haze = 0.0;
uniform vec3 haze_colour : source_color = vec3(0.8, 0.86, 0.9);
uniform float vignette = 0.0;
// Medium and High (ColourGrade): split toning (shadows toward one colour, highlights toward another, brightness
// kept) and a lift in the blacks so night stays readable. Off by default.
uniform float tone = 0.0;
uniform vec3 shadow_tint : source_color = vec3(1.0);
uniform vec3 highlight_tint : source_color = vec3(1.0);
uniform vec3 lift = vec3(0.0);

const vec3 LUM = vec3(0.2126, 0.7152, 0.0722);

void fragment() {
	vec2 uv = SCREEN_UV;
	float amt = smoothstep(band, 0.55, abs(uv.y - centre)) * strength;
	vec3 c = texture(screen_tex, uv).rgb;
	if (amt > 0.02) {
		vec2 r = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0) * (amt * radius / 720.0);
		vec3 sum = c * 0.16;
		// inner ring of six at half the radius, outer ring of six turned 30 degrees
		sum += texture(screen_tex, uv + r * vec2(0.5, 0.0)).rgb * 0.08;
		sum += texture(screen_tex, uv + r * vec2(0.25, 0.433)).rgb * 0.08;
		sum += texture(screen_tex, uv + r * vec2(-0.25, 0.433)).rgb * 0.08;
		sum += texture(screen_tex, uv + r * vec2(-0.5, 0.0)).rgb * 0.08;
		sum += texture(screen_tex, uv + r * vec2(-0.25, -0.433)).rgb * 0.08;
		sum += texture(screen_tex, uv + r * vec2(0.25, -0.433)).rgb * 0.08;
		sum += texture(screen_tex, uv + r * vec2(0.866, 0.5)).rgb * 0.06;
		sum += texture(screen_tex, uv + r * vec2(0.0, 1.0)).rgb * 0.06;
		sum += texture(screen_tex, uv + r * vec2(-0.866, 0.5)).rgb * 0.06;
		sum += texture(screen_tex, uv + r * vec2(-0.866, -0.5)).rgb * 0.06;
		sum += texture(screen_tex, uv + r * vec2(0.0, -1.0)).rgb * 0.06;
		sum += texture(screen_tex, uv + r * vec2(0.866, -0.5)).rgb * 0.06;
		c = sum;
	}
	if (tone > 0.0) {
		float l = dot(c, LUM);
		vec3 t = mix(shadow_tint, highlight_tint, smoothstep(0.06, 0.7, l));
		t /= max(dot(t, LUM), 0.001);
		c = mix(c, c * t, tone);
		c += lift * (1.0 - smoothstep(0.0, 0.45, l));
	}
	c = mix(c, haze_colour, haze * (1.0 - smoothstep(0.0, 0.42, uv.y)));
	vec2 v = (uv - 0.5) * vec2(1.25, 1.0);
	c *= 1.0 - vignette * smoothstep(0.35, 0.85, length(v));
	COLOR = vec4(c, 1.0);
}
