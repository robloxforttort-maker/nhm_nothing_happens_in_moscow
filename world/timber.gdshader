shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
varying vec3 paint;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	paint = COLOR.rgb;
}
void fragment() {
	vec2 uv = vec2(pos.x*0.16, (pos.y+pos.z)*1.7);
	float fleck = texture(grain,uv).r;
	ALBEDO = mix(paint*0.64,paint*1.26,fleck);
	ROUGHNESS = 0.71+0.21*fleck;
}
