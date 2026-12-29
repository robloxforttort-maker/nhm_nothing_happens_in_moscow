shader_type spatial;
render_mode unshaded, blend_mix, cull_back;
#include "res://scenes/vehicle/reflection.gdshaderinc"
uniform bool inside = false;
uniform bool silver = false;
// Координаты пробоин хранятся в системе конкретного стекла.
uniform vec3 strikes[6];
uniform int count = 0;
uniform bool split = false;
uniform bool open_front = false;
uniform bool gone_front = false;
uniform bool gone_back = false;
varying vec3 local;
void vertex() { local = VERTEX; }

void fragment() {
	bool front = !split || local.z < .06;
	if (front ? (open_front || gone_front) : gone_back) discard;
	float cracks = 0.;
	for (int i=0; i<6; i++) {
		if (i>=count) break;
		vec3 d = local-strikes[i];
		if (split && ((strikes[i].z < .06)!=front)) continue;
		float r = length(d);
		float a = atan(d.y,split ? d.z : d.x);
		float edge = .062 + .009*sin(7.*a) + .008*cos(13.*a);
		if (r<edge) discard;
		float lines = abs(sin(5.*a+.24*sin(87.*r+3.*a)+.09*cos(170.*r)));
		float star = 1.-smoothstep(.01,.064,lines);
		float ring = 1.-smoothstep(.0,.0024,abs(r-edge-.011));
		cracks = max(cracks,max(star,ring)*(1.-smoothstep(.076,.24,r)));
	}
	vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	if (silver) {
		vec2 aperture = vec2((local.x-sign(local.x)*.897)/.169,(.966-local.y)/.096);
		vec3 rear = vec3(sign(local.x)*.32-aperture.x*.96,-aperture.y*.57-.045,1.);
		reflected = normalize(mat3(MODEL_MATRIX)*rear+reflected*.14);
	}
	vec3 image = street_reflection(reflected,silver ? .3 : 1.1);
	float grazing = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),2.);
	ALBEDO = image*vec3(.78,.92,.98)+vec3(.013,.019,.024);
	ALBEDO = mix(ALBEDO,vec3(.8,.92,1.),cracks);
	ALPHA = silver ? 1.0 : (inside ? .065 : .24+.54*grazing);
	ALPHA = max(ALPHA,.91*cracks);
}
