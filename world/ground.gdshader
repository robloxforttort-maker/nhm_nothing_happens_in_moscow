shader_type spatial;
uniform int quality=1;
uniform float depth;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 location;
varying vec3 tint;
void vertex() {
	location = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	tint = COLOR.rgb;
}
void fragment() {
	vec2 p = location.xz;
	float fine = texture(grain,p*0.56).r;
	float patch = texture(grain,p*0.053+vec2(fine*0.02)).r;
	float grit = texture(grain,p.yx*1.17).r;
	// Street grid in metres. Tracks and slush follow the nearest road.
	vec2 axis = abs(mod(p+50.0,100.0)-50.0);
	float center = min(axis.x,axis.y);
	vec3 surface = tint;
	if(tint.r < 0.42) {
		float track = 1.0-smoothstep(0.12,0.43,abs(abs(center-2.65)-0.84));
		float snow = smoothstep(4.15,5.65,center+patch*0.84);
		surface *= (0.62+0.40*fine+0.24*patch-0.14*track);
		surface = mix(surface,vec3(0.76,0.80,0.84),snow*0.39);
		ROUGHNESS = 0.94-track*0.19;
	} else if(tint.r < 0.81) {
		vec2 seams = abs(fract(p*vec2(1.0,1.4))-0.5);
		float grout = smoothstep(0.47,0.495,max(seams.x,seams.y));
		surface *= (0.77+fine*0.19+patch*0.15-grout*0.16);
		ROUGHNESS = 0.88;
	} else {
		surface *= 0.84+fine*0.07+patch*0.12;
		ROUGHNESS = 0.97;
	}
	float dirt = 1.-smoothstep(0.08,1.9,abs(center-5.7)+patch*0.66);
	surface = mix(surface,vec3(0.27,0.24,0.21),dirt*(0.25+grit*0.67));
	float yard = smoothstep(10.,21.,center);
	surface = mix(surface,vec3(.65,.7,.73),smoothstep(5.,9.,center)*depth*1.75);
	if(quality>0) NORMAL_MAP=vec3(.5+(.11*float(quality))*(grit-.5),.5+.19*(fine-.5),1.);
	ALBEDO = surface*(0.82+0.18*grit-0.25*yard);
}
