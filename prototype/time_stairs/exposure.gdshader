shader_type canvas_item;
render_mode unshaded;

// Soft falloff outside the 16:9 composition, with a fine changing paper grain.
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1860.0, 846.0);
	float edge = smoothstep(255.0, 910.0, length(p));
	float grain = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(.06711,.00584)) + floor(TIME*15.0)*.031));
	float shade = max(.70*edge, smoothstep(700.0, 905.0, abs(p.x)));
	COLOR = vec4(vec3(.006 + grain*.019), shade + (1.0-shade)*grain*.055);
}
