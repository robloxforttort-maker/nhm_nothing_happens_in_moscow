shader_type spatial;
render_mode unshaded;
uniform vec3 tint : source_color;
uniform bool lit;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	vec2 facets = cos(p * 68.0);
	float detail = 1.0 - smoothstep(0.02, 0.08, fwidth(p.x));
	float glass = (facets.x + facets.y) * 0.085 * detail;
	float sky = smoothstep(0.25, 0.29, -p.y + 0.24 * p.x);
	float glint = pow(max(0.0, 1.0 - length(p + vec2(0.34,0.42))), 6.0);
	vec3 dark = vec3(0.085,0.097,0.112) + tint * 0.043 + sky * vec3(0.095,0.11,0.13);
	vec3 light = tint * (1.16 - 0.36 * r * r + glass) + vec3(0.22 * (1.0-r));
	ALBEDO = (lit ? light : dark * (1.0 + glass)) * (1.0 - 0.47 * smoothstep(0.88,1.0,r)) + glint * 0.31;
}
