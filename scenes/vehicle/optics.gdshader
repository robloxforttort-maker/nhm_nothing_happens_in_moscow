shader_type spatial;
#include "res://scenes/vehicle/reflection.gdshaderinc"
uniform bool reflector = false;
varying vec3 point;
void vertex() { point = VERTEX; }
void fragment() {
	float center = abs(point.x)>.574 ? .668 : .48;
	vec2 p = vec2(abs(point.x)-center,point.y-.694)/.074;
	float r = length(p);
	vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec3 sky = street_reflection(ray,.65);
	if (reflector) {
		vec3 rim = mix(vec3(.09,.105,.117),vec3(.92,.94,.98),smoothstep(-.18,.29,ray.y));
		ALBEDO = rim*.62;
		EMISSION = sky*.47+rim*.25*daylight;
		METALLIC = .78;
		ROUGHNESS = .13;
	} else {
		// Рифлёное стекло, колба и затенённый верх отражателя.
		float ridge = cos(p.x*43.+.21*sin(p.y*16.));
		float cuts = .17*ridge+.05*cos(p.y*39.);
		float edge = smoothstep(.78,.98,r);
		float bulb = 1.-smoothstep(.12,.25,r);
		float glint = 1.-smoothstep(.0,.14,abs(p.y-.46+.26*p.x*p.x));
		float silver = .36-.29*p.y+.2*cos(7.*r)+cuts;
		ALBEDO = vec3(.88,.90,.85)*clamp(silver+.24*glint,.09,.83)*(1.-edge*.78);
		EMISSION = sky*.39 + daylight*(.23*glint+.31*bulb)*vec3(1.,.94,.77);
		ROUGHNESS = .16;
		METALLIC = .29;
	}
}
