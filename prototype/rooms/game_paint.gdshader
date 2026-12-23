shader_type canvas_item;
render_mode unshaded;
#include "res://rooms/brush.gdshaderinc"
uniform vec3 coat_tint;

// Only two custom polygons use negative UVs. All ordinary draw calls keep
// Godot's original textured COLOR, including foreground occluders and text.
varying vec2 world;
varying float layer;
void vertex(){
	world=VERTEX;
	layer=UV.y;
}
void fragment(){
	if(layer < -1.5){
		COLOR=figure_paint(world,coat_tint);
	}else if(layer < -.5){
		float y=feet.y+mod(max(0.,world.y-feet.y)*.31,18.);
		float tooth=texture(TEXTURE,vec2(world.x,y)*TEXTURE_PIXEL_SIZE).r;
		COLOR=floor_paint(world,tooth);
	}
}
