shader_type canvas_item;
uniform float intensity = 0.0;
void fragment() {
	vec2 edge = abs(UV*2.0-1.0);
	float v = smoothstep(0.46,1.12,length(edge*edge));
	COLOR = vec4(0.87,0.04,0.04,v*intensity);
}
