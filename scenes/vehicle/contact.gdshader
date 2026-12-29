shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
varying vec2 local;
void vertex() { local=VERTEX.xz; }
void fragment() {
	vec2 q = abs(local);
	float core = length(max(q-vec2(.61,1.55),vec2(0.)));
	float tire = length((q-vec2(.67,1.21))*vec2(1.25,.82));
	float shade = .55*(1.-smoothstep(.0,.59,core));
	shade += .45*(1.-smoothstep(.05,.35,tire));
	ALBEDO = vec3(.023,.029,.039);
	ALPHA = min(.91,shade);
}
