shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
uniform vec3 dyes[9];
uniform bool distant = false;
uniform float hem_swing = 0.;
uniform bool tartan = false;
varying vec3 local_pos;
varying float fabric;

void vertex() {
	local_pos = VERTEX;
	// Подол следует за бёдрами, не смещая шарниры ног.
	VERTEX.z += hem_swing*clamp(VERTEX.x*9.,-1.,1.)*max(0.,-VERTEX.y-.075);
	fabric = UV.y;
	if (distant) {
		if (UV.x > 0.5) COLOR.rgb *= INSTANCE_CUSTOM.rgb;
	} else {
		COLOR.rgb *= dyes[int(UV.x)];
	}
}

void fragment() {
	vec3 pigment = COLOR.rgb;
	float gloss = .86;
	if (fabric < .5) gloss = .74;
	if (fabric == 5.) gloss = .44;
	if (fabric == 6.) gloss = .35;
	if (fabric == 7.) gloss = .32;
	if (fabric == 8.) gloss = .61;
	if (!distant && length(VERTEX)<12.) {
		vec2 xy = vec2(local_pos.x + .53*local_pos.z,local_pos.y);
		vec2 tile = vec2(float(fabric == 2. || fabric == 4.),float(fabric == 5. || fabric == 4.));
		float grain = texture(weave,.5*(tile+fract(xy*vec2(4.,3.)))).r-.5;
		float amount = fabric == 2. ? .69 : (fabric == 0. ? .065 : .23);
		if (fabric == 3.) grain += sin(1550.*xy.x+sin(86.*xy.y))*.31;
		pigment *= 1.+grain*amount;
		gloss += grain*.13;
		if (tartan && UV.x == 1.) {
			vec2 stripe = abs(fract(xy*vec2(8.,9.))-.5);
			float d = min(stripe.x,stripe.y);
			pigment *= .54+.46*smoothstep(.025,.043,d);
			pigment += .091*(1.-smoothstep(.004,.013,abs(d-.081)));
		}
	}
	ALBEDO = pigment;
	ROUGHNESS = gloss;
	METALLIC = fabric == 6. ? .66 : 0.;
	SPECULAR = fabric == 0. ? .2 : .37;
}
