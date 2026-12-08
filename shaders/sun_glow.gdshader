shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 glow_color : source_color = vec4(1.0, 0.6, 0.15, 1.0);
uniform float strength = 1.2;

void fragment() {
	// How directly this part of the halo faces the camera: 1 in the middle, 0 at the edge
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// Clear in the centre (so the Sun shows), bright in a ring around it, fading at the edge
	float glow = pow(facing, 2.0) * (1.0 - pow(facing, 8.0)) * strength;
	// Gentle pulse
	glow *= 0.85 + 0.15 * sin(TIME * 2.0);
	ALBEDO = glow_color.rgb;
	ALPHA = clamp(glow, 0.0, 1.0);
}