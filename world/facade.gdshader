shader_type spatial;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 pos;
varying vec3 tint;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;tint=COLOR.rgb;}
void fragment(){
	vec2 p=vec2(pos.x+pos.z,pos.y);
	float dirt=texture(grain,p*vec2(.18,.026)).r;
	vec2 cut=fract(p/3.);
	ALBEDO=tint*(.46+.26*dirt)*(.7+.3*step(.014,min(cut.x,cut.y)));
	ROUGHNESS=.94;
}
