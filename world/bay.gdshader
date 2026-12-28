shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float night;
uniform float hour;
uniform bool detailed=true;
varying vec3 pos;
varying float seed;
varying vec3 tint;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	seed=fract(sin(dot(MODEL_MATRIX[3].xyz,vec3(41.15,52.9,64.32)))*2351.55);
	tint=UV2.y>.2?INSTANCE_CUSTOM.rgb:COLOR.rgb;
}
void fragment(){
	vec2 p=vec2(pos.x+pos.z,pos.y);
	float grain_a=texture(grain,p*vec2(.18,.033)).r;
	float grit=texture(grain,p*.81).r;
	float age=.69+.19*grain_a+.11*seed;
	vec3 surface=tint*age;
	if(UV2.x>.8){
		float late=smoothstep(21.,24.,hour)+1.-smoothstep(4.,7.,hour);
		float on=smoothstep(seed,seed+.06,.045+night*.46*(1.-.75*late));
		float edge=smoothstep(.17+.18*fract(seed*46.),.46,abs(UV.x-.5));
		float fold=edge*(.53+.3*cos(96.*UV.x));
		surface=vec3(.043,.062,.079)*(.68+UV.y*.38)+fold*vec3(.13,.119,.095);
		EMISSION=mix(vec3(.85,.34,.12),vec3(.95,.78,.51),fract(seed*17.))*on*(.1+.6*night)*(.36+.55*fract(seed*29.))*(1.-fold);
		ROUGHNESS=.26;
	}else{
		surface*=.87+.16*grit-.26*smoothstep(.47,.81,grain_a);
		if(UV2.y>.8){
			vec2 b=p*vec2(3.8,11.);
			b.x+=.5*mod(floor(b.y),2.);
			vec2 joint=abs(fract(b)-.5);
			surface=mix(surface,vec3(.37,.34,.31),smoothstep(.424,.5,max(joint.x,joint.y))*.53);
		}
		ROUGHNESS=.91;
		if(detailed)NORMAL_MAP=vec3(.5+.18*(grit-.5),.5+.21*(grain_a-.5),1.);
	}
	ALBEDO=surface;
}
