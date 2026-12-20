shader_type canvas_item;
render_mode unshaded;

// One tape transfer on the completed frame, including the camera's timecode.
// Adapted from dulguun03's cinema.gd (b8f30d6), video mode only.
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float clock;
uniform float damage;
uniform float exposure = 1.0;

float hash21(vec2 uv) {
	vec3 v = fract(vec3(uv.xyx) * vec3(.1031,.1030,.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}

void fragment() {
	vec2 p = SCREEN_UV - vec2(.5);
	vec2 uv = SCREEN_UV + p * dot(p,p) * .035;
	float field = floor(clock*24.);
	float line = floor(uv.y*415.);
	float snow = hash21(vec2(line,field)) - .5;
	float roll = abs(fract(uv.y - clock*.36)-.25);
	float tear = damage*(1.-smoothstep(.025,.078,roll));
	uv.x += snow*.00085 + tear*(.036 + .024*snow);
	uv.x += damage*.009*(hash21(vec2(floor(line*.08),field))-.5);
	vec3 c = texture(frame,uv).rgb;
	vec3 echo = texture(frame,uv - vec2(.0025,0.)).rgb;
	c = mix(c,echo,.095);
	float mono = dot(c,vec3(.26,.63,.11));
	vec3 crt = mix(vec3(.63,.88,1.05),vec3(.92,1.04,1.0),smoothstep(.08,.67,mono));
	crt *= max(0.,mono*1.23-.022);
	// Keep the recording indicator and the door light visible.
	float red = smoothstep(.16,.38,c.r-c.g);
	c = mix(crt,c,.23+red*.65);
	float grain = hash21(floor(uv*vec2(1200.,600.))+field*7.)-.5;
	c *= 1.0 - .72*smoothstep(.085,.49,dot(p,p));
	c *= .95 + .05*sin(FRAGCOORD.y*2.75);
	c += .023*(1.-smoothstep(.0,.06,roll));
	c *= 1.-tear*.67;
	c += grain*(.056+tear*.32) + snow*(.014+damage*.06);
	COLOR = vec4(c*exposure,1.);
}
