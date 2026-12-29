shader_type spatial;
#include "res://scenes/vehicle/reflection.gdshaderinc"
uniform vec3 enamel : source_color;
uniform float grime;
varying vec3 panel;

float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex() {
	panel = VERTEX;
}
void fragment() {
	vec2 p = panel.zy;
	float side = smoothstep(.64,.77,abs(panel.x));
	float arch = length(vec2(abs(p.x)-1.21,max(0.,p.y-.288)));
	float ring = 1.-smoothstep(.34,.54,arch);
	float wash = noise2(p*vec2(8.,17.));
	float grain = noise2(p*vec2(103.,89.));
	float spray = noise2(vec2(p.x-.63*p.y,p.y)*vec2(26.,85.));
	float base = 1.-smoothstep(.22,.5,p.y+.085*(wash-.5));
	float stain = max(base,ring*.92)*side;
	float flakes = smoothstep(.77,.91,grain)*smoothstep(.3,.61,spray);
	float dirt = clamp(stain*(.2+grime)*(.43+.7*spray+.41*grain)
		+flakes*side*(1.-smoothstep(.4,.79,p.y)),0.,.97);
	vec3 salt = mix(vec3(.13,.115,.095),vec3(.52,.494,.442),wash*.6+grain*.4);
	salt *= .64+.49*spray;
	ALBEDO = mix(enamel,salt,dirt);
	ROUGHNESS = mix(.25,.94,dirt);
	METALLIC = .29*(1.-dirt);
	vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float shine = .044+.16*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	EMISSION = street_reflection(reflected,2.5)*shine*(1.-dirt);
}
