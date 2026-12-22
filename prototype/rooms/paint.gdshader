shader_type canvas_item;
render_mode unshaded;
uniform sampler2D actor : source_color,filter_linear,repeat_disable;
uniform vec4 atlas;
uniform vec2 offset;
uniform vec2 body;
uniform vec2 feet;
uniform vec2 origin;
uniform vec3 ink;
uniform float floor_y;
uniform float facing;
uniform float spread;
uniform float slope;
uniform float energy;
uniform float ratio = 1.;
uniform float reflection = 1.;

vec4 pose(vec2 delta){
	vec2 st=vec2(.5+facing*delta.x/body.x,1.+delta.y/body.y);
	if(any(lessThan(st,vec2(0.))) || any(greaterThan(st,vec2(1.)))) return vec4(0.);
	return texture(actor,atlas.xy+st*atlas.zw);
}

void fragment(){
	vec2 p=UV*vec2(930.,423.);
	vec2 rel=p-feet;
	// Reserve a shallow strip of the painted floor for the foreshortened shadow.
	float y=rel.y<0. ? p.y*floor_y/feet.y : floor_y+rel.y*.52*ratio;
	vec2 sample_px=offset+vec2(p.x*0.99,y);
	vec3 paper=texture(TEXTURE,sample_px*TEXTURE_PIXEL_SIZE).rgb;
	float height=feet.y-origin.y;
	float beam_x=origin.x+slope*clamp(p.y-origin.y,0.,height);
	float d=abs(p.x-beam_x)/spread;
	// Preserve the brush texture of the illustration when changing lamp energy.
	float pigment=smoothstep(.14,.41,max(paper.r,paper.g));
	paper=mix(paper,vec3(.035,.048,.083),pigment*(1.-energy));
	if(rel.y>=0.){
		float t=rel.y/39.;
		float reach=(feet.x-origin.x)*body.y/height;
		float scale_x=1.+.28*t;
		vec2 projected=vec2((rel.x-reach*t)/scale_x,-t*body.y);
		float shade=pose(projected).a;
		float pool=1.-smoothstep(.35,1.4,d);
		float tooth=texture(TEXTURE,(offset+vec2(p.x*.99*ratio,floor_y+mod(rel.y*.38,11.)))*TEXTURE_PIXEL_SIZE).r;
		paper+=ink*energy*reflection*pool*(.045+min(.23,tooth*.45))*(1.-smoothstep(.35,1.,t));
		paper*=1.-shade*energy*(.35+.63*pool);
	}
	vec4 figure=pose(rel);
	if(figure.a>.01){
		// Broken hatching on the light-facing contours, indexed to the coat.
		vec2 ray=normalize(origin-p);
		float tooth=fract(sin(dot(floor(vec2(rel.x*.46,(rel.y+.68*rel.x)*1.3)),vec2(7.1,23.7)))*4321.);
		float edge=1.-pose(rel+ray*(1.2+tooth*2.)).a;
		float lit=energy*reflection*(1.-smoothstep(.14,1.05,d));
		float planes=smoothstep(.075,.23,figure.r);
		vec3 coat=figure.rgb*vec3(.78,.85,1.03);
		coat+=ink*lit*(planes*(.11+.1*tooth)+edge*(.25+.45*tooth));
		paper=mix(paper,coat,figure.a);
	}
	COLOR=vec4(paper,1.);
}
