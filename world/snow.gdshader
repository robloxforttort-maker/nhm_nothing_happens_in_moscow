shader_type spatial;
uniform sampler2D cover : filter_linear,repeat_disable;
uniform sampler2D tracks : filter_linear,repeat_disable;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float depth;
uniform vec2 stamp_center;
uniform float radius;
varying vec3 world;
varying float bank;
varying float snow;
float road(vec2 p) {
	vec2 street=abs(mod(p+50.,100.)-50.);
	return min(street.x,street.y);
}
float track(vec2 p){
	vec2 uv=(p-stamp_center)/24.+0.5;
	if(any(lessThan(uv,vec2(0.)))||any(greaterThan(uv,vec2(1.))))return 0.;
	return textureLod(tracks,uv,0.).r;
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 p=world.xz;
	vec2 layer=textureLod(cover,(p+250.)/500.,0.).rg;
	float n=textureLod(grain,p*0.041,3.).r;
	float r=road(p);
	float curb=1.-smoothstep(0.08,1.01,abs(r-5.65)+0.15*n);
	float factor=mix(0.05,0.58,smoothstep(4.,5.75,r))+0.35*smoothstep(8.,10.,r);
	bank=(curb+layer.g)*(.56+0.77*n);
	snow=layer.r*(depth*(factor*(0.69+0.65*n)+bank*1.64)+bank*0.072);
	snow*=1.-smoothstep(radius-6.,radius,length(VERTEX.xz));
	VERTEX.y+=snow-min(snow*0.68,0.054)*track(p);
	world.y=VERTEX.y;
}
void fragment(){
	if(snow<0.006) discard;
	vec2 p=world.xz;
	float n=texture(grain,p*.46).r;
	float dirt=clamp(bank*0.55+max(0.,0.58-snow*3.)+0.14*n,0.,0.89);
	float stepmark=track(p);
	float ice=smoothstep(.58,.78,texture(grain,p*.12).r)*(1.-smoothstep(.055,.15,snow));
	vec3 fresh=vec3(.67,.72,.77)*(.84+n*.21);
	ALBEDO=mix(mix(fresh,vec3(.27,.265,.25),dirt),vec3(.20,.27,.31),ice*.5)*(1.-.43*stepmark);
	ROUGHNESS=mix(.94,.23,ice);
	NORMAL=normalize(mix(NORMAL,normalize(cross(dFdx(VERTEX),dFdy(VERTEX))),0.13));
	NORMAL_MAP=vec3(.5+.14*(n-.5),.5+.13*(texture(grain,p.yx*1.78).r-.5),1.);
}
