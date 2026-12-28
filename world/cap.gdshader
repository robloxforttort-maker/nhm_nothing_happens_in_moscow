shader_type spatial;
uniform float depth = .07;
varying float shade;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	shade=.87+.09*sin(p.x*1.73+p.z*.74);
	if(VERTEX.y>0.) VERTEX.y+=depth*shade/length(MODEL_MATRIX[1].xyz);
}
void fragment(){
	ALBEDO=vec3(.72,.76,.8)*shade;
	ROUGHNESS=.93;
}
