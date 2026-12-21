shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*.1031);
	q += dot(q, q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment() {
	vec2 p = SCREEN_UV * vec2(1860.,846.);
	float fleck = hash(floor(p))-.5;
	float brush = hash(floor(vec2((p.x-p.y)*.18,p.y+p.x)))-.5;
	vec2 d = vec2(1.,-.75)*(fleck+brush*1.65);
	vec3 c = texture(frame,SCREEN_UV+SCREEN_PIXEL_SIZE*d).rgb;
	vec3 b = texture(frame,SCREEN_UV+SCREEN_PIXEL_SIZE*(d*4.)).rgb;
	COLOR=vec4(mix(c,b,.15)*(.99+brush*.10+fleck*.10),1.);
}
