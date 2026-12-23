uniform sampler2D actor : source_color,filter_linear,repeat_disable;
uniform vec4 atlas;
uniform vec2 body;
uniform vec2 feet;
uniform vec2 origin;
uniform vec3 ink;
uniform float facing;
uniform float spread;
uniform float slope;
uniform float energy;
uniform float shadow_strength = 1.;
uniform bool shared_room;
uniform vec2 other_pool;
uniform vec3 other_ink;

vec4 pose(vec2 delta){
	vec2 st=vec2(.5+facing*delta.x/body.x,1.+delta.y/body.y);
	if(any(lessThan(st,vec2(0.))) || any(greaterThan(st,vec2(1.)))) return vec4(0.);
	return texture(actor,atlas.xy+st*atlas.zw);
}


float exposure(vec2 p){
	float dx=p.x-origin.x-slope*clamp(p.y-origin.y,0.,feet.y-origin.y);
	return energy*(1.-smoothstep(.1,1.22,abs(dx)/spread));
}

// Return a straight-alpha overlay so props, broken glass and enemies keep their draw order.
vec4 floor_paint(vec2 p,float tooth){
	vec2 rel=p-feet;
	float light=exposure(p);
	float t=rel.y/80.;
	float reach=(feet.x-origin.x)*body.y/max(1.,feet.y-origin.y);
	float shade=pose(vec2((rel.x-reach*t)/(1.+.28*t),-t*body.y)).a*.93*light*shadow_strength;
	vec3 pool=ink*light;
	if(shared_room){
		pool+=other_ink*(1.-smoothstep(.1,1.22,abs(p.x-other_pool.x)/other_pool.y));
	}
	float amount=(.078+min(.115,tooth*.62))*(1.-smoothstep(.24,1.,t));
	float alpha=shade+(1.-shade)*amount*max(pool.x,max(pool.y,pool.z));
	return vec4(pool*amount*(1.-shade)/max(alpha,.0001),alpha);
}

vec4 figure_paint(vec2 p,vec3 tint){
	vec2 rel=p-feet;
	vec4 figure=pose(rel);
	if(figure.a>.01){
		vec2 ray=normalize(origin-p);
		float tooth=fract(sin(dot(floor(vec2(rel.x*.29,(rel.y+.68*rel.x)*.8)),vec2(7.1,23.7)))*4321.);
		float edge=1.-pose(rel+ray*(2.+tooth*3.)).a;
		float planes=smoothstep(.075,.23,figure.r);
		figure.rgb=figure.rgb*tint+ink*exposure(p)*(planes*(.09+.07*tooth)+edge*(.14+.23*tooth));
	}
	return figure;
}
