shader_type canvas_item;
render_mode unshaded;
#include "res://rooms/brush.gdshaderinc"

void fragment(){
	vec2 p=UV/TEXTURE_PIXEL_SIZE;
	vec3 paper=texture(TEXTURE,UV).rgb;
	if(p.y>=feet.y && p.y<feet.y+80.){
		float tooth=texture(TEXTURE,vec2(p.x,feet.y+mod((p.y-feet.y)*.31,18.))*TEXTURE_PIXEL_SIZE).r;
		vec4 floor_ink=floor_paint(p,tooth);
		paper=mix(paper,floor_ink.rgb,floor_ink.a);
	}
	vec4 figure=figure_paint(p,vec3(.69,.75,.91));
	COLOR=vec4(mix(paper,figure.rgb,figure.a),1.);
}
