// Шесть видов с улицы. Отражённое направление выбирает грань атласа.
uniform sampler2D street : source_color, filter_linear_mipmap, repeat_disable;
uniform float daylight = 1.0;

vec3 street_reflection(vec3 ray, float blur) {
	vec3 d = abs(ray);
	vec2 uv;
	vec2 tile;
	if (d.z >= max(d.x,d.y)) {
		uv = vec2(-sign(ray.z)*ray.x,-ray.y)/d.z;
		tile = vec2(ray.z<0. ? 0. : 2.,0.);
	} else if (d.x >= d.y) {
		uv = vec2(sign(ray.x)*ray.z,-ray.y)/d.x;
		tile = ray.x>0. ? vec2(1.,0.) : vec2(0.,1.);
	} else {
		uv = vec2(ray.x,-sign(ray.y)*ray.z)/d.y;
		tile = vec2(ray.y>0. ? 1. : 2.,1.);
	}
	vec2 st = tile + clamp(uv*.5+.5,vec2(.009),vec2(.991));
	return textureLod(street,st/vec2(3.,2.),blur).rgb*daylight;
}
