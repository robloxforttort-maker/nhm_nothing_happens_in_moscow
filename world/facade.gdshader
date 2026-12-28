shader_type spatial;
render_mode specular_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float night = 0.0;
varying vec3 location;
varying vec3 face;
varying vec3 tint;
void vertex(){
	location = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	face = NORMAL;
	tint = COLOR.rgb;
}
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);
}
void fragment(){
	float across = abs(face.x)>0.5 ? location.z : location.x;
	vec2 grid = vec2(across,location.y)/3.0;
	vec2 tile = fract(grid);
	vec2 frame = abs(tile - vec2(0.5,0.54));
	float rand = hash(floor(grid)+floor(location.xz*abs(face.xz)+0.25));
	vec3 wall = tint * (0.91+rand*0.09);
	vec2 uv = vec2(across, location.y);
	float worn = texture(grain,uv*0.081).r;
	float stain = texture(grain,uv*vec2(0.32,0.028)).r;
	float streak = (1.0-smoothstep(0.22,0.50,frame.x)) * (1.0-smoothstep(0.01,0.31,tile.y));
	wall *= 0.86+0.22*worn-0.32*stain*streak;
	wall = mix(wall,vec3(0.43,0.39,0.33),smoothstep(0.65,0.84,worn+0.2*stain)*0.54);
	if (tile.y < 0.021 || tile.x < 0.012) wall *= 0.76;
	if (mod(floor(grid.x),6.0)<1.0) wall *= vec3(0.55,0.62,0.71);
	if (grid.y < 1.0) wall *= 0.59;
	if (frame.x<0.32 && frame.y<0.31){
		wall = vec3(0.72,0.75,0.78);
		if(frame.x<0.294 && frame.y<0.28 && abs(tile.x-0.59)>0.014 && abs(tile.y-0.68)>0.012){
			wall = vec3(0.056,0.116,0.19)*(0.5+rand);
			if(rand>0.54){
				EMISSION = mix(vec3(1.0,0.43,0.13),vec3(1.0,0.83,0.49),fract(rand*71.0)) * (0.07+night*1.6)* (0.8+0.2*tile.y);
			}
		}
	}
	ALBEDO = wall;
}
