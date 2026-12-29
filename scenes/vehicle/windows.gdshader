shader_type spatial;
render_mode unshaded, blend_mix, cull_back;
#include "res://scenes/vehicle/reflection.gdshaderinc"
uniform bool inside = false;
uniform bool silver = false;
varying vec3 local;
void vertex() { local = VERTEX; }

void fragment() {
	vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	if (silver) {
		vec2 aperture = vec2((local.x-sign(local.x)*.897)/.169,(.966-local.y)/.096);
		vec3 rear = vec3(sign(local.x)*.32-aperture.x*.96,-aperture.y*.57-.045,1.);
		reflected = normalize(mat3(MODEL_MATRIX)*rear+reflected*.14);
	}
	vec3 image = street_reflection(reflected,silver ? .3 : 1.1);
	float grazing = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),2.);
	ALBEDO = image*vec3(.78,.92,.98)+vec3(.013,.019,.024);
	ALPHA = silver ? 1.0 : (inside ? .065 : .24+.54*grazing);
}
