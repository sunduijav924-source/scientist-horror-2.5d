shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;

void fragment() {
	vec3 room = textureLod(screen, SCREEN_UV, 2.0).rgb;
	COLOR = vec4(vec3(0.006, 0.009, 0.015) + room * 0.51, 1.0);
}
